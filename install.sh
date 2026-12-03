#!/usr/bin/env bash
# claudeoffice installer for Ubuntu, Debian and Mint. Shows what it will do and asks before doing it.
# Usage: ./install.sh   |   ./install.sh --dry-run   |   ./install.sh --login (connect the Claude account again)
cd "$(dirname "$(readlink -f "$0")")" || exit 1
for a in "$@"; do case $a in --dry-run) DRY=1;; --login) LOGIN=1;; --yes) YES=1;; --no-start) NOSTART=1;; esac; done   # --yes --no-start: the Windows installer, which asked already and starts it itself
case "${LANG:-en}" in pt*) L=2;; es*) L=3;; *) L=1;; esac
say() { echo "${!L}"; }
case "$PWD" in *[\"\$\`\\%]*) say "Move this folder to a place with a simple name and open it again." "Mova esta pasta para um lugar de nome simples e abra de novo." "Mueve esta carpeta a un lugar de nombre simple y ábrela otra vez."; exit 1;; esac
[ "$(id -u)" = 0 ] && { say "Open it with your own user, not as administrator." "Abra com o seu próprio usuário, não como administrador." "Ábrelo con tu propio usuario, no como administrador."; exit 1; }
command -v apt-get >/dev/null || { say "This installer is for Ubuntu, Debian and Mint. On other systems follow the README." "Este instalador é para Ubuntu, Debian e Mint. Em outros sistemas, siga o README." "Este instalador es para Ubuntu, Debian y Mint. En otros sistemas, sigue el README."; exit 1; }
python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null || { command -v python3 >/dev/null && say "This system is too old for the office." "Este sistema é antigo demais para o escritório." "Este sistema es demasiado antiguo para la oficina." && exit 1; }
need=(); for p in python3 tmux git curl script; do command -v $p >/dev/null || need+=("${p/script/bsdutils}"); done
command -v bwrap >/dev/null || need+=(bubblewrap)
export PATH="$HOME/.local/bin:$PATH"
command -v claude >/dev/null && has=1
APPS="$HOME/.local/share/applications" D="$HOME/.claudeoffice" KEY="$HOME/.claudeoffice/claude-token"

say "I will prepare this computer for the office:" "Vou preparar este computador para o escritório:" "Voy a preparar este ordenador para la oficina:"
[ ${#need[@]} -gt 0 ] && say "  - install what is missing; I will ask for your password (${need[*]})" "  - instalar o que falta; vou pedir a sua senha (${need[*]})" "  - instalar lo que falta; te pediré tu contraseña (${need[*]})"
[ -z "$has" ] && say "  - install Claude, from its official site (https://claude.ai/install.sh)" "  - instalar o Claude, do site oficial (https://claude.ai/install.sh)" "  - instalar Claude, desde su sitio oficial (https://claude.ai/install.sh)"
[ -s "$KEY" ] && [ -z "$LOGIN" ] || say "  - connect your Claude account: your browser opens for you to log in" "  - ligar a sua conta do Claude: o navegador abre para você entrar" "  - conectar tu cuenta de Claude: se abre el navegador para que entres"
say "  - put three icons in your menu (open the office, stop all rooms, connect the account) and open it when the computer starts" "  - pôr três ícones no menu (abrir o escritório, parar todas as salas, ligar a conta) e abrir junto com o computador" "  - poner tres iconos en el menú (abrir la oficina, parar todas las salas, conectar la cuenta) y abrirla al encender el ordenador"
[ -n "$DRY" ] && exit 0
[ -n "$YES" ] || { read -rp "$(say "May I go on? [y/N] " "Posso continuar? [s/N] " "¿Puedo continuar? [s/N] ")" a; case $a in y|Y|s|S) ;; *) exit 0;; esac; }

[ ${#need[@]} -gt 0 ] && { sudo apt-get update && sudo apt-get install -y "${need[@]}" || exit 1; }
bwrap --unshare-user --disable-userns --unshare-pid --unshare-net --ro-bind / / /bin/true 2>/dev/null || { say "This system cannot run the rooms safely; a newer one is needed (Ubuntu 24.04, Debian 13, Mint 22 or later)." "Este sistema não consegue rodar as salas com segurança; é preciso um mais novo (Ubuntu 24.04, Debian 13, Mint 22 ou depois)." "Este sistema no puede ejecutar las salas con seguridad; hace falta uno más nuevo (Ubuntu 24.04, Debian 13, Mint 22 o posterior)."; exit 1; }
[ -z "$has" ] && { f=$(mktemp) && curl -fsSL https://claude.ai/install.sh -o "$f" && bash "$f" || { say "Claude could not be installed." "Não consegui instalar o Claude." "No se pudo instalar Claude."; exit 1; }; }
command -v claude >/dev/null || { say "Claude was installed. Close this window and open the installer again." "Instalei o Claude. Feche esta janela e abra o instalador de novo." "Claude se instaló. Cierra esta ventana y abre el instalador otra vez."; exit 1; }
mkdir -p "$HOME/Projects" "$APPS"; mkdir -p -m 700 "$D"
SKIP=
[ ! -s "$KEY" ] && [ -z "$LOGIN" ] && [ -z "$YES" ] && { read -rp "$(say "Do you subscribe to Claude (the paid Pro or Max plan)? If not, type n: you can use OmniRoute (free, with weaker models), connected later in Settings > Connections. [Y/n] " "Você assina o Claude (plano Pro ou Max, que é pago)? Se não, digite n: você poderá usar o OmniRoute (grátis, com modelos mais fracos), ligado depois em Configurações > Conexões. [S/n] " "¿Estás suscrito a Claude (plan Pro o Max, de pago)? Si no, escribe n: podrás usar OmniRoute (gratis, con modelos más débiles), conectado después en Configuración > Conexiones. [S/n] ")" a; case $a in n*|N*) SKIP=1;; esac; }
if [ -z "$SKIP" ] && { [ ! -s "$KEY" ] || [ -n "$LOGIN" ]; }; then   # each person's own key, kept only in their folder, readable only by them
  umask 077; t=$(mktemp "$D/login.XXXXXX"); trap 'rm -f "$t"' EXIT
  script -qec 'stty cols 400; claude setup-token' "$t"
  k=$(sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' "$t" | tr -d '\r' | grep -oE 'sk-ant-oat[0-9]{2}-[A-Za-z0-9_-]{80,}' | tail -1); : > "$t"
  [ -z "$k" ] && read -rsp "$(say "Paste here the long code that appeared (it stays hidden) and press Enter: " "Cole aqui o código comprido que apareceu (ele fica escondido) e aperte Enter: " "Pega aquí el código largo que apareció (queda oculto) y pulsa Enter: ")" k && echo
  [ -n "$k" ] && printf %s "$k" > "$KEY.new" && chmod 600 "$KEY.new" && mv "$KEY.new" "$KEY"; unset k; clear   # the old one stays until there is a new one
  [ -s "$KEY" ] || { say "Your account was not connected. Try again with the icon “Connect my Claude account”, or use OmniRoute in Settings > Connections." "A sua conta não foi ligada. Tente de novo pelo ícone “Ligar minha conta do Claude”, ou use o OmniRoute em Configurações > Conexões." "Tu cuenta no se conectó. Inténtalo otra vez con el icono “Conectar mi cuenta de Claude”, o usa OmniRoute en Configuración > Conexiones."; [ -n "$LOGIN" ] && exit 1; }   # without it the office still opens: OmniRoute is the other way
  umask 022
fi
icon() { printf '[Desktop Entry]\nType=Application\nName=%s\nExec="%s/start.sh" %s\nIcon=%s\nTerminal=false\nCategories=Office;Development;\n' "$2" "$PWD" "$3" "$4" > "$APPS/$1.desktop"; }
[ -n "$SKIP" ] && say "Next: open the office, then Settings > Connections > OmniRoute." "Próximo passo: abra o escritório e vá em Configurações > Conexões > OmniRoute." "Siguiente paso: abre la oficina y ve a Configuración > Conexiones > OmniRoute."
icon claudeoffice claudeoffice open applications-office
mkdir -p "$HOME/.config/autostart"; printf '[Desktop Entry]\nType=Application\nName=claudeoffice\nExec="%s/start.sh"\nTerminal=false\n' "$PWD" > "$HOME/.config/autostart/claudeoffice.desktop"   # back after the computer restarts
printf '[Desktop Entry]\nType=Application\nName=%s\nExec="%s/install.sh" --login\nIcon=dialog-password\nTerminal=true\nCategories=Office;\n' "$(say "Connect my Claude account" "Ligar minha conta do Claude" "Conectar mi cuenta de Claude")" "$PWD" > "$APPS/claudeoffice-login.desktop"
icon claudeoffice-stop "$(say "Stop all rooms" "Parar todas as salas" "Parar todas las salas")" panic process-stop
[ -n "$NOSTART" ] || ./start.sh open
say "Done. From now on use the claudeoffice icon in your menu." "Pronto. A partir de agora use o ícone claudeoffice no menu." "Listo. A partir de ahora usa el icono claudeoffice del menú."
