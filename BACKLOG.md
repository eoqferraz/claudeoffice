# Parking lot

What is planned but not being done now. Ordered by value inside each group. Size: S small, M medium, L large.

## Before inviting people
- **Session instead of a permanent access code** (M). The cookie lasts 30 days, is sent to any server on 127.0.0.1, and the code appears in `ps` and logs. Random session kept by the server, expiry, "sign out", a one-time code in the URL fragment.
- **Claude sign-in in both ways, nothing kept by the office** (L). Same computer: Claude opens the browser and receives the answer. Another computer: link, then paste the code on our screen or in Claude's own terminal. Check how rooms share Claude's own login when it renews.
- **README with what it protects and what it does not** (S). Claude key inside the room, `CLAUDEOFFICE_WALL=0`, FRONTDESK and the terminals act outside the wall, `/api/kill`.
- **Name**: kept as claudeoffice by the owner's choice (2026-12-02). If Anthropic objects, rename (repository, texts, cookie, icons, data folder with a migration).

## Building
- Send each project to its own private GitHub repository after an approved request. Then turn `GH_SENDS` on: until then the GitHub card is hidden and no key is kept. Ask for the narrowest scope that works and tell the person how to revoke it on GitHub.
- The room's gear (GitHub account of the project, telephone, team, meetings and rounds).
- MCP connections (curated list, rooms with connections without open internet, actions approved on the desk).
- Password screen instead of the long link; remote access (Tailscale, own domain through Cloudflare Access).
- Windows: test through WSL, then a one-click installer. Mac: a wall of its own.

## Security, smaller
- Text written by a room is typed into the FRONTDESK session (outside the wall): send only the code of the card.
- `LATER` names (`.vscode`, `.envrc`, `.husky`...) are protected only if they already exist: mount placeholders or warn on approval.
- A room can change the plan bars shown to the Director: keep them per room.
- CSP with `default-src 'self'`.
- Release tags, a reproducible `index-ttyd.html`, `./start.sh doctor` (a real escape test of the wall), install test on clean Ubuntu 24.04, Debian 13 and Mint 22.

## Code
- One helper to open a regular file safely (copied about 11 times).
- One validation and config for the cards of rounds and syncs.
- `ROUTES` one per line; the GET routes as a module constant; split `hold()`.
- Remove the migrations of old shapes (settings `rounds`, board `routines`) on the next version.
- i18n test in both directions (defined keys that nothing uses).
- Shorter test lines, one assertion each.

## Growth
- 10-second GIF at the top of the README: a light turns red, the agent walks to the desk, approve, green.
- 60-second video (PT, EN, ES) and screenshots.
- Demo that opens in the browser without installing.
- Launch: TabNews and r/brdev, then r/ClaudeCode and r/ClaudeAI, then Show HN, then Product Hunt and short videos.
- Guided first five minutes; ready-made projects to choose; "share my office" image; "this task used X% of your plan" and a daily summary.
- Money, within Anthropic's rules: GitHub Sponsors, paid setup for small businesses on their own computer and account, agent packs, a course. Paid ads only after Windows works and people come back.
