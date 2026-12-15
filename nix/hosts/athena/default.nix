# macOS Work Configuration
# This file contains only work-specific settings
# All generic Darwin behavior is defined in self-gating modules

{ config, pkgs, lib, host, ... }:

{
  # Work-specific system packages
  # Note: User apps are split: obsidian etc. live in Home Manager,
  # spotify is a Homebrew cask (self-updating client, read-only nix store)
  environment.systemPackages = [
    pkgs.typescript
    pkgs.prettierd
    pkgs.nodejs
  ];
}
