---
name: alt-plan-retro
description: "Compare an implementation plan with the code that was built, record the deviations, and propose the conventions, ADRs, and examples that would make the next plan match"
disable-model-invocation: true
---

An implementation plan from the `alt-design-implementation` skill describes a design before the code exists. The code often ends up different. Each difference shows something the planning agent did not know. This skill finds those differences and turns each lasting one into a rule that the next plan reads.

The user names the plan file. If no file is named, ask for the path and stop.

## 1. Find the deviations
Read the plan. Read the code that implements it: the diff of the current branch against the default branch, or the uncommitted changes when the skill runs right after the plan implementation.
Compare these parts:
- components: added, removed, or renamed components, and responsibilities that moved
- placement: the folders that components live in
- decisions in the "Decisions" section
- domain model changes
- API changes
- failure handling in "Failures"
- idempotent components in "Idempotency"
- constraints in "Data integrity"
- indexes in "Database query performance"

Do not compare class-level details that the plan did not describe.

Write each difference into the plan, in a `## Deviations from the plan` section at the end, with the columns Plan, Implementation, and Why. If the section already exists, add only the differences that are not there yet. If you do not know why the code differs, write "Unknown" and ask the user in the report.

## 2. Flag possible bugs
Where the code differs from the plan or from an ADR, check whether the plan was right and the code is wrong.

Report each one with the file and the scenario that fails. Do not change the code.

## 3. Find the cause of each deviation
Give each deviation one cause:
- **Missing convention.** The codebase had no written rule, so the planning agent guessed.
- **Unwritten decision.** The plan made a decision without asking the user. Example: what the webhook answers for an unknown event.
- **Wrong fact.** The plan stated something about an external system or the codebase that is not true.
- **Changed mind.** The user decided differently during the implementation. No rule is missing.

## 4. Propose the fixes
For each cause except "Changed mind", propose one change to the environment:
- a missing convention: a rule in the coding standards that `AGENTS.md` points to
- an unwritten decision that applies beyond this feature: an ADR
- a new term: an entry in the glossary
- a planning mistake that repeats: a change to the `alt-design-implementation` skill or its examples

Keep the skills free of project details. A rule that names this project's code, paths, or tools goes into the coding standards or `AGENTS.md`, not into a skill.

Write each proposal as a short diff. Wait for the user to approve each one before you write it.

## 5. Report
The deviations are in the plan, so do not list them. Report in this order, and leave out a part, with its heading, when it is empty:

```
Proposed environment changes
<each proposal as a short diff, from the one that would have prevented the most deviations to the least>

Possible bugs
<the file and the scenario that fails, one per bug>

Needs you
<one question per line: the reason of each "Unknown" deviation, and which proposals to write>
```
