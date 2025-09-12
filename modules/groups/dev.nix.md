# modules/groups/dev.nix - Development Server Group

```nix
{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.dev = {
      description = "Core development tools and version control";

      servers = [ "git" "filesystem" "github" ];

      autoStart = false;  # Manual start for better control

      dependencies = [];  # No dependencies - this is a base group
    };

    # Group-specific apps and utilities
    apps.mcp-dev-with-logs = {
      type = "app";
      program = pkgs.writeShellScript "mcp-dev-with-logs" ''
        set -euo pipefail

        echo "Starting development server group with logging..."

        # Start the group
        ${config.apps.mcp-dev.program}

        # Show status
        echo
        ${config.apps.mcp-status.program}

        # Tail logs for all dev servers
        echo
        echo "Monitoring logs (Ctrl+C to stop):"
        echo "================================="

        state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"

        if [[ -d "$state_dir" ]]; then
          # Use parallel tail for all dev server logs
          (
            for server in git filesystem github; do
              if [[ -f "$state_dir/$server.log" ]]; then
                echo "==> $server.log <=="
                tail -f "$state_dir/$server.log" &
              fi
            done
            wait
          )
        else
          echo "No log files found in $state_dir"
        fi
      '';
    };

    # Development environment with all dev tools
    devShells.dev-with-mcp = pkgs.mkShell {
      buildInputs = with pkgs; [
        git
        gh
        jq
        curl

        # Include the MCP server packages
        config.mcp.servers.git.package
        config.mcp.servers.filesystem.package
        config.mcp.servers.github.package
      ];

      shellHook = ''
        export MCP_GROUP="dev"

        echo "Development Environment with MCP"
        echo "================================"
        echo "Available MCP servers: git, filesystem, github"
        echo "Commands:"
        echo "  nix run .#mcp-dev          - Start dev server group"
        echo "  nix run .#mcp-dev-with-logs - Start dev servers with log monitoring"
        echo "  nix run .#mcp-status       - Check server status"
        echo "  nix run .#mcp-stop         - Stop all servers"
        echo

        # Check if servers are already running
        state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"
        if [[ -d "$state_dir" ]] && ls "$state_dir"/*.pid >/dev/null 2>&1; then
          echo "MCP servers currently running:"
          for pidfile in "$state_dir"/*.pid; do
            if [[ -f "$pidfile" ]]; then
              server=$(basename "$pidfile" .pid)
              pid=$(cat "$pidfile")
              if kill -0 "$pid" 2>/dev/null; then
                echo "  ✓ $server (PID: $pid)"
              fi
            fi
          done
        else
          echo "No MCP servers currently running"
          echo "Run 'nix run .#mcp-dev' to start development servers"
        fi
        echo
      '';
    };

    # Packages for development workflow
    packages = {
      dev-workflow-helper = pkgs.writeShellScriptBin "mcp-dev-workflow" ''
        set -euo pipefail

        case "''${1:-help}" in
          start)
            echo "Starting development workflow..."
            nix run .#mcp-dev
            ;;
          stop)
            echo "Stopping development workflow..."
            nix run .#mcp-stop
            ;;
          status)
            nix run .#mcp-status
            ;;
          setup)
            echo "Setting up development environment..."

            # Ensure required environment variables are set
            if [[ -z "''${GITHUB_TOKEN:-}" ]]; then
              echo "Warning: GITHUB_TOKEN not set. GitHub MCP server will not function."
              echo "Set it with: export GITHUB_TOKEN='your_token'"
            fi

            # Create necessary directories
            mkdir -p "''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"
            mkdir -p "''${XDG_CONFIG_HOME:-$HOME/.config}/claude"

            echo "Development environment setup complete!"
            ;;
          logs)
            server="''${2:-all}"
            state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"

            if [[ "$server" == "all" ]]; then
              echo "Showing logs for all dev servers:"
              for s in git filesystem github; do
                logfile="$state_dir/$s.log"
                if [[ -f "$logfile" ]]; then
                  echo "=== $s ==="
                  tail -20 "$logfile"
                  echo
                fi
              done
            else
              logfile="$state_dir/$server.log"
              if [[ -f "$logfile" ]]; then
                tail -f "$logfile"
              else
                echo "No log file found for server: $server"
                exit 1
              fi
            fi
            ;;
          help)
            echo "MCP Development Workflow Helper"
            echo "==============================="
            echo
            echo "Commands:"
            echo "  start   - Start all development MCP servers"
            echo "  stop    - Stop all MCP servers"
            echo "  status  - Show server status"
            echo "  setup   - Setup development environment"
            echo "  logs [server] - Show logs (all servers or specific)"
            echo "  help    - Show this help"
            ;;
          *)
            echo "Unknown command: $1"
            echo "Run 'mcp-dev-workflow help' for available commands"
            exit 1
            ;;
        esac
      '';
    };
  };
}
```

## Development Group Features

- **Core Development Tools**: Git, filesystem access, GitHub integration
- **Workflow Integration**: Ready-made development environment
- **Log Monitoring**: Built-in log viewing and monitoring tools
- **Environment Setup**: Automatic directory creation and validation
- **Status Checking**: Real-time server status monitoring

## Included Servers

1. **Git Server**: Repository operations, branch management, commit history
2. **Filesystem Server**: File operations, directory traversal, content management
3. **GitHub Server**: Repository browsing, issue management, pull requests

## Usage Patterns

```bash
# Start development environment
nix develop .#dev-with-mcp

# Start development servers
nix run .#mcp-dev

# Start with log monitoring
nix run .#mcp-dev-with-logs

# Use workflow helper
mcp-dev-workflow setup   # One-time setup
mcp-dev-workflow start   # Start servers
mcp-dev-workflow logs    # View logs
mcp-dev-workflow stop    # Stop servers
```

## Integration with Templates

This group is designed to be imported by development templates:

```nix
# In template flake.nix
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpDevGroup
];

# Optional overrides
perSystem = { ... }: {
  mcp.groups.dev.autoStart = true;  # Auto-start for this template
};
```