# Rex - the terminal multiplexer for all work
# https://www.superlogical.com/rex/docs/linux/installation
#
# Activates only on the hosts that use Rex:
#   hephaestus  runs the personal Rex server as a systemd user service
#               (services.rex), reached over SSH by clients.
#   athena      runs only the client CLI (programs.rex). On macOS the Rex
#               app runs the server, so services.rex is not available there.

{ lib, host, inputs, ... }:

let
  enable = host.name == "hephaestus" || host.name == "athena";
  isServer = host.name == "hephaestus";
in
{
  imports = lib.optionals enable [
    inputs.rex.homeManagerModules.default
  ];

  config = lib.mkMerge [
    (lib.mkIf enable {
      # Install the rex CLI and write the xterm-rex terminfo entry.
      programs.rex.enable = true;

      # The SSH guard normally lands in home-manager's ~/.ssh/config via
      # programs.ssh, but our ~/.ssh/config is hand-managed (Ansible and
      # manual host entries), so keep home-manager away from it. The guard
      # instead lives in the user's own ssh config, added and owned by
      # `rex terminfo setup` (Include "~/.config/rex/ssh_config").
      programs.rex.sshGuard = false;
    })
    (lib.mkIf isServer {
      # Personal Rex server: starts at login, keeps running while the
      # account has lingering enabled (loginctl enable-linger), and uses
      # the same socket and state dir as every `rex` command.
      services.rex.enable = true;

      # The client connect flow (`ssh mseller@hephaestus rex version`) runs
      # a non-interactive, non-login shell, which only sources ~/.zshenv /
      # hm-session-vars.sh -- not the interactive zsh PATH setup. Put
      # ~/.nix-profile/bin (where home-manager installs `rex`) on that PATH.
      home.sessionPath = [ "$HOME/.nix-profile/bin" ];
    })
  ];
}
