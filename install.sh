#!/usr/bin/env bash
# claudeoffice installer for Ubuntu, Debian and Mint. Shows what it will do and asks before doing it.
# Usage: ./install.sh   |   ./install.sh --dry-run
cd "$(dirname "$(readlink -f "$0")")" || exit 1
[ "$1" = --dry-run ] && DRY=1
[ "$(id -u)" = 0 ] && { echo "Run it as your own user, not as root."; exit 1; }
command -v apt-get >/dev/null || { echo "This installer is for Ubuntu, Debian and Mint. On other systems follow the README."; exit 1; }

python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null || { command -v python3 >/dev/null && echo "Python 3.9 or newer is needed." && exit 1; }
need=(); for p in python3 tmux git curl; do command -v $p >/dev/null || need+=($p); done
command -v bwrap >/dev/null || need+=(bubblewrap)
export PATH="$HOME/.local/bin:$PATH"
command -v claude >/dev/null && has=1
APP="$HOME/.local/share/applications/claudeoffice.desktop"

echo "This is what will be done:"
[ ${#need[@]} -gt 0 ] && echo "  - install with apt (asks for your password): ${need[*]}"
[ -z "$has" ] && echo "  - install Claude Code with the official installer (https://claude.ai/install.sh)"
echo "  - create the folder $HOME/Projects and open Claude there once, for you to log in and trust it"
echo "  - create the icon claudeoffice in your menu"
[ -n "$DRY" ] && exit 0
read -rp "Go on? [y/N] " a; case $a in y|Y|s|S) ;; *) exit 0;; esac

[ ${#need[@]} -gt 0 ] && { sudo apt-get update && sudo apt-get install -y "${need[@]}" || exit 1; }
command -v ttyd >/dev/null || echo "(optional: install ttyd to use the advanced terminals)"
[ -z "$has" ] && { f=$(mktemp) && curl -fsSL https://claude.ai/install.sh -o "$f" && bash "$f" || { echo "Claude Code could not be installed."; exit 1; }; }
command -v claude >/dev/null || { echo "Claude Code was installed, but its command was not found. Open a new terminal and run ./install.sh again."; exit 1; }
mkdir -p "$HOME/Projects" "$(dirname "$APP")"
echo; echo "Claude will open now. Log in, choose \"Yes, I trust this folder\" and then type /exit to come back here."
read -rp "Press Enter to open it. " _
(cd "$HOME/Projects" && claude)
printf '[Desktop Entry]\nType=Application\nName=claudeoffice\nComment=Run your projects like a company\nExec="%s/start.sh" open\nIcon=applications-office\nTerminal=false\nCategories=Office;Development;\n' "$PWD" > "$APP"
./start.sh open
echo; echo "Done. From now on use the claudeoffice icon in your menu."
