#!/usr/bin/env bash
# Para (se estiver rodando) e sobe de novo o ttyd e o server.py, desacoplados do terminal.
# Uso: ./start.sh   |   ./start.sh stop
# Tudo escuta em 127.0.0.1. ESCRITORIO_TAILSCALE=1 publica por https só na sua tailnet (tailscale serve).
cd "$(dirname "$0")" || exit 1
export ESCRITORIO_DADOS="${ESCRITORIO_DADOS:-$HOME/.escritorio}" ESCRITORIO_TTYD="${ESCRITORIO_TTYD:-7681}"
D=$ESCRITORIO_DADOS; WEB="${ESCRITORIO_PORTA:-8080}"
mkdir -p "$D"; chmod 700 "$D"
# só mata se o pid ainda for nosso (pid pode ter sido reaproveitado)
p=$(cat "$D/ttyd.pid" 2>/dev/null);   [ -n "$p" ] && ps -o args= -p "$p" | grep -q 'ttyd -i lo'  && kill "$p"
p=$(cat "$D/server.pid" 2>/dev/null); [ -n "$p" ] && ps -o args= -p "$p" | grep -q 'server\.py 127' && kill "$p"
: >"$D/ttyd.pid"; : >"$D/server.pid"
[ "$1" = stop ] && exit 0
for c in python3 tmux ttyd claude; do command -v $c >/dev/null || { echo "falta instalar: $c"; exit 1; }; done

TT=$ESCRITORIO_TTYD
if [ "$ESCRITORIO_TAILSCALE" = 1 ]; then
  N=$(tailscale status --self --json | python3 -c 'import sys,json;print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))') || exit 1
  TT=$((ESCRITORIO_TTYD + 1))   # local; o serve publica em ESCRITORIO_TTYD
  tailscale serve --bg --https=443 "http://127.0.0.1:$WEB" >/dev/null || exit 1
  tailscale serve --bg --https="$ESCRITORIO_TTYD" "http://127.0.0.1:$TT" >/dev/null || exit 1
  export ESCRITORIO_HOSTS="$N"
fi
umask 077
# -O recusa outra origem; -b é um caminho secreto derivado do token (o ttyd não tem login próprio aqui)
setsid nohup ttyd -i lo -p "$TT" -a -W -O -b "$(python3 server.py --ttyd-base)" -t copyOnSelect=true -t rightClickSelectsWord=false \
  -I "$PWD/index-ttyd.html" -d 1 tmux attach -t >"$D/ttyd.log" 2>&1 </dev/null &
echo $! >"$D/ttyd.pid"
setsid nohup python3 server.py 127.0.0.1 "$WEB" >"$D/server.log" 2>&1 </dev/null &
echo $! >"$D/server.pid"
sleep 1; cat "$D/server.log"
[ -n "$N" ] && echo "na tailnet: https://$N/?token=$(cat "$D/token")"
exit 0
