# examples/basic-usage/flake.nix - Basic MCP Usage Example

```nix
{
  description = "Basic MCP Flake-Modules Usage Example";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";

    # Import the MCP flake-modules
    mcp-modules = {
      url = "path:../../";  # In real usage: "github:yourusername/mcp-flake-modules"
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ flake-parts, mcp-modules, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ];

      # Import MCP modules
      imports = [
        # Core infrastructure (always required)
        mcp-modules.flakeModules.mcpCore

        # Import specific server modules
        mcp-modules.flakeModules.mcpGit
        mcp-modules.flakeModules.mcpFilesystem
        mcp-modules.flakeModules.mcpContext7

        # Import development group
        mcp-modules.flakeModules.mcpDevGroup
      ];

      # Per-system configuration
      perSystem = { config, pkgs, system, ... }: {
        # Customize MCP configuration
        mcp = {
          # Override server configurations
          servers = {
            git.config = {
              repositoryPath = ".";
              allowPush = false;  # Safer for examples
            };

            filesystem.config = {
              rootPath = ".";
              allowDelete = false;  # Safer for examples
            };

            context7.config = {
              defaultTokenLimit = 3000;  # Smaller for examples
              trustScoreThreshold = 6.0;
            };
          };

          # Customize group behavior
          groups = {
            dev = {
              autoStart = false;  # Manual start for examples
            };
          };

          # Launcher configuration
          launcher = {
            logLevel = "info";
            timeout = 20;  # Shorter timeout for examples
          };
        };

        # Development shell with MCP tools
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            git
            curl
            jq

            # MCP development tools
            config.packages.mcp-dev-tools
          ];

          shellHook = ''
            echo "Basic MCP Usage Example"
            echo "======================"
            echo
            echo "Available MCP commands:"
            echo "  nix run .#mcp-dev      - Start development servers (git, filesystem, github)"
            echo "  nix run .#mcp-status   - Check server status"
            echo "  nix run .#mcp-stop     - Stop all servers"
            echo
            echo "Development tools:"
            echo "  mcp-dev help           - Show all available commands"
            echo
            echo "Environment:"
            echo "  Repository: $(pwd)"
            echo "  MCP State: ''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"
            echo

            # Check if environment variables are set
            if [[ -z "''${GITHUB_TOKEN:-}" ]]; then
              echo "Note: Set GITHUB_TOKEN for GitHub MCP server functionality"
            fi

            if [[ -z "''${CONTEXT7_TOKEN:-}" ]]; then
              echo "Note: Set CONTEXT7_TOKEN for Context7 documentation access"
            fi

            echo
            echo "Try: nix run .#mcp-dev"
          '';
        };

        # Example applications
        apps = {
          # Demonstration app that shows MCP functionality
          demo = {
            type = "app";
            program = pkgs.writeShellScript "mcp-demo" ''
              set -euo pipefail

              echo "MCP Basic Usage Demo"
              echo "==================="
              echo

              echo "1. Starting MCP development servers..."
              ${config.apps.mcp-dev.program}

              echo
              echo "2. Checking server status..."
              sleep 2
              ${config.apps.mcp-status.program}

              echo
              echo "3. Demo complete! Servers are now running."
              echo "   You can now use Claude Code with these MCP servers."
              echo
              echo "To stop servers: nix run .#mcp-stop"
            '';
          };

          # Quick setup helper
          setup = {
            type = "app";
            program = pkgs.writeShellScript "mcp-setup" ''
              set -euo pipefail

              echo "MCP Basic Setup"
              echo "==============="
              echo

              # Create necessary directories
              state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"
              config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/claude"

              mkdir -p "$state_dir"
              mkdir -p "$config_dir"

              echo "Created directories:"
              echo "  State: $state_dir"
              echo "  Config: $config_dir"

              # Check environment
              echo
              echo "Environment check:"

              if command -v git >/dev/null; then
                echo "  ✓ Git available"
              else
                echo "  ✗ Git not available (install git)"
              fi

              if [[ -n "''${GITHUB_TOKEN:-}" ]]; then
                echo "  ✓ GitHub token configured"
              else
                echo "  ✗ GitHub token not set (export GITHUB_TOKEN='your_token')"
              fi

              if [[ -n "''${CONTEXT7_TOKEN:-}" ]]; then
                echo "  ✓ Context7 token configured"
              else
                echo "  ✗ Context7 token not set (export CONTEXT7_TOKEN='your_token')"
              fi

              echo
              echo "Setup complete! Run 'nix run .#demo' to test MCP functionality."
            '';
          };
        };
      };
    };
}
```

## Usage Instructions

1. **Setup Environment**
   ```bash
   # Clone or create this example
   nix flake init -t github:yourusername/mcp-flake-modules#basic-usage

   # Set required environment variables
   export GITHUB_TOKEN="your_github_token"
   export CONTEXT7_TOKEN="your_context7_token"
   ```

2. **Run Initial Setup**
   ```bash
   nix run .#setup
   ```

3. **Start Development Environment**
   ```bash
   nix develop
   ```

4. **Test MCP Functionality**
   ```bash
   nix run .#demo
   ```

5. **Manual Server Management**
   ```bash
   nix run .#mcp-dev     # Start development servers
   nix run .#mcp-status  # Check status
   nix run .#mcp-stop    # Stop servers
   ```

## What This Example Demonstrates

- **Basic Configuration**: How to import and configure MCP modules
- **Server Customization**: Overriding default server settings
- **Group Usage**: Using predefined server groups
- **Environment Integration**: Setting up development shells
- **Safety Settings**: Conservative defaults for demonstration
- **Command Usage**: Common MCP management commands

## Files in This Example

- `flake.nix` - Main configuration (this file)
- `README.md` - Usage instructions
- `.envrc` - direnv configuration (optional)

## Next Steps

After running this example successfully, you can:
1. Explore the template integration example
2. Create your own custom server configurations
3. Define project-specific server groups
4. Integrate MCP into your development templates