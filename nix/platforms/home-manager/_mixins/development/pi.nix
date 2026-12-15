# Pi Configuration
# Pi coding agent setup with evroc provider

{ config, pkgs, lib, host, customLib, ... }:

let
  inherit (config.lib.file) mkOutOfStoreSymlink;
  pi = pkgs.callPackage ../../../../pkgs/pi { };
  isLinux = pkgs.stdenv.hostPlatform.isx86_64;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
in
{
  config = {
    # The ~/.pi config (models.json, provider auth, settings, ...) is shared
    # across every machine via the symlink, including macOS. This is what gives
    # pi the evroc provider, so removing the old x86_64-only guard is what fixes
    # "No models available" on the Mac.
    home.file.".pi".source = mkOutOfStoreSymlink "${host.home}/dotfiles/.config/pi";

    # The Nix-built `pi` binary is still Linux-only: athena (aarch64-darwin)
    # already provides `pi` via the npm install in ~/.local, and the aarch64-darwin
    # npmDepsHash in pkgs/pi/default.nix is still a fakeSha256 placeholder that
    # needs a one-time hash capture before the derivation can build. Re-enable on
    # darwin once that hash is recorded.
    home.packages = lib.optionals isLinux [ pi ];
  };
}
