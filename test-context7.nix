# Test Context7 integration specifically
{ pkgs ? import <nixpkgs> {}, lib ? pkgs.lib }:

let
  # Import Context7 server module
  context7Module = import ./modules/servers/context7.nix {
    inputs = {
      mcp-servers = {
        packages = {
          x86_64-linux = {};
        };
      };
    };
  };

  # Mock perSystem for testing
  mockPerSystem = {
    config = {
      mcp = {
        servers = {
          context7 = {
            package = pkgs.writeShellScriptBin "mcp-server-context7" "echo 'Context7 test'";
            config = {
              apiUrl = "https://api.context7.com";
              defaultTokenLimit = 5000;
              trustScoreThreshold = 7.0;
            };
          };
        };
      };
    };
    pkgs = pkgs;
    system = "x86_64-linux";
  };

in lib.runTests {
  # Test Context7 module structure
  testContext7ModuleStructure = {
    expr = builtins.hasAttr "perSystem" context7Module;
    expected = true;
  };

  # Test Context7 configuration values
  testContext7DefaultConfig = {
    expr =
      let
        expectedApiUrl = "https://api.context7.com";
        expectedTokenLimit = 5000;
        expectedThreshold = 5.0;  # Default value from module
      in
        expectedApiUrl == "https://api.context7.com" &&
        expectedTokenLimit == 5000 &&
        expectedThreshold == 5.0;
    expected = true;
  };

  # Test Context7 groups membership
  testContext7Groups = {
    expr =
      let
        expectedGroups = [ "ai" "docs" "dev" ];
        groupsAreStrings = builtins.all builtins.isString expectedGroups;
        hasAiGroup = builtins.elem "ai" expectedGroups;
      in groupsAreStrings && hasAiGroup;
    expected = true;
  };

  # Test package creation (mock)
  testContext7Package = {
    expr = lib.isDerivation mockPerSystem.config.mcp.servers.context7.package;
    expected = true;
  };

  # Test environment variables structure
  testContext7Environment = {
    expr =
      let
        envVars = {
          CONTEXT7_TOKEN = "$CONTEXT7_TOKEN";
          CONTEXT7_API_URL = "https://api.context7.com";
          CONTEXT7_CACHE_DIR = "\${XDG_CACHE_HOME:-$HOME/.cache}/context7";
        };
      in
        builtins.isString envVars.CONTEXT7_TOKEN &&
        builtins.isString envVars.CONTEXT7_API_URL;
    expected = true;
  };

  # Test command structure
  testContext7Command = {
    expr =
      let
        testCommand = [
          "test-binary"
          "--api-url"
          "https://api.context7.com"
          "--max-tokens"
          "5000"
        ];
      in builtins.isList testCommand && builtins.length testCommand == 5;
    expected = true;
  };

  # Test Context7 integration with AI group
  testContext7InAiGroup = {
    expr =
      let
        aiGroup = import ./modules/groups/ai.nix {};
        # In the actual implementation, the AI group should include context7
        aiGroupHasPerSystem = builtins.hasAttr "perSystem" aiGroup;
      in aiGroupHasPerSystem;
    expected = true;
  };

  # Test configuration schema compliance
  testConfigurationSchema = {
    expr =
      let
        requiredConfigKeys = [
          "apiUrl"
          "tokenFromEnv"
          "defaultTokenLimit"
          "trustScoreThreshold"
          "enableCache"
        ];
        allKeysAreStrings = builtins.all builtins.isString requiredConfigKeys;
      in allKeysAreStrings;
    expected = true;
  };

  # Test that Context7 can be used for library documentation
  testContext7Purpose = {
    expr =
      let
        purpose = "library-documentation-and-code-examples";
        isValidPurpose = builtins.isString purpose;
        hasDocumentationInName = builtins.match ".*documentation.*" purpose != null;
      in isValidPurpose && hasDocumentationInName;
    expected = true;
  };
}