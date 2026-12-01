# claudeoffice

Run your Claude Code projects like a company. Each project is a room with its own chief, board and memory. You are the Director: when a room needs a decision, its chief walks to your office with a paper; when a room needs something another one knows, they meet in the meeting room.

    python3 server.py --demo      # just look, with fictional data

## Install
On Ubuntu, Debian or Mint, download it and run:

    ./install.sh                  # shows what it will do and asks first

It ends with three icons in your menu: open the office, stop all rooms, and connect your Claude account. Or open Claude Code in the folder and say **"install"**. On other Linux systems install `python3` (3.9+), `tmux`, `git`, `bubblewrap` (0.8+) and `claude` (`ttyd` is optional, for the advanced terminals) and run `./start.sh`, which prints the address.

Linux. Tested with Python 3.14, tmux 3.6, ttyd 1.7.7 and Claude Code 2.1.333. Interface in English, Portuguese and Spanish.

## What is inside
- **Rooms:** a folder, the agents you picked, a chief, and `.office/` with `board.md` (now and parking lot), `knowledge.md` and `history.md`. Existing projects get a room in one click: it only adds files (`.office/` and the chief in `.claude/agents`) and keeps the ones it adds out of their git.
- **Director's room:** post-it board and settings (language, git identity, rounds).
- **Requests:** describe what you want in your own words. The architect and the tech lead ask what they need, write a plan in plain language, and you approve it or ask for corrections. Approval is tied to the exact plan you read. Then the team details, creates, tests (the office runs the checks itself, not the agent), has an independent QA use it and try to break it, reviews and fixes. When it is ready you try it and approve exactly that code; only then it is published and checked; if publishing fails, you can go back to how it was. Every step leaves a saved point you can go back to.
- **Conversation:** talk to the chief in the room, no terminal. When an agent wants to run something, you see what it is and choose Allow or Don't allow.
- **Decisions:** the room asks, you choose, the answer is typed into that session when it is free and nobody is typing there.
- **Permission:** after you accept how it works, rooms may edit their own project and use one command, `~/.claudeoffice/office`. Anything else asks you, once each time, and no answer means no. Settings, hooks and MCP servers that come inside a project are not loaded.
- **Meetings:** two rooms, taking turns, at most six lines. No conclusion? It goes to your desk. Minutes are kept.
- **Rounds:** recurring tasks for the free rooms, on the schedule you set. Off by default: each one uses your Claude plan.
- **Agents:** 16 ready in `agents/`. A file you edited is never overwritten or deleted.
- **Terminals and wiki** in the same place, and memory and load in sight.

Permanent variables (`CLAUDEOFFICE_PORT`, `CLAUDEOFFICE_TAILSCALE`, `CLAUDEOFFICE_FRONTDESK`) go in `~/.claudeoffice/env` as `export NAME=value`. If `claudeoffice.localhost` does not open in your browser, use `127.0.0.1`.

## Security
No key comes with this repository: you use your own Claude account and your own access data. They stay on your computer and are never sent to us or to any server of this project (there is none).

This controls a terminal on your machine. It listens only on `127.0.0.1`, requires the token in the address, and the terminal sits on a socket only your user can reach. Do not expose it to the internet. On a tailnet, limit the port to your own devices with an ACL.

- A process of your own user, including a Claude session, can read the token and the data.
- What a room says reaches the other as data, but a model may still obey it. Session permissions are the real barrier, and nothing technical stops a room from sharing what it knows. Do not put projects that must be kept apart in the same office.
- Session status comes from an internal Claude Code format. If it changes, status disappears and nothing is typed.

## Credits
Some agents derive from ECC, by Affaan Mustafa (MIT, see `LICENSE-ECC`). Terminals use [ttyd](https://github.com/tsl0922/ttyd) (MIT); `index-ttyd.html` is its page plus a copy script.

Independent project, not affiliated with Anthropic.
