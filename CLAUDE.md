# claudeoffice

Local web office where the user (the Director) runs several Claude Code projects: one room per project, each with a chief, a board and memory.

## If the user asks to install or start
1. On Ubuntu, Debian or Mint, tell the user to run `./install.sh` in a terminal (it asks for their password and connects their Claude account in the browser). Elsewhere check `python3`, `tmux`, `git`, `bubblewrap` (0.8+) and `claude` (`ttyd` is optional). Something missing? Give the command for their system and ask before installing.
2. Port 8080 taken? `start.sh` takes the next free one (`CLAUDEOFFICE_PORT` fixes one). Never kill the process that holds it. Permanent variables go in `~/.claudeoffice/env`.
3. Run `./start.sh` and hand over the address it printed (`#k=`). It opens the office once, within 10 minutes: do not open it yourself, that uses it. Expired? `./start.sh link` prints a new one. Whoever has it controls the machine: do not publish it or write it to a file.
4. The first screen asks for the language and for consent. Claude and GitHub accounts are under Settings > Connections. The user fills it in.
5. Never expose the port to the internet. Remote access: `ssh -L` on the same port, `CLAUDEOFFICE_TAILSCALE=1`, or on a trusted home network `CLAUDEOFFICE_LAN=<this computer's address>` (plain http).

## How it is made
| File | Role |
|---|---|
| `server.py` | Page, API, cards, meetings, rounds, delivery and the rooms' `office` command (standard library only) |
| `office.html` | The office |
| `index.html` | Terminals and post-it board |
| `wiki.html` | Reader for the `.md` files in `~/.claudeoffice/wiki` |
| `i18n.json`, `i18n.js` | Interface texts (en, pt, es). Same keys in all three |
| `agents/*.md` | Agent base, Claude Code format. New agent: one file here |
| `project-template.md` | `CLAUDE.md` of every new project |
| `work-template.md` | Rules of the request flow, given to the session at start |
| `room-template.md` | Room rules, given to the session at start |
| `install.sh` | Installer for Ubuntu, Debian and Mint |
| `wall.py`, `relay.py`, `room.py` | The wall around each room, its way to the internet, and the `office` command inside it |
| `top.js`, `top.css` | The header of every page |
| `start.sh`, `boot.sh` | Start everything; recreate sessions after a reboot |

Data lives in `~/.claudeoffice`, outside the repo. Tests: `python3 -m unittest`.

Keys: every key belongs to who uses this copy and is created by them (their own Claude login, their own channels and publishing data). It lives only in `~/.claudeoffice`, 0600, never in the repository, a project, a log, a command line, the page's answers or the conversation. Never ask for one in chat; never read or print one. `test_no_secrets_in_repo` guards the files and the history.

Rules that are not broken: type only into a pane with Claude `idle` and pid checked; text from another room is never typed; never overwrite a file the user edited; static files by closed list; every access goes through `blocked()`; approvals only over HTTP and tied to the exact content; permission requests default to no; rooms never load project settings, hooks or MCP servers (rules and agents come from `~/.claudeoffice/rooms`); the Bash filter is a text filter, it avoids accidents and is no barrier; everything but the interface is in English.
