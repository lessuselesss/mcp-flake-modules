{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.filesystem = {
      package = pkgs.writeShellScriptBin "mcp-server-filesystem" ''
        echo "Filesystem MCP Server (placeholder for testing)"
        echo "Root path: ''${1:-./}"
        while true; do
          sleep 10
        done
      '';

      groups = [ "dev" "core" ];

      config = {
        # Root directory for filesystem operations
        rootPath = "./";

        # Security settings
        allowedPaths = [ "./" "~/" ];
        blockedPaths = [ "/etc" "/sys" "/proc" "/dev" ];
        allowHiddenFiles = false;
        allowSymlinks = true;

        # Operation permissions
        allowRead = true;
        allowWrite = true;
        allowDelete = false;  # Safer default
        allowExecute = false; # Safer default

        # File size limits (in bytes)
        maxFileSize = 10485760;  # 10MB
        maxDirectoryEntries = 1000;
      };

      environment = {
        FILESYSTEM_MAX_DEPTH = "10";
        FILESYSTEM_ENCODING = "utf-8";
      };

      command = [
        "${config.mcp.servers.filesystem.package}/bin/mcp-server-filesystem"
        "--root"
        config.mcp.servers.filesystem.config.rootPath
        "--max-size"
        (toString config.mcp.servers.filesystem.config.maxFileSize)
      ];
    };
  };
}