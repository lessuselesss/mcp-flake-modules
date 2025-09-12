{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.github = {
      package = pkgs.writeShellScriptBin "mcp-server-github" ''
        echo "GitHub MCP Server (placeholder for testing)"
        echo "API URL: ''${GITHUB_API_URL:-https://api.github.com}"
        while true; do
          sleep 10
        done
      '';

      groups = [ "dev" "vcs" "web" ];

      config = {
        tokenFromEnv = "GITHUB_TOKEN";
        apiUrl = "https://api.github.com";
        rateLimit = true;
        maxRequestsPerHour = 5000;
        allowFork = true;
        allowClone = true;
        allowIssueCreation = true;
        allowPullRequestCreation = true;
        allowFileEdit = false;
        allowCommit = false;
        maxFileSize = 1048576;
        maxSearchResults = 50;
        includePrivateRepos = false;
      };

      environment = {
        GITHUB_TOKEN = "$GITHUB_TOKEN";
        GITHUB_API_URL = config.mcp.servers.github.config.apiUrl;
        GITHUB_MAX_REQUESTS = toString config.mcp.servers.github.config.maxRequestsPerHour;
      };

      command = [
        "${config.mcp.servers.github.package}/bin/mcp-server-github"
        "--api-url"
        config.mcp.servers.github.config.apiUrl
      ];
    };
  };
}