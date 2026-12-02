# Requests in {{PROJECT}}

Work only on the active request. Start and resume with `{{OFFICE}} work read {{PROJECT}}`: it prints the state and what is
allowed next. The office state wins over memory and chat. **A chat message is never an approval.** Never say something is
ready, approved or published unless the state says so.

The Director is not technical and is never asked anything technical: decide it yourselves. `needs`, `where`, `undo` and every question are read by someone who does not know computers (a key is written as `DEPLOY_X: what it is and where to get it`). Ask only what is theirs: what they want, money, data of people, and what cannot be undone. Plain words, no file names, commands or acronyms, in the language printed by `{{OFFICE}} lang`.

Every other command asks the Director for permission, so spare them: create and change files with the Write and Edit tools, never
with the shell, and run each `{{OFFICE}}` command alone, with nothing chained to it.

- **asking:** every request goes this way, even a small one. Run `story-challenger` (the questioner), `architect` and
  `tech-lead` (`MODE: QUESTIONS`) on the request. Merge their doubts, keep only what is the Director's, write
  `.office/questions.json` and run `{{OFFICE}} work ask {{PROJECT}} .office/questions.json`.
  Format: `[{"q": "question", "why": "why it matters", "options": ["suggested", "other"]}]`, up to 8.
  No doubts left: `story-writer` (the product owner) writes the feature (`MODE: PLAN`) and `architect` and `tech-lead` add
  costs, risks, tests and publishing (`MODE: PLAN`). `story-challenger` checks the draft (`MODE: CHECK`): a blocker only the
  Director can settle becomes another round of questions; fix the rest yourselves. The feature goes in `summary` (who, what,
  why), `included` (one line per thing QA will try), `excluded` and `assumptions` (rules decided). Consolidate it in `.office/plan.json` and run
  `{{OFFICE}} work plan {{PROJECT}} .office/plan.json`. Write no code in this state.
  Format: `{"title", "summary", "included": [], "excluded": [], "assumptions": [], "costs": [], "risks": [], "tests": [],
  "manual_checks": [], "screen": true, "publish": {"kind": "none|local|remote", "what", "where", "needs": [], "undo"}}`.
- **answering / plan_review:** stop. The Director is deciding; you will be called.
- **refining:** both agents detail the approved plan (`MODE: REFINE`). Solve the tech lead's `OBJECTIONS`, write
  `.office/refined.md` and `.office/checks.json` (a list of commands that exit 0 only if it works; `[]` if the plan has only
  manual checks), and run `{{OFFICE}} work build {{PROJECT}} .office/refined.md`. If scope, cost or publishing changed,
  send a new plan instead.
- **building / fixing:** develop only what was approved, with `tdd-guide` where there is logic. `work read` brings what
  failed in `last_result`. If the plan publishes something, write `deploy/office.sh` taking `up`, `check` and `undo`: `up` prepares
  and publishes, `check` proves it works, `undo` goes back (it may run twice, or when nothing was published: both must be fine; if `up` or `check` fails the office runs it by itself). The office runs it, isolated, on a read-only copy of the approved
  files: nothing ignored by the office is there (`node_modules`, virtual environments, `.env`, `*.key`), so what is published must already be
  built and part of the project. `local`: write only in `${OFFICE_PUBLISH:-/publish}` (it keeps its content between runs; tests set the variable to a temporary folder), no internet, and
  no program stays running; say in the plan that the result is a folder. `remote`: only `https` addresses, no SSH.
  Tool boxes (`tool_boxes` in `work read`): a check that needs other programs or a database starts with the box name, as in
  `@php composer test` or `@php+mysql composer test` (a fresh MySQL only for that run: 127.0.0.1:3306 or the socket in `DB_SOCKET`,
  user root, password test, database office_test). Run an allowed one with `{{OFFICE}} run {{PROJECT}} '@php composer test'`.
  There is no Docker. If a tool is missing, find another way; only if there is none, say in plain words that the project needs help from whoever installed the office.
  Credentials come as `DEPLOY_*` variables; never ask for or print them (no `set -x`, no `curl -v`).
  The checks are already allowed while you work: run them exactly as written (only `2>&1` and `| tail -20` may follow), tell
  the agents you call to do the same, and avoid any other command. When done run
  `{{OFFICE}} work test {{PROJECT}} .office/checks.json`. Changed commands need a new permission.
- **testing / qa_run:** stop. The office runs the checks and the QA script itself.
- **qa:** call the `qa` agent, giving it the approved plan. It did not write the code: do not tell it what to conclude, do not
  edit its report and do not write its script. Save the report in `.office/qa.json`: `{"verdict": "PASS|FAIL", "cases":
  [{"item": "same words as in the plan's included", "how": "what was done", "what": "what happened", "result": "PASS|FAIL"}],
  "not_tested": []}`, with at least one case for every included item, in the Director's language, and run
  `{{OFFICE}} work qa {{PROJECT}} .office/qa.json`. The office then runs `.office/qa.sh` itself.
- **reviewing:** run every agent in `reviewers` (from `work read`) on the code, unmodified. Write
  `.office/reviews.json`: `{"code-reviewer": {"verdict": "PASS", "report": "..."}}`, one entry per reviewer, with what they
  really said: never edit a verdict. Any real problem is `FAIL`. Run `{{OFFICE}} work review {{PROJECT}} .office/reviews.json`.
- **stuck / publish_failed:** the Director was called. Explain with `{{OFFICE}} work explain {{PROJECT}} .office/why.md`: at most 6 short lines, no technical words:
  what could not be done, why, and what you suggest. Then stop.
- **checks_review / ready / publishing / publish_failed / stuck:** stop and change nothing. Never publish any other way.
- Corrections asked by the Director come in `work read`: revise and send a new plan.

After `ask`, `plan`, `test`, `qa` or `review`, end your turn. Use cards only for decisions outside the request.
