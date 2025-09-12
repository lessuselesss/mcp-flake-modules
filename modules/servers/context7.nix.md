# modules/servers/context7.nix - Context7 MCP Server Module

```nix
{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.context7 = {
      package = inputs.mcp-servers.packages.${system}.mcp-server-context7;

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
        "${inputs.mcp-servers.packages.${system}.mcp-server-context7}/bin/mcp-server-context7"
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
```

## Features

- **Library Resolution**: Find Context7-compatible library IDs from names
- **Documentation Retrieval**: Get up-to-date library documentation
- **Version-Specific Docs**: Access specific library versions
- **Smart Search**: Fuzzy matching and typo correction
- **Quality Filtering**: Trust score and snippet count filtering
- **Caching**: Local caching for performance
- **Token Management**: Configurable documentation length limits

## Configuration Options

- `apiUrl`: Context7 API endpoint
- `tokenFromEnv`: Environment variable for API token
- `maxLibraryResults`: Limit library search results
- `trustScoreThreshold`: Minimum trust score filter
- `defaultTokenLimit`: Default documentation token limit
- `maxTokenLimit`: Maximum allowed token limit
- `enableCache`: Local caching of responses
- `minCodeSnippets`: Minimum code examples required
- `fuzzyMatching`: Enable approximate string matching

## Setup Requirements

```bash
export CONTEXT7_TOKEN="your_context7_api_token"
```

## Usage Examples

The Context7 server provides two main operations:

1. **Library Resolution**: Convert library names to Context7 IDs
2. **Documentation Retrieval**: Fetch library documentation

Common libraries accessible through Context7:
- `/upstash/context7` - Context7 MCP Server itself
- `/framework7io/framework7` - Framework7 mobile framework
- `/antvis/l7` - L7 geospatial visualization
- `/mongodb/docs` - MongoDB documentation
- `/vercel/next.js` - Next.js framework

## Integration Benefits

- **Always Current**: Documentation stays up-to-date
- **Version Specific**: Get docs for exact library versions
- **Rich Examples**: Includes real code snippets
- **Quality Assured**: Trust scores ensure reliable information
- **No Hallucinations**: Direct from source documentation