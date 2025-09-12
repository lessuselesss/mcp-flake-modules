{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.ai = {
      description = "AI services and documentation tools";
      servers = [ "context7" ];
      autoStart = false;
      dependencies = [];  # Independent AI services
    };
  };
}