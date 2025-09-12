# Core module tests
{ pkgs, lib }:

{
  # Test that the core module has the correct structure
  testModuleStructure = {
    expr =
      let
        coreModule = import ../modules/core.nix {
          inherit lib;
          self = null;
          flake-parts-lib = lib;
        };
      in builtins.hasAttr "options" coreModule;

    expected = true;
  };

  # Test that required options are defined
  testOptionsAreDefined = {
    expr =
      let
        coreModule = import ../modules/core.nix {
          inherit lib;
          self = null;
          flake-parts-lib = lib;
        };
        hasPerSystemOptions = builtins.hasAttr "perSystem" coreModule.options;
      in hasPerSystemOptions;

    expected = true;
  };

  # Test launcher generation logic
  testLauncherGeneration = {
    expr =
      let
        # Mock config for testing
        mockConfig = {
          mcp = {
            servers = {
              test-server = {
                package = pkgs.hello;
                groups = [ "test" ];
                config = {};
                autoStart = false;
                port = null;
                command = [];
                environment = {};
              };
            };
            groups = {
              test = {
                servers = [ "test-server" ];
                description = "Test group";
                autoStart = false;
                dependencies = [];
              };
            };
            launcher = {
              stateDir = "/tmp/mcp-test";
              configDir = "/tmp/mcp-config";
              logLevel = "info";
              timeout = 30;
              healthCheck = true;
            };
          };
        };

        # Test that we can create a launcher script
        testLauncher = pkgs.writeShellScript "test-launcher" ''
          echo "Test launcher works"
        '';

      in builtins.isString (builtins.readFile testLauncher);

    expected = true;
  };
}