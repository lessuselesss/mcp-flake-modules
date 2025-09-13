# flake.nix - Main MCP Flake-Modules Entry Point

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
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ];

      # Auto-discovery of modules (could be implemented later)
      flakeModules =
        let
          # Manual module exports for now
          serverModules = {
            mcpGit = ./modules/servers/git.nix;
            mcpFilesystem = ./modules/servers/filesystem.nix;
            mcpGithub = ./modules/servers/github.nix;
            mcpContext7 = ./modules/servers/context7.nix;
            mcpFetch = ./modules/servers/fetch.nix;
            mcpPuppeteer = ./modules/servers/puppeteer.nix;
            mcpSqlite = ./modules/servers/sqlite.nix;
            mcpPostgres = ./modules/servers/postgres.nix;
          };

          groupModules = {
            mcpDevGroup = ./modules/groups/dev.nix;
            mcpWebGroup = ./modules/groups/web.nix;
            mcpAiGroup = ./modules/groups/ai.nix;
            mcpDataGroup = ./modules/groups/data.nix;
          };
        in
        {
          # Core infrastructure (always needed)
          mcpCore = ./modules/core.nix;
        } // serverModules // groupModules;

      perSystem = { config, self', inputs', pkgs, system, ... }: {
        # Development environment for this flake
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            nixfmt-rfc-style
            nil
            nix-output-monitor
            nodejs_20  # For MCP servers that need Node.js
          ];

          shellHook = ''
            echo "MCP Flake-Modules Development Environment"
            echo "========================================="
            echo "Available commands:"
            echo "  nixfmt *.nix        - Format Nix files"
            echo "  nix flake check     - Validate flake structure"
            echo "  nix build .#checks  - Run all tests"
          '';
        };

        # Basic validation checks
        checks = {
          flake-syntax = pkgs.runCommand "check-flake-syntax" { } ''
            ${pkgs.nix}/bin/nix flake check --no-build ${self}
            touch $out
          '';

          module-syntax = pkgs.runCommand "check-module-syntax" { } ''
            # Check that all modules can be imported
            ${pkgs.nix}/bin/nix-instantiate --eval --expr "
              let
                flake = builtins.getFlake \"${self}\";
                modules = flake.flakeModules;
              in builtins.length (builtins.attrNames modules)
            "
            touch $out
          '';
        };

        # Documentation and examples package
        packages.docs = pkgs.stdenv.mkDerivation {
          name = "mcp-flake-modules-docs";
          src = ./docs;
          buildPhase = ''
            mkdir -p $out/share/doc/mcp-flake-modules
            cp -r . $out/share/doc/mcp-flake-modules/
          '';
          installPhase = "true";
        };
      };
    };
}
```

## Key Features

- **Modular Composition**: Uses flake-parts for clean module separation
- **Auto-Discovery Ready**: Structure supports automatic module discovery
- **Development Environment**: Includes tools for Nix development
- **Validation**: Basic syntax and structure checks
- **Template Integration**: Designed for easy import by dev templates

## Usage in Templates

```nix
# In your template's flake.nix
{
  inputs.mcp-modules.url = "github:yourusername/mcp-flake-modules";

  outputs = inputs@{ flake-parts, mcp-modules, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        mcp-modules.flakeModules.mcpCore
        mcp-modules.flakeModules.mcpDevGroup
        mcp-modules.flakeModules.mcpAiGroup
      ];

      # Template-specific overrides
      perSystem = { ... }: {
        mcp.groups.dev.autoStart = false;
      };
    };
}
```