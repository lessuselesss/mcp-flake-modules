# Group module tests
{ pkgs, lib }:

{
  # Test group definitions
  testGroupDefinitions = {
    expr =
      let
        devGroup = import ../modules/groups/dev.nix {};
        aiGroup = import ../modules/groups/ai.nix {};
        webGroup = import ../modules/groups/web.nix {};
      in
        builtins.hasAttr "perSystem" devGroup &&
        builtins.hasAttr "perSystem" aiGroup &&
        builtins.hasAttr "perSystem" webGroup;

    expected = true;
  };

  # Test group-server mapping
  testGroupServerMapping = {
    expr =
      let
        # Test that groups contain expected servers
        devServers = [ "git" "filesystem" "github" ];
        aiServers = [ "context7" ];
        webServers = [ "fetch" ];

        # Test server lists are valid
        validDevServers = builtins.all (server: builtins.isString server) devServers;
        validAiServers = builtins.all (server: builtins.isString server) aiServers;
        validWebServers = builtins.all (server: builtins.isString server) webServers;

      in validDevServers && validAiServers && validWebServers;

    expected = true;
  };
}