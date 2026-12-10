# Overlays
# https://nixos.wiki/wiki/Overlays

{ inputs, ... }:

{
  # Local packages from the pkgs directory
  localPackages = final: _prev: import ../pkgs final.pkgs;

  # Modified packages - version overrides, patches, compilation flags
  modifiedPackages = final: prev: {
    # Fix mattermost-desktop bundled .node addon not finding libstdc++.so.6
    mattermost-desktop = prev.mattermost-desktop.overrideAttrs (old: {
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.makeWrapper ];
      postFixup = (old.postFixup or "") + ''
        wrapProgram "$out/bin/mattermost-desktop" \
          --prefix LD_LIBRARY_PATH : "${prev.stdenv.cc.cc.lib}/lib"
      '';
    });

    # Pin catppuccin tmux plugin to a specific version
    tmuxPlugins = prev.tmuxPlugins // {
      catppuccin = prev.tmuxPlugins.catppuccin.overrideAttrs (old: {
        version = "unstable-2024-05-15";
        src = prev.fetchFromGitHub {
          owner = "catppuccin";
          repo = "tmux";
          rev = "697087f593dae0163e01becf483b192894e69e33";
          hash = "sha256-EHinWa6Zbpumu+ciwcMo6JIIvYFfWWEKH1lwfyZUNTo=";
        };
      });
    };

    # Pin karabiner-elements to a specific version (for macOS)
    karabiner-elements = prev.karabiner-elements.overrideAttrs (old: {
      version = "14.13.0";
      src = prev.fetchurl {
        inherit (old.src) url;
        hash = "sha256-gmJwoht/Tfm5qMecmq1N6PSAIfWOqsvuHU8VDJY8bLw=";
      };
    });



  };

  # Packages from a newer pinned nixpkgs snapshot (inputs.nixpkgs-netbird).
  # The main nixpkgs input is pinned from 2026-09-03 and carries:
  # - netbird 0.78.1 (need >= 0.82)
  # - ladybird 0-unstable-2026-06-05, blocked by CVE-2026-58592;
  #   the newer snapshot ships 0-unstable-2026-11-01 (clean)
  # Remove entries (and the input) once main nixpkgs ships new enough versions.
  netbirdPackages = final: prev:
    let
      pkgs-newer = import inputs.nixpkgs-netbird {
        inherit (prev.stdenv.hostPlatform) system;
      };
    in
    {
      netbird = pkgs-newer.netbird;
      ladybird = pkgs-newer.ladybird;
    };

  # Stable packages from nixpkgs-stable
  stablePackages = final: prev:
    let
      pkgs-stable = import inputs.nixpkgs-stable {
        system = prev.stdenv.hostPlatform.system;
        config = { allowUnfree = true; };
      };
    in
    {
      zsh = pkgs-stable.zsh;
      zsh-fzf-tab = pkgs-stable.zsh-fzf-tab;
    };

  # External overlays from flake inputs
  zigOverlay = inputs.zig.overlays.default;
}
