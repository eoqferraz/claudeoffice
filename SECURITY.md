# Security

## Reporting a problem
Use **Report a vulnerability** in the Security tab of this repository (a private report that only the maintainer sees), or write to gui.ferraz2@gmail.com. Please do not open a public issue. One person maintains this project: you get an answer within 7 days, with no promised date for the fix.

Only the latest `main` is supported.

## In scope
- Opening the page without the access code, or getting around the Host, Origin or cookie checks.
- A room reading or writing outside its own project (getting out of the bubblewrap wall).
- The relay reaching a private address or a port other than 443.
- Information of one room reaching another (meetings, notes, the scrubbing of minutes).
- A key leaking (`~/.claudeoffice`, logs, answers of the page).
- An approval happening without the Director (permission hook, the hash of the plan or of the result).
- `install.sh`.

## Out of scope
- A process of the same Unix user outside the rooms: it can read what the office keeps (see the README).
- A port exposed to the internet against the README.
- Getting around the text filter of commands, which is not a barrier, as long as it does not leave the wall.
- Bugs in Claude Code, bubblewrap or tmux themselves: please report them there.
- Prompt injection that stays inside its own room.
- `--demo` mode.
