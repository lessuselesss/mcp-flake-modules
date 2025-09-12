# modules/servers/github.nix - GitHub MCP Server Module

```nix
{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.github = {
      package = inputs.mcp-servers.packages.${system}.mcp-server-github;

      groups = [ "dev" "vcs" "web" ];

      config = {
        # Authentication (set via environment)
        tokenFromEnv = "GITHUB_TOKEN";

        # API settings
        apiUrl = "https://api.github.com";
        rateLimit = true;
        maxRequestsPerHour = 5000;

        # Repository operations
        allowFork = true;
        allowClone = true;
        allowIssueCreation = true;
        allowPullRequestCreation = true;

        # Content operations
        allowFileEdit = false;  # Safer default
        allowCommit = false;    # Safer default
        maxFileSize = 1048576;  # 1MB

        # Search and discovery
        maxSearchResults = 50;
        includePrivateRepos = false;
      };

      environment = {
        GITHUB_TOKEN = "$GITHUB_TOKEN";  # User must provide
        GITHUB_API_URL = config.mcp.servers.github.config.apiUrl;
        GITHUB_MAX_REQUESTS = toString config.mcp.servers.github.config.maxRequestsPerHour;
      };

      command = [
        "${inputs.mcp-servers.packages.${system}.mcp-server-github}/bin/mcp-server-github"
        "--api-url"
        config.mcp.servers.github.config.apiUrl
      ];
    };
  };
}
```

## Features

- **Repository Management**: Browse, fork, clone repositories
- **Issue Tracking**: Create, read, update issues
- **Pull Requests**: Create and manage pull requests
- **Content Access**: Read files, view commits, browse trees
- **Search Capabilities**: Repository, code, and user search
- **Rate Limiting**: Built-in API rate limit handling

## Configuration Options

- `tokenFromEnv`: Environment variable containing GitHub token
- `apiUrl`: GitHub API endpoint (supports GitHub Enterprise)
- `maxRequestsPerHour`: Rate limiting configuration
- `allowFileEdit`: Enable file modification through API
- `allowCommit`: Enable commit creation
- `maxSearchResults`: Limit search result count
- `includePrivateRepos`: Access private repositories

## Setup Requirements

```bash
export GITHUB_TOKEN="your_personal_access_token"
```

Token should have appropriate scopes:
- `repo` - For repository access
- `user` - For user information
- `issues` - For issue management