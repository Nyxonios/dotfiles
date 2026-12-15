# Services Mixins for Home Manager
# User services and background processes

{ ... }:

{
  imports = [
    ./nix-gc.nix
    ./rex.nix
    ./wt-dedup.nix
  ];

  # Add user systemd services, timers, and background processes here
}
