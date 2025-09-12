{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.fetch = {
      package = pkgs.writeShellScriptBin "mcp-server-fetch" ''
        echo "Fetch MCP Server (placeholder for testing)"
        echo "Timeout: ''${FETCH_TIMEOUT:-30}"
        while true; do
          sleep 10
        done
      '';

      groups = [ "web" "api" "dev" ];

      config = {
        timeout = 30;
        maxRedirects = 5;
        followRedirects = true;
        validateSSL = true;
        allowedProtocols = [ "http" "https" ];
        blockedDomains = [ "localhost" "127.0.0.1" "169.254.169.254" ];
        allowPrivateIPs = false;
        maxRequestSize = 10485760;
        maxResponseSize = 52428800;
        requestsPerMinute = 60;
        requestsPerHour = 1000;
        defaultUserAgent = "MCP-Fetch-Server/1.0";
        enableContentParsing = true;
        autoDetectEncoding = true;
        preserveOriginalContent = false;
        extractMetadata = true;
      };

      environment = {
        FETCH_TIMEOUT = toString config.mcp.servers.fetch.config.timeout;
        FETCH_MAX_SIZE = toString config.mcp.servers.fetch.config.maxResponseSize;
        FETCH_USER_AGENT = config.mcp.servers.fetch.config.defaultUserAgent;
        HTTP_PROXY = "$HTTP_PROXY";
        HTTPS_PROXY = "$HTTPS_PROXY";
      };

      command = [
        "${config.mcp.servers.fetch.package}/bin/mcp-server-fetch"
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