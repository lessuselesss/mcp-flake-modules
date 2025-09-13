# MCP Flake-Modules Implementation Plan

## Project Overview

Create `mcp-flake-modules` - a flake-parts based system for dynamic MCP server management that integrates with your dev template system.

**Goal**: Enable on-demand MCP server launching with group-based management while preventing token waste from always-on servers.

## Phase 1: Repository Setup and Core Infrastructure (Week 1)

### 1.1 Initialize Repository Structure

```bash
# Create repository structure
mkdir mcp-flake-modules
cd mcp-flake-modules

# Initialize git
git init
git branch -M main

# Create directory structure
mkdir -p {modules/{servers,groups,launcher},examples/{basic-usage,template-integration},tests}
```

**Directory Structure:**
```
mcp-flake-modules/
├── flake.nix                    # Main flake with flakeModules outputs
├── flake.lock
├── README.md
├── modules/
│   ├── core.nix                 # Base MCP infrastructure
│   ├── servers/                 # Individual server modules
│   ├── groups/                  # Predefined server groups
│   └── launcher/                # Runtime management utilities
├── examples/
│   ├── basic-usage/
│   └── template-integration/
├── tests/
│   ├── unit/
│   └── integration/
└── docs/
    ├── architecture.md
    ├── usage.md
    └── development.md
```

### 1.2 Create Main Flake (`flake.nix`)

**Priority**: High
**Estimated Time**: 2 hours

```nix
{
  description = "Flake-parts based MCP server management system";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    mcp-servers = {
      url = "github:natsukium/mcp-servers-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-darwin" "x86_64-darwin" ];

      flakeModules = {
        # Core infrastructure
        mcpCore = ./modules/core.nix;

        # Server modules (will be auto-discovered later)
        mcpGit = ./modules/servers/git.nix;
        mcpFilesystem = ./modules/servers/filesystem.nix;
        mcpGithub = ./modules/servers/github.nix;
        mcpContext7 = ./modules/servers/context7.nix;
        mcpFetch = ./modules/servers/fetch.nix;

        # Group modules
        mcpDevGroup = ./modules/groups/dev.nix;
        mcpWebGroup = ./modules/groups/web.nix;
        mcpAiGroup = ./modules/groups/ai.nix;
        mcpDataGroup = ./modules/groups/data.nix;
      };

      perSystem = { config, self', inputs', pkgs, system, ... }: {
        # Development environment
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            nixfmt-rfc-style
            nil
            nix-output-monitor
          ];
        };

        # Tests as checks
        checks = {
          flake-syntax = pkgs.runCommand "check-flake-syntax" { } ''
            ${pkgs.nix}/bin/nix flake check --no-build ${self}
            touch $out
          '';
        };
      };
    };
}
```

### 1.3 Implement Core Infrastructure Module (`modules/core.nix`)

**Priority**: High
**Estimated Time**: 4 hours

```nix
{ self, lib, flake-parts-lib, ... }: {
  options.perSystem = flake-parts-lib.mkPerSystemOption ({ config, pkgs, system, ... }: {
    options.mcp = {
      servers = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule ({ name, ... }: {
          options = {
            package = lib.mkOption {
              type = lib.types.package;
              description = "MCP server package";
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
              description = "Port for server communication";
            };
          };
        }));
        default = {};
        description = "Available MCP servers";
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
          };
        });
        default = {};
        description = "Server groups";
      };

      launcher = lib.mkOption {
        type = lib.types.submodule {
          options = {
            stateDir = lib.mkOption {
              type = lib.types.str;
              default = "\${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers";
              description = "Directory for server state files";
            };

            configDir = lib.mkOption {
              type = lib.types.str;
              default = "\${XDG_CONFIG_HOME:-$HOME/.config}/claude";
              description = "Directory for Claude configuration";
            };

            logLevel = lib.mkOption {
              type = lib.types.enum [ "debug" "info" "warn" "error" ];
              default = "info";
              description = "Logging level for launcher";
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

        # Server state management
        stateDir = config.mcp.launcher.stateDir;
        configDir = config.mcp.launcher.configDir;

        # Create launcher scripts
        mkLauncher = group: servers: pkgs.writeShellScript "mcp-launch-${group}" ''
          set -euo pipefail

          echo "Starting MCP group: ${group}"

          # Ensure state directory exists
          mkdir -p "${stateDir}"

          # Start each server in the group
          ${lib.concatMapStringsSep "\n" (server: ''
            echo "Starting server: ${server}"
            if [[ -f "${stateDir}/${server}.pid" ]] && kill -0 "$(cat "${stateDir}/${server}.pid")" 2>/dev/null; then
              echo "Server ${server} already running (PID: $(cat "${stateDir}/${server}.pid"))"
            else
              ${config.mcp.servers.${server}.package}/bin/* &
              echo $! > "${stateDir}/${server}.pid"
              echo "Started ${server} (PID: $!)"
            fi
          '') servers}

          echo "MCP group ${group} started successfully"
        '';

        mkStopper = pkgs.writeShellScript "mcp-stop" ''
          set -euo pipefail

          echo "Stopping MCP servers..."

          # Stop by PID files
          if [[ -d "${stateDir}" ]]; then
            for pidfile in "${stateDir}"/*.pid; do
              if [[ -f "$pidfile" ]]; then
                pid=$(cat "$pidfile")
                server=$(basename "$pidfile" .pid)
                if kill -0 "$pid" 2>/dev/null; then
                  echo "Stopping $server (PID: $pid)"
                  kill "$pid"
                  rm "$pidfile"
                else
                  echo "Server $server not running, removing stale PID file"
                  rm "$pidfile"
                fi
              fi
            done
          fi

          # Fallback: kill by process name
          pkill -f "mcp-server" || true

          echo "All MCP servers stopped"
        '';

        mkStatusChecker = pkgs.writeShellScript "mcp-status" ''
          set -euo pipefail

          echo "MCP Server Status:"
          echo "=================="

          if [[ -d "${stateDir}" ]]; then
            for pidfile in "${stateDir}"/*.pid; do
              if [[ -f "$pidfile" ]]; then
                pid=$(cat "$pidfile")
                server=$(basename "$pidfile" .pid)
                if kill -0 "$pid" 2>/dev/null; then
                  echo "✓ $server (PID: $pid)"
                else
                  echo "✗ $server (stale PID file)"
                  rm "$pidfile"
                fi
              fi
            done
          else
            echo "No MCP servers running"
          fi

          echo ""
          echo "Available groups: ${lib.concatStringsSep ", " groupNames}"
          echo "Available servers: ${lib.concatStringsSep ", " serverNames}"
        '';

      in {
        # Core launcher apps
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
            program = "${mkLauncher groupName groupConfig.servers}";
          }
        ) config.mcp.groups;

        # Development utilities
        packages.mcp-dev-tools = pkgs.writeShellScriptBin "mcp-dev" ''
          case "''${1:-help}" in
            help)
              echo "MCP Development Tools"
              echo "===================="
              echo "Commands:"
              echo "  status  - Show server status"
              echo "  stop    - Stop all servers"
              ${lib.concatMapStringsSep "\n" (group:
                "  echo \"  ${group}    - Start ${group} group\""
              ) groupNames}
              ;;
            status)
              ${mkStatusChecker}
              ;;
            stop)
              ${mkStopper}
              ;;
            ${lib.concatMapStringsSep "\n" (group: ''
            ${group})
              ${mkLauncher group config.mcp.groups.${group}.servers}
              ;;'') groupNames}
            *)
              echo "Unknown command: $1"
              echo "Run 'mcp-dev help' for available commands"
              exit 1
              ;;
          esac
        '';
      };
  });
}
```

**Tasks:**
- [ ] Create basic server registry type definitions
- [ ] Implement launcher script generation
- [ ] Add state management (PID files)
- [ ] Create status checking functionality
- [ ] Add proper error handling and logging

## Phase 2: Server Module Implementation (Week 2)

### 2.1 Create Server Module Template

**Priority**: High
**Estimated Time**: 1 hour

Create a consistent pattern for server modules that wraps mcp-servers-nix packages.

### 2.2 Implement Core Server Modules

**Priority**: High
**Estimated Time**: 6 hours

Create modules for essential servers:

#### Git Server (`modules/servers/git.nix`)
```nix
{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.git = {
      package = inputs.mcp-servers.packages.${system}.mcp-server-git;
      groups = [ "dev" "vcs" ];
      config = {
        repositoryPath = "./";
        enableHooks = true;
        branch = "main";
      };
    };
  };
}
```

#### Filesystem Server (`modules/servers/filesystem.nix`)
#### GitHub Server (`modules/servers/github.nix`)
#### Context7 Server (`modules/servers/context7.nix`)
#### Fetch Server (`modules/servers/fetch.nix`)

**Tasks:**
- [ ] Create git server module
- [ ] Create filesystem server module
- [ ] Create github server module
- [ ] Create context7 server module
- [ ] Create fetch server module
- [ ] Test each module individually

### 2.3 Auto-discovery System

**Priority**: Medium
**Estimated Time**: 3 hours

Implement automatic discovery of available server modules to reduce manual flake.nix maintenance.

```nix
# In flake.nix
flakeModules =
  let
    serverModules = lib.mapAttrs'
      (name: _: lib.nameValuePair "mcp${lib.pascalCase name}" ./modules/servers/${name}.nix)
      (builtins.readDir ./modules/servers);
    groupModules = lib.mapAttrs'
      (name: _: lib.nameValuePair "mcp${lib.pascalCase name}Group" ./modules/groups/${name}.nix)
      (builtins.readDir ./modules/groups);
  in
  {
    mcpCore = ./modules/core.nix;
  } // serverModules // groupModules;
```

## Phase 3: Group Composition System (Week 2-3)

### 3.1 Define Standard Groups

**Priority**: High
**Estimated Time**: 3 hours

Create logical server groupings:

#### Development Group (`modules/groups/dev.nix`)
```nix
{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.dev = {
      description = "Development-focused MCP servers";
      servers = [ "git" "filesystem" "github" ];
      autoStart = false;
    };
  };
}
```

#### Web Development Group (`modules/groups/web.nix`)
- servers: fetch, puppeteer, brave-search

#### AI/LLM Group (`modules/groups/ai.nix`)
- servers: context7, openai, anthropic

#### Data Group (`modules/groups/data.nix`)
- servers: sqlite, postgres, redis

**Tasks:**
- [ ] Create development group
- [ ] Create web development group
- [ ] Create AI/LLM group
- [ ] Create data group
- [ ] Test group launching functionality

### 3.2 Advanced Group Features

**Priority**: Medium
**Estimated Time**: 4 hours

- Group dependencies (start group A before group B)
- Conditional server inclusion based on environment
- Group-specific configuration overrides
- Health monitoring for group services

## Phase 4: Template Integration (Week 3)

### 4.1 Create Integration Examples

**Priority**: High
**Estimated Time**: 4 hours

#### Basic Usage Example (`examples/basic-usage/flake.nix`)
```nix
{
  inputs.mcp-modules.url = "path:../../";

  outputs = inputs@{ flake-parts, mcp-modules, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        mcp-modules.flakeModules.mcpCore
        mcp-modules.flakeModules.mcpDevGroup
      ];

      systems = [ "x86_64-linux" "aarch64-darwin" ];
    };
}
```

#### Template Integration Example (`examples/template-integration/`)
Show how to integrate with an existing dev template.

### 4.2 Test Integration with Your Templates

**Priority**: High
**Estimated Time**: 3 hours

- Test with claude-code template
- Test with general development template
- Verify no conflicts with existing template functionality
- Test custom group definitions per template

**Tasks:**
- [ ] Create basic usage example
- [ ] Create template integration example
- [ ] Test with actual dev templates
- [ ] Document integration patterns

## Phase 5: Testing and Documentation (Week 4)

### 5.1 Automated Testing

**Priority**: High
**Estimated Time**: 6 hours

#### Unit Tests (`tests/unit/`)
- Test server module loading
- Test group composition
- Test launcher script generation
- Test configuration merging

#### Integration Tests (`tests/integration/`)
- Test actual server launching
- Test group operations
- Test template integration
- Test error conditions

```nix
# Example test
checks.test-server-launching = pkgs.runCommand "test-server-launching" {
  buildInputs = [ config.packages.mcp-dev-tools ];
} ''
  # Test server launching
  mcp-dev status
  mcp-dev dev
  sleep 2
  mcp-dev status | grep -q "git.*running"
  mcp-dev stop

  touch $out
'';
```

### 5.2 Documentation

**Priority**: High
**Estimated Time**: 4 hours

#### Architecture Documentation (`docs/architecture.md`)
- System design overview
- Module interaction patterns
- State management approach

#### Usage Documentation (`docs/usage.md`)
- Getting started guide
- Common usage patterns
- Troubleshooting guide

#### Development Documentation (`docs/development.md`)
- How to add new servers
- How to create custom groups
- Testing procedures

#### README.md
- Quick start guide
- Feature overview
- Installation instructions

**Tasks:**
- [ ] Write comprehensive README
- [ ] Document architecture decisions
- [ ] Create usage examples
- [ ] Write development guide

## Phase 6: Advanced Features (Week 5+)

### 6.1 Enhanced State Management

**Priority**: Medium
**Estimated Time**: 8 hours

- Unix domain socket communication
- JSON state persistence
- Server health monitoring
- Automatic restart on failure

### 6.2 Configuration Management

**Priority**: Medium
**Estimated Time**: 6 hours

- Dynamic Claude config updates
- Environment-specific profiles
- Configuration validation
- Secret management integration

### 6.3 Performance Optimizations

**Priority**: Low
**Estimated Time**: 4 hours

- Lazy server loading
- Resource usage monitoring
- Automatic cleanup of idle servers
- Connection pooling

## Success Criteria

### Phase 1-3 (MVP)
- [ ] Core infrastructure works with basic start/stop/status
- [ ] At least 5 server modules implemented
- [ ] 3 standard groups defined (dev, web, ai)
- [ ] Template integration working with claude-code template

### Phase 4-5 (Production Ready)
- [ ] Comprehensive test suite passing
- [ ] Complete documentation
- [ ] Error handling and recovery
- [ ] Integration tested with multiple templates

### Phase 6 (Enhanced)
- [ ] Advanced state management
- [ ] Health monitoring
- [ ] Performance optimizations
- [ ] Production deployment patterns

## Timeline Summary

- **Week 1**: Repository setup + Core infrastructure
- **Week 2**: Server modules + Group system
- **Week 3**: Template integration + Testing
- **Week 4**: Documentation + Refinement
- **Week 5+**: Advanced features

**Total Estimated Time**: 40-50 hours over 4-5 weeks

## Next Steps

1. **Immediate**: Create repository structure and basic flake.nix
2. **Day 1**: Implement core infrastructure module
3. **Day 2-3**: Create first server modules (git, filesystem)
4. **Day 4**: Create development group and test integration
5. **Week 2**: Complete remaining server modules and groups