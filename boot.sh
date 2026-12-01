#!/usr/bin/env bash
# After a reboot (cron @reboot): recreates the tmux sessions from the last tmux-resurrect save and starts the office.
# Requires tmux-resurrect, with continuum-restore off (it restores only empty shells and would duplicate the sessions).
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
cd "$(dirname "$0")" || exit 1
grep '^pane' ~/.local/share/tmux/resurrect/last | while IFS=$'\t' read -r _ s _ _ _ _ _ dir _ _ cmd; do
  tmux has-session -t "=$s" 2>/dev/null && continue
  [ -e "${CLAUDEOFFICE_DATA:-$HOME/.claudeoffice}/panic.json" ] && case "$cmd" in *wall.py*|*room.json*) continue;; esac   # the Director stopped everything
  tmux new-session -d -s "$s" -c "${dir#:}" "${cmd#:}"
  sleep 3   # ponytail: one claude at a time
done
./start.sh
