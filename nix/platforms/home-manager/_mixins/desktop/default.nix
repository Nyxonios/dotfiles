# Desktop Mixins for Home Manager
# GUI applications and desktop customization

{ ... }:

{
  imports = [
    ./vscode.nix
    ./browsers.nix
    ./mime-apps.nix
    ./waybar.nix
    ./mako.nix
    ./applications.nix
    ./hypr.nix
    ./rofi.nix
    ./wleave.nix
    ./universal-apps.nix
    ./darwin-apps.nix
    ./screenshot.nix
    ./hyprlock.nix
  ];
}
