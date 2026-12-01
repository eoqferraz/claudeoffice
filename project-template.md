# {{PROJECT}}

## How to work here
Every item goes through the full flow: refine (`architect` or `planner`) > develop > test > fix what the tests caught >
review (`code-reviewer`, `security-reviewer`; `ux-ui-reviewer` when there is a screen) > fix what the reviewers caught.
Use the agents installed in `.claude/agents/`; if one is missing, say so and go on.

Only the Director decides: writing to production data, credentials, money, business rules, spending and anything irreversible.

## Shared machine
One heavy load at a time (test suite, build, migration), low explicit parallelism. Check `uptime` and `free -h` first.
