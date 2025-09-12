# modules/servers/fetch.nix - Fetch MCP Server Module

```nix
{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.fetch = {
      package = inputs.mcp-servers.packages.${system}.mcp-server-fetch;

      groups = [ "web" "api" "dev" ];

      config = {
        # Request settings
        timeout = 30;  # seconds
        maxRedirects = 5;
        followRedirects = true;
        validateSSL = true;

        # Security settings
        allowedProtocols = [ "http" "https" ];
        blockedDomains = [ "localhost" "127.0.0.1" "169.254.169.254" ];  # SSRF protection
        allowPrivateIPs = false;
        maxRequestSize = 10485760;  # 10MB

        # Response handling
        maxResponseSize = 52428800;  # 50MB
        supportedContentTypes = [
          "text/html"
          "text/plain"
          "application/json"
          "application/xml"
          "text/xml"
          "text/css"
          "application/javascript"
          "text/javascript"
        ];

        # Rate limiting
        requestsPerMinute = 60;
        requestsPerHour = 1000;

        # Headers and user agent
        defaultUserAgent = "MCP-Fetch-Server/1.0";
        customHeaders = {
          "Accept" = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8";
          "Accept-Language" = "en-US,en;q=0.5";
        };

        # Content processing
        enableContentParsing = true;
        autoDetectEncoding = true;
        preserveOriginalContent = false;
        extractMetadata = true;
      };

      environment = {
        FETCH_TIMEOUT = toString config.mcp.servers.fetch.config.timeout;
        FETCH_MAX_SIZE = toString config.mcp.servers.fetch.config.maxResponseSize;
        FETCH_USER_AGENT = config.mcp.servers.fetch.config.defaultUserAgent;
        HTTP_PROXY = "$HTTP_PROXY";   # Respect system proxy
        HTTPS_PROXY = "$HTTPS_PROXY"; # Respect system proxy
      };

      command = [
        "${inputs.mcp-servers.packages.${system}.mcp-server-fetch}/bin/mcp-server-fetch"
        "--timeout"
        (toString config.mcp.servers.fetch.config.timeout)
        "--max-size"
        (toString config.mcp.servers.fetch.config.maxResponseSize)
        "--user-agent"
        config.mcp.servers.fetch.config.defaultUserAgent
      ];
    };
  };
}
```

## Features

- **HTTP/HTTPS Requests**: GET, POST, PUT, DELETE methods
- **Content Processing**: Automatic HTML-to-markdown conversion
- **Security Controls**: SSRF protection, domain blocking
- **Rate Limiting**: Configurable request throttling
- **Response Parsing**: Automatic content type detection
- **Metadata Extraction**: Page titles, descriptions, links
- **Proxy Support**: Respects system proxy settings
- **Error Handling**: Comprehensive error reporting

## Configuration Options

- `timeout`: Request timeout in seconds
- `maxRedirects`: Maximum redirect follow count
- `validateSSL`: Enforce SSL certificate validation
- `allowedProtocols`: Permitted URL schemes
- `blockedDomains`: Forbidden domains for security
- `maxResponseSize`: Maximum response body size
- `requestsPerMinute`: Rate limiting per minute
- `requestsPerHour`: Rate limiting per hour
- `enableContentParsing`: Convert HTML to markdown
- `extractMetadata`: Include page metadata

## Security Features

- **SSRF Protection**: Blocks requests to local/private IPs
- **Domain Filtering**: Configurable domain blocklist
- **Size Limits**: Prevents resource exhaustion
- **SSL Validation**: Enforces certificate checking
- **Content Type Filtering**: Only processes safe content types

## Usage Examples

The fetch server enables:
- Web scraping and content extraction
- API data retrieval
- Documentation fetching
- Resource downloading
- Website analysis and monitoring