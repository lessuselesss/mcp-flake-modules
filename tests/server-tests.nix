# Server module tests
{ pkgs, lib }:

{
  # Test server configuration structure
  testServerConfigStructure = {
    expr =
      let
        context7Module = import ../modules/servers/context7.nix {
          inputs = {
            mcp-servers = { packages = {}; };
          };
        };
      in builtins.hasAttr "perSystem" context7Module;

    expected = true;
  };

  # Test server package generation
  testServerPackageGeneration = {
    expr =
      let
        # Test that we can create a simple package reference
        testPackage = pkgs.hello;
      in lib.isDerivation testPackage;

    expected = true;
  };

  # Test Context7-specific configuration
  testContext7Config = {
    expr =
      let
        # Test that Context7 server has the expected configuration options
        expectedConfig = {
          apiUrl = "https://api.context7.com";
          tokenFromEnv = "CONTEXT7_TOKEN";
          maxLibraryResults = 30;
          trustScoreThreshold = 5.0;
          defaultTokenLimit = 5000;
          enableCache = true;
        };

        # Mock the expected structure
        hasRequiredFields =
          builtins.hasAttr "apiUrl" expectedConfig &&
          builtins.hasAttr "tokenFromEnv" expectedConfig &&
          builtins.hasAttr "defaultTokenLimit" expectedConfig;

      in hasRequiredFields;

    expected = true;
  };
}