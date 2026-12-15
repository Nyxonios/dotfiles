# Universal Desktop Applications
# Cross-platform apps that work on all desktop systems

{ config, pkgs, lib, host, customLib, ... }:

let
  isDesktop = customLib.isDesktop (host.formFactor or "");
in
{
  config = lib.mkIf isDesktop {
    home.packages =
      [
        # Productivity
        pkgs.obsidian

        # Communication
        pkgs.telegram-desktop
      ]
      ++ lib.optionals (host.platform != "darwin") [
        # Media
        # Spotify force-updates itself, which can never succeed against the
        # read-only nix store. On darwin it is installed as a Homebrew cask
        # instead (see platforms/darwin/_mixins/desktop/homebrew.nix).
        pkgs.spotify
      ];
  };
}
