# examples/template-integration/flake.nix - Template Integration Example

```nix
{
  description = "Development template with MCP integration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";

    # Development template inputs (example)
    devshell.url = "github:numtide/devshell";

    # MCP modules integration
    mcp-modules = {
      url = "github:yourusername/mcp-flake-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ flake-parts, devshell, mcp-modules, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ];

      imports = [
        devshell.flakeModule

        # MCP integration - import only what this template needs
        mcp-modules.flakeModules.mcpCore
        mcp-modules.flakeModules.mcpDevGroup    # For development workflow
        mcp-modules.flakeModules.mcpWebGroup    # For web projects
        mcp-modules.flakeModules.mcpAiGroup     # For AI-assisted development
      ];

      perSystem = { config, pkgs, system, ... }: {
        # Template-specific MCP configuration
        mcp = {
          servers = {
            # Git configuration optimized for team development
            git.config = {
              repositoryPath = ".";
              allowPush = true;       # Enable for team templates
              allowCommit = true;
              enableHooks = true;
              defaultBranch = "main";
            };

            # Filesystem access with project-specific restrictions
            filesystem.config = {
              rootPath = ".";
              allowedPaths = [ "./" "./src" "./docs" "./tests" ];
              blockedPaths = [ "./node_modules" "./.git" "./dist" "./build" ];
              allowWrite = true;
              allowDelete = false;    # Safety for templates
              maxFileSize = 5242880;  # 5MB limit
            };

            # GitHub integration for team collaboration
            github.config = {
              allowFork = true;
              allowClone = true;
              allowIssueCreation = true;
              allowPullRequestCreation = true;
              maxSearchResults = 20;
            };

            # Context7 for documentation and library discovery
            context7.config = {
              defaultTokenLimit = 8000;      # Higher for development
              trustScoreThreshold = 7.0;     # Higher quality
              enableCache = true;
              cacheExpiration = 7200;        # 2 hours
            };

            # Fetch for web API and content access
            fetch.config = {
              timeout = 45;
              maxResponseSize = 20971520;    # 20MB
              requestsPerHour = 2000;        # Higher for development
              enableContentParsing = true;
            };
          };

          groups = {
            # Custom group for this template's workflow
            dev = {
              servers = [ "git" "filesystem" "github" "context7" ];
              autoStart = false;    # Let developers choose
              description = "Core development tools for team projects";
            };

            web = {
              servers = [ "fetch" "puppeteer" ];
              autoStart = false;
              description = "Web development and testing tools";
            };

            ai = {
              servers = [ "context7" "openai" ];
              autoStart = false;
              description = "AI-assisted development tools";
            };
          };

          launcher = {
            logLevel = "info";
            timeout = 45;           # Longer for team templates
            healthCheck = true;
          };
        };

        # Enhanced development shell with MCP integration
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            # Core development tools
            git
            gh
            curl
            jq

            # Language-specific tools (example for Node.js project)
            nodejs_20
            nodePackages.npm
            nodePackages.typescript
            nodePackages.eslint
            nodePackages.prettier

            # Testing and quality tools
            nodePackages.jest
            chromium  # For browser testing

            # MCP tools
            config.packages.mcp-dev-tools
          ];

          shellHook = ''
            echo "🚀 Development Template with MCP Integration"
            echo "============================================="
            echo

            # Project information
            echo "Project: $(basename $(pwd))"
            echo "Template: Full-stack development with MCP"
            echo

            # MCP status
            echo "MCP Integration:"
            echo "  Available groups: dev, web, ai"
            echo "  Management commands:"
            echo "    mcp-dev dev     - Start development servers"
            echo "    mcp-dev web     - Start web development servers"
            echo "    mcp-dev ai      - Start AI assistance servers"
            echo "    mcp-dev status  - Check server status"
            echo "    mcp-dev stop    - Stop all servers"
            echo

            # Development workflow
            echo "Development Workflow:"
            echo "  npm install     - Install dependencies"
            echo "  npm run dev     - Start development server"
            echo "  npm run test    - Run tests"
            echo "  npm run build   - Build for production"
            echo

            # Environment checks
            echo "Environment Status:"

            # Check Node.js setup
            if [[ -f "package.json" ]]; then
              echo "  ✓ Node.js project detected"
              if [[ -d "node_modules" ]]; then
                echo "  ✓ Dependencies installed"
              else
                echo "  ⚠ Run 'npm install' to install dependencies"
              fi
            fi

            # Check MCP requirements
            if [[ -n "''${GITHUB_TOKEN:-}" ]]; then
              echo "  ✓ GitHub token configured"
            else
              echo "  ⚠ GitHub token not set (limited GitHub functionality)"
            fi

            if [[ -n "''${CONTEXT7_TOKEN:-}" ]]; then
              echo "  ✓ Context7 token configured"
            else
              echo "  ⚠ Context7 token not set (no AI documentation assistance)"
            fi

            # Git setup check
            if git rev-parse --git-dir >/dev/null 2>&1; then
              echo "  ✓ Git repository initialized"
              current_branch=$(git branch --show-current 2>/dev/null || echo "none")
              echo "  ✓ Current branch: $current_branch"
            else
              echo "  ⚠ Initialize git repository: git init"
            fi

            echo
            echo "Quick Start:"
            echo "  1. npm install              # Install project dependencies"
            echo "  2. mcp-dev dev             # Start MCP development servers"
            echo "  3. npm run dev             # Start project development server"
            echo "  4. Open your code editor   # MCP servers are now available"
            echo
          '';
        };

        # Template-specific applications
        apps = {
          # Full development environment startup
          dev-start = {
            type = "app";
            program = pkgs.writeShellScript "template-dev-start" ''
              set -euo pipefail

              echo "🚀 Starting full development environment..."
              echo

              # Start MCP servers
              echo "1. Starting MCP development servers..."
              ${config.apps.mcp-dev.program}

              echo
              echo "2. Checking project setup..."

              # Check if this is a Node.js project
              if [[ -f "package.json" ]]; then
                if [[ ! -d "node_modules" ]]; then
                  echo "   Installing npm dependencies..."
                  npm install
                fi

                # Start development server if script exists
                if npm run | grep -q "dev"; then
                  echo "3. Starting project development server..."
                  echo "   (This will run in the foreground - use Ctrl+C to stop)"
                  echo
                  npm run dev
                else
                  echo "3. No 'dev' script found in package.json"
                  echo "   Development environment is ready!"
                fi
              else
                echo "3. No package.json found - MCP servers are running"
                echo "   Development environment is ready!"
              fi
            '';
          };

          # Template initialization
          template-init = {
            type = "app";
            program = pkgs.writeShellScript "template-init" ''
              set -euo pipefail

              echo "🔧 Template Initialization"
              echo "========================="
              echo

              # Create project structure
              echo "Creating project structure..."
              mkdir -p {src,tests,docs,public}

              # Initialize package.json if it doesn't exist
              if [[ ! -f "package.json" ]]; then
                echo "Creating package.json..."
                cat > package.json << EOF
              {
                "name": "$(basename $(pwd))",
                "version": "0.1.0",
                "description": "Development project with MCP integration",
                "main": "src/index.js",
                "scripts": {
                  "dev": "node src/index.js",
                  "test": "jest",
                  "build": "echo 'Build script not configured'",
                  "lint": "eslint src/",
                  "format": "prettier --write src/"
                },
                "keywords": ["mcp", "development"],
                "author": "",
                "license": "MIT"
              }
              EOF
              fi

              # Create basic source file
              if [[ ! -f "src/index.js" ]]; then
                echo "Creating src/index.js..."
                cat > src/index.js << 'EOF'
              console.log('🚀 Development project with MCP integration');
              console.log('MCP servers provide enhanced development capabilities');
              EOF
              fi

              # Initialize git if not already initialized
              if ! git rev-parse --git-dir >/dev/null 2>&1; then
                echo "Initializing git repository..."
                git init
                git add .
                git commit -m "Initial commit: Template with MCP integration"
              fi

              # Create .envrc for direnv users
              if command -v direnv >/dev/null && [[ ! -f ".envrc" ]]; then
                echo "Creating .envrc for direnv..."
                echo "use flake" > .envrc
                echo "Run 'direnv allow' to enable automatic environment loading"
              fi

              echo
              echo "✅ Template initialization complete!"
              echo
              echo "Next steps:"
              echo "  1. Set environment variables:"
              echo "     export GITHUB_TOKEN='your_token'"
              echo "     export CONTEXT7_TOKEN='your_token'"
              echo "  2. Run: nix run .#dev-start"
              echo "  3. Start coding with MCP assistance!"
            '';
          };

          # MCP configuration generator for Claude
          claude-config = {
            type = "app";
            program = pkgs.writeShellScript "generate-claude-config" ''
              set -euo pipefail

              config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/claude"
              config_file="$config_dir/claude_desktop_config.json"

              mkdir -p "$config_dir"

              echo "Generating Claude configuration for this template..."

              # Generate configuration based on running servers
              cat > "$config_file" << 'EOF'
              {
                "mcpServers": {
                  "git": {
                    "command": "mcp-server-git",
                    "args": ["--repository", "."]
                  },
                  "filesystem": {
                    "command": "mcp-server-filesystem",
                    "args": ["--root", "."]
                  },
                  "github": {
                    "command": "mcp-server-github",
                    "env": {
                      "GITHUB_TOKEN": "${GITHUB_TOKEN:-}"
                    }
                  },
                  "context7": {
                    "command": "mcp-server-context7",
                    "env": {
                      "CONTEXT7_TOKEN": "${CONTEXT7_TOKEN:-}"
                    }
                  },
                  "fetch": {
                    "command": "mcp-server-fetch"
                  }
                }
              }
              EOF

              echo "✅ Claude configuration generated: $config_file"
              echo
              echo "Restart Claude Code to use the new configuration"
            '';
          };
        };

        # Enhanced packages for template workflow
        packages = {
          project-manager = pkgs.writeShellScriptBin "project-manager" ''
            set -euo pipefail

            case "''${1:-help}" in
              start)
                echo "Starting full project environment..."
                nix run .#dev-start
                ;;
              init)
                nix run .#template-init
                ;;
              mcp)
                mcp-dev "''${2:-help}"
                ;;
              config)
                nix run .#claude-config
                ;;
              status)
                echo "Project Status"
                echo "=============="
                echo
                echo "Git:"
                if git rev-parse --git-dir >/dev/null 2>&1; then
                  echo "  ✓ Repository: $(git remote get-url origin 2>/dev/null || echo 'local')"
                  echo "  ✓ Branch: $(git branch --show-current)"
                  echo "  ✓ Status: $(git status --porcelain | wc -l) changes"
                else
                  echo "  ✗ No git repository"
                fi

                echo
                echo "Dependencies:"
                if [[ -f "package.json" ]]; then
                  if [[ -d "node_modules" ]]; then
                    echo "  ✓ npm dependencies installed"
                  else
                    echo "  ✗ npm dependencies not installed"
                  fi
                else
                  echo "  - No package.json found"
                fi

                echo
                echo "MCP Servers:"
                mcp-dev status
                ;;
              help)
                echo "Project Manager"
                echo "==============="
                echo "Commands:"
                echo "  start    - Start full development environment"
                echo "  init     - Initialize project structure"
                echo "  mcp      - MCP server management"
                echo "  config   - Generate Claude configuration"
                echo "  status   - Show project status"
                echo "  help     - Show this help"
                ;;
              *)
                echo "Unknown command: $1"
                echo "Run 'project-manager help' for available commands"
                exit 1
                ;;
            esac
          '';
        };
      };
    };
}
```

## Template Integration Features

- **Seamless Integration**: MCP modules integrate cleanly with existing development templates
- **Selective Imports**: Import only the MCP modules needed for your project type
- **Configuration Overrides**: Template-specific server and group configurations
- **Enhanced Development Shell**: Rich development environment with MCP capabilities
- **Workflow Integration**: MCP commands integrated into project workflow
- **Automatic Setup**: Streamlined initialization and configuration generation

## Usage with Existing Templates

1. **Add MCP Input**
   ```nix
   inputs.mcp-modules.url = "github:yourusername/mcp-flake-modules";
   ```

2. **Import Required Modules**
   ```nix
   imports = [
     mcp-modules.flakeModules.mcpCore
     mcp-modules.flakeModules.mcpDevGroup  # Choose groups based on project needs
   ];
   ```

3. **Customize Configuration**
   ```nix
   perSystem.mcp.servers.git.config.allowPush = true;  # Override defaults
   ```

4. **Enhance Development Shell**
   ```nix
   devShells.default.buildInputs = [ config.packages.mcp-dev-tools ];
   ```

## Project Types and Recommended Groups

- **Web Projects**: `mcpCore` + `mcpWebGroup` + `mcpDevGroup`
- **AI/ML Projects**: `mcpCore` + `mcpAiGroup` + `mcpDataGroup`
- **Backend Services**: `mcpCore` + `mcpDataGroup` + `mcpDevGroup`
- **Full-stack**: `mcpCore` + `mcpWebGroup` + `mcpDataGroup` + `mcpAiGroup`