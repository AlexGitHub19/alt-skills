---
name: alt-code-review
description: "Review uncommitted changes for bugs, against this repo's coding standards, and against the implementation plan"
disable-model-invocation: true
---

## 1. Collect the changes
Review the uncommitted changes only: staged changes, unstaged changes, and new files not yet added to git.
Skip generated files.
If there are none, tell the user there is nothing to review and stop.

## 2. Find the plan
The caller names the plan file. If no file is named, ask the user for it.
If there is no plan, skip the Plan axis and say so in the report.

## 3. Collect the standards
Standards sources:
- The coding standards and conventions that `AGENTS.md` points to, for each part of the repository that the changes touch.
- The glossary that `AGENTS.md` points to, for the names of domain terms.

Code smells:
- **Mysterious Name**: a function, variable, or type whose name doesn't reveal what it does or holds. → rename it; if no honest name fits, rethink the design.
- **Duplicated Code**: the same logic shape appears in more than one hunk or file in the change. → extract the shared shape, call it from both.
- **Feature Envy**: a method that reaches into another object's data more than its own. → move the method onto the data it envies.
- **Data Clumps**: the same few fields or params keep travelling together. → bundle them into one type, pass that.
- **Repeated Switches**: the same `switch`/`if`-cascade on the same type recurs across the change. → replace with polymorphism, or one map both sites share.
- **Shotgun Surgery**: one logical change forces scattered edits across many files in the diff. → gather what changes together into one module.
- **Divergent Change**: one file or module is edited for several unrelated reasons. → split so each module changes for one reason.
- **Middle Man**: a class or function that mostly just delegates onward. → cut it, call the real target directly.

## 4. Review
Review the uncommitted changes on seven axes:
- **Correctness**: does the code have bugs?
- **Standards**: does the code follow this repo's coding standards?
- **Plan**: does the code do what the implementation plan describes?
- **Consistency**: does the code follow the undocumented conventions the codebase already uses?
- **Performance**: is the code fast as the data grows, in the database, the backend, and the frontend?
- **Logs**: can the changed flows be troubleshot in production from their logs, without noise?
- **No comments**: do the changes add comments to the code?

Run each axis in its own sub-agent, so the findings of one axis do not influence the other. Start all sub-agents in parallel. Each sub-agent returns a list of findings. It does not validate them; you do that in step 5.

Give every sub-agent the scope from step 1, the plan path, the review rules and severities below, and its brief.

Review rules:
- Read whole changed files, not only the changed lines.
- An empty report is a valid and good result. Do not report something to have something to report.
- Do not report:
  - code the changes did not touch;
  - anything a linter, formatter, or compiler catches;
  - generic concerns without a concrete problem, such as 'lacks tests' or 'could be more secure';
  - problems already handled elsewhere, such as in middleware, a validator, or the framework;
  - style preferences that no documented rule backs;
  - a pattern the codebase uses the same way elsewhere. Search for similar code before you report it.
- The plan's `Decisions` section and the components and structure it requires are approved by the user. They are not findings.
- The `Deviations from the plan` section is written by the implementing agent, not approved by the user. Do not report a difference that a row records, unless the row changes a decision, behavior, the domain model, the API, or failure handling. Report such a row as a `Question`.
- The plan's `Implementation notes` guide the implementation, but the user did not review them. Code that differs from a note is a `Question`, unless it also breaks a decision.
- Each finding has a severity, `file:line`, what is wrong, the evidence, and the fix. Keep the whole list under 400 words.

Severities:
- **Must fix**: breaks behavior, loses or exposes data, or leaves out or changes what the plan describes.
- **Should fix**: a bug in an edge case, missing error handling, or a broken rule of a documented standard.
- **Consider**: a code smell or another judgement call.
- **Question**: needs knowledge that only the user has, such as behavior that the plan does not describe.

Briefs:
- **Correctness**: "Find bugs: wrong logic, unhandled failure paths, empty or missing input, concurrency and repeated calls, authorization, and data loss. For every deleted or replaced line, name the behavior it enforced and check that the new code keeps it. The evidence is the concrete trigger: the input or the sequence of steps that reaches the bug, and the wrong result. If you cannot describe how the bug is reached, do not report it."

- **Standards**: the standards sources and the code smells from step 3, and the brief: "Report every place the changes break a documented standard, and any code smell. A documented standard overrides a smell. The evidence is the cited rule (file and rule) or, for a smell, the quoted code. Smells always have `Consider` severity."

- **Plan**: "Compare the components, placement, decisions, domain model changes, API changes, failure handling, the idempotent components in `Idempotency`, the constraints in `Data integrity`, and the indexes in `Database query performance`. Do not compare class-level details that the plan does not describe. Report what the plan describes that is missing, partial, or done differently, and behavior in the changes that the plan does not describe. The evidence is the quoted plan line."

- **Consistency**: the standards sources from step 3, and the brief: "Find places where the changes solve a problem the codebase already solves a different way: naming, file placement, error handling, logging, DTO and mapping shape, test structure, and existing helpers the changes re-implement. Search the closest similar code first: sibling features, the same layer, the same kind of file. Report only conventions that no standards source documents. The evidence is the changed code and at least two existing places that do it the other way (`file:line`). Pick the better of the two ways. When the existing way is better, the fix is to change the new code to match. When the new way is better, the fix is to update the existing places to the new way; list them. Every finding also proposes the winning way as a one-line rule for the matching coding standards file. Findings have `Consider` severity, or `Question` when the codebase itself is split or the fix updates existing code; for those, the user decides which way becomes the rule."

- **Performance**: "Find code that is slow, or that gets slower as the data grows: queries without a covering index, unbounded queries and lists, N+1 queries, and repeated work in loops or renders. Check that every added or changed query is covered by an index. The evidence is the slow code and the data growth that makes it slow. A missing index or an unbounded query is `Should fix`, the rest is `Consider`."

- **Logs**: the path of `${CLAUDE_SKILL_DIR}/../alt-code-review/logging.md`, and the brief: "Read the guide. Judge the logs of each changed flow together, with the logs of the flows it calls and is called from. Find a failure or a state change that leaves no trace, a failure logged without its cause or identifiers, a failure logged twice, a line that answers no troubleshooting question, a wrong level, and sensitive data in a log. The evidence is the question that the flow's logs cannot answer, or the noisy line and why it is noise. Sensitive data is `Must fix`, a failure without a trace is `Should fix`, the rest is `Consider`."

- **No comments**: "Report each comment that the changes add to the code, doc comments included. A reason that a tool requires, such as the reason on a disabled lint rule, is not a comment. The evidence is the quoted comment. Findings have `Must fix` severity, and the fix is to remove the comment."

## 5. Validate
Wait for the lists of all sub-agents. For each finding, read the code and answer:
1. Can the problem be traced in the code, or the cited rule or plan line be found?
2. Is it handled somewhere else?
3. For a Consistency finding: does the existing way dominate?

Then write the strongest case that the finding is not real. Drop the finding if the answer to 1 or 3 is no, the answer to 2 is yes, an existing index or constraint already covers a Performance finding, or that case wins. Lower a severity that is too high. Turn a Consistency finding into a `Question` when neither way dominates.
Do the validation silently; show only the report.

## 6. Report
Show the kept findings under `## Correctness`, `## Standards`, `## Plan`, `## Consistency`, `## Performance`, `## Logs`, and `## No comments`, ordered by severity within each axis. Keep each axis in its own section. Write "No findings" under an axis with none.

After the axes, list under `## Proposed standards` the rule proposed by each kept Consistency finding, grouped by the target coding standards file. Leave the section out when there are none.

Format each finding as:
```
- **Must fix** `path/to/File.java:42` What is wrong.
  Evidence: the trigger, the cited rule, or the quoted plan line.
  Fix: what to change.
```
