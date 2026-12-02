# Worktree deduplication
#
# Weekly scheduled hardlink-dedup of the git worktrees under
# ~/development/worktrees (toolchains, node_modules, docs — see
# ~/bin/contexts/worktree-space-optimizations.md). Nice/IO-idle so it stays
# out of the way; Persistent so a missed slot runs after the next login.

{ pkgs, ... }:

{
  systemd.user.services."wt-dedup" = {
    Unit = {
      Description = "Hardlink-deduplicate git worktrees (fclones)";
      Documentation = "file://%h/bin/contexts/worktree-space-optimizations.md";
    };
    Service = {
      Type = "oneshot";
      Environment = "PATH=%h/.nix-profile/bin:/usr/local/bin:/usr/bin:/bin";
      ExecStart = ''${pkgs.bash}/bin/bash -c 'source "$HOME/bin/scripts/wt_dedup.sh" && wt_dedup' '';
      Nice = 19;
      IOSchedulingClass = "best-effort";
      IOSchedulingPriority = 7;
    };
  };

  systemd.user.timers."wt-dedup" = {
    Unit.Description = "Weekly worktree deduplication";
    Timer = {
      OnCalendar = "Sun *-*-* 12:00:00";
      Persistent = true;
      RandomizedDelaySec = "30m";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
