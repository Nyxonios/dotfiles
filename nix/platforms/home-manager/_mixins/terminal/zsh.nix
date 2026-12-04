# Zsh Configuration
# Shell configuration using oh-my-zsh and various plugins

{
  config,
  pkgs,
  lib,
  host,
  ...
}:

let
  inherit (config.lib.file) mkOutOfStoreSymlink;

  # Determine rebuild command based on platform
  rebuildCmd =
    if host.platform == "darwin" then
      "sudo darwin-rebuild switch --flake path:${host.home}/dotfiles/nix#${host.name}"
    else if host.platform == "nixos" then
      "sudo nixos-rebuild switch --flake path:${host.home}/dotfiles/nix#${host.name}"
    else
      "home-manager switch --flake path:${host.home}/dotfiles/nix#${host.name}";
in
{
  # Symlink p10k config from dotfiles (outside Nix store)
  # Using home.file instead of xdg.configFile to avoid collision with dotDir
  home.file."${config.xdg.configHome}/zsh/p10k.zsh".source =
    mkOutOfStoreSymlink "${host.home}/dotfiles/.config/zsh/p10k.zsh";

  programs.zsh = {
    dotDir = "${config.xdg.configHome}/zsh";
    enable = true;

    history = {
      size = 10000;
      path = "${config.xdg.dataHome}/zsh/history";
    };

    shellAliases = {
      vim = "nvim";
      ls = "ls --color";
      clean = "clear";
      cnvim = "cd ~/.config/nvim && nvim";
      cdot = "cd ~/dotfiles && nvim";
      devv = "cd ~/development";
      goupgrade = "go get $(go list -f '{{if not (or .Main .Indirect)}}{{.Path}}{{end}}' -m all)";
      rebuild = rebuildCmd;
    };

    initContent = ''
      ZSH_DISABLE_COMPFIX=true
      export EDITOR=nvim
      export OPENCODE_CONFIG_DIR=~/.config/opencode

      # Pin SSH_AUTH_SOCK to the fixed path ~/.ssh/ssh_auth_sock so long-lived
      # tmux/screen shells never hold a stale agent socket:
      #   * ~/.ssh/rc (run by sshd on every login) keeps the symlink aimed at
      #     the newest forwarded agent
      #   * a live agent handed to this shell (fresh forwarded socket) wins,
      #     and the symlink is re-aimed at it
      #   * if nothing is alive (reboot, no forwarding), start a persistent
      #     agent bound directly to ~/.ssh/agent.sock and fall back to it
      __ssh_sock_reachable() {
        [[ -n "''${1:-}" ]] || return 2
        SSH_AUTH_SOCK="$1" ssh-add -l >/dev/null 2>&1
        local __probe=$?
        [[ $__probe -eq 0 || $__probe -eq 1 ]]   # 0 = keys, 1 = no keys, 2 = dead
      }
      __refresh_ssh_agent() {
        local fixed_sock="$HOME/.ssh/ssh_auth_sock" local_sock="$HOME/.ssh/agent.sock"
        if [[ -n "''${SSH_AUTH_SOCK:-}" && -S "''${SSH_AUTH_SOCK}" && "''${SSH_AUTH_SOCK}" != "$fixed_sock" ]] \
          && __ssh_sock_reachable "''${SSH_AUTH_SOCK}"; then
          ln -sf "''${SSH_AUTH_SOCK}" "$fixed_sock"
        fi
        if ! __ssh_sock_reachable "$fixed_sock"; then
          if __ssh_sock_reachable "$local_sock"; then
            ln -sf "$local_sock" "$fixed_sock"
          else
            # Nothing is alive: start a persistent agent directly on a fixed
            # path. Remove the stale socket first - ssh-agent cannot bind over
            # an existing socket.
            mkdir -p "$HOME/.ssh"
            rm -f "$local_sock"
            ssh-agent -a "$local_sock" >/dev/null 2>&1
            ln -sf "$local_sock" "$fixed_sock"
          fi
        fi
        [[ -S "$fixed_sock" ]] && export SSH_AUTH_SOCK="$fixed_sock"
      }
      __refresh_ssh_agent
      typeset -ag precmd_functions
      precmd_functions+=(__refresh_ssh_agent)

      # Enable editing current command line in $EDITOR
      autoload -U edit-command-line
      zle -N edit-command-line
      bindkey '^e' edit-command-line

      # Source p10k config from symlinked file
      [[ -f ~/.config/zsh/p10k.zsh ]] && source ~/.config/zsh/p10k.zsh

      # disable sort when completing `git checkout`
      zstyle ':completion:*:git-checkout:*' sort false

      # set descriptions format to enable group support
      # NOTE: don't use escape sequences here, fzf-tab will ignore them
      zstyle ':completion:*:descriptions' format '[%d]'

      # set list-colors to enable filename colorizing
      zstyle ':completion:*' list-colors ''${(s.:.)LS_COLORS}

      # force zsh not to show completion menu, which allows fzf-tab to capture the unambiguous prefix
      zstyle ':completion:*' menu no

      # Completion styling
      zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
      zstyle ':completion:*' list-colors "''${(s.:.)LS_COLORS}"
      zstyle ':completion:*' menu no
      zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'

      zle_highlight+=(paste:none)

      setopt appendhistory
      setopt sharehistory
      setopt hist_ignore_space
      setopt hist_ignore_all_dups
      setopt hist_save_no_dups
      setopt hist_ignore_dups
      setopt hist_find_no_dups


      bindkey -s ^f "tmux-sessionizer\n"

      if [ -f ~/.local/bin/work.sh ]; then
        source ~/.local/bin/work.sh
      fi

      export PATH=$PATH:$HOME/.local/bin
      export ZVM_INSTALL="$HOME/.zvm/self"
      export PATH="$HOME/.zvm/bin:$ZVM_INSTALL:$PATH"

    '';

    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "sudo"
        "golang"
        "vi-mode"
      ];
    };

    plugins = [
      {
        # will source zsh-autosuggestions.plugin.zsh
        name = "zsh-autosuggestions";
        src = pkgs.zsh-autosuggestions;
        file = "share/zsh-autosuggestions/zsh-autosuggestions.zsh";
      }
      {
        name = "zsh-completions";
        src = pkgs.zsh-completions;
        file = "share/zsh-completions/zsh-completions.zsh";
      }
      {
        name = "zsh-syntax-highlighting";
        src = pkgs.zsh-syntax-highlighting;
        file = "share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh";
      }
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
      {
        name = "fzf-tab";
        src = pkgs.zsh-fzf-tab;
        file = "share/fzf-tab/fzf-tab.plugin.zsh";
      }
    ];
  };

  # Direnv integration (automatically sets up shell hooks and PATH)
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Set zsh as default shell on activation (for standalone Home Manager)
  home.activation.make-zsh-default-shell = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # Only run on non-NixOS systems where we need to manually set the shell
    if [[ -n "${host.platform}" && "${host.platform}" != "nixos" ]]; then
      PATH="/usr/bin:/bin:$PATH"
      ZSH_PATH="${pkgs.zsh}/bin/zsh"

      echo "Setting zsh as default shell (using chsh). Password may be required."

      # Add zsh to /etc/shells if not present
      if ! grep -q "$ZSH_PATH" /etc/shells 2>/dev/null; then
        echo "Adding zsh to /etc/shells"
        echo "$ZSH_PATH" | sudo tee -a /etc/shells
      fi

      # Set zsh as default shell (chsh is idempotent)
      echo "Running chsh to make zsh the default shell"
      chsh -s "$ZSH_PATH" ${host.username}
      echo "Zsh is now set as default shell!"
    fi
  '';
}
