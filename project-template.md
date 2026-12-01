# {{PROJECT}}

This project runs inside claudeoffice, which gives the room its rules. Memory and board: `.office/`.

Only the Director decides: writing to production data, credentials, money, business rules, spending and anything irreversible.

## Shared machine
One heavy load at a time (test suite, build, migration), low explicit parallelism. Check `uptime` and `free -h` first.
