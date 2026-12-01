#!/usr/bin/env bash
# After a reboot (cron @reboot): recreates the tmux sessions from the last tmux-resurrect save and starts the office.
# Requires tmux-resurrect, with continuum-restore off (it restores only empty shells and would duplicate the sessions).
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
cd "$(dirname "$0")" || exit 1
grep '^pane' ~/.local/share/tmux/resurrect/last | while IFS=$'\t' read -r _ s _ _ _ _ _ dir _ _ cmd; do
  tmux has-session -t "=$s" 2>/dev/null && continue
  case "$cmd" in *wall.py*|*/office/room/room.json*) continue;; esac   # rooms are opened by the office, with their key and mark
  tmux new-session -d -s "$s" -c "${dir#:}" "${cmd#:}"
  sleep 3   # ponytail: one claude at a time
done
./start.sh
