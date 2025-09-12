{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.dev = {
      description = "Core development tools and version control";
      servers = [ "git" "filesystem" "github" ];
      autoStart = false;  # Manual start for better control
      dependencies = [];  # No dependencies - this is a base group
    };
  };
}