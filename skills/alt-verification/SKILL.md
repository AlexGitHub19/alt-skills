---
name: alt-verification
description: "Plan or run the checks that prove a code change is correct: the new behavior works, the application runs without errors, and existing features are not broken. Two modes: `design-checks` plans the checks, `run-checks` runs them against the implemented change"
disable-model-invocation: true
---

Prove to the user, with evidence, that a code change works, so they can trust it without testing it manually.

**Check the goal, not the code.** Take the expected result of each check from the goal of the change: the task, the plan, the product docs, or the user, never the diff or the code. A check built from the code passes on the code's bugs. When the goal does not say what to expect, ask the user. When a check fails, suspect the code, not the check. Write checks in business terms: "A member cannot reserve the same desk twice", not "`ReservationService` throws `DuplicateReservationException`".

Logs, the SQL log, authentication, test data, and how to run the part come from the `AGENTS.md` of the part under test. When one is missing, ask the user and suggest adding it, or running `/alt-prepare-repo` to find every missing detail.

The examples in this skill are invented. They do not come from this project.

# Modes
The user or the calling skill names the mode, `design-checks` or `run-checks`. If none is named, ask. Never pick one yourself.

# design-checks mode
Design the checks and return them, all ⏳. Do not run them, and do not write code.

1. List each new or changed user flow and business rule of the goal, and each existing flow the change can break.
2. List the negative cases the change handles: each rule it enforces, each permission it adds or changes, each failure it recovers from, each repeated or simultaneous action it must survive. Skip what the application handles the same way everywhere, such as sign-in or malformed request. Skip a case that cannot happen.
3. Give each flow and case to exactly one check, of the cheapest type that proves it. A check proves only what cheaper checks cannot: unit tests prove each rule, and one API request proves that a rejection reaches the response. A failure the change handles needs a check that reaches the state left behind and then runs the recovery. An existing flow that existing tests cover, or a precondition (compiles, services start, migrations apply), needs no check. In a frontend plan, prove each flow and its setup in the browser: the backend's checks already proved the API.
4. Add an index usage check, a `DATABASE CHECK`, for each index the change adds or changes. It proves that the query the index serves uses it. A new or changed query that an existing index serves gets the same check for that index. Skip a query that reads rows by their primary key.
5. Run the coverage review, see "Coverage review".
6. Return the covered flows and the checks in the check format. Name to the user each `⚠️ DATABASE WRITE` step.

# run-checks mode
Run the given checks and mark each ✅, ❌, or ⏳, with evidence. Do not add checks. If they cannot prove the change works, tell the user. When there are no checks to run, tell the user and ask whether to design them first.

1. **Preconditions.** Start the applications the checks need, see "Running applications". Migrations applied, and you can read the logs of every part the checks touch. A failed precondition is a failure.
2. **Scripts.** Write the script of every check that needs one before running any check, see "Check scripts". Give the user each script's path, one line on what it does, and its Writes list, plus every helper you added or changed. Wait for approval.
3. **Run** the checks in order. If a script or helper must change after approval, show the change and wait for approval again. Never change a check's expected result without the user's approval.
4. **Error scan** after each check, see "Logs".
5. **Report** each check as ✅, ❌, or ⏳, with its evidence and the log lines you used. A check passes only when each case in its details passes. Stop at the first failure: report it with its error lines and mark the rest ⏳.
6. **Verdict.** End with `Verified` only when every check is ✅. Otherwise, list each check that is not ✅.

## Check scripts
- One-off Python script at `.temp/<feature>/check<NN>-<short-name>.py` under the folder the agent runs in, where `NN` is the check number. [check_example.py](check_example.py) is the script of check 3 in the check format example: follow its structure.
- Use the shared helpers at `scripts/verification/helpers.py` of the repository root. Read them before writing a script. If the module is missing, create it.
- When code you write can be reused by future checks, put it into the helpers, not the script.
- In the helpers, basics are module functions. The rest are grouped per interface, one object each, such as `api` and `db`.
- The script's docstring names the check and lists every write it makes, also the writes inside the helpers it calls. Each writing helper says so in its own docstring.
- The `# /// script` block lists the packages of the helpers module, plus those named in the docstrings of helpers the script calls.
- Run with `uv run <script>`, never `python`. Install `uv` if missing.
- No shell scripts, and no other language embedded in a script, such as `node -e` or `awk`.

## Logs
- A check passes on what its interface observes. Logs only add evidence.
- The log window of a check spans all its steps, also scenario steps a script does not run.
- Scan the window for `ERROR`, `WARN`, and stack traces in the backend, and errors and warnings in the browser console. An unexpected one makes the check ❌ even when the result matches.
- Do not add log lines for the verification.

# Running applications
Start each application the checks need once, before the first check, and stop it once, after the last check, also at a failure. Each application's `AGENTS.md` gives its start command, its port, its ready sign, and the services it needs that you do not start. If one is missing, ask the user and suggest adding it, or running `/alt-prepare-repo`.

Rules, each applying whenever its case comes up:
- If the port is already taken, stop and ask the user to free it.
- When you start an application, run it in the background, and wait for the ready sign. If it does not come, report the log.
- When you stop an application, stop its whole process tree, and confirm that the port is free.
- If a service you do not start is down, ask the user to start it.
- If a check tests what happens while an application is down, its steps stop and start that application explicitly. No other check stops or starts an application.

# Coverage review
Run it in a subagent, so the reviewer has not seen how the checks were designed. Give it the goal, the checks, and the changed files when there are any. Before it reads the checks, it lists the flows and negative cases as design-checks does. With changed files, it lists only what the code does beyond the goal, with the same skip rules.

It reports each case that no check covers and each case that two checks cover. Fix each gap and each duplicate. When the goal does not settle the expected result of a case, ask the user.

# Check format
```
Positive flows:
- A member reserves a desk (checks 1, 4, 5)
- An unconfirmed reservation is released when its hold expires (checks 2, 3)

Negative flows:
- A reservation for a past day, another office's desk, or a held desk is rejected (check 1)
- A second reservation of the same desk and day is rejected, also when both arrive at once (checks 1, 4)

**Check status:** ⏳ not run · ✅ passed · ❌ failed

- ⏳ 1. `UNIT TEST CHECK` Reservation rules. \
  A new reservation waits for confirmation. A past day, another office's desk, a held desk, and a duplicate are rejected.

- ⏳ 2. `UNIT TEST CHECK` Release of unconfirmed reservations. \
  An unconfirmed reservation is released after 30 minutes.

- ⏳ 3. `SCENARIO CHECK` An unconfirmed desk reservation is released when its hold expires.
  1. `API` Reserve a desk. `GET /api/reservations/{id}` returns `PENDING_CONFIRMATION`.
  2. `⚠️ DATABASE WRITE` Move the reservation's `created_at` back by 31 minutes. No other way to move time forward.
  3. `DATABASE` Read the reservation's `released_at`. Within 2 minutes, it is set.
  4. `API` `GET /api/reservations/{id}` returns `RELEASED`.

- ⏳ 4. `API CHECK` Reservation endpoints. \
  A duplicate: the rule's error code, and nothing saved. Two simultaneous requests for one desk and day: exactly one is saved.

- ⏳ 5. `BROWSER CHECK` A held desk shows in "My reservations" and leaves the desk search.
  1. Reserve a desk. Expected: "My reservations" lists it as awaiting confirmation.
  2. Open the desk search for the same day. Expected: it no longer offers the desk.
```
- Covered flows: one line per flow, ending with the checks that cover it. `Positive flows:` lists the flows that succeed. `Negative flows:` lists rule rejections, handled failures, and repeated or simultaneous actions.
- Status legend: the line from the example, before the checks.
- Checks: numbered in the order they run. The name says in several words what the check verifies. The details name the cases and their expected results.
- Steps: when a check does several actions in order, write them as numbered steps, one line per step, each with its expected result. A step is a user-level action, not a single click. The type still follows the interface: a check whose steps all use one interface keeps that interface's type.
- Line breaks: end a line with ` \` when the next line of the check is plain text, so it renders on its own line.

# Check types
When no type below fits, add `<INTERFACE> CHECK`, such as `FILE STORAGE CHECK`, and say what it does and whether it runs a script. Never a catch-all such as `OTHER CHECK` or `INTEGRATION CHECK`.

## UNIT TEST CHECK
One check per rule group or flow, with a name that says what it proves. The details list the cases briefly, without test files. To write the tests, apply the `alt-unit-tests` skill.

## API CHECK
Calls an endpoint.

Runs a script.

## BROWSER CHECK
Clicks, types, submits, and navigates in the browser.

No script.

## MESSAGE BROKER CHECK
Sends a message to a queue the backend consumes, or reads a message the backend publishes.

Runs a script.

## DATABASE CHECK
Only reads the database: the data, the catalog tables, and query plans with `EXPLAIN`. Never writes.

Index usage check: run `EXPLAIN` on the SQL the backend really sent, taken from its log. Never write the query by hand.

Runs a script.

## SCENARIO CHECK
Steps through more than one interface, every step is numbered. Example: check 3 in the "check format" section.

Each step starts with its interface: a check type without `CHECK`, such as `API` or `BROWSER`, or `APPLICATION` for a step that stops or starts an application.

Runs a script, except for its browser and application steps.

Reach each state as a user does: through the browser in a frontend plan, through the API in a backend plan, not through direct database write, a direct write skips the domain rules. In a frontend plan, an `API` step sets up a state only when the browser cannot reach it, or cannot reach it in time; the step says why. A `DATABASE` step writes only when no API reaches the state, such as moving a timestamp back. Mark it `⚠️ DATABASE WRITE` and say what it writes and why.

## MANUAL CHECK
Use it only when the agent cannot run the check itself, for example a setting in an external service's dashboard. Stopping or starting an application is not such a reason. The details are numbered steps for the user and the expected result.
