# Escritório de agentes

Página web local para criar projetos, montar a equipe de agentes de cada um e acompanhar e responder às sessões do Claude Code.

## Se o usuário pedir para instalar ou subir
1. Confira `python3`, `tmux`, `ttyd` e `claude`. Faltou algum? Diga o comando do sistema dele e peça antes de instalar.
2. Pergunte onde ficam os projetos (padrão `~/Projetos`); se for outro lugar, use `ESCRITORIO_PROJETOS`.
3. Porta 8080 ocupada (`ss -ltn`): escolha outra com `ESCRITORIO_PORTA`. O que for permanente vai em `~/.escritorio/ambiente`. Nunca mate o processo que a ocupa.
4. Rode `./start.sh` e entregue o endereço com `?token=`. Quem tem esse endereço controla a máquina: não publique nem registre em arquivo.
5. Nunca exponha as portas na internet. Acesso remoto: `ssh -L` na mesma porta ou `ESCRITORIO_TAILSCALE=1`.

## Como é feito
| Arquivo | Papel |
|---|---|
| `server.py` | Página, API, cartões e entrega das decisões (só biblioteca padrão) |
| `office.html` | O escritório |
| `index.html` | Terminais e kanban |
| `wiki.html` | Leitor dos `.md` em `~/.escritorio/wiki` |
| `agents/*.md` | Base de agentes, no formato do Claude Code. Novo agente: um arquivo aqui |
| `modelo-projeto.md` | `CLAUDE.md` que todo projeto novo recebe |
| `start.sh`, `boot.sh` | Sobe tudo; recria as sessões depois de um reboot (tmux-resurrect) |

Dados ficam em `~/.escritorio` (token, quadro, wiki), fora do repo. Testes: `python3 -m unittest`.

Regras que não se quebram: só digitar em painel com Claude `idle` e pid conferido; nunca sobrescrever agente editado; estático só por lista fechada; todo acesso passa por `barrado()`.
