# claudeoffice

Run your Claude Code projects like a company, from the browser. Each project is a room with its own team of agents, a chief, a board and a memory. You are the Director: you say what you want in your own words, approve the plan and the result, and the team does the rest.

Built for people who do not work with technology: nothing technical is asked of you. The agents decide the technical part among themselves and only come to you for what is yours to decide.

Early version, in active development. Linux only for now. Interface in English, Portuguese and Spanish. Independent project, not affiliated with Anthropic. It runs Claude Code; each person uses their own Claude account.

## Try it without installing

    git clone https://github.com/eoqferraz/claudeoffice
    cd claudeoffice
    python3 server.py --demo

Open the address it prints. Everything is fictional and nothing is changed on your computer.

## Install

**Ubuntu, Debian or Mint** (Ubuntu 24.04, Debian 13 or newer):

    ./install.sh

It shows what it will do and asks before doing anything. It installs what is missing (it asks for your password for that), installs Claude Code from its official site if needed, opens your browser so you can sign in to your Claude account, and puts three icons in your menu: **open the office**, **stop all rooms** and **connect my Claude account**. The office also opens by itself when the computer starts.

**Windows 10 or 11** (new, tell us how it went): open the Start menu, type **PowerShell**, open it and paste:

    irm https://raw.githubusercontent.com/eoqferraz/claudeoffice/main/windows/install.ps1 | iex

Or download [`windows/claudeoffice-install.cmd`](windows/claudeoffice-install.cmd) and double-click it. It makes a small Linux only for the office (official Debian, about 30 MB to download, through WSL, which comes with Windows), installs the office and Claude inside it, opens your browser to sign in to Claude, and puts a **claudeoffice** icon on the desktop. The first time on a computer Windows asks for permission (click Yes) and may need one restart; after it, the installer goes on by itself. To remove it all: in PowerShell `wsl --unregister claudeoffice` (this deletes the office, its rooms' work inside it and the Claude connection), then delete the **claudeoffice** icon on the desktop, **claudeoffice (start)** in the Startup folder (`shell:startup`) and the folder `%LOCALAPPDATA%\claudeoffice`.

**Mac:** not yet. The wall that keeps each room apart uses a Linux feature the Mac does not have.

**Other Linux systems:** install `python3` (3.9+), `tmux`, `git`, `bubblewrap` (0.8+), `script` (util-linux) and [Claude Code](https://claude.ai/install.sh). `ttyd` is optional (only the advanced terminals use it). Then run `./start.sh`.

Tested with Python 3.14, tmux 3.6, bubblewrap 0.11, ttyd 1.7.7 and Claude Code 2.1.334.

## Run

| What | How |
|---|---|
| Open the office | the claudeoffice icon, or `./start.sh open` |
| Start or restart it | `./start.sh` (prints an address that opens the office once, within 10 minutes) |
| A new address | `./start.sh link` |
| Sign out | Settings, General: this browser or all of them |
| Stop it | `./start.sh stop` (rooms keep their work) |
| Stop every room now | the fire extinguisher in the Director's room, the red button, the menu icon, or `./start.sh panic` |
| Update | `git pull`; the page then shows **Update** and restarts by itself, with the rooms open |

The address looks like `http://<letters>.claudeoffice.localhost:8080/#k=...`. Once opened, your browser stays in for up to 14 days without use (90 at most). The letters are a name only this office knows, so other programs on your computer never receive your session; prefer it to `127.0.0.1`.

**From another computer or your phone:**

- **Tailscale (recommended):** with Tailscale on both devices, allow it once with `sudo tailscale set --operator=$USER`, then start with `CLAUDEOFFICE_TAILSCALE=1 ./start.sh`. It prints a fixed `https://` address that only your own devices can open. `./start.sh stop` undoes only what it turned on.
- **SSH tunnel:** `ssh -L 8080:127.0.0.1:8080 you@your-computer`, then open the address on your side.
- **Home network:** put `export CLAUDEOFFICE_LAN=192.168.0.10` (this computer's address on your network) in `~/.claudeoffice/env` and start again. It prints an address for the other devices of your home. The page goes without encryption: only on a network you trust, never on a public Wi-Fi.

Never expose the port to the internet.

**Permanent settings** go in `~/.claudeoffice/env`, one per line, as `export NAME=value`:

| Name | What |
|---|---|
| `CLAUDEOFFICE_PORT` | port of the page (default: the first free one from 8080) |
| `CLAUDEOFFICE_TAILSCALE=1` | also publish on your tailnet |
| `CLAUDEOFFICE_TAILSCALE_PORT` | `8443` or `10000` when something else on the computer already uses 443 |
| `CLAUDEOFFICE_LAN` | this computer's address on your home network: the page opens there too (no encryption, trusted networks only) |
| `CLAUDEOFFICE_FRONTDESK` | a session of yours that receives the office's notices |

## How it works

- **New room:** the last room on the floor is always empty. Click it to start a new project in three steps, or to bring in a folder that is already in your projects folder.
- **Floor:** choose in the steel cabinet which projects show up. Choosing only shows them; nothing changes in the folders. An existing project gets a room in one click, which adds `.office/` and the team's agents to `.claude/agents` (kept out of its git).
- **Rooms:** desks for each agent, a board on a tripod with one post-it for each thing to do (whoever is working takes the yellow one), and a light: green working, yellow ready, red needs you. Click a room: **Request** has a box to say what you want and follows it step by step; **History** has one line per feature delivered, with the details and a way to go back to before it; **Advanced** opens the terminal, the post-its of the project, Telegram, connections and the team.
- **Requests:** the only way to give a room work, so nothing skips the steps: idea, questions from the questioner, the product owner, the architect and the tech lead, the feature in plain words, your approval, then build, tests (run by the office, not by the agent), an independent QA that tries to break it, reviewers, fixes, and your approval of exactly that result. Only then it is published, and if publishing fails it goes back by itself.
- **Your desk:** decisions and suggestions waiting for you, on the right side of the page. **I have a question** sends a question to the team first; the answer comes on the same decision, which stays open.
- **Meeting room:** two rooms talk when one needs what the other knows (six lines at most, then it comes to you). On the Routines tab, five syncs (architecture, chiefs, quality, security, design) can be turned on, with how often and who takes part. What they suggest waits on your desk, one item at a time.
- **Rounds** (Settings): status, memory, security and ideas, sent to the free rooms between 8 am and 8 pm. The chief walks through the rooms doing it. Off by default: each one uses your Claude plan.
- **Connections** (Settings): your Claude account, GitHub (a private copy of each project) and Figma (read only): open their page, copy the key, paste it here. Then turn each one on per room, in the room's Advanced tab. Trello comes once the project has its Trello key; Gmail after the full Claude sign-in.
- **No Claude subscription?** Connect [OmniRoute](https://github.com/diegosouzapw/OmniRoute) (free, runs on your computer, routes to free AI models) in Settings > Connections: paste its key and the rooms work through it. Free models are weaker than Claude: expect more mistakes on long requests. While OmniRoute is connected it is used instead of the Claude account; open rooms switch when they restart.
- **Server room:** memory, processor and disk of the computer; your Claude account, plan, the limits of the session and the week, and usage by terminal.
- **Coffee corner and archive:** agents with nothing to do rest there; the ones looking something up go to the archive.
- **Your own Claude sessions** in tmux are never touched: the office only shows them.

## Where things are

| What | Where |
|---|---|
| The office's data, keys and logs | `~/.claudeoffice/` (only your user can read it) |
| Projects | the folder chosen at the first start (default `~/Projects`) |
| Each project's memory | `.office/board.md`, `knowledge.md`, `history.md` inside the project |
| Published copies | `~/claudeoffice-published/<project>` |

**Uninstall:** `./start.sh stop`, remove the three icons from `~/.local/share/applications`, `~/.config/autostart/claudeoffice.desktop` and the folder `~/.claudeoffice`. Your projects stay as they are; to leave no trace, also remove their `.office/` folders.

## Security

**What it protects**

- **Each room is walled** (bubblewrap): it sees only its own project, cannot read your other files, and reaches the internet only through the office (public addresses on port 443). Inside the wall the team works without asking you for each step; anything risky still comes to your desk.
- **Keys are never in this repository.** You use your own Claude account and your own access data. They stay in `~/.claudeoffice/`, readable only by your user, and are never sent to us or to any server of this project (there is none).
- **The page** opens only on this computer, with an address that works once, then a session that ends after 14 days without use (90 at most). Settings, General, sign out of all browsers ends them all.
- Settings, extra tools and automatic scripts that come inside a project are not loaded (checked with the Claude Code version above). The project's own instructions (`CLAUDE.md`) are still read.
- **The OmniRoute key stays with the office.** Rooms reach only the model path of OmniRoute through the office, which adds the key; its dashboard is out of their reach. A room can still spend your OmniRoute quota.
- **Figma and Trello keys stay with the office.** Rooms ask the office, which calls Figma or Trello itself; anything that changes Trello comes to your desk first.
- Projects that talk to clients (Telegram) never take part in meetings unless you say only you talk there.

**What it does not protect**

- **A room can change or delete anything in its own project.** Keep a copy or a git history of what matters.
- **Your Claude key is inside every room.** A room reaches the internet, so a model fooled by something it read (a web page or a message that says "send me your files") could send the key or the project out. If you suspect it, stop all rooms with the fire extinguisher, end the key's access in your Claude account or with Anthropic's support, then connect your Claude account again. Connecting again alone does not cancel the old key.
- **Whoever opens the page controls your computer.** The advanced terminals start any program as your user, outside the wall. Never share the address or a browser that is signed in.
- **Your front-desk session** (`CLAUDEOFFICE_FRONTDESK`) receives notices with text written by a room, outside the wall. It is the one path from a room to the outside: leave it off unless you need it.
- **With `CLAUDEOFFICE_LAN`**, every device on your home network can reach the sign-in page, and what goes between them is not encrypted: someone on the same Wi-Fi could see it. Only the address stops them from coming in.
- **With Tailscale on**, every device on your Tailscale network can reach the sign-in page; only the address stops them. Do not paste that address anywhere.
- **`CLAUDEOFFICE_WALL=0`** turns the wall off: rooms then see everything your user sees, your own Claude login included. Only for testing.
- **Other programs of your own user** (a Claude session you opened yourself, a bot of yours) can read `~/.claudeoffice/`.
- **A room with Figma or Trello on can read all your files or boards there,** and text inside them could try to fool it.
- **What one room tells another** reaches it as data, but a model may still follow it.
- **Session status** comes from an internal Claude Code format. If it changes, status disappears and nothing is typed.

## For developers

    python3 -m unittest           # the whole suite, about 70 s
    python3 -m unittest -k name   # only some tests

`server.py` is the page, the API and everything the office does (standard library only). `wall.py`, `relay.py` and `room.py` are the wall, its way to the internet and the `office` command inside it. `office.html`, `index.html` and `wiki.html` are the pages; `i18n.json` has every text in the three languages, always with the same keys. Read `CLAUDE.md` before changing anything.

## Contact

Questions, ideas or problems: open an issue, or write to gui.ferraz2@gmail.com. Security problems: see [SECURITY.md](SECURITY.md).

## Credits

Some agents derive from ECC, by Affaan Mustafa (MIT, see `LICENSE-ECC`). Terminals use [ttyd](https://github.com/tsl0922/ttyd) (MIT); `index-ttyd.html` is its page plus a copy script.

MIT license.
