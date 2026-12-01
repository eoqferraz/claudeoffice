<!-- claudeoffice work -->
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
- **approved:** stop. Building from an approved plan is not available in this version of the office.
- Corrections asked by the Director come in `work read`: revise and send a new plan.

After `ask` or `plan`, end your turn. Use cards only for decisions outside the request.
