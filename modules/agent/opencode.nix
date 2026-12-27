{ config, lib, pkgs, inputs, ... }:

let
  # Pull the OpenCode package from a separate newer nixpkgs input to get releases ahead of the pinned channel.
  bleed = import inputs.nixpkgs-bleed {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };

  integrations = import ./integrations.nix { inherit config lib pkgs; };

  # Convert an MCP server from the shared integrations to the local or remote server shape of OpenCode.
  toOpencodeMcp = server:
    if server ? url then {
      type = "remote";
      inherit (server) url;
    } else {
      type = "local";
      command = [ server.command ] ++ (server.args or [ ]);
    };
in
{
  config = {
    programs.opencode = {
      enable = true;
      package = bleed.opencode;

      settings = {
        autoupdate = false;
        share = "disabled";
        compaction = {
          auto = true;
          prune = true;
        };

        mcp = lib.mapAttrs (_: toOpencodeMcp) integrations.mcpServers;
      };

      cli = {
        theme = {
          name = "system";
          mode = "system";
        };
      };

      context = import ./context.nix {
        memoryFile = "AGENTS.md";
        additionalContext = integrations.context;
      };

      commands = import ./commands.nix;

      skills = import ./skills.nix;
    };
  };
}
