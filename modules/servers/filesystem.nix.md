# modules/servers/filesystem.nix - Filesystem MCP Server Module

```nix
{ inputs, ... }: {
  perSystem = { config, pkgs, system, ... }: {
    mcp.servers.filesystem = {
      package = inputs.mcp-servers.packages.${system}.mcp-server-filesystem;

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

        # Content filtering
        textFileExtensions = [ ".txt" ".md" ".json" ".yaml" ".yml" ".toml" ".ini" ".cfg" ];
        binaryFileExtensions = [ ".bin" ".exe" ".so" ".dylib" ".dll" ];
      };

      environment = {
        FILESYSTEM_MAX_DEPTH = "10";
        FILESYSTEM_ENCODING = "utf-8";
      };

      command = [
        "${inputs.mcp-servers.packages.${system}.mcp-server-filesystem}/bin/mcp-server-filesystem"
        "--root"
        config.mcp.servers.filesystem.config.rootPath
        "--max-size"
        (toString config.mcp.servers.filesystem.config.maxFileSize)
      ];
    };
  };
}
```

## Features

- **Safe File Operations**: Read, write with configurable permissions
- **Path Security**: Allowed/blocked path patterns
- **Size Limits**: Protection against large file operations
- **Content Detection**: Automatic text/binary file handling
- **Directory Traversal**: Controlled depth and entry limits

## Configuration Options

- `rootPath`: Base directory for operations
- `allowedPaths`: Permitted path patterns
- `blockedPaths`: Forbidden path patterns
- `allowWrite`: Enable write operations
- `allowDelete`: Enable delete operations
- `maxFileSize`: Maximum file size to process
- `maxDirectoryEntries`: Limit directory listing size