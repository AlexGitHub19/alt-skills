---
name: alt-design-implementation
description: "Design a change and create its implementation plan, before any code change"
disable-model-invocation: true
---

This skill produces an implementation plan that the user can review and trust: the future implementation will match it.

The examples in this skill are invented. They do not come from this project.

This skill's file defines what goes into each section of the plan. [plan-format.md](references/plan-format.md) defines how to present it in the plan.

Execute these six steps in order:
1. Agree on the goal and scope.
2. Design the change.
3. Agree on the design brief.
4. Design the verification.
5. Write the plan.
6. Check the plan.

Do not start the design before the user confirms the goal and scope in step 1. Do not write the plan file before the user approves the brief in step 3. The plan is not done until step 6 passes.

A change in both backend and frontend gets two plans, one for each. Steps 1 to 3 cover both plans: one goal and scope, one brief. Then run steps 4, 5, and 6 for the backend plan, and again for the frontend plan.

## Readers of the plan

The plan has two readers. Write each section for its reader.

- **The user** reviews every section except "Implementation notes". The user needs the high-level picture: components, their responsibilities, where they live, and the seams between them. No low level details.
- **The agent that implements the plan** later, in a fresh context, without this conversation, reads every section. It finds in "Implementation notes" what the conversation settled and the code does not show.

## Writing rules

Apply these rules to everything the user reads: the brief, the questions, and the plan.

- Cut every word that does no work. "In order to" is "to".
- Use the short, everyday word: "use", not "utilize".
- Say who does what: "`SomeEventHandler` routes the event", not "the event is routed".
- Use the present tense for behavior: "the handler books the delivery", never "should book".
- Call each thing by one name, from the glossary and the code.
- Leave every implementation choice and low-level detail out of what the user reviews: no method, constant, log key, or query text. The exceptions are the domain model diffs, the API models, and an interface at a seam. A detail that matters to the implementation, such as a header, a status code, or a file, goes into "Implementation notes" (see [Collect the implementation notes](#collect-the-implementation-notes)).
- Name a component and say what it does: "a delete that removes a booking only if it is still unpaid", not `deleteByIdsAndStatus(ids, status)`.
- Make every "it", "they", and "this" point at one obvious thing. Repeat the noun when in doubt.
- Be specific: "a repeated event leaves the delivery `BOOKED`", not "duplicates are handled".
- One thought per sentence.
- Use the fixed headings and the bullet templates from [plan-format.md](references/plan-format.md) word for word.

## 1. Agree on the goal and scope

### Read the input

Read the spec, issue, or plan that the user names, and the files it links. When the user names none, use the current conversation as input.

Do not read earlier implementation plans, also not in the git history, unless the user names one as the input. They can be stale or differ from the code. Design from the spec and the current code.

### Grill the goal and scope

Read `${CLAUDE_SKILL_DIR}/../grilling/SKILL.md` and run its full session on the goal and scope of the change: what the change does, for whom, what it leaves out, and how it behaves in edge cases that a user or an outside system can observe. Leave design questions, such as components, seams, and storage, to step 2.

Before each round, list for yourself every edge case of the change that a user or an outside system can observe. Ask about each one whose behavior the input does not state.

Always walk the whole tree, also when the conversation seems to have settled the goal and scope. Skip only a question whose answer the input states.

### Get the go-ahead

When no question is left open, say that the grilling is done. Ask for approval to start the design. Stop and wait.
- Keep this message to at most two sentences. Do not restate the goal and scope that the user just agreed to; point to where they were settled.
- If the user asks more or changes the scope, continue the grilling.
- Start step 2 only after the user confirms. After that, the goal and scope are fixed. If the design shows that they must change, stop and ask the user.

## 2. Design the change

### Read the conventions

These conventions already decide much of the design. Read the ones that apply:
- The coding standards and conventions that `AGENTS.md` points to, for each part of the repository that the change touches, and the docs they link for the kind of change you design.
- The glossary that `AGENTS.md` points to. Use its terms. When a concept is not in it, check that you are not inventing a synonym for an existing term. Name a new concept as a decision.
- The ADRs that touch the area you change.

Follow the conventions for placement, seams, and error handling. A design that breaks a convention or an ADR records it as a decision, with the reason.
Check every component in the placement tree against the placement rules, the changed ones too, not only the added ones.

### Build a model of the code

Read the code of each subsystem that the change touches and that you have not explored in this conversation. Find out:
- the entry points: endpoints, routes, event and message handlers, scheduled jobs
- the runtime flow from the entry point to the database or the external system
- the domain model and the states that the change affects
- the existing seams and the modules that depend on them
- an existing feature that solves a similar problem. Follow its pattern. When the markup or logic the change needs is already copied in two places, plan a shared component and move the copies to it, instead of adding a new copy.
- when the change removes an integration, everything that belongs to it, also what never names it: test data, config values, docs

When the search spans many folders, use a read-only subagent and ask it for the findings above.

The built model is for you. Do not present it to the user. The brief in step 3 is what the user sees.

### Sketch the components

Sketch the components, their responsibilities, where they live, and how they hand work to each other. Sketch behaviors, not implementation.

When the change touches both backend and frontend, sketch one set of components for each.

### Place seams

A seam is the interface of a module. The rest of the application calls the interface, not the class behind it.

There are two kinds of seams:
- A seam to an outside system, such as `IMailService` in front of the API of an email provider.
- A seam to a module inside the application, such as `IFineCalculationService`, which other modules use.

```text
SomeRequestHandler ──▶ IMailService ──▶ MailService
                └─ the seam
```

Seams are mostly a backend concern. In a frontend, the API client is usually the seam to the backend. A frontend design rarely adds a new seam.

Treat each seam to an outside system as an outgoing call in the failure and idempotency checks below.

### Check failures

Find every failure that the design handles:
- each failure that can leave data inconsistent or lose state, and that needs code to recover
- each negative flow that the change handles on purpose, such as a failed read that leaves the page usable, or a rejection that the page recovers from

Leave out a failure that the application handles the same way everywhere, such as a generic error message with no other effect.

For each flow with more than one step outside one database transaction, such as a database write and an external call, list its steps in order. Then walk through every failure point:
- Before the first step.
- Between each two steps. Include the case where the outside system did the work but its answer was lost.
- After the last step and before the response. The work is done, but the caller does not know it.

For each failure point, write the state left behind, how the flow recovers. A recovery is code, such as an idempotency key, a repeated request that continues from the saved state, an outbox, a reconciliation job, or a cleanup. A database transaction must not stay open during an external call.

For each handled negative flow, write the state it leaves and what brings the user or the data back.

### Check idempotency

Walk through this checklist:
- Each incoming webhook or message. What happens when it arrives twice, out of order, or before the state it needs exists?
- Each outgoing call or message. Who repeats it, and what happens when the receiver gets it twice?
- Each request that the caller can send twice, or twice at the same time, such as after a lost response or a double click.
- Each scheduled or background job. What happens when it runs twice or two runs overlap?

Name each component that changes data and must be idempotent by design: safe to run twice, also at the same time. A read-only component is idempotent by nature; do not list it. In a backend design, these are write endpoints, message and webhook handlers, and jobs.

### Check data integrity

Find the constraints that each touched table already has, in the entities. Then walk through this checklist for every backend flow:
- Each rule that the code relies on, such as "one active loan per book copy". Enforce it with a database constraint, unique or check, unless another mechanism of the design already guarantees it, such as an optimistic lock. Name that mechanism.

Name each unique and check constraint that the design adds, changes, or removes, and the rule it enforces.

### Check database query performance

Find the indexes that each touched table already has, in the entities. Then walk through this checklist for every backend flow:
- Each new or changed query. Which columns does it filter, join, and sort by? Add or update an index when no existing index serves a query on a growing table.
- Each new index. Name the query that uses it.
- Each new delete. For every deleted row, the database checks each foreign key that references the table, by searching the referencing column. Add an index on each such column of a growing table, unless the database creates one for every foreign key on its own.
- Each loop over entities or items. Load the data in one query, not one query or one external call per item.

Name each index that the design adds, changes, or removes, and the query it serves.

### Verify facts

Check every fact that the design depends on before you show the brief.
- Check facts about the codebase in the code.
- Check facts about an external system in its documentation. Use the skill for that system when one exists.
- When the code and the documentation do not settle a fact, run an experiment: a small script, a test, or a call to a local or test environment. Delete what you created for it.
- When nothing can check a fact, ask the user to choose between the options, as a decision.

For example, "External API accepts an Idempotency header" is unchecked until you find it in the External API documentation or see it work in a call to its test environment.

Keep each checked fact and its source for the implementation notes.

### Make the decisions

A **design decision** passes one of these tests:
- changes what a user or an outside system observes, also on a failure or a race
- changes what is stored, or for how long
- changes an API, a message, or a configuration key
- adds a module or a seam, or changes module dependencies
- departs from the spec, an ADR, or the coding standards

Any other choice, such as a name, where code lives, or how a test proves the change, is an **implementation choice**. It gets no row in Decisions. When the conversation settled it, keep it for the implementation notes.

Write down each design decision that the spec, an ADR, or the conventions did not already make. Make it yourself, unless it:
- changes behavior that a user of the product can see
- is hard to reverse, such as a data model, a public API, or a migration
- adds a seam or a module dependency that the conventions do not call for
- breaks a convention or an ADR
- picks between options with real trade-offs

Ask the user about those decisions, in rounds, in the format of `${CLAUDE_SKILL_DIR}/../grilling/SKILL.md`. Do not ask again what step 1 settled. For a decision, give the alternatives and your recommended choice with its reason. When an answer changes the sketch, update it and ask the new questions it raises in the next round. Stop when each question has an answer.

### Collect the implementation notes

Through steps 1 to 3, keep everything from the conversation that the agent implementing the plan in a fresh context needs: the reason for each decision, the implementation choices that were settled, the facts you checked with their sources, the rejected approaches, the constraints the user stated, pointers to the code, and the details left to the implementation. When the code pushes against a decision, its reason tells whether a change keeps its intent.

## 3. Agree on the design brief

Show the user a short design brief in the reply, before any plan file exists. The user reviews the shape of the design here, while it is cheap to change.

The brief has these parts. Parts 2 to 5 use the formats from [plan-format.md](references/plan-format.md): "Decisions", the placement tree and the responsibilities from "Signatures and responsibilities", "Failures", and "Idempotency".
1. **Goal and scope**, in 3 to 5 lines, as agreed in step 1. When the change needs a backend and a frontend plan, say so.
2. **Decisions**: the table from the "Decisions" section, with the user's answers from step 2.
3. **Components**: the placement tree and the responsibilities. One tree for each plan.
4. **Failures**: the table without the Check column, because the checks are designed in step 4.
5. **Idempotency**: the list of idempotent components, when the plan has the section.

Leave out API models, code, data flow, implementation steps, verification, and implementation notes. They come in step 5.

### Get the approval

After the brief, stop and wait for the user's answer. Do not continue until the user approves the brief.
- If the user changes the design, update the brief and show it again.
- After approval, the decisions are fixed. If a later step shows that an approved decision cannot work, or needs a decision that is not in the brief, stop and ask the user. Do not change or add a decision in the plan without approval.

## 4. Design the verification

Read `${CLAUDE_SKILL_DIR}/../alt-verification/SKILL.md` and run it in `design-checks` mode. Give it the approved brief as the goal, and the queries and indexes from [Check database query performance](#check-database-query-performance). It returns the covered flows and the checks for the plan's "Verification" section.

## 5. Write the plan

The plan must match the approved brief: the same decisions, components, failures, and idempotent components.

Before you write, read [plan-format.md](references/plan-format.md) and the complete example it links for your plan. Follow them. Take the names, folders, and conventions from this project.

Write "Implementation notes" last, from the notes you collected and from the answers to the questions in steps 1 and 2.

Apply the [writing rules](#writing-rules).

## 6. Check the plan

### Run the script

Run:

```sh
bash "${CLAUDE_SKILL_DIR}/../alt-design-implementation/scripts/check-plan.sh" <plan file>
```

Fix every error it reports and run it again until it passes.

### Review what the script cannot check

Check the plan against every rule in [plan-format.md](references/plan-format.md).

Then check it against the brief and the conversation:
- The Decisions table has the same decisions as the approved brief, with the user's answers. No decision is new.
- The failures and the idempotent components are the same as in the approved brief.
- Each Decisions row passes one of the tests in [Make the decisions](#make-the-decisions). No row is an implementation choice.
- No implementation note passes a decision test. Such a note is a new decision: stop and ask the user.
- Each implementation choice that the conversation settled is in "Implementation notes".

Fix every check that fails.

### Present the plan

Give the user the path of each plan file and say that the script and the review checks passed. Do not paste the plan into the reply. The user reads the file.

When the user asks for changes to the plan, make them and run step 6 again.

Stop. Do not start the implementation.
