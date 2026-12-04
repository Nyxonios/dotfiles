# Git Configuration

{ config, pkgs, lib, host, ... }:

{
  config = {
    programs.git = {
      enable = true;
      signing.format = "openpgp";

      settings = {
        user.name = host.username;
        user.email = host.email;

        init.defaultBranch = "main";
        push.autoSetupRemote = true;
        pull.rebase = true;

        # Use neovim's built-in diff mode for `git difftool`
        diff.tool = "nvimdiff";
        difftool.prompt = false;
        difftool.nvimdiff.cmd = ''nvim -d "$LOCAL" "$REMOTE"'';

        # Use neovim's built-in merge tool for `git mergetool`
        merge.tool = "nvimdiff";
        # Conflict markers include the common ancestor (works well with diffview too)
        merge.conflictStyle = "zdiff3";
        mergetool.prompt = false;
        # Don't leave *.orig files behind once conflicts are resolved
        mergetool.keepBackup = false;
        # LOCAL | BASE | REMOTE on top, MERGED below
        mergetool.nvimdiff.layout = "LOCAL,BASE,REMOTE / MERGED";
      };
    };
  };
}
