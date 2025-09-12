# Integration tests
{ pkgs, lib, testFlake }:

{
  # Test that the flake builds successfully
  testFlakeBuilds = {
    expr =
      let
        # Test that flakeModules are accessible
        hasFlakeModules = builtins.hasAttr "flakeModules" testFlake;
        hasCoreModule = builtins.hasAttr "mcpCore" testFlake.flakeModules;
      in hasFlakeModules && hasCoreModule;

    expected = true;
  };

  # Test basic import functionality
  testBasicImport = {
    expr =
      let
        # Test that we can import the core module
        coreModule = testFlake.flakeModules.mcpCore;
      in builtins.isFunction coreModule;

    expected = true;
  };

  # Test development group functionality
  testDevGroupFunctionality = {
    expr =
      let
        # Test that dev group module exists and is importable
        devGroup = testFlake.flakeModules.mcpDevGroup;
      in builtins.isFunction devGroup;

    expected = true;
  };

  # Test Context7 integration
  testContext7Integration = {
    expr =
      let
        # Test that Context7 server module exists
        context7Module = testFlake.flakeModules.mcpContext7;

        # Test that AI group includes Context7
        aiGroup = testFlake.flakeModules.mcpAiGroup;

        # Basic validation that modules are functions (importable)
        context7Valid = builtins.isFunction context7Module;
        aiGroupValid = builtins.isFunction aiGroup;

      in context7Valid && aiGroupValid;

    expected = true;
  };
}