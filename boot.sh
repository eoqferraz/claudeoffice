#!/usr/bin/env bash
# Pós-reboot (cron @reboot): recria as sessões tmux do último save do resurrect com o comando que cada painel rodava, e sobe a interface web.
# O continuum-restore fica off no ~/.tmux.conf: ele só restaura shells vazios e duplicaria as sessões. Requer tmux-resurrect.
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
cd "$(dirname "$0")" || exit 1
grep '^pane' ~/.local/share/tmux/resurrect/last | while IFS=$'\t' read -r _ s _ _ _ _ _ dir _ _ cmd; do
  tmux has-session -t "$s" 2>/dev/null && continue
  tmux new-session -d -s "$s" -c "${dir#:}" "${cmd#:}"
  sleep 3   # ponytail: sobe um claude por vez pra não disparar todos juntos
done
./start.sh
