# My custom skills which I use in everyday software development

Currently skills are focused on single workflow - design and implement code change. It can be new feature, refactoring, optimization.

There are 6 skills currently, but you should use only 2 of them explicitly:
- `alt-design-implementation` - to create implementation plan.
- `alt-implement-plan` - to implement that plan.

Other skills are invoked by these 2 skills internally.
One external skill is also used: [grilling](https://github.com/mattpocock/skills/blob/main/skills/productivity/grilling/SKILL.md).

Skills are Claude Code specific now.

## Get started

### Step 1. Copy the skills into your repository

Skills should be copied into `.claude/skills` folder of your repository in one of two ways.

**Option A: copy by hand.** Fits a single repository.

Copy everything from [`skills`](skills) folder into `.claude/skills` at the root of your repository. To update, copy them again.

**Option B: use the install script.** Fits several repositories, or skills that are updated often.

1. Clone this repository.
2. Create `install-targets.txt` in its root, and list a path to the root folder of each repository to copy the skills to, one per line. The file is gitignored on purpose. Example:
   ```text
   C:/Repositories/my-project
   ~/projects/another-project
   ```
3. Run:
   ```sh
   bash scripts/install-skills.sh
   ```

The script replaces the skills that already exist there and leaves other skills untouched. To update, pull this repository and run the script again.

### Step 2. Install the grilling skill

`alt-design-implementation` uses the external [grilling](https://github.com/mattpocock/skills/blob/main/skills/productivity/grilling/SKILL.md) skill. Install it into `.claude/skills` of your repository.

### Step 3. Prepare your repository

The skills take project details from `AGENTS.md` files: coding standards, commands, logs, test users, and more. See [What the project provides](#what-the-project-provides) for the full list.

Open Claude Code at the root of your repository, and run this prompt. It finds what is missing and proposes the text to add:

```text
Check that this repository is ready for the alt-* skills in .claude/skills.
Read the sections "What the project provides" and "What the skills create in the project" of
https://github.com/AlexGitHub19/alt-skills/blob/main/README.md.
For each item, tell me whether this repository has it, and where.
For each missing item, propose the text to add to the right AGENTS.md, based on the code.
Ask me for what the code does not show, such as test users or how to get a token.
Also check that .claude/skills/grilling exists, and that .plans and .temp are not in .gitignore.
Do not change any file until I approve.
```

## All skills

| Skill | Does | Reads |
| --- | --- | --- |
| `alt-design-implementation` | Designs a change and writes the implementation plan | `grilling`, `alt-verification` |
| `alt-implement-plan` | Implements a plan, reviews it, verifies it, and runs the retro. | `alt-code-review`, `alt-verification`, `alt-plan-retro` |
| `alt-verification` | Designs verification checks and runs them | `alt-unit-tests` |
| `alt-unit-tests` | Writes unit tests | |
| `alt-code-review` | Reviews uncommitted changes on different axes (correctness, consistency, code standards, etc.) | |
| `alt-plan-retro` | Compares a plan with the built code and proposes environment changes | |

## What the project provides

The skills find project details through `AGENTS.md` files. When `AGENTS.md` is missing, the skill suggests adding it.

### The root `AGENTS.md` should contain:

- **Parts** If repository is monorepo, describe existing parts such as a backend, frontend, infra, etc. Each part should contain its own `AGENTS.md`.
- **Coding standards** The coding standards of each part. The skills design code changes using them, and the retro adds rules to them.
- **Glossary** The file that defines the domain terms.
- **ADRs** The folder of the architecture decision records, when the project keeps them.

### The `AGENTS.md` of each part should contain:

- **Commands** The command that runs all unit tests. For a part with a database, the command that generates a migration.
- **Unit-test naming and location (optional)** The names of test classes, files, methods, builders, and the folders they live in. If not specified, `alt-unit-tests` will use default naming values in the skill. How tests are written comes from the skill.
- **Logs** Where the part writes its logs locally, and how to read them. For a part with a database, how to read the SQL it sends, such as a database statement log. The verification uses it to check index usage.
- **Authentication** How to call a protected endpoint, such as how to get a token for a test user.
- **Test data** The test users, and the reference data that checks may use.

## What the skills create in the project

- `.plans` - created implementation plans are placed there.
- `.temp` - one-off verification check scripts are placed there.
- `scripts/verification/helpers.py` - shared helpers for the verification check scripts.

`.plans` and `.temp` are not in `.gitignore` on purpose: git shows them as changes, so the user can review the plan and the check scripts. When the implementation is finished, the user removes both folders. `scripts/verification/helpers.py` stays, because future checks reuse it.

## Tools

- Claude Code. The skills use its `${CLAUDE_SKILL_DIR}` variable and its `disable-model-invocation` field. Another agent needs both replaced.
- Bash 3.2 or newer, for `alt-design-implementation/scripts/check-plan.sh` and `scripts/install-skills.sh`. macOS and Linux have it built in, and Git for Windows installs Git Bash. Keep the script free of Bash 4 features, because macOS ships Bash 3.2.
- Git, for the changes that `alt-code-review` and `alt-plan-retro` read.
- `uv`, for the check scripts. `alt-verification` installs it when it is missing.
- A browser automation tool, for browser checks.
- Mermaid, for the sequence diagrams in implementation plans. It needs nothing installed: a Markdown viewer renders it.

## Rules for changing the skills

- Keep the text short. Use the shortest wording that keeps the rule, and add explanations or examples only when they are needed. Separate lines per case are fine; tables that squeeze in multi-line rules are not.
- A skill never names a project's entities, statuses, endpoints, files, folders, paths, tools, or glossary terms.
- Examples are invented, from a domain unrelated to any project that uses the skills.
- Each skill picks its own example domain, so a skill can be read and changed without knowing the examples of the others. Different domains also show the agent that an example is a format to copy, not content. Files inside one skill that refer to each other share one scenario.
- Each skill says once that its examples are invented and do not come from the project, so the agent does not look for their names in the code or copy them.
- An external system in an example is named by its role, such as "the courier service" or `ICourierService`, never by an invented brand.
- A skill's text names no languages, frameworks, or libraries. Example code is written in some language, but the rules around it stay free of technology names. The agent learns the project's technologies from its code and its `AGENTS.md`. The tools a skill runs itself, such as Bash, `uv`, or Mermaid, are the exception: list them under "Tools".
- A project rule goes into the project's `AGENTS.md`, coding standards, or docs. The skill points to it.
- Write a path to a file of the set as `${CLAUDE_SKILL_DIR}/../<skill>/<path>`, also inside the skill's own folder. When one skill reads another's `SKILL.md` as a file, the variable stays unexpanded, and the agent fills in the folder of the skill it runs. The `../<skill>/` part keeps the path right from any skill folder.
- A skill may fix its own path, such as `.plans` or `scripts/verification/helpers.py`, when any project would adopt it. List each one under "What the skills create in the project".
- When a skill starts to need a new project detail, add it to "What the project provides".
