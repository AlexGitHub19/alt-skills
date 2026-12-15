---
name: alt-prepare-repo
description: "Check that the repository provides what the alt-* skills need, and propose what is missing"
disable-model-invocation: true
---

Check the root and each part of the repository against the requirements below. Do not run the project's commands.

For each missing item, propose text for the right `AGENTS.md`, based on the code. Ask the user for what the code does not show, such as test users or how to get an authentication token. For a secret, point to where it is kept, not to its value.

Change no file until the user approves.

## The root `AGENTS.md` should contain:

- **Parts**, in a monorepo: each part, such as a backend, frontend, or infra, and its folder. Each part has its own `AGENTS.md`.
- **Coding standards**: where the coding standards of each part are.
- **Glossary**: the file that defines the domain terms.
- **ADRs**, when the project keeps them: the folder of the architecture decision records.

## The `AGENTS.md` of each part should contain:

- **Commands**
  - the command that runs all unit tests
  - for a part with a database: the command that generates a migration
- **Unit-test naming and location**, optional: without it, `alt-unit-tests` uses its defaults
  - the names of test classes, files, methods, and builders
  - the folders that tests and builders live in
- **Logs**
  - where the part writes its logs locally
  - how to read them
  - for a part with a database: how to read the SQL it sends, such as a database statement log
- **Running**, for a part that runs as an application
  - the command that starts it with the current code, from a clean build when it has a build
  - the port or address it serves
  - how to tell that it is ready
  - the services it needs that the agent does not start, such as a database
- **Authentication**
  - how to call a protected endpoint, such as how to get a token for a test user
- **Test data**
  - the test users
  - the reference data that checks may use

## Skills

- The external `grilling` skill, in `.claude/skills/grilling`: https://github.com/mattpocock/skills/blob/main/skills/productivity/grilling/SKILL.md
