---
name: alt-unit-tests
description: "Write or extend unit tests for a user flow or a code change. Use when the user asks for unit tests, or when an implementation plan's Verification section has a `UNIT TEST CHECK`"
---

The examples in this skill are invented. They do not come from this project.

## What a good test is
- Test the user flow at its public boundary. A flow test covers the internal code it calls, so that code needs no tests of its own.
- Add a test for a single internal unit only when flow tests cannot cover it well:
  - it has many input cases of its own, for example a parser, or a signature verifier with a missing, malformed, expired, and mismatched signature;
  - the flow tests mock it;
  - the flow is split across parts that run separately, for example an endpoint receives an event and then routes it to event handlers.
- Assert on what the caller observes through the public interface. Never verify through a side channel, such as querying the database instead of calling the interface.
- Take expected values from an independent source: a literal, a worked example, the spec. Never recompute them the way the code does.
- Never capture or assert on log output (no log appenders or captured log fields). Assert on results, error codes and side effects instead. When a requirement says "rejected and logged", test only the rejection; logging is verified manually.
- Do not assert on call counts or call order, unless the call is the observable behavior (e.g. an email is sent).
- Declare each value a test uses more than once in a local variable, and use the variable everywhere.

## Test data
- Share no state between tests. Each test declares every value it needs.
- Set every value that affects the test result explicitly in the test, including values the code reads from its environment, such as the current time. Setup code shared by tests, such as a test builder or a before-each hook, sets no default for such a value.
- In the test body, if a variable depends on another variable, define it as that variable plus a modification, example:
  ```java
  var now = Instant.parse("2026-01-15T12:00:00Z");
  var createdAt = now.minus(Duration.ofDays(3));
  ```
- Name every value the test sets. Build test objects with a builder whose setters name each field. Do not hide values behind helpers with positional parameters.
- Set only the values the test depends on, and leave the rest to builder defaults if possible. When a test creates several objects of the same kind, set every value that tells them apart.
- Read values that a test object already holds from the object, rather than repeating them as literals.

## Naming
- Name each test by what happens, not how it happens: outcome first, then condition, `<outcome> should <happen> if <condition>`. The conventions below set the casing.
- Name helper functions in test code with a verb first, e.g. `createRequest(...)`, `createAppointment(...)`.

## Test structure
- Group tests by the behavior they check: one test class/file per flow or behavior. When adding a test for a behavior that has no class yet, create one. Do not append it to a class named after another behavior.
- When cases have the same setup and differ only in input and expected result, write one parameterized test with a row per case. The conventions below set the syntax.
- Keep a case out of the table when it needs different setup, and give it its own test. A test body has no `if`, `switch`, or loop that depends on a parameter.
- Write table values as literal values, in the form a reader can compare directly (for example `2026-01-31T00:00:00Z`, not `P30D`). The reader should see the boundary in the table without doing arithmetic.
- One table checks one condition. Write the test name before the table, as `<outcome> should <happen> if <condition>`. The condition names a state or a relation between inputs, such as `IfRenewalIsPaidBeforeExpiry`, never only the action, such as `IfRenewalIsPaid`. Every row makes the condition true. A row that needs another condition goes to its own test.
- A parameterized test body has no literal of a type that one of its columns has. When a column is a date, every date the test uses is a column, including the stored state the test builds. One row then shows what is stored, what comes in, and what is expected.

  Wrong: the table mixes renewals paid before and after expiry, and the stored expiry is fixed in the body.
  ```java
  @CsvSource({
          "SILVER, 2026-01-09T00:00:00Z, GOLD",
          "SILVER, 2026-01-11T00:00:00Z, SILVER"
  })
  void levelShouldChangeIfRenewalIsPaid(Level level, Instant paidAt, Level expectedLevel) {
      var membership = new MembershipBuilder()
              .withLevel(level)
              .withExpiresAt(Instant.parse("2026-01-10T00:00:00Z"))
              .build();
      ...
  }
  ```
  Right: one condition per test, and every date is a column.
  ```java
  @CsvSource({
          "SILVER, 2026-01-10T00:00:00Z, 2026-01-09T23:59:59Z, GOLD",
          "GOLD, 2026-01-10T00:00:00Z, 2026-01-09T23:59:59Z, PLATINUM"
  })
  void levelShouldRiseIfRenewalIsPaidBeforeExpiry(Level level, Instant expiresAt, Instant paidAt,
          Level expectedLevel) { ... }

  @CsvSource({
          "SILVER, 2026-01-10T00:00:00Z, 2026-01-10T00:00:00Z, SILVER",
          "SILVER, 2026-01-10T00:00:00Z, 2026-01-10T00:00:01Z, SILVER"
  })
  void levelShouldStayIfRenewalIsPaidAtOrAfterExpiry(Level level, Instant expiresAt, Instant paidAt,
          Level expectedLevel) { ... }
  ```

## What to cover
Cover each behavior the caller can observe: the success paths, and each distinct failure the flow returns. Stop when every behavior has a test.
- When the behavior depends on a state, a type, or an enum, cover every value, including the ones where the behavior does nothing (e.g. "not allowed"). Do not cover only the values where the behavior is interesting.
- When the behavior has a threshold (a deadline, a limit, a minimum length), test three points: just before it, exactly at it, and just after it. The point exactly at it shows whether the check is inclusive or exclusive.
  Example: a pass issued at `2026-01-01T00:00:00Z` that is valid for 30 days is checked at `2026-01-30T23:59:59Z` (valid), `2026-01-31T00:00:00Z` (expired), and `2026-01-31T00:00:01Z` (expired).

## Conventions
These references show how to apply the rules above, with example tests and builders:
- Backend tests: [backend.md](references/backend.md).
- Frontend tests: [frontend.md](references/frontend.md).

They are examples. The project may use other technologies. Use them as a reference: apply the same practices with the project's language and test libraries. Learn the project's test libraries from its code and its existing tests.

Naming and placement in them are defaults: the names of test classes, files, methods, and builders, and the folders that tests and builders live in. When the `AGENTS.md` of the part under test defines its own test naming or placement, follow it. Otherwise use the defaults.
