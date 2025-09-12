# modules/core.nix - Core MCP Infrastructure Module

```nix
{ self, lib, flake-parts-lib, ... }: {
  options.perSystem = flake-parts-lib.mkPerSystemOption ({ config, pkgs, system, ... }: {
    options.mcp = {
      servers = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule ({ name, ... }: {
          options = {
            package = lib.mkOption {
              type = lib.types.package;
              description = "MCP server package from mcp-servers-nix";
            };

            groups = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [];
              description = "Groups this server belongs to";
            };

            config = lib.mkOption {
              type = lib.types.attrs;
              default = {};
              description = "Server-specific configuration";
            };

            autoStart = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Whether to start this server automatically";
            };

            port = lib.mkOption {
              type = lib.types.nullOr lib.types.port;
              default = null;
              description = "Port for server communication (if applicable)";
            };

            command = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [];
              description = "Override command and arguments for the server";
            };

            environment = lib.mkOption {
              type = lib.types.attrsOf lib.types.str;
              default = {};
              description = "Environment variables for the server";
            };
          };
        }));
        default = {};
        description = "Available MCP servers configuration";
      };

      groups = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule {
          options = {
            servers = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              description = "List of servers in this group";
            };

            description = lib.mkOption {
              type = lib.types.str;
              default = "";
              description = "Human-readable group description";
            };

            autoStart = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Whether to start this group automatically";
            };

            dependencies = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [];
              description = "Other groups that must be started before this one";
            };
          };
        });
        default = {};
        description = "Server groups configuration";
      };

      launcher = lib.mkOption {
        type = lib.types.submodule {
          options = {
            stateDir = lib.mkOption {
              type = lib.types.str;
              default = "\${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers";
              description = "Directory for server state files (PID files, logs)";
            };

            configDir = lib.mkOption {
              type = lib.types.str;
              default = "\${XDG_CONFIG_HOME:-$HOME/.config}/claude";
              description = "Directory for Claude configuration";
            };

            logLevel = lib.mkOption {
              type = lib.types.enum [ "debug" "info" "warn" "error" ];
              default = "info";
              description = "Logging level for launcher operations";
            };

            timeout = lib.mkOption {
              type = lib.types.int;
              default = 30;
              description = "Timeout in seconds for server startup";
            };

            healthCheck = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Enable health checking for started servers";
            };
          };
        };
        default = {};
        description = "Launcher configuration";
      };
    };

    config =
      let
        # Helper functions
        serverNames = lib.attrNames config.mcp.servers;
        groupNames = lib.attrNames config.mcp.groups;

        # Launcher configuration
        stateDir = config.mcp.launcher.stateDir;
        configDir = config.mcp.launcher.configDir;
        logLevel = config.mcp.launcher.logLevel;
        timeout = toString config.mcp.launcher.timeout;

        # Logging functions for consistent output
        logFunctions = ''
          log_info() {
            [[ "${logLevel}" =~ ^(debug|info)$ ]] && echo "[INFO] $*" >&2
          }
          log_warn() {
            [[ "${logLevel}" =~ ^(debug|info|warn)$ ]] && echo "[WARN] $*" >&2
          }
          log_error() {
            echo "[ERROR] $*" >&2
          }
          log_debug() {
            [[ "${logLevel}" == "debug" ]] && echo "[DEBUG] $*" >&2
          }
        '';

        # Server management functions
        serverFunctions = ''
          get_server_pid() {
            local server="$1"
            local pidfile="${stateDir}/$server.pid"
            if [[ -f "$pidfile" ]]; then
              cat "$pidfile"
            fi
          }

          is_server_running() {
            local server="$1"
            local pid=$(get_server_pid "$server")
            [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null
          }

          start_server() {
            local server="$1"
            local server_config="config.mcp.servers.$server"

            if is_server_running "$server"; then
              log_info "Server $server already running (PID: $(get_server_pid "$server"))"
              return 0
            fi

            log_info "Starting MCP server: $server"

            # Ensure state directory exists
            mkdir -p "${stateDir}"

            # Start the server
            local cmd="${lib.getExe config.mcp.servers.${server}.package}"
            local pidfile="${stateDir}/$server.pid"
            local logfile="${stateDir}/$server.log"

            # Export environment variables
            ${lib.concatMapStringsSep "\n" (server:
              lib.concatMapStringsSep "\n" (envVar:
                "export ${envVar}=\"${config.mcp.servers.${server}.environment.${envVar}}\""
              ) (lib.attrNames config.mcp.servers.${server}.environment)
            ) serverNames}

            # Start server in background
            nohup "$cmd" > "$logfile" 2>&1 &
            local pid=$!
            echo "$pid" > "$pidfile"

            # Wait for startup and verify
            local count=0
            while ! is_server_running "$server" && [[ $count -lt ${timeout} ]]; do
              sleep 1
              ((count++))
            done

            if is_server_running "$server"; then
              log_info "Successfully started $server (PID: $pid)"
              return 0
            else
              log_error "Failed to start $server"
              [[ -f "$pidfile" ]] && rm "$pidfile"
              return 1
            fi
          }

          stop_server() {
            local server="$1"
            local pid=$(get_server_pid "$server")
            local pidfile="${stateDir}/$server.pid"

            if [[ -z "$pid" ]]; then
              log_warn "Server $server not running (no PID file)"
              return 0
            fi

            if ! kill -0 "$pid" 2>/dev/null; then
              log_warn "Server $server not running (stale PID file)"
              rm -f "$pidfile"
              return 0
            fi

            log_info "Stopping server $server (PID: $pid)"

            # Try graceful shutdown first
            if kill -TERM "$pid" 2>/dev/null; then
              local count=0
              while kill -0 "$pid" 2>/dev/null && [[ $count -lt 10 ]]; do
                sleep 1
                ((count++))
              done

              # Force kill if still running
              if kill -0 "$pid" 2>/dev/null; then
                log_warn "Force killing server $server"
                kill -KILL "$pid" 2>/dev/null
              fi
            fi

            rm -f "$pidfile"
            log_info "Stopped server $server"
          }
        '';

        # Create launcher for a specific group
        mkGroupLauncher = groupName: groupConfig: pkgs.writeShellScript "mcp-launch-${groupName}" ''
          set -euo pipefail

          ${logFunctions}
          ${serverFunctions}

          log_info "Starting MCP group: ${groupName}"
          log_debug "Group description: ${groupConfig.description}"
          log_debug "Servers in group: ${lib.concatStringsSep ", " groupConfig.servers}"

          # Validate servers exist
          ${lib.concatMapStringsSep "\n" (server: ''
            if [[ ! -v config_mcp_servers_${server} ]]; then
              log_error "Server '${server}' not found in configuration"
              exit 1
            fi
          '') groupConfig.servers}

          # Start dependency groups first
          ${lib.concatMapStringsSep "\n" (dep: ''
            log_info "Starting dependency group: ${dep}"
            if ! ${pkgs.nix}/bin/nix run .#mcp-${dep} 2>/dev/null; then
              log_error "Failed to start dependency group: ${dep}"
              exit 1
            fi
          '') groupConfig.dependencies}

          # Start servers in this group
          local failed_servers=()
          ${lib.concatMapStringsSep "\n" (server: ''
            if ! start_server "${server}"; then
              failed_servers+=("${server}")
            fi
          '') groupConfig.servers}

          if [[ ''${#failed_servers[@]} -gt 0 ]]; then
            log_error "Failed to start servers: ''${failed_servers[*]}"
            exit 1
          fi

          log_info "Successfully started MCP group: ${groupName}"

          # Generate/update Claude configuration if enabled
          if command -v claude-config >/dev/null 2>&1; then
            log_debug "Updating Claude configuration"
            claude-config update-mcp-servers
          fi
        '';

        # Create universal stopper
        mkStopper = pkgs.writeShellScript "mcp-stop" ''
          set -euo pipefail

          ${logFunctions}
          ${serverFunctions}

          case "''${1:-all}" in
            all)
              log_info "Stopping all MCP servers..."

              if [[ -d "${stateDir}" ]]; then
                for pidfile in "${stateDir}"/*.pid; do
                  if [[ -f "$pidfile" ]]; then
                    local server=$(basename "$pidfile" .pid)
                    stop_server "$server"
                  fi
                done
              fi

              # Cleanup any remaining processes
              if pgrep -f "mcp-server" >/dev/null; then
                log_warn "Force killing remaining MCP processes"
                pkill -f "mcp-server" || true
              fi

              log_info "All MCP servers stopped"
              ;;
            *)
              local server="$1"
              if [[ ! -v config_mcp_servers_$server ]]; then
                log_error "Unknown server: $server"
                exit 1
              fi
              stop_server "$server"
              ;;
          esac
        '';

        # Create status checker
        mkStatusChecker = pkgs.writeShellScript "mcp-status" ''
          set -euo pipefail

          ${logFunctions}
          ${serverFunctions}

          echo "MCP Server Status"
          echo "================="
          echo

          if [[ -d "${stateDir}" ]]; then
            local running_count=0
            local total_count=${toString (lib.length serverNames)}

            echo "Individual Servers:"
            ${lib.concatMapStringsSep "\n" (server: ''
              if is_server_running "${server}"; then
                echo "  ✓ ${server} (PID: $(get_server_pid "${server}"))"
                ((running_count++))
              else
                echo "  ✗ ${server}"
              fi
            '') serverNames}

            echo
            echo "Summary: $running_count/$total_count servers running"
            echo

            echo "Server Groups:"
            ${lib.concatMapStringsSep "\n" (groupName:
              let groupConfig = config.mcp.groups.${groupName}; in ''
                local group_running=true
                ${lib.concatMapStringsSep "\n" (server: ''
                  if ! is_server_running "${server}"; then
                    group_running=false
                  fi
                '') groupConfig.servers}

                if $group_running && [[ ${toString (lib.length groupConfig.servers)} -gt 0 ]]; then
                  echo "  ✓ ${groupName} (${groupConfig.description})"
                else
                  echo "  ✗ ${groupName} (${groupConfig.description})"
                fi
              ''
            ) groupNames}
          else
            echo "No MCP servers running"
            echo
            echo "Available groups: ${lib.concatStringsSep ", " groupNames}"
            echo "Available servers: ${lib.concatStringsSep ", " serverNames}"
          fi

          echo
          echo "State directory: ${stateDir}"
          echo "Config directory: ${configDir}"
        '';

        # Create development utility
        mkDevTool = pkgs.writeShellScriptBin "mcp-dev" ''
          set -euo pipefail

          ${logFunctions}

          case "''${1:-help}" in
            help)
              echo "MCP Development Tools"
              echo "===================="
              echo
              echo "Commands:"
              echo "  status                    - Show server status"
              echo "  stop [server|all]         - Stop servers"
              echo "  logs [server]             - Show server logs"
              echo "  config                    - Show current configuration"
              ${lib.concatMapStringsSep "\n" (group:
                "echo \"  ${group}                      - Start ${group} group\""
              ) groupNames}
              echo
              echo "Examples:"
              echo "  mcp-dev status            - Check what's running"
              echo "  mcp-dev dev               - Start development servers"
              echo "  mcp-dev stop git          - Stop only git server"
              echo "  mcp-dev logs context7     - Show context7 server logs"
              ;;
            status)
              ${mkStatusChecker}
              ;;
            stop)
              ${mkStopper} "''${2:-all}"
              ;;
            logs)
              local server="''${2:-}"
              if [[ -z "$server" ]]; then
                echo "Usage: mcp-dev logs <server>"
                exit 1
              fi
              local logfile="${stateDir}/$server.log"
              if [[ -f "$logfile" ]]; then
                tail -f "$logfile"
              else
                log_error "No log file found for server: $server"
                exit 1
              fi
              ;;
            config)
              echo "MCP Configuration"
              echo "================="
              echo "Servers: ${lib.concatStringsSep ", " serverNames}"
              echo "Groups: ${lib.concatStringsSep ", " groupNames}"
              echo "State dir: ${stateDir}"
              echo "Config dir: ${configDir}"
              echo "Log level: ${logLevel}"
              ;;
            ${lib.concatMapStringsSep "\n" (group: ''
            ${group})
              ${mkGroupLauncher group config.mcp.groups.${group}}
              ;;'') groupNames}
            *)
              log_error "Unknown command: $1"
              echo "Run 'mcp-dev help' for available commands"
              exit 1
              ;;
          esac
        '';

      in {
        # Core launcher apps - these are the main interface
        apps = {
          mcp-status = {
            type = "app";
            program = "${mkStatusChecker}";
          };

          mcp-stop = {
            type = "app";
            program = "${mkStopper}";
          };
        } //
        # Generate launcher apps for each group
        lib.mapAttrs' (groupName: groupConfig:
          lib.nameValuePair "mcp-${groupName}" {
            type = "app";
            program = "${mkGroupLauncher groupName groupConfig}";
          }
        ) config.mcp.groups;

        # Development and debugging packages
        packages = {
          mcp-dev-tools = mkDevTool;

          mcp-config-generator = pkgs.writeShellScriptBin "mcp-config-gen" ''
            # Generate Claude configuration from running servers
            ${logFunctions}

            local config_file="${configDir}/claude_desktop_config.json"
            mkdir -p "$(dirname "$config_file")"

            echo "Generating Claude configuration..."

            # Create base config structure
            cat > "$config_file" << 'EOF'
            {
              "mcpServers": {
            EOF

            # Add running servers
            local first=true
            ${lib.concatMapStringsSep "\n" (server: ''
              if is_server_running "${server}"; then
                if ! $first; then echo "," >> "$config_file"; fi
                cat >> "$config_file" << EOF
                "${server}": {
                  "command": "${lib.getExe config.mcp.servers.${server}.package}",
                  "args": []
                }
            EOF
                first=false
              fi
            '') serverNames}

            cat >> "$config_file" << 'EOF'
              }
            }
            EOF

            log_info "Generated Claude configuration: $config_file"
          '';
        };

        # Environment for development
        devShells.mcp = pkgs.mkShell {
          buildInputs = with pkgs; [
            jq  # For configuration manipulation
            curl  # For health checks
          ] ++ (lib.attrValues (lib.mapAttrs (_: server: server.package) config.mcp.servers));

          shellHook = ''
            export MCP_STATE_DIR="${stateDir}"
            export MCP_CONFIG_DIR="${configDir}"

            echo "MCP Development Environment"
            echo "=========================="
            echo "Available servers: ${lib.concatStringsSep ", " serverNames}"
            echo "Available groups: ${lib.concatStringsSep ", " groupNames}"
            echo "Run 'mcp-dev help' for commands"

            # Auto-completion for mcp-dev
            complete -W "help status stop logs config ${lib.concatStringsSep " " groupNames}" mcp-dev
          '';
        };
      };
  });
}
```

## Key Features

- **Dynamic Server Management**: Start/stop servers on-demand with PID tracking
- **Group-Based Operations**: Logical server collections with dependency support
- **Health Monitoring**: Startup verification and status checking
- **Logging Integration**: Configurable log levels and centralized logging
- **Development Tools**: Rich CLI for debugging and management
- **Claude Integration**: Automatic configuration generation
- **Environment Support**: Per-server environment variable configuration
- **Error Recovery**: Graceful shutdown with fallback force-kill