---
name: alt-implement-plan
description: "Implement a prepared implementation plan, then review and verify it"
disable-model-invocation: true
---

The user names the plan file. Implement that file. If no file is named, ask for the path and stop.

Do not commit. The user commits changes.

## Implementation notes
Before you write code, read the plan's "Implementation notes" section. It holds what the design conversation settled and the plan does not show: the reasons for the decisions, the implementation choices, the checked facts, the rejected approaches, and the pitfalls. Follow its choices, and do not retry its rejected approaches.

## Implementation steps
Start with the "Implementation steps" section.

Skip steps that are already marked `- [x]`. They were done in an earlier run.

When a step needs a running application, start it as "Running applications" in `${CLAUDE_SKILL_DIR}/../alt-verification/SKILL.md` says, and stop it as soon as the step is done.

The user can ask for confirmation after some step. In this case, stop after that step and wait until the user allows you to proceed.

### Parallel steps
The plan is designed to allow parallel execution of steps. If possible, run steps in parallel using subagents.

Do not run builds or tests in parallel subagents. Run them in the main agent after the parallel steps finish.

Give each subagent the plan path, its step number, the path of the logging guide from "Logs" below, the rule from "No comments" below, and the rule to read the plan's "Implementation notes" and the coding standards that `AGENTS.md` points to before it writes code. Tell it not to edit the plan. It returns the steps it finished and its deviations, in the Plan, Implementation, and Why columns below.

### Mark progress
Only the main agent updates the plan. When a step is done, change its `- [ ]` to `- [x]`, and write the deviations that the step reported.

### Logs
When you implement a user flow, add the logs that let someone troubleshoot it in production, following `${CLAUDE_SKILL_DIR}/../alt-code-review/logging.md`. Added logs are not deviations.

### No comments
Do not add comments to the code, doc comments included. Add a comment only when the user asks for it. Leave existing comments as they are.

A reason that a tool requires, such as the reason on a disabled lint rule, is not a comment for this rule.

## Deviations from the plan
The plan's intent is approved by the user: decisions, behavior, domain model, API, and failure handling. If one of them cannot work, stop and ask the user before you implement anything different.

Other differences are allowed when the code needs them, such as another component name, an extra helper, or a responsibility moved to another component. Record each one in the plan, in a `## Deviations from the plan` section at the end:

| Plan | Implementation | Why |
| --- | --- | --- |
| `SomeEventService` verifies and parses the event. | `SomeEventSignatureService` verifies, and `SomeEventParsingService` parses. | Each service has one responsibility and its own tests. |

Record only differences in components, placement, decisions, domain model changes, API changes, failure handling, idempotent components, constraints, and indexes. Do not record class-level details that the plan did not describe.

## Review
Once all implementation steps are done, read `${CLAUDE_SKILL_DIR}/../alt-code-review/SKILL.md` and run it for the plan.
Fix the `Must fix` and `Should fix` findings. If a fix would change an approved part of the plan, ask the user first.
Do not change the code for the `Consider` and `Question` findings. Report them at the stop before the verification.

### Check verification coverage
At the same time as the review's subagents, run the "coverage review" of `${CLAUDE_SKILL_DIR}/../alt-verification/SKILL.md` with the plan as the goal and the checks, and the changed files. Add the checks it asks for to the plan as ⏳, and update the covered flows.

## Stop before the verification
When the review fixes are done, stop. Do not start the verification yet, and do not write unit tests.

Tell the user that the implementation and the review are finished. The user read the plan before the implementation, so report only what the plan does not show, in short lines:
- the deviations recorded in the plan
- the review findings you fixed, one line each
- the `Consider` and `Question` findings that wait for the user, each with its proposed fix
- improvements to the skills, if you see any

Do not list the implementation steps or the checks you added.

Then wait until the user allows you to proceed. If the user asks for changes first, make them, record any new deviations, and wait again.

## Verify
When the user allows you to proceed, run the plan's `Verification` checks: read `${CLAUDE_SKILL_DIR}/../alt-verification/SKILL.md` and run it in `run-checks` mode. Run every check, including the ones already marked ✅ or ❌ by an earlier run, because later fixes can break a check that passed.

Mark each check in the plan:
- ✅ when the check passes.
- ❌ when the check fails. Under the check, add one line that starts with `Failed:` and says what failed.
- ⏳ stays on each check that did not run, because the run stopped at a failure.

Remove the `Failed:` line from a check that passes on a later run.

Then run the full test suite for each side the plan changes.

If a check or a test fails, do not fix it. Stop, and report the check or the test and what failed. The plan is not done, so do not start the retro.

When the verification ends, also at a failure, stop every process you started in this session, and confirm that none still runs.

## Retro
When every check and test passes, read `${CLAUDE_SKILL_DIR}/../alt-plan-retro/SKILL.md` and apply it to the plan. It proposes changes to the environment, so future implementations become more deterministic.

## Summary
The summary tells the user that the plan is done and what needs them. Do not report the checks, the tests, or the deviations: a plan with a failed check does not reach the summary, and the deviations are in the plan.

```
Plan done: <plan title>.

<the retro's report>
```

Add to the report's "Needs you" part, when they exist:
- a check whose expected result turned out wrong, with the proposed new text
- a problem the verification found outside the plan's scope

End "Needs you" with the question whether to archive the plan. When the user confirms, change the plan's first line to `status: implemented`.
