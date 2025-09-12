{
  description = "Basic MCP Flake-Modules Usage Example";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";

    # Import the MCP flake-modules
    mcp-modules = {
      url = "path:/home/lessuseless/Projects/Flakes/nix-mcp-flake-modules";  # In real usage: "github:yourusername/mcp-flake-modules"
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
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
            echo "  nix run .#mcp-dev      - Start development servers"
            echo "  nix run .#mcp-status   - Check server status"
            echo "  nix run .#mcp-stop     - Stop all servers"
            echo
            echo "Development tools:"
            echo "  mcp-dev help           - Show all available commands"
            echo
            echo "Environment:"
            echo "  Repository: $(pwd)"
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
      };
    };
}