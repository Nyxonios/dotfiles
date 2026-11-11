{
  description = "Nix Configuration inspired by wimpysworld/nix-config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-24.11";

    # Newer nixpkgs snapshot (2026-11-06) pulled in by the netbird overlay in
    # overlays/default.nix. Remove once the main nixpkgs input ships netbird >= 0.82
    nixpkgs-netbird.url = "github:NixOS/nixpkgs/4fe25e12eb9f4c744966dd3de5a05246cf098601";

    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    hyprland.url = "github:hyprwm/HyprLand";
    zig.url = "github:mitchellh/zig-overlay";
    zls.url = "github:zigtools/zls";

    nixos-hardware.url = "github:NixOS/nixos-hardware";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, nixpkgs-stable, nix-darwin, nix-homebrew, home-manager, ... } @ inputs:
    let
      # Import the module system for host metadata
      lib = nixpkgs.lib // (import ./lib { inherit nixpkgs; });

      # System registry from TOML file
      systems = lib.loadFromTOML ./systems.toml;

      # Helper to generate nixosConfigurations from registry
      nixosHosts = lib.getNixOSHosts systems;

      # Helper to generate darwinConfigurations from registry
      darwinHosts = lib.getDarwinHosts systems;

      # Helper to generate homeConfigurations from registry
      homeHosts = lib.getHomeManagerHosts systems;

      # Import overlays as an attribute set (following wimpysworld pattern)
      overlays = import ./overlays { inherit inputs; };

      # Convert overlays to list for nixpkgs
      overlaysList = builtins.attrValues overlays;

      # Import builders
      builders = import ./lib/builders.nix {
        inherit nixpkgs nix-darwin home-manager nix-homebrew inputs self lib overlays overlaysList;
      };
    in
    {
      # Export overlays for external use
      inherit overlays;

      # NixOS configurations - automatically generated from registry
      nixosConfigurations = lib.mapAttrs builders.mkNixOSConfiguration nixosHosts // {
        # Installer: headless live SD image to boot from USB on a Raspberry Pi 3
        huginn-installer = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = {
            inherit inputs;
            inherit (self) outputs;
            host = { name = "huginn-installer"; system = "aarch64-linux"; username = "nyxonios"; home = "/home/nyxonios"; email = "mseller@evroc.com"; formFactor = "sbc"; gpu = []; tags = []; };
            customLib = lib;
          };
          modules = [
            ./hosts/huginn-installer
          ];
        };
        # SD image for huginn (usable to flash directly to SD card)
        huginn-image = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = {
            inherit inputs;
            inherit (self) outputs;
            host = { name = "huginn-image"; system = "aarch64-linux"; username = "nyxonios"; home = "/home/nyxonios"; email = "mseller@evroc.com"; formFactor = "sbc"; gpu = []; tags = []; };
            customLib = lib;
          };
          modules = [
            ./hosts/huginn-image
          ];
        };
        # Minimal permanent config on the Pi (bypasses builder desktop bloat)
        huginn = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = {
            inherit inputs;
            inherit (self) outputs;
            host = { name = "huginn"; platform = "nixos"; system = "aarch64-linux"; username = "nyxonios"; home = "/home/nyxonios"; email = "mseller@evroc.com"; formFactor = "sbc"; gpu = []; tags = []; };
            customLib = lib;
          };
          modules = [
            ./hosts/huginn
          ];
        };
      };

      # macOS (nix-darwin) configurations - automatically generated from registry
      darwinConfigurations = lib.mapAttrs builders.mkDarwinConfiguration darwinHosts;

      # Standalone Home Manager configurations
      homeConfigurations = lib.mapAttrs builders.mkHomeConfiguration homeHosts;

      # Expose package sets for convenience
      packages = lib.mapAttrs
        (system: pkgs: {
          # Zig-aware LLDB fork (debug adapter for nvim-dap)
          # Build with: nix build ~/dotfiles/nix#lldb-zig
          lldb-zig = pkgs.callPackage ./pkgs/lldb-zig { };
        })
        nixpkgs.legacyPackages;

      # Development shell with necessary tools
      devShells = lib.mapAttrs
        (system: pkgs: {
          default = pkgs.mkShell {
            name = "nix-dev";

            packages = with pkgs; [
              git
              just
              nixpkgs-fmt
            ];

            shellHook = ''
              echo "🧊 Nix Development Shell"
              echo ""
              echo "Available commands:"
              echo "  just              - Show available recipes"
              echo ""
            '';
          };
        })
        nixpkgs.legacyPackages;
    };
}
