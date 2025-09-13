# MCP Flake-Parts Architecture Analysis

## Problem Statement

Design a dynamic MCP server configuration system that:
1. Enables on-demand server launching (prevents token waste)
2. Provides group-based server management for different use cases
3. Integrates cleanly with existing dev template system
4. Maximizes flexibility while minimizing code duplication

## Solution: Flake-Parts Based MCP Module System

### Core Innovation

Use flake-parts modular composition to separate concerns:
- **mcp-servers-nix**: Provides server packages (what exists)
- **mcp-flake-modules**: Provides dynamic launching system (how to run)
- **dev templates**: Import needed modules (what to include)

### Architecture Overview

```
mcp-flake-modules/
├── flake.nix                    # Main flake with flakeModules outputs
├── modules/
│   ├── core.nix                 # Base MCP infrastructure
│   ├── servers/                 # Individual server modules
│   │   ├── git.nix
│   │   ├── filesystem.nix
│   │   ├── github.nix
│   │   └── ...
│   ├── groups/                  # Predefined server groups
│   │   ├── dev.nix
│   │   ├── web.nix
│   │   ├── ai.nix
│   │   └── ...
│   └── launcher/                # Runtime management
│       ├── runtime.nix
│       └── config-gen.nix
└── examples/
    ├── basic-usage/
    └── template-integration/
```

## Key Components

### 1. Core Infrastructure Module (`modules/core.nix`)

Provides:
- Basic server registry and type definitions
- Core launcher apps (`mcp-launch`, `mcp-stop`, `mcp-status`)
- Configuration management system
- State management for running servers

```nix
options.perSystem = flake-parts-lib.mkPerSystemOption ({ config, pkgs, system, ... }: {
  options.mcp = {
    servers = lib.mkOption { ... };
    groups = lib.mkOption { ... };
    launcher = lib.mkOption { ... };
  };

  config = {
    apps.mcp-launch = { ... };
    apps.mcp-stop = { ... };
    apps.mcp-status = { ... };
  };
});
```

### 2. Server Modules (`modules/servers/*.nix`)

Each module:
- Wraps an mcp-servers-nix package
- Defines server-specific configuration options
- Specifies default groups the server belongs to
- Provides server-specific apps if needed

```nix
perSystem = { config, system, ... }: {
  mcp.servers.git = {
    package = inputs.mcp-servers.packages.${system}.mcp-server-git;
    groups = [ "dev" "vcs" ];
    config = { repositoryPath = "./"; };
  };
};
```

### 3. Group Modules (`modules/groups/*.nix`)

Define logical server collections:
- Development group: git, filesystem, github
- Web group: fetch, puppeteer, brave-search
- AI group: context7, openai, anthropic
- Data group: sqlite, postgres, redis

```nix
perSystem = { ... }: {
  mcp.groups.dev = {
    servers = [ "git" "filesystem" "github" ];
    autoStart = false;
  };

  apps.mcp-dev = {
    type = "app";
    program = pkgs.writeShellScript "mcp-dev" ''
      ${config.apps.mcp-launch.program} dev
    '';
  };
};
```

### 4. Template Integration Pattern

Templates import only needed modules:

```nix
# claude-code/flake.nix
{
  inputs.mcp-modules.url = "path:../mcp-flake-modules";

  outputs = inputs@{ flake-parts, mcp-modules, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        mcp-modules.flakeModules.mcpCore
        mcp-modules.flakeModules.mcpDevGroup
        mcp-modules.flakeModules.mcpAiGroup
      ];

      perSystem = { ... }: {
        # Template-specific overrides
        mcp.groups.dev.autoStart = false;
      };
    };
}
```

## Usage Workflow

```bash
# In any template directory:
nix develop           # Enter dev shell with MCP capability
nix run .#mcp-dev     # Start development server group
nix run .#mcp-web     # Start web-focused servers
nix run .#mcp-status  # Check which servers are running
nix run .#mcp-stop    # Stop all servers
```

## Benefits

✅ **Dynamic launching** - Servers start on-demand, preventing token waste
✅ **Group-based management** - Logical server sets for different contexts
✅ **Zero code duplication** - Templates just import needed modules
✅ **Maximum flexibility** - Composable modules with template overrides
✅ **Clean architecture** - Clear separation of concerns
✅ **Leverages existing work** - Builds on mcp-servers-nix foundation
✅ **Easy maintenance** - New servers/groups don't require template changes

## Advanced Features

### Runtime State Management
- Unix domain sockets for inter-process communication
- JSON state files for persistence
- Health monitoring and automatic restart capability

### Dynamic Configuration Generation
- Runtime config updates based on active servers
- Environment-specific profiles (dev vs production)
- Template-specific configuration overrides

### Socket-based Activation
- On-demand server launching when first accessed
- Automatic cleanup of idle servers
- Resource usage optimization

## Implementation Phases

1. **Core Infrastructure** - Basic server registry and launcher framework
2. **Server Modules** - Wrap existing mcp-servers-nix packages
3. **Group Composition** - Define logical server groups
4. **Template Integration** - Add MCP support to dev templates
5. **Advanced Features** - Health monitoring, auto-discovery, etc.

## Conclusion

This flake-parts based approach provides exactly the functionality needed:
dynamic MCP server management that integrates seamlessly with the existing
dev template system while preventing token waste from always-on servers.
The modular architecture ensures maintainability and maximum flexibility
for different project types and use cases.