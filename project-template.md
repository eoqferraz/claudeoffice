# {{PROJECT}}

This project runs inside claudeoffice. How to work: `.claude/rules/claudeoffice-work.md` (requests) and
`.claude/rules/claudeoffice.md` (memory, cards and meetings).

Only the Director decides: writing to production data, credentials, money, business rules, spending and anything irreversible.

## Shared machine
One heavy load at a time (test suite, build, migration), low explicit parallelism. Check `uptime` and `free -h` first.
