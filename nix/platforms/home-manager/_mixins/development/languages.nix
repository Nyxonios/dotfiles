# Programming Languages and Language Servers

{
  config,
  pkgs,
  lib,
  host,
  ...
}:

{
  config = {
    home.packages = [
      # Go
      pkgs.go
      pkgs.delve
      pkgs.gopls
      pkgs.gofumpt

      # Zig
      # pkgs.zigpkgs."0.17.0"
      pkgs.zvm
      pkgs.zls

      # Rust
      pkgs.rustup

      # Nix
      pkgs.nixd
      pkgs.nixfmt

      # Shell
      pkgs.shellcheck
      pkgs.bash-language-server

      # Lua
      pkgs.lua-language-server
      pkgs.stylua

      # C/C++
      pkgs.clang-tools
      pkgs.cmake
      pkgs.ninja

      # Other languages
      pkgs.odin
      pkgs.ansible
      pkgs.bun

      # Pkl
      pkgs.pkl
      pkgs.pkl-lsp

      # CUE (the CLI bundles `cue lsp`, `cue fmt` and `cue vet`)
      pkgs.cue

      # JavaScript/TypeScript (Node already in host config for work)
      pkgs.nodejs_26
      # pkgs.pnpm_10
      pkgs.typescript
      pkgs.prettierd

      # Additional tools
      pkgs.cloc
      pkgs.sqlite
      pkgs.git-lfs
    ];
  };
}
