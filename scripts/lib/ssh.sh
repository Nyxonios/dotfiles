#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/utils.sh"

SSH_DIR="$HOME/.ssh"
PRIVATE_KEY="$SSH_DIR/id_ed25519_personal"
# Fixed socket paths: every shell exports SSH_AUTH_SOCK=$FIXED_AGENT_SOCK.
# ~/.ssh/rc (run by sshd on every SSH login) keeps that symlink aimed at the
# newest agent, and agents we start ourselves are bound directly to
# $LOCAL_AGENT_SOCK. This way long-running tmux/screen sessions never end up
# holding a dead /tmp/ssh-XXXXXX/agent.NNN socket after a reconnect or reboot.
FIXED_AGENT_SOCK="$SSH_DIR/ssh_auth_sock"
LOCAL_AGENT_SOCK="$SSH_DIR/agent.sock"

show_usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS]

Configure SSH permissions, start an ssh-agent bound to a fixed socket path,
and add keys. Also configures ~/.ssh/rc and shell rc files so that
SSH_AUTH_SOCK always points at the fixed path ~/.ssh/ssh_auth_sock.

Why: sshd gives every forwarded agent a random /tmp/ssh-XXXXXX/agent.NNN
socket that dies with its SSH connection. Shells inside long-lived
tmux/screen sessions keep exporting that dead path, which breaks anything
that needs the agent (git commit signing included). With a fixed path the
exported value never goes stale - only the symlink target underneath
changes.

Options:
  -h, --help    Show this help message

Actions:
  - Set ~/.ssh directory permissions to 700
  - Set private key permissions to 600
  - Set public key permissions to 644
  - Start ssh-agent bound to ~/.ssh/agent.sock (if no agent is running)
  - Add ~/.ssh/id_ed25519_personal to agent
  - Make ~/.ssh/rc refresh the ~/.ssh/ssh_auth_sock symlink on SSH logins
  - Configure shell rc files to pin SSH_AUTH_SOCK to ~/.ssh/ssh_auth_sock
  - Remove legacy random-socket ssh-agent snippets from older versions

Example:
  $(basename "$0")
EOF
}

configure_ssh_permissions() {
    log_info "Configuring SSH permissions..."

    mkdir -p "$SSH_DIR"
    chmod 700 "$SSH_DIR"

    for file in "$SSH_DIR"/id_* "$SSH_DIR"/authorized_keys "$SSH_DIR"/config; do
        [[ -f "$file" && ! "$file" =~ \.pub$ ]] && chmod 600 "$file"
    done

    for file in "$SSH_DIR"/*.pub "$SSH_DIR"/known_hosts; do
        [[ -f "$file" ]] && chmod 644 "$file"
    done

    log_info "SSH permissions configured"
}

configure_ssh_agent() {
    log_info "Configuring SSH agent..."

    if [[ -n "${SSH_AUTH_SOCK:-}" && -S "${SSH_AUTH_SOCK}" ]] && SSH_AUTH_SOCK="${SSH_AUTH_SOCK:-}" ssh-add -l >/dev/null 2>&1; then
        # Already have a live agent (e.g. forwarded from another machine): adopt
        # it instead of spawning a second one. Don't add our key into a foreign agent.
        ln -sf "${SSH_AUTH_SOCK}" "$FIXED_AGENT_SOCK"
        log_info "Adopted existing agent at ${SSH_AUTH_SOCK}"
    else
        # Start an agent bound directly to a fixed path. A stale socket file left
        # behind by a dead agent must be removed first: ssh-agent cannot bind
        # over an existing socket.
        if [[ -S "$LOCAL_AGENT_SOCK" ]] && SSH_AUTH_SOCK="$LOCAL_AGENT_SOCK" ssh-add -l >/dev/null 2>&1; then
            : # our fixed-path agent from a previous run is still alive - reuse it
        else
            rm -f "$LOCAL_AGENT_SOCK"
            eval "$(ssh-agent -s -a "$LOCAL_AGENT_SOCK")" >/dev/null
        fi
        ln -sf "$LOCAL_AGENT_SOCK" "$FIXED_AGENT_SOCK"

        if [[ -f "$PRIVATE_KEY" ]]; then
            ssh-add "$PRIVATE_KEY" 2>/dev/null || log_warn "Could not add key (may need passphrase)"
        else
            log_warn "No private key found at $PRIVATE_KEY"
        fi
    fi

    export SSH_AUTH_SOCK="$FIXED_AGENT_SOCK"
}

configure_ssh_rc() {
    log_info "Configuring ~/.ssh/rc agent socket symlink..."

    local rc_file="$SSH_DIR/rc"
    if grep -q "ssh_auth_sock" "$rc_file" 2>/dev/null; then
        # Already handled (e.g. by an Ansible-managed block) - don't touch it.
        log_info "~/.ssh/rc already manages ssh_auth_sock (skipping)"
        return 0
    fi

    cat >> "$rc_file" << 'EOF'
## BEGIN DOTFILES MANAGED BLOCK - SSH_AUTH_SOCK SYMLINK
# sshd runs this file on every SSH login (see sshd(8), PermitUserRC). It keeps
# ~/.ssh/ssh_auth_sock - the fixed path that shell rc files export as
# SSH_AUTH_SOCK - pointing at the newest agent, so tmux/screen sessions stay
# working across reconnects. The export itself cannot live here; shells must
# set it in their own rc files.
# NOTE: once this file exists sshd no longer runs its default xauth handling.
if test "$SSH_AUTH_SOCK" && [ -S "$SSH_AUTH_SOCK" ]; then
    ln -sf "$SSH_AUTH_SOCK" "$HOME/.ssh/ssh_auth_sock"
fi
## END DOTFILES MANAGED BLOCK - SSH_AUTH_SOCK SYMLINK
EOF
    log_info "Added agent socket symlink refresh to ~/.ssh/rc"
}

remove_legacy_agent_snippet() {
    local rcfile="$1"
    grep -q 'eval "$(ssh-agent -s)"' "$rcfile" 2>/dev/null || return 0

    log_info "Removing legacy random-socket ssh-agent snippet from $rcfile"
    local tmp_rcfile
    tmp_rcfile="$(mktemp)"
    awk '
        BEGIN { skip = 0 }
        {
            if (skip > 0) { skip--; next }
            if ($0 == "if [ -z \"$SSH_AUTH_SOCK\" ]; then") { skip = 3; next }
            if ($0 == "ssh-add -l > /dev/null 2>&1 || ssh-add ~/.ssh/id_ed25519_personal 2>/dev/null") { next }
            print
        }
    ' "$rcfile" > "$tmp_rcfile" && mv "$tmp_rcfile" "$rcfile"
}

configure_shell_ssh() {
    log_info "Configuring shell rc files for fixed-path SSH agent socket..."

    local agent_snippet='
## BEGIN DOTFILES MANAGED BLOCK - FIXED SSH AGENT SOCKET
# Pin SSH_AUTH_SOCK to ~/.ssh/ssh_auth_sock instead of the random
# /tmp/ssh-XXXXXX/agent.NNN sockets that die with the SSH connection they came
# from. ~/.ssh/rc (run by sshd on every login) keeps the symlink fresh; if no
# agent is alive at all, start one bound directly to ~/.ssh/agent.sock.
# This keeps long-running tmux/screen sessions working across reconnects.
__df_ssh_sock_reachable() {
    [ -n "${1:-}" ] || return 2
    local __probe
    SSH_AUTH_SOCK="$1" ssh-add -l >/dev/null 2>&1
    __probe=$?
    [ "$__probe" -eq 0 ] || [ "$__probe" -eq 1 ]   # 0 = keys, 1 = no keys, 2 = dead
}
__df_refresh_ssh_agent() {
    local fixed_sock="$HOME/.ssh/ssh_auth_sock" local_sock="$HOME/.ssh/agent.sock"
    # A live agent handed to this shell (e.g. a fresh forwarded socket) wins
    if [ -n "${SSH_AUTH_SOCK:-}" ] && [ -S "${SSH_AUTH_SOCK}" ] \
        && [ "${SSH_AUTH_SOCK}" != "$fixed_sock" ] \
        && __df_ssh_sock_reachable "${SSH_AUTH_SOCK}"; then
        ln -sf "${SSH_AUTH_SOCK}" "$fixed_sock"
    fi
    if ! __df_ssh_sock_reachable "$fixed_sock"; then
        if __df_ssh_sock_reachable "$local_sock"; then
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
    export SSH_AUTH_SOCK="$fixed_sock"
    ssh-add -l >/dev/null 2>&1 || ssh-add "$HOME/.ssh/id_ed25519_personal" 2>/dev/null
}
__df_refresh_ssh_agent
unset -f __df_refresh_ssh_agent __df_ssh_sock_reachable
## END DOTFILES MANAGED BLOCK - FIXED SSH AGENT SOCKET
'

    for rcfile in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [[ -f "$rcfile" ]] || continue
        remove_legacy_agent_snippet "$rcfile"
        if ! grep -q "BEGIN DOTFILES MANAGED BLOCK - FIXED SSH AGENT SOCKET" "$rcfile" 2>/dev/null; then
            echo "$agent_snippet" >> "$rcfile"
            log_info "Added fixed-path SSH agent config to $rcfile"
        fi
    done
}

main() {
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
        show_usage
        exit 0
    fi

    check_not_root

    configure_ssh_permissions
    configure_ssh_agent
    configure_ssh_rc
    configure_shell_ssh

    log_info "SSH configuration complete"
}

main "$@"
