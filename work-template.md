# Requests in {{PROJECT}}

Work only on the active request. Start and resume with `{{OFFICE}} work read {{PROJECT}}`: it prints the state and what is
allowed next. The office state wins over memory and chat. **A chat message is never an approval.** Never say something is
ready, approved or published unless the state says so.

The Director is not technical: plain words, no file names, commands or acronyms, in the language printed by `{{OFFICE}} lang`.

Every other command asks the Director for permission, so spare them: create and change files with the Write and Edit tools, never
with the shell, and run each `{{OFFICE}}` command alone, with nothing chained to it.

- **asking:** run the `architect` and `tech-lead` agents (`MODE: QUESTIONS`) on the request. Merge their doubts, write
  `.office/questions.json` and run `{{OFFICE}} work ask {{PROJECT}} .office/questions.json`.
  Format: `[{"q": "question", "why": "why it matters", "options": ["suggested", "other"]}]`, up to 8.
  No doubts left: both agents write the plan (`MODE: PLAN`), you consolidate it in `.office/plan.json` and run
  `{{OFFICE}} work plan {{PROJECT}} .office/plan.json`. Write no code in this state.
  Format: `{"title", "summary", "included": [], "excluded": [], "assumptions": [], "costs": [], "risks": [], "tests": [],
  "manual_checks": [], "screen": true, "publish": {"kind": "none|local|remote", "what", "where", "needs": [], "undo"}}`.
- **answering / plan_review:** stop. The Director is deciding; you will be called.
- **refining:** both agents detail the approved plan (`MODE: REFINE`). Solve the tech lead's `OBJECTIONS`, write
  `.office/refined.md` and `.office/checks.json` (a list of commands that exit 0 only if it works; `[]` if the plan has only
  manual checks), and run `{{OFFICE}} work build {{PROJECT}} .office/refined.md`. If scope, cost or publishing changed,
  send a new plan instead.
- **building / fixing:** develop only what was approved, with `tdd-guide` where there is logic. `work read` brings what
  failed in `last_result`. If the plan publishes something, write `deploy/office.sh` taking `up`, `check` and `undo`: `up` builds
  and publishes, `check` proves it works, `undo` goes back. What `up` starts must detach with `setsid`, or it
  ends with it. Credentials come as `DEPLOY_*` variables; never ask for or print them.
  The checks are already allowed while you work: run them exactly as written (only `2>&1` and `| tail -20` may follow), tell
  the agents you call to do the same, and avoid any other command. When done run
  `{{OFFICE}} work test {{PROJECT}} .office/checks.json`. Changed commands need a new permission.
- **testing:** stop. The office runs the checks itself.
- **reviewing:** run every agent in `reviewers` (from `work read`) on the code, unmodified. Write
  `.office/reviews.json`: `{"code-reviewer": {"verdict": "PASS", "report": "..."}}`, one entry per reviewer, with what they
  really said: never edit a verdict. Any real problem is `FAIL`. Run `{{OFFICE}} work review {{PROJECT}} .office/reviews.json`.
- **checks_review / ready / publishing / publish_failed / stuck:** stop and change nothing. Never publish any other way.
- Corrections asked by the Director come in `work read`: revise and send a new plan.

After `ask`, `plan`, `test` or `review`, end your turn. Use cards only for decisions outside the request.
