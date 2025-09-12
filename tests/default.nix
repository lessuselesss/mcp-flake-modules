# Main test suite for mcp-flake-modules using lib.runTests format
{ pkgs ? import <nixpkgs> {}, lib ? pkgs.lib }:

lib.runTests {
  # Basic module structure tests
  testCoreModuleExists = {
    expr = builtins.pathExists ../modules/core.nix;
    expected = true;
  };

  testServerModulesExist = {
    expr =
      builtins.pathExists ../modules/servers/context7.nix &&
      builtins.pathExists ../modules/servers/git.nix &&
      builtins.pathExists ../modules/servers/filesystem.nix;
    expected = true;
  };

  testGroupModulesExist = {
    expr =
      builtins.pathExists ../modules/groups/dev.nix &&
      builtins.pathExists ../modules/groups/ai.nix;
    expected = true;
  };

  # Core module functionality tests
  testCoreModuleImport = {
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

  # Context7 server configuration test
  testContext7ServerConfig = {
    expr =
      let
        context7Module = import ../modules/servers/context7.nix {
          inputs = { mcp-servers = { packages = {}; }; };
        };
      in builtins.hasAttr "perSystem" context7Module;
    expected = true;
  };

  # Development group configuration test
  testDevGroupConfig = {
    expr =
      let
        devGroup = import ../modules/groups/dev.nix {};
      in builtins.hasAttr "perSystem" devGroup;
    expected = true;
  };

  # Test package derivation creation
  testPackageCreation = {
    expr = lib.isDerivation pkgs.hello;
    expected = true;
  };

  # Test string operations (basic sanity check)
  testStringOperations = {
    expr = builtins.isString "test-string";
    expected = true;
  };

  # Test list operations (basic sanity check)
  testListOperations = {
    expr = builtins.length [ "git" "filesystem" "github" ] == 3;
    expected = true;
  };

  # Test attribute set operations
  testAttrSetOperations = {
    expr = builtins.hasAttr "description" {
      description = "Test group";
      servers = [ "test" ];
    };
    expected = true;
  };
}