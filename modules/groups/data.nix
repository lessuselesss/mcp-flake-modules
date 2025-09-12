{ ... }: {
  perSystem = { config, pkgs, ... }: {
    mcp.groups.data = {
      description = "Database and data management tools";
      servers = [];  # No servers implemented yet
      autoStart = false;
      dependencies = [];  # Independent data services
    };
  };
}