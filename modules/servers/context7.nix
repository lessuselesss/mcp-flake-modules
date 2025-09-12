{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.context7 = {
      # For testing, we'll use a simple placeholder package
      package = pkgs.writeShellScriptBin "mcp-server-context7" ''
        echo "Context7 MCP Server (placeholder for testing)"
        echo "Listening for MCP requests..."
        while true; do
          sleep 10
        done
      '';

      groups = [ "ai" "docs" "dev" ];

      config = {
        # Context7 API configuration
        apiUrl = "https://api.context7.com";
        tokenFromEnv = "CONTEXT7_TOKEN";

        # Library resolution settings
        maxLibraryResults = 30;
        trustScoreThreshold = 5.0;
        preferOfficialLibraries = true;

        # Documentation retrieval
        defaultTokenLimit = 5000;
        maxTokenLimit = 15000;
        enableCodeSnippets = true;
        enableVersionSpecific = true;

        # Caching and performance
        enableCache = true;
        cacheExpiration = 3600;  # 1 hour
        maxConcurrentRequests = 5;

        # Content filtering
        includeDeprecated = false;
        minCodeSnippets = 10;
        filterByLanguage = true;

        # Search behavior
        fuzzyMatching = true;
        autoCorrectTypos = true;
        expandAcronyms = true;
      };

      environment = {
        CONTEXT7_TOKEN = "$CONTEXT7_TOKEN";  # User must provide
        CONTEXT7_API_URL = config.mcp.servers.context7.config.apiUrl;
        CONTEXT7_CACHE_DIR = "\${XDG_CACHE_HOME:-$HOME/.cache}/context7";
        CONTEXT7_MAX_TOKENS = toString config.mcp.servers.context7.config.defaultTokenLimit;
      };

      command = [
        "${config.mcp.servers.context7.package}/bin/mcp-server-context7"
        "--api-url"
        config.mcp.servers.context7.config.apiUrl
        "--max-tokens"
        (toString config.mcp.servers.context7.config.defaultTokenLimit)
        "--trust-threshold"
        (toString config.mcp.servers.context7.config.trustScoreThreshold)
      ];
    };
  };
}