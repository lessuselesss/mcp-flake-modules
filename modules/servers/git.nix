{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.git = {
      # Placeholder package for testing
      package = pkgs.writeShellScriptBin "mcp-server-git" ''
        echo "Git MCP Server (placeholder for testing)"
        echo "Repository path: ''${1:-./}"
        while true; do
          sleep 10
        done
      '';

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

      command = [
        "${config.mcp.servers.git.package}/bin/mcp-server-git"
        "--repository"
        config.mcp.servers.git.config.repositoryPath
      ];
    };
  };
}