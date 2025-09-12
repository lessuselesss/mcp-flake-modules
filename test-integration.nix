# Test basic integration of MCP modules
{ pkgs ? import <nixpkgs> {} }:

let
  # Test importing our flake modules
  flake = import ./flake.nix;

  # Mock flake-parts inputs for testing
  mockInputs = {
    nixpkgs = pkgs;
    flake-parts = {
      lib = {
        mkFlake = args: system: system;
      };
    };
    nix-unit = {
      packages = {
        x86_64-linux = {
          nix-unit = pkgs.hello;
        };
      };
    };
    mcp-servers = {
      packages = {
        x86_64-linux = {};
      };
    };
  };

  # Test the flake output
  flakeOutput = flake.outputs mockInputs;

in {
  # Test that the flake has the expected structure
  testFlakeStructure = builtins.hasAttr "flakeModules" flakeOutput.flake;

  # Test that core module exists
  testCoreModuleExists = builtins.hasAttr "mcpCore" flakeOutput.flake.flakeModules;

  # Test that Context7 module exists
  testContext7ModuleExists = builtins.hasAttr "mcpContext7" flakeOutput.flake.flakeModules;

  # Test that development group exists
  testDevGroupExists = builtins.hasAttr "mcpDevGroup" flakeOutput.flake.flakeModules;

  # Test that AI group exists
  testAiGroupExists = builtins.hasAttr "mcpAiGroup" flakeOutput.flake.flakeModules;

  # Count total modules
  totalModules = builtins.length (builtins.attrNames flakeOutput.flake.flakeModules);
}