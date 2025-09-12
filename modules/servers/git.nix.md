# modules/servers/git.nix - Git MCP Server Module

```nix
{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.git = {
      package = inputs.mcp-servers.packages.${system}.mcp-server-git;

      groups = [ "dev" "vcs" ];

      config = {
        # Default git configuration
        repositoryPath = "./";
        enableHooks = true;
        defaultBranch = "main";

        # Git operations permissions
        allowCommit = true;
        allowPush = false;  # Safer default
        allowBranchOperations = true;
        allowStash = true;

        # Performance settings
        maxLogEntries = 100;
        maxDiffLines = 1000;
      };

      environment = {
        GIT_EDITOR = "echo";  # Non-interactive editor
        GIT_PAGER = "cat";    # Disable paging
      };

      # Override command if needed
      command = [
        "${inputs.mcp-servers.packages.${system}.mcp-server-git}/bin/mcp-server-git"
        "--repository"
        config.mcp.servers.git.config.repositoryPath
      ];
    };
  };
}
```

## Features

- **Repository Operations**: Clone, pull, fetch, status checking
- **Branch Management**: Create, switch, merge branches
- **Commit Operations**: Stage, commit, view history
- **Safety Controls**: Configurable permissions for destructive operations
- **Performance Limits**: Bounded output for large repositories

## Configuration Options

- `repositoryPath`: Target repository directory
- `enableHooks`: Allow git hooks execution
- `allowCommit`: Enable commit operations
- `allowPush`: Enable push operations (default: false)
- `maxLogEntries`: Limit log output size
- `maxDiffLines`: Limit diff output size