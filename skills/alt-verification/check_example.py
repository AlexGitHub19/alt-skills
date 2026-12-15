# /// script
# requires-python = ">=3.12"
# dependencies = []  # The packages the helpers module needs, from its docstring.
# ///
"""Check 3, SCENARIO CHECK: An unconfirmed desk reservation is released when its hold expires.

Writes: one reservation (api.call POST /api/reservations), the reservation's created_at (db.write).
Run: uv run .temp/<feature>/check<NN>-<short-name>.py
"""

import sys
from pathlib import Path

# The helpers are at `scripts/verification/helpers.py` of the repository root. The script lives in `.temp` of any
# folder in the repository, so find the root by walking up.
sys.path.insert(0, str(next(
    folder for parent in Path(__file__).resolve().parents
    if (folder := parent / "scripts" / "verification").is_dir()
)))
import helpers  # noqa: E402

# The basics, and the helper group of each interface this check uses.
print_step, check, wait_until = helpers.print_step, helpers.check, helpers.wait_until
api, db = helpers.api, helpers.db

# Open the log window before the first step, so it spans the whole check.
logs = helpers.LogWindow()

# An invented example check: no reservation, desk, or table here exists in the project.
# Each step acts through one interface and checks what it observes.
# Prefer a helper of the group over a raw call when one exists, such as `api.create_reservation()`.
print_step("1. API: Reserve a desk, the reservation is PENDING_CONFIRMATION")
created = api.call("POST", "/api/reservations", {"deskId": "desk-42"}, expect=(200, 201))
reservation_id = created.field("id")
check(created.field("status") == "PENDING_CONFIRMATION", "the reservation is PENDING_CONFIRMATION", created.body)

print_step("2. DATABASE: Move the reservation's created_at back by 31 minutes, so the hold expires")
db.write("update reservations set created_at = created_at - interval '31 minutes' where id = %s", (reservation_id,))

print_step("3. DATABASE: Read the reservation's released_at. Within 2 minutes, it is set")
wait_until(120, "released_at is set", lambda: db.read_value(
    "select released_at from reservations where id = %s", (reservation_id,)))

print_step("4. API: The reservation is RELEASED")
reservation = api.get(f"/api/reservations/{reservation_id}")
check(reservation.field("status") == "RELEASED", "the reservation is RELEASED", reservation.body)

# Name the errors and warnings the check expects, if any: logs.scan_errors(ignore=("<message text>",))
logs.scan_errors()
