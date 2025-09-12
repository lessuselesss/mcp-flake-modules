{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.web = {
      description = "Web development and content fetching tools";
      servers = [ "fetch" ];
      autoStart = false;
      dependencies = [];  # Independent web tools
    };
  };
}