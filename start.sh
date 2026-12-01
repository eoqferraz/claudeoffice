#!/usr/bin/env bash
# Para (se estiver rodando) e sobe de novo o ttyd e o server.py, desacoplados do terminal.
# Uso: ./start.sh   |   ./start.sh stop
# Escuta só em 127.0.0.1. ESCRITORIO_TAILSCALE=1 publica por https só na sua tailnet (tailscale serve).
cd "$(dirname "$0")" || exit 1
umask 077
[ -f "$HOME/.escritorio/ambiente" ] && . "$HOME/.escritorio/ambiente"
export ESCRITORIO_DADOS="${ESCRITORIO_DADOS:-$HOME/.escritorio}"
D=$ESCRITORIO_DADOS; WEB="${ESCRITORIO_PORTA:-8080}"; S="$D/ttyd.sock"
[ ${#S} -lt 104 ] || { echo "ESCRITORIO_DADOS é longo demais para um socket: $S"; exit 1; }
mkdir -p "$D"; chmod 700 "$D"
# só mata se o pid ainda for nosso (pid pode ter sido reaproveitado)
p=$(cat "$D/ttyd.pid" 2>/dev/null);   [ -n "$p" ] && ps -o args= -p "$p" | grep -qF "ttyd -i $S"  && kill "$p"
p=$(cat "$D/server.pid" 2>/dev/null); [ -n "$p" ] && ps -o args= -p "$p" | grep -q 'server\.py 127' && kill "$p"
: >"$D/ttyd.pid"; : >"$D/server.pid"
[ "$1" = stop ] && { [ "$ESCRITORIO_TAILSCALE" = 1 ] && tailscale serve --https=443 off; exit 0; }
for c in python3 tmux ttyd claude; do command -v $c >/dev/null || { echo "falta instalar: $c"; exit 1; }; done
[ "$ESCRITORIO_TAILSCALE" = 1 ] && { N=$(tailscale status --self --json | python3 -c 'import sys,json;print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))') || exit 1; export ESCRITORIO_HOSTS="$N"; }
sleep 1
setsid nohup ttyd -i "$S" -a -W -b /tty -t copyOnSelect=true -t rightClickSelectsWord=false \
  -I "$PWD/index-ttyd.html" -d 1 tmux attach -t >"$D/ttyd.log" 2>&1 </dev/null &
t=$!; echo $t >"$D/ttyd.pid"
setsid nohup python3 server.py 127.0.0.1 "$WEB" >"$D/server.log" 2>&1 </dev/null &
w=$!; echo $w >"$D/server.pid"
for _ in $(seq 20); do grep -q 'página:' "$D/server.log" && [ -S "$S" ] && break; sleep .5; done
if ! kill -0 $w 2>/dev/null || ! grep -q 'página:' "$D/server.log"; then echo "a página não subiu:"; cat "$D/server.log"; kill $t $w 2>/dev/null; exit 1; fi
kill -0 $t 2>/dev/null || { echo "o ttyd não subiu:"; cat "$D/ttyd.log"; kill $w; exit 1; }
cat "$D/server.log"
# só publica depois de confirmar que quem atende na porta é o nosso servidor
[ -z "$N" ] || { tailscale serve --bg --https=443 "http://127.0.0.1:$WEB" >/dev/null && echo "na tailnet: https://$N/?token=$(cat "$D/token")"; }
