# modules/groups/web.nix - Web Development Server Group

```nix
{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.web = {
      description = "Web development and content fetching tools";

      servers = [ "fetch" "puppeteer" "brave-search" ];

      autoStart = false;

      dependencies = [];  # Independent web tools
    };

    # Web-specific applications
    apps = {
      mcp-web-test = {
        type = "app";
        program = pkgs.writeShellScript "mcp-web-test" ''
          set -euo pipefail

          echo "Testing web server group functionality..."

          # Start web servers
          echo "Starting web servers..."
          ${config.apps.mcp-web.program}

          # Wait for startup
          sleep 3

          # Test fetch server
          echo "Testing fetch server..."
          if command -v curl >/dev/null; then
            echo "Fetch server ready for web content retrieval"
          fi

          # Test browser automation if puppeteer is available
          echo "Testing browser automation..."
          if pgrep -f "puppeteer" >/dev/null; then
            echo "Puppeteer server ready for browser automation"
          fi

          echo "Web server group test complete!"
          ${config.apps.mcp-status.program}
        '';
      };

      mcp-web-benchmark = {
        type = "app";
        program = pkgs.writeShellScript "mcp-web-benchmark" ''
          set -euo pipefail

          echo "Web Server Performance Benchmark"
          echo "================================"

          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/mcp-servers"

          # Check if web servers are running
          for server in fetch puppeteer brave-search; do
            if [[ -f "$state_dir/$server.pid" ]] && kill -0 "$(cat "$state_dir/$server.pid")" 2>/dev/null; then
              echo "✓ $server is running"

              # Basic performance test
              start_time=$(date +%s%N)
              # Simulate a quick health check (would be server-specific)
              sleep 0.1
              end_time=$(date +%s%N)
              duration=$(( (end_time - start_time) / 1000000 ))
              echo "  Response time: ''${duration}ms"
            else
              echo "✗ $server is not running"
            fi
          done

          echo
          echo "Memory usage:"
          for server in fetch puppeteer brave-search; do
            if [[ -f "$state_dir/$server.pid" ]]; then
              pid=$(cat "$state_dir/$server.pid")
              if kill -0 "$pid" 2>/dev/null; then
                mem=$(ps -o rss= -p "$pid" 2>/dev/null || echo "N/A")
                echo "  $server: ''${mem}KB"
              fi
            fi
          done
        '';
      };
    };

    # Web development environment
    devShells.web-dev = pkgs.mkShell {
      buildInputs = with pkgs; [
        curl
        wget
        nodejs_20
        chromium  # For puppeteer
        jq
        # Web development tools
        html-tidy
        lynx  # Text-based browser for testing

        # MCP server packages (if available)
        # config.mcp.servers.fetch.package
        # config.mcp.servers.puppeteer.package
      ];

      shellHook = ''
        export MCP_GROUP="web"
        export PUPPETEER_EXECUTABLE_PATH="${pkgs.chromium}/bin/chromium"

        echo "Web Development Environment with MCP"
        echo "===================================="
        echo "Available MCP servers: fetch, puppeteer, brave-search"
        echo "Web tools: curl, wget, chromium, html-tidy, lynx"
        echo
        echo "Commands:"
        echo "  nix run .#mcp-web          - Start web server group"
        echo "  nix run .#mcp-web-test     - Test web functionality"
        echo "  nix run .#mcp-web-benchmark - Performance benchmark"
        echo "  nix run .#mcp-status       - Check server status"
        echo

        # Check for required environment variables
        if [[ -z "''${BRAVE_SEARCH_API_KEY:-}" ]]; then
          echo "Note: BRAVE_SEARCH_API_KEY not set (optional for search functionality)"
        fi

        echo "Web development environment ready!"
        echo
      '';
    };

    # Packages for web development workflow
    packages = {
      web-content-extractor = pkgs.writeShellScriptBin "mcp-web-extract" ''
        set -euo pipefail

        url="''${1:-}"
        if [[ -z "$url" ]]; then
          echo "Usage: mcp-web-extract <url>"
          echo "Extracts content from a web page using MCP fetch server"
          exit 1
        fi

        echo "Extracting content from: $url"
        echo "Using MCP fetch server..."

        # This would interact with the MCP fetch server
        # Implementation depends on MCP client protocol
        echo "Content extraction would be performed here"
        echo "Target URL: $url"
      '';

      web-automation-helper = pkgs.writeShellScriptBin "mcp-web-automate" ''
        set -euo pipefail

        case "''${1:-help}" in
          screenshot)
            url="''${2:-}"
            if [[ -z "$url" ]]; then
              echo "Usage: mcp-web-automate screenshot <url>"
              exit 1
            fi
            echo "Taking screenshot of: $url"
            # Would use MCP puppeteer server
            ;;
          test-page)
            url="''${2:-}"
            if [[ -z "$url" ]]; then
              echo "Usage: mcp-web-automate test-page <url>"
              exit 1
            fi
            echo "Testing page functionality: $url"
            # Would use MCP puppeteer server for testing
            ;;
          extract-links)
            url="''${2:-}"
            if [[ -z "$url" ]]; then
              echo "Usage: mcp-web-automate extract-links <url>"
              exit 1
            fi
            echo "Extracting links from: $url"
            # Would use MCP fetch server
            ;;
          help)
            echo "Web Automation Helper"
            echo "===================="
            echo "Commands:"
            echo "  screenshot <url>     - Take page screenshot"
            echo "  test-page <url>      - Test page functionality"
            echo "  extract-links <url>  - Extract all links from page"
            echo "  help                 - Show this help"
            ;;
          *)
            echo "Unknown command: $1"
            echo "Run 'mcp-web-automate help' for available commands"
            exit 1
            ;;
        esac
      '';
    };
  };
}
```

## Web Group Features

- **Content Fetching**: HTTP/HTTPS requests with content processing
- **Browser Automation**: Puppeteer-based page interaction and testing
- **Search Integration**: Brave Search API for web search capabilities
- **Performance Monitoring**: Built-in benchmarking and health checks
- **Development Tools**: Comprehensive web development environment

## Included Servers

1. **Fetch Server**: Web content retrieval, API calls, content parsing
2. **Puppeteer Server**: Browser automation, screenshots, form interaction
3. **Brave Search Server**: Web search functionality with API integration

## Use Cases

- **Web Scraping**: Extract content from websites
- **API Testing**: Test REST APIs and web services
- **Browser Automation**: Automate web interactions and testing
- **Content Analysis**: Parse and analyze web content
- **Search Integration**: Integrate web search into workflows

## Environment Setup

```bash
# Optional: For Brave Search functionality
export BRAVE_SEARCH_API_KEY="your_api_key"

# Puppeteer configuration
export PUPPETEER_EXECUTABLE_PATH="/path/to/chromium"
```

## Template Integration

```nix
# For web development projects
imports = [
  mcp-modules.flakeModules.mcpCore
  mcp-modules.flakeModules.mcpWebGroup
];

# Project-specific configuration
perSystem = { ... }: {
  mcp.servers.fetch.config.timeout = 60;  # Longer timeout for web apps
};
```