#!/usr/bin/env bash
# Stops (if running) and starts ttyd and server.py, detached from the terminal.
# Usage: ./start.sh   |   ./start.sh open (starts if needed and opens the browser)   |   ./start.sh link (a new address, valid once for 10 minutes)   |   ./start.sh stop   |   ./start.sh panic (stops every room now)
# Listens on 127.0.0.1 only. CLAUDEOFFICE_TAILSCALE=1 publishes over https on your tailnet only (tailscale serve).
cd "$(dirname "$0")" || exit 1
umask 077
export PATH="$HOME/.local/bin:$PATH"
[ -f "$HOME/.claudeoffice/env" ] && . "$HOME/.claudeoffice/env"
export CLAUDEOFFICE_DATA="${CLAUDEOFFICE_DATA:-$HOME/.claudeoffice}"
D=$CLAUDEOFFICE_DATA; WEB="${CLAUDEOFFICE_PORT:-$(cat "$D/port" 2>/dev/null || echo 8080)}"; S="$D/ttyd.sock"
[ ${#S} -lt 104 ] || { echo "CLAUDEOFFICE_DATA is too long for a socket: $S"; exit 1; }
mkdir -p "$D"; chmod 700 "$D"
case "${LANG:-en}" in pt*) SORRY="O escritório não abriu. Tente de novo; se continuar, peça ajuda a quem instalou.";; es*) SORRY="La oficina no se abrió. Inténtalo otra vez; si sigue, pide ayuda a quien la instaló.";; *) SORRY="The office did not open. Try again; if it goes on, ask whoever installed it for help.";; esac
sorry() { [ -t 1 ] || { command -v notify-send >/dev/null && notify-send claudeoffice "$SORRY"; }; echo "$SORRY"; }   # the icon has no window to show messages
newlink() { python3 server.py --link "$WEB"; }   # a new way in each time: valid once, for ten minutes
browse() { u=$(newlink); o=${BROWSER:-xdg-open}; command -v "$o" >/dev/null && "$o" "$u" >/dev/null 2>&1 & }   # BROWSER: on Windows, its own browser
p=$(cat "$D/server.pid" 2>/dev/null); [ "$1" = open ] && [ -n "$p" ] && ps -o args= -p "$p" | grep -q 'server\.py 127' && { browse; exit 0; }
lanlink() { [ -z "$CLAUDEOFFICE_LAN" ] || echo "on the home network: http://$CLAUDEOFFICE_LAN:$WEB/#k=$(python3 server.py --code)"; }   # plain http: only a network you trust
[ "$1" = link ] && { newlink; lanlink; exit 0; }
[ "$1" = panic ] && { m=$(python3 server.py --panic); echo "$m"; [ -t 1 ] || { command -v notify-send >/dev/null && notify-send claudeoffice "$m"; }; exit 0; }   # stops the rooms even with the page down
# only kills if the pid is still ours (pids get reused)
for p in $(cat "$D/ttyd.pid" 2>/dev/null) $(pgrep -x ttyd); do ps -o args= -p "$p" | grep -qF "ttyd -i $S " && kill "$p"; done   # only those of this data folder
p=$(cat "$D/server.pid" 2>/dev/null); [ -n "$p" ] && ps -o args= -p "$p" | grep -q 'server\.py 127' && kill "$p"
: >"$D/ttyd.pid"; : >"$D/server.pid"
TP="${CLAUDEOFFICE_TAILSCALE_PORT:-443}"; case $TP in 443|8443|10000) ;; *) echo "CLAUDEOFFICE_TAILSCALE_PORT: 443, 8443 or 10000"; exit 1;; esac   # the ports tailscale serves https on
[ "$1" = stop ] && { [ -f "$D/tailscale" ] && tailscale serve --https="$(cat "$D/tailscale" || echo 443)" off && : >"$D/tailscale" && mv "$D/tailscale" "$D/tailscale.off"; exit 0; }   # only undoes what we turned on
for c in python3 tmux claude git; do command -v $c >/dev/null || { sorry; echo "please install: $c"; exit 1; }; done
[ "$CLAUDEOFFICE_TAILSCALE" = 1 ] && { N=$(tailscale status --self --json | python3 -c 'import sys,json;print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))') || exit 1; export CLAUDEOFFICE_HOSTS="$N$([ "$TP" = 443 ] || echo ":$TP")"; }
sleep 1
if [ -z "$CLAUDEOFFICE_PORT" ]; then for x in "$WEB" $(seq 8080 8099); do [ -z "$(ss -ltnH "sport = :$x" 2>/dev/null)" ] && { WEB=$x; break; }; done; echo "$WEB" >"$D/port"; fi   # a taken port is nobody's problem
command -v ttyd >/dev/null || NOTTYD=1   # optional: only the advanced terminals use it
t=; if [ -z "$NOTTYD" ]; then setsid nohup ttyd -i "$S" -a -W -b /tty -t copyOnSelect=true -t rightClickSelectsWord=false -t disableLeaveAlert=true \
  -I "$PWD/index-ttyd.html" -d 1 tmux attach -t >"$D/ttyd.log" 2>&1 </dev/null &
  t=$!; fi; echo $t >"$D/ttyd.pid"
setsid nohup python3 server.py 127.0.0.1 "$WEB" >"$D/server.log" 2>&1 </dev/null &
w=$!; echo $w >"$D/server.pid"
for _ in $(seq 20); do grep -q 'page:' "$D/server.log" && { [ -n "$NOTTYD" ] || [ -S "$S" ]; } && break; sleep .5; done
if ! kill -0 $w 2>/dev/null || ! grep -q 'page:' "$D/server.log"; then sorry; echo "the page did not start:"; cat "$D/server.log"; kill $t $w 2>/dev/null; exit 1; fi
[ -n "$NOTTYD" ] || kill -0 $t 2>/dev/null || { sorry; echo "ttyd did not start:"; cat "$D/ttyd.log"; kill $w; exit 1; }
cat "$D/server.log"; [ "$1" = open ] && browse
lanlink
# only publishes after confirming that who answers on the port is our server
[ -z "$N" ] || { tailscale serve --bg --https="$TP" "http://127.0.0.1:$WEB" >/dev/null && echo "$TP" >"$D/tailscale" && echo "on the tailnet: https://$N$([ "$TP" = 443 ] || echo ":$TP")/#k=$(python3 server.py --code)"; }
