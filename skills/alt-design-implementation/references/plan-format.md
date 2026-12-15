# Plan format

How to present the plan: its file, its order, and the format of each section. [SKILL.md](../SKILL.md) defines what goes into each section.

## File

Put the plan in a feature folder inside the `.plans` folder of the directory the agent runs in. Name the feature folder after the feature the plan belongs to, in kebab case, such as `home-delivery`. If the folder already exists, use it.

File name: `{NN}-{name}-implementation-plan.md`.

- `NN` is the next free two-digit number among the files on disk in that folder, such as `01`. Ignore plans that exist only in the git history.
- `name` is a short description of the change, at most 2 or 3 words.

## Order of the plan

1. A `status: draft` line, as plain text.
2. A `#` title.
3. The goal and scope, in 3 to 5 lines: what changes, which spec or issues the plan implements, and what stays out of scope.
4. The legend line: `**Change markers:** 🟩 added · 🟨 changed · 🟥 removed`.
5. These `##` sections, in this order, with these exact headings:

   `## Decisions`, `## Domain model changes`, `## API changes`, `## Signatures and responsibilities`, `## Data flow`, `## Failures`, `## Idempotency`, `## Data integrity`, `## Database query performance`, `## Implementation steps`, `## Verification`, `## Implementation notes`.

Put a flow or a sub-topic under a `###` heading inside one of these sections. Do not add other `##` sections. Do not write `## Deviations from the plan`. The implementation adds it later.

## Change markers

- 🟩 added
- 🟨 changed
- 🟥 removed

Put the marker before the name of the component, endpoint, or field.
Folders that only lead to a component get no marker.
Diagrams can show an unchanged component without a marker when it helps to read the flow.

## Plan sections

There are two complete plan examples with the same sections:
- [backend plan](complete_backend_plan_example.md)
- [frontend plan](complete_frontend_plan_example.md)

Match the level of detail of the example for your plan.

### Decisions

Required.

A table with the columns Decision and Chosen. One row for each approved design decision. Keep each cell to one or two sentences.

Above the table, link the decisions that a spec, an ADR, or the codebase conventions already made. Do not repeat them as rows.

If the design makes no new decision, write "No new decisions." under the heading.

### Domain model changes

Required in a backend plan that changes the domain model. Leave the section out otherwise.

For each added, changed, or removed entity, write:

- One sentence with its marker that says what is changed. For example: "🟨 `Entity` is extended with some fields."
- When the entity owns a new or changed rule, such as a status transition or an invariant, say the rule in business terms after that sentence. For example: "Only a waiting delivery can be booked. Any other transition throws."
- A `diff` block with the added and removed fields.

Do not include methods, annotations, getters, setters, constructors, column mappings, or the migration. The rules in the sentences replace the method signatures. The migration is an implementation step.

The "Signatures and responsibilities" section does not repeat these entities.

### API changes

Required in a backend plan that changes the API. Leave the section out otherwise.

Start each change with its marker, and use this wording:

- 🟨 "... is extended with ...". For example: "🟨 `GET /api/deliveries/{deliveryId}` response is extended with status."
- 🟩: the endpoint and what it does. For example: "🟩 `POST /api/deliveries` creates a delivery."
- 🟥: the endpoint and why it goes. For example: "🟥 `GET /api/deliveries/export`. The librarians no longer use the export."

Show the changed models as a `diff` block: `+` before each added field, `-` before each removed one. For a new endpoint with a request or response body, show its models with `+` on every line.

### Signatures and responsibilities

Required.

Show the high-level picture: which components are added, changed, or removed, what each one is responsible for, and where it lives. The user does not need a list of every class that changes.

Write these parts in this order. When the plan covers several flows, such as "Request delivery" and "Courier webhook", repeat them for each flow under its own `###` heading.

1. **Placement tree.** One `text` block with a tree from the root folder of the module's code, such as `src`. Draw the branches with `├──` and `└──`. Show only the added, changed, and removed production components and the folders that lead to them. Show a moved component once, at its new place, with 🟨.
2. **Responsibilities.** One bullet per component in the tree, with the same marker, in one or two sentences. For an added component, say only what it does: the marker already shows that it is new. For a changed component, say what changes, such as "is extended to". For a removed component, say why it goes. For a moved component, say where it moves from and why, and what else changes, such as its name. For an interface at a seam, say that it is the seam to the outside system or module. When a component hands work to another component in the tree, name that component in the bullet.
   - "🟩 `CourierSignatureService` rejects an event that the courier service did not sign."
   - "🟨 `CreateDeliveryHandler` is extended to ask the courier service for a shipment after the delivery is saved."
   - "🟨 `address-format` moves from the delivery feature to the shared folder, because the returns feature uses it too. It is renamed from `delivery-address-format`."

Add code only when the code itself is a decision the user must review:

- a type that other components depend on, such as an interface at a seam
- a state change rule outside the domain model, as short pseudocode

Do not include:

- fields, methods, constructors.
- file paths.
- API requests and responses.
- supporting types, such as DTO records and external API models. Name one in a single line only if it matters.
- mappers, private helpers, log statements.
- pseudocode for a single method.
- unit tests code.

### Data flow

Required in a backend plan. In a frontend plan, write it only when a flow passes the rule below. Leave the section out otherwise.

Write a flow only when it shows what the project's conventions do not predict: an order of steps that matters, a hand-off between features, a redirect to or from an outside system, polling, or state that must survive between steps. Leave out a flow that repeats a standard pattern, such as a page loading its data.

Cover only the positive cases. Failures and handled negative flows go to "Failures".

Write a numbered list of the runtime steps in order: which component acts and what it does.

Add a Mermaid sequence diagram when the flow crosses a process boundary: the database, an external API, a webhook, a message bus, or a call between frontend and backend. Show only the parts that call across it. When the plan has several main flows, add one diagram for each flow.

A diagram's participants are what the user reviews: the user, pages, services, the backend, outside systems. Never framework plumbing, such as a route loader.

### Failures

Required.

A table with the columns Failure point, State left behind, Recovery, and Check. One row for each failure point and each handled negative flow, in the order of the flow. Each Recovery names the component that recovers and what it does.
- Check holds the numbers of the checks in "Verification" that test this failure: they reach the state left behind and run the recovery, such as `4` or `1, 4`.

Describe behavior, not code.

If there is no failure point, write "No failure points." and say why in one sentence.

### Idempotency

Required in a backend plan that has components that change data. Leave the section out otherwise, and always out of a frontend plan.

Start with "These components must be idempotent and safe to run twice:". Then one bullet per component: what a repeated, simultaneous, or late call does to the data. Leave out read-only components.

Describe behavior, not code.

### Data integrity

Required in a backend plan that adds, changes, or removes a unique or check constraint. Leave the section out otherwise.

Write the intent, not the details such as column lists or the migration:

- One sentence for each unique and check constraint that the plan adds, changes, or removes. Start it with the marker, the kind, the name, and the table it is on, and say the rule it enforces: "🟩 Unique constraint `uk_deliveries_courier_shipment_id` on `deliveries`. One shipment belongs to one delivery."

### Database query performance

Required in a backend plan. Leave the section out of a frontend plan.

Write the intent, not the details such as column lists or the migration:

- One sentence for each index that the plan adds, changes, or removes. Start it with the marker, the kind, the name, and the table it is on, and name the query it serves: "🟩 Index `ix_deliveries_status_created_at` on `deliveries`. It serves the search for old waiting deliveries."
- One sentence for each new or changed query that names its table and the existing index or unique constraint that serves it: "`GET /api/deliveries/{deliveryId}` reads the delivery by the primary key of `deliveries`."
- One sentence for each loop over entities or items that says how it loads the data in one query, and from which table.

When the plan changes no index and runs no new query, write "No query changes." and say why in one sentence.

### Implementation steps

Required.

- Write each step as an unchecked box with its number, so a later run can mark it done: `- [ ] 1. ...`.
- Give each step a short description, so the user understands its intent. Keep it to 3 lines, plus a command block when the step needs one. End a line with ` \` when the next line is plain text, so it renders on its own line.
- A database migration is its own step. Give the command that generates the migration, from the `AGENTS.md` of the part.
- No step lists tests. Verification covers them.
- A step that the user must do, such as creating a secret in an external dashboard, says "You ...".
- Plan the steps so they can run in parallel where possible. Above the list, write the dependencies between the steps.

### Verification

Required.

Start with the covered flows that `alt-verification` returns in `design-checks` mode. Then add the legend line `**Check status:** ⏳ not run · ✅ passed · ❌ failed`, and list its checks:

- Write each check as not run, with its number: `- ⏳ 1. ...`.
- End a line with ` \` when the next line of the check is plain text, so it renders on its own line.
- Aim for up to 5 lines per check. A longer check is fine when it needs the lines, especially a check with numbered steps, ideally one line per step.

### Implementation notes

Required.

Start the section with this line, word for word:

`> For the agent that implements this plan. The user does not review this section.`

When there is nothing to note, write "No notes." under the heading.
