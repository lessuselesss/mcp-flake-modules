# modules/groups/ai.nix - AI and LLM Server Group

```nix
{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.ai = {
      description = "AI services and documentation tools";

      servers = [ "context7" "openai" "anthropic" ];

      autoStart = false;

      dependencies = [];  # Independent AI services
    };

    # AI-specific applications
    apps = {
      mcp-ai-setup = {
        type = "app";
        program = pkgs.writeShellScript "mcp-ai-setup" ''
          set -euo pipefail

          echo "Setting up AI server environment..."

          # Check for required API keys
          echo "Checking API key configuration:"

          if [[ -n "''${CONTEXT7_TOKEN:-}" ]]; then
            echo "✓ Context7 API key configured"
          else
            echo "✗ Context7 API key missing (set CONTEXT7_TOKEN)"
          fi

          if [[ -n "''${OPENAI_API_KEY:-}" ]]; then
            echo "✓ OpenAI API key configured"
          else
            echo "✗ OpenAI API key missing (set OPENAI_API_KEY)"
          fi

          if [[ -n "''${ANTHROPIC_API_KEY:-}" ]]; then
            echo "✓ Anthropic API key configured"
          else
            echo "✗ Anthropic API key missing (set ANTHROPIC_API_KEY)"
          fi

          echo
          echo "API key setup instructions:"
          echo "=========================="
          echo "export CONTEXT7_TOKEN='your_context7_token'"
          echo "export OPENAI_API_KEY='your_openai_key'"
          echo "export ANTHROPIC_API_KEY='your_anthropic_key'"
          echo

          # Create configuration directory
          config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/mcp-ai"
          mkdir -p "$config_dir"

          # Create sample configuration
          cat > "$config_dir/config.json" << 'EOF'
          {
            "context7": {
              "defaultTokenLimit": 5000,
              "trustScoreThreshold": 5.0,
              "enableCache": true
            },
            "openai": {
              "model": "gpt-4",
              "maxTokens": 4000,
              "temperature": 0.7
            },
            "anthropic": {
              "model": "claude-3-sonnet-20240229",
              "maxTokens": 4000
            }
          }
          EOF

          echo "Sample configuration created at: $config_dir/config.json"
          echo "AI server environment setup complete!"
        '';
      };

      mcp-ai-test = {
        type = "app";
        program = pkgs.writeShellScript "mcp-ai-test" ''
          set -euo pipefail

          echo "Testing AI server functionality..."

          # Start AI servers
          echo "Starting AI servers..."
          ${config.apps.mcp-ai.program}

          sleep 3

          # Test each server
          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"

          echo "Server status:"
          for server in context7 openai anthropic; do
            if [[ -f "$state_dir/$server.pid" ]] && kill -0 "$(cat "$state_dir/$server.pid")" 2>/dev/null; then
              echo "✓ $server server is running"
            else
              echo "✗ $server server is not running"
            fi
          done

          echo
          echo "AI server group test complete!"
        '';
      };

      mcp-context7-query = {
        type = "app";
        program = pkgs.writeShellScript "mcp-context7-query" ''
          set -euo pipefail

          library="''${1:-}"
          if [[ -z "$library" ]]; then
            echo "Usage: nix run .#mcp-context7-query <library_name>"
            echo "Example: nix run .#mcp-context7-query react"
            exit 1
          fi

          echo "Querying Context7 for library: $library"

          # Check if Context7 server is running
          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"
          if [[ ! -f "$state_dir/context7.pid" ]] || ! kill -0 "$(cat "$state_dir/context7.pid")" 2>/dev/null; then
            echo "Context7 server not running. Starting..."
            nix run .#mcp-ai
            sleep 2
          fi

          echo "This would query the Context7 MCP server for library: $library"
          echo "Implementation would use MCP client protocol to communicate with the server"
        '';
      };
    };

    # AI development environment
    devShells.ai-dev = pkgs.mkShell {
      buildInputs = with pkgs; [
        curl
        jq
        python3
        nodejs_20

        # AI development tools
        # python3Packages.openai
        # python3Packages.anthropic

        # MCP server packages
        # config.mcp.servers.context7.package
      ];

      shellHook = ''
        export MCP_GROUP="ai"

        echo "AI Development Environment with MCP"
        echo "=================================="
        echo "Available MCP servers: context7, openai, anthropic"
        echo
        echo "Commands:"
        echo "  nix run .#mcp-ai               - Start AI server group"
        echo "  nix run .#mcp-ai-setup         - Setup API keys and config"
        echo "  nix run .#mcp-ai-test          - Test AI functionality"
        echo "  nix run .#mcp-context7-query   - Query Context7 library docs"
        echo "  nix run .#mcp-status           - Check server status"
        echo

        # API key status
        echo "API Key Status:"
        [[ -n "''${CONTEXT7_TOKEN:-}" ]] && echo "  ✓ Context7" || echo "  ✗ Context7 (set CONTEXT7_TOKEN)"
        [[ -n "''${OPENAI_API_KEY:-}" ]] && echo "  ✓ OpenAI" || echo "  ✗ OpenAI (set OPENAI_API_KEY)"
        [[ -n "''${ANTHROPIC_API_KEY:-}" ]] && echo "  ✓ Anthropic" || echo "  ✗ Anthropic (set ANTHROPIC_API_KEY)"
        echo

        echo "Run 'nix run .#mcp-ai-setup' for configuration help"
        echo
      '';
    };

    # AI workflow packages
    packages = {
      ai-doc-generator = pkgs.writeShellScriptBin "mcp-ai-docs" ''
        set -euo pipefail

        library="''${1:-}"
        topic="''${2:-usage}"

        if [[ -z "$library" ]]; then
          echo "Usage: mcp-ai-docs <library> [topic]"
          echo "Generate documentation using AI servers"
          echo
          echo "Examples:"
          echo "  mcp-ai-docs react hooks"
          echo "  mcp-ai-docs nextjs routing"
          echo "  mcp-ai-docs typescript interfaces"
          exit 1
        fi

        echo "Generating documentation for: $library (topic: $topic)"
        echo "Using Context7 for library docs and AI for generation..."

        # This would:
        # 1. Use Context7 to get library documentation
        # 2. Use OpenAI/Anthropic to generate enhanced docs
        # 3. Combine and format the results

        echo "Documentation generation would be implemented here"
        echo "Library: $library, Topic: $topic"
      '';

      ai-code-analyzer = pkgs.writeShellScriptBin "mcp-ai-analyze" ''
        set -euo pipefail

        file="''${1:-}"
        if [[ -z "$file" ]] || [[ ! -f "$file" ]]; then
          echo "Usage: mcp-ai-analyze <file>"
          echo "Analyze code using AI servers"
          exit 1
        fi

        echo "Analyzing code file: $file"
        echo "Using AI servers for code analysis..."

        # This would use the AI MCP servers to analyze code
        echo "Code analysis would be implemented here"
        echo "File: $file"
        echo "Size: $(wc -l < "$file") lines"
      '';

      ai-library-search = pkgs.writeShellScriptBin "mcp-ai-search" ''
        set -euo pipefail

        query="''${1:-}"
        if [[ -z "$query" ]]; then
          echo "Usage: mcp-ai-search <search_query>"
          echo "Search for libraries and documentation using Context7"
          exit 1
        fi

        echo "Searching for: $query"
        echo "Using Context7 MCP server..."

        # This would use Context7 to search for libraries
        echo "Library search would be implemented here"
        echo "Query: $query"
      '';
    };
  };
}
```

## AI Group Features

- **Documentation Access**: Context7 integration for up-to-date library docs
- **AI Model Integration**: OpenAI and Anthropic API access
- **Code Analysis**: AI-powered code review and analysis tools
- **Library Search**: Smart library discovery and documentation retrieval
- **Configuration Management**: Centralized API key and model configuration

## Included Servers

1. **Context7 Server**: Library documentation and code examples
2. **OpenAI Server**: GPT model access for code generation and analysis
3. **Anthropic Server**: Claude model access for advanced reasoning

## Use Cases

- **Documentation Generation**: Create comprehensive project documentation
- **Code Analysis**: Automated code review and improvement suggestions
- **Library Research**: Find and understand new libraries and frameworks
- **Code Generation**: AI-assisted code creation and refactoring
- **Technical Writing**: Generate technical content and explanations

## Required Environment Variables

```bash
# Context7 (for documentation access)
export CONTEXT7_TOKEN="your_context7_token"

# OpenAI (for GPT models)
export OPENAI_API_KEY="your_openai_key"

# Anthropic (for Claude models)
export ANTHROPIC_API_KEY="your_anthropic_key"
```

## Configuration

The AI group creates a sample configuration file at `~/.config/mcp-ai/config.json`:

```json
{
  "context7": {
    "defaultTokenLimit": 5000,
    "trustScoreThreshold": 5.0,
    "enableCache": true
  },
  "openai": {
    "model": "gpt-4",
    "maxTokens": 4000,
    "temperature": 0.7
  },
  "anthropic": {
    "model": "claude-3-sonnet-20240229",
    "maxTokens": 4000
  }
}
```

## Template Integration

```nix
# For AI-enhanced development projects
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpAiGroup
  mcp-modules.flakeModules.mcpDevGroup  # Often used together
];
```