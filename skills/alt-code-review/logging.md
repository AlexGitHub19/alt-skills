# Logging guide

The examples in this guide are invented. They do not come from this project.

## Goal
Logs help to find out what happened in the system when something goes wrong. Look at the logs of a whole flow, not at single lines. Filtered by an ID from the flow, such as a rental ID, the logs should answer:
- Did the flow run, and how far did it get?
- Which decisions did it make, and why?
- If it failed, where and why?

## What to log
- **The result of each operation that changed data.** An operation is one request, message, webhook, scheduled job run, etc. Write one line when it ends, with its result and the IDs it worked on. Example: "Rental started", with the rental ID and the car ID.
- **Business status changes and decisions, with the reason.** Example: "Deposit refund skipped, the deposit is already refunded".
- **Each error, once,** in the place that handles it. Add the exception and the data needed to troubleshoot it later.
- **Problems the system recovered from:** a retry, a fallback, or an unexpected answer from an external service.
- **The ids of deleted records when someone may look for them later.**

## What not to log
- **Intermediate steps.** When the result line shows that the flow finished, a line for each step adds nothing.
- **One line per item in a loop.** Log one line with the count instead.
- **Runs that did nothing.** A job that runs every minute and finds no work does not log.
- **The same error in every layer.** Log it where it is handled. The other layers only rethrow it.
- **Secrets and personal data:** passwords, tokens, API keys, emails, names, full request or response bodies. Log IDs instead.

## How to write a log line
- Keep the message text fixed. Put the values in structured fields, and reuse the existing field names, so lines are easy to search and count.
- Add the IDs that connect the line to its flow, so the flow can be followed across requests, messages, and background jobs.
- Pick the level by what the reader must do:
  - ERROR: a person must take action.
  - WARN: something unexpected happened, and the system handled it.
  - INFO: an operation finished, or a status changed.
  - DEBUG: details needed only during development. Production does not write them.

## Check each line
Before you add a line, ask: which question would this line answer during an incident? If it answers none, do not add it.
