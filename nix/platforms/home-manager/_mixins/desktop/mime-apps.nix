# MIME Type / Default Application Associations
# Manages ~/.config/mimeapps.list (and the deprecated
# ~/.local/share/applications/mimeapps.list copy) declaratively.
#
# NOTE: Home Manager's xdg.mimeApps REPLACES those files entirely - it does not
# merge with existing content. Every association that matters on odin is
# declared here. Home Manager automatically moves the previous hand-written
# file aside as *.before-nix-backup on the first switch.
#
# Self-gating: Ladybird is the default web browser on odin only.

{ config, pkgs, lib, host, customLib, ... }:

let
  # Odin is the only host with a declared default-browser policy
  isOdin = host.name == "odin";

  # Default web browser: Ladybird (SerenityOS/LibWeb-based, pre-alpha).
  # org.ladybird.Ladybird.desktop advertises:
  #   text/html;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https
  # Firefox stays installed and is the fallback: if Ladybird is ever missing
  # (e.g. the nixpkgs-netbird overlay pin gets removed ahead of upstream),
  # desktop resolution falls back to it.
  webBrowser = [ "org.ladybird.Ladybird.desktop" "firefox.desktop" ];
in
{
  config = lib.mkIf isOdin {
    xdg.mimeApps = {
      enable = true;

      defaultApplications = {
        # --- Web content: Ladybird is the default browser, Firefox fallback ---
        "text/html" = webBrowser;
        "application/xhtml+xml" = webBrowser;
        "x-scheme-handler/http" = webBrowser;
        "x-scheme-handler/https" = webBrowser;

        # Firefox-coined extension mimetypes for local HTML files.
        # Not advertised by Ladybird's desktop file, so GNOME skips it and
        # uses the next entry in the list (same behavior as before).
        "application/x-extension-htm" = webBrowser;
        "application/x-extension-html" = webBrowser;
        "application/x-extension-shtml" = webBrowser;
        "application/x-extension-xhtml" = webBrowser;
        "application/x-extension-xht" = webBrowser;

        # --- Legacy/internal browser schemes, Firefox only ---
        # Not advertised by Ladybird's desktop file
        "x-scheme-handler/about" = [ "firefox.desktop" ];
        "x-scheme-handler/unknown" = [ "firefox.desktop" ];
        "x-scheme-handler/chrome" = [ "firefox.desktop" ];

        # PDFs keep opening in Firefox (Ladybird's PDF support is pre-alpha)
        "application/pdf" = [ "firefox.desktop" ];

        # --- Images ---
        "image/png" = [ "org.gnome.Loupe.desktop" ];
        "image/jpeg" = [ "org.gnome.Loupe.desktop" ];

        # --- Chat / collaboration deep links ---
        "x-scheme-handler/mattermost" = [ "mattermost-desktop.desktop" ];
        "x-scheme-handler/tg" = [ "org.telegram.desktop.desktop" ];
        "x-scheme-handler/tonsite" = [ "org.telegram.desktop.desktop" ];
        "x-scheme-handler/notion" = [ "notion-app-enhanced.desktop" ];

        # --- Mail & calendar (GNOME-generated Thunderbird shims, see
        # ~/.local/share/applications/userapp-Thunderbird-*.desktop) ---
        "x-scheme-handler/mailto" = [ "userapp-Thunderbird-PXBRX3.desktop" ];
        "x-scheme-handler/mid" = [ "userapp-Thunderbird-PXBRX3.desktop" ];
        "message/rfc822" = [ "userapp-Thunderbird-PXBRX3.desktop" ];
        "x-scheme-handler/webcal" = [ "userapp-Thunderbird-TK5SX3.desktop" ];
        "x-scheme-handler/webcals" = [ "userapp-Thunderbird-TK5SX3.desktop" ];
        "text/calendar" = [ "userapp-Thunderbird-TK5SX3.desktop" ];
        "application/x-extension-ics" = [ "userapp-Thunderbird-TK5SX3.desktop" ];
        "x-scheme-handler/net.thunderbird" = [ "userapp-Thunderbird-6O57W3.desktop" ];
      };
    };
  };
}
