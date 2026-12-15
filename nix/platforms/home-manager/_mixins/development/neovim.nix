# Neovim Configuration

{ config, pkgs, lib, host, ... }:

let
  inherit (config.lib.file) mkOutOfStoreSymlink;
in
{
  config = {
    # Install neovim but don't manage config via programs.neovim
    home.packages = [
      pkgs.tree-sitter
      pkgs.neovim
    ];

    # NOTE: the pkl treesitter parser + queries are installed at RUNTIME by
    # the apple/pkl-neovim plugin / nvim-treesitter into
    # ~/.local/share/nvim/site/{parser,queries}. Managing those paths from
    # nix as well makes two owners race and aborts activation
    # ("Existing file ... would be clobbered") — don't re-add them here.

    # Set as default editor
    home.sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
    };

    # Symlink the entire nvim config directory from dotfiles
    xdg.configFile.nvim.source = mkOutOfStoreSymlink "${host.home}/dotfiles/.config/nvim";
  };
}
