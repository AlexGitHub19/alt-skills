#!/usr/bin/env bash
# Checks the structure of an implementation plan: the status line, the legend, and the
# allowed sections. Checks that each failure row links to an existing verification check.
# Checks that the "Signatures and responsibilities" section stays high level: a placement
# tree, no per-class file paths, no test code, no dependency-injection diffs, and a bounded
# amount of code.
#
# Usage: check-plan.sh <plan.md>
# Exit code: 0 when the plan passes, 1 when it has errors, 2 on bad usage.

set -euo pipefail

# Limits for the whole "Signatures and responsibilities" section. Tune them here.
MAX_SECTION_LINES=200 # non-empty lines
MAX_CODE_BLOCKS=6     # fenced blocks other than text and mermaid; an untagged block counts as code

plan="${1:-}"
if [[ -z "$plan" || ! -f "$plan" ]]; then
  echo "Usage: check-plan.sh <plan.md>" >&2
  exit 2
fi

TAB=$'\t'
errors=0
fail() {
  echo "ERROR: $1"
  errors=$((errors + 1))
}

# 0. "status: draft" on the first line, so alt-implement-plan can later set "status: implemented".
if [[ ! "$(head -n 1 "$plan")" =~ ^status:\ draft[[:space:]]*$ ]]; then
  fail "No 'status: draft' line. Start the plan with 'status: draft' on the first line, with no '---' around it."
fi

# 0a. The legend line for the change markers.
if ! grep -qxF '**Change markers:** 🟩 added · 🟨 changed · 🟥 removed' "$plan"; then
  fail "No legend line. Add '**Change markers:** 🟩 added · 🟨 changed · 🟥 removed' under the goal and scope."
fi

# 0b. Only the sections the skill defines, so detail cannot move to a section that is not checked.
# "Deviations from the plan" is not allowed: the implementation adds it after this check no longer runs.
ALLOWED_SECTIONS="decisions|domain model changes|api changes|signatures and responsibilities|data flow|failures|idempotency|data integrity|database query performance|implementation steps|verification|implementation notes"
# "Data flow" is required only in a backend plan, which this script cannot tell apart, so the manual review checks it.
REQUIRED_SECTIONS=("decisions" "signatures and responsibilities" "failures" "implementation steps" "verification" "implementation notes")

headings=$(awk '
  /^## / {
    heading = tolower($0)
    sub(/^## +/, "", heading)
    sub(/[[:space:]]+$/, "", heading)
    printf "%d\t%s\n", NR, heading
  }
' "$plan")

unknown_headings=$(grep -vE "^[0-9]+${TAB}(${ALLOWED_SECTIONS})$" <<<"$headings" || true)
if [[ -n "$unknown_headings" ]]; then
  fail "Unknown '##' sections. Use only Decisions, Domain model changes, API changes, Signatures and responsibilities, Data flow, Failures, Idempotency, Data integrity, Database query performance, Implementation steps, Verification, and Implementation notes. Put a flow under '###' inside one of them:"
  sed "s/^\([0-9]*\)${TAB}/  line \1: ## /" <<<"$unknown_headings"
fi

for required in "${REQUIRED_SECTIONS[@]}"; do
  if ! grep -qE "^[0-9]+${TAB}${required}$" <<<"$headings"; then
    # Capitalized with tr, not ${required^}, which needs Bash 4 and macOS ships Bash 3.2.
    heading="$(tr '[:lower:]' '[:upper:]' <<<"${required:0:1}")${required:1}"
    fail "Missing the '## ${heading}' section. Use the exact heading from the skill."
  fi
done

# 0c. No open decisions. Every decision is approved in the design brief before the plan is written.
open_decisions=$(grep -n '❓' "$plan" || true)
if [[ -n "$open_decisions" ]]; then
  fail "Open decisions (❓) found. Ask the user, then remove the marker:"
  sed 's/^\([0-9]*\):/  line \1: /' <<<"$open_decisions"
fi

# 0c1. The Decisions table has only the Decision and Chosen columns. The reasons go into Implementation notes.
decisions_header=$(awk '
  /^## / { in_section = (tolower($0) ~ /^## decisions[[:space:]]*$/); next }
  in_section && /^\|/ { printf "%d\t%s\n", NR, $0; exit }
' "$plan")
if [[ -n "$decisions_header" ]] && ! cut -f2- <<<"$decisions_header" | grep -qE '^\|[[:space:]]*Decision[[:space:]]*\|[[:space:]]*Chosen[[:space:]]*\|[[:space:]]*$'; then
  fail "The Decisions table must have only the columns 'Decision' and 'Chosen'. Move the reasons to '## Implementation notes':"
  sed "s/^\([0-9]*\)${TAB}/  line \1: /" <<<"$decisions_header"
fi

# 0c2. The Implementation notes section is labeled for the implementing agent, so the user knows to skip it.
NOTES_LABEL='> For the agent that implements this plan. The user does not review this section.'
notes=$(awk '
  /^## / { in_section = (tolower($0) ~ /^## implementation notes[[:space:]]*$/); next }
  in_section { print }
' "$plan")
if [[ -n "$notes" ]] && ! grep -qxF "$NOTES_LABEL" <<<"$notes"; then
  fail "No label in Implementation notes. Start the section with '$NOTES_LABEL'."
fi

# 0d. Verification checks start as not run (⏳), so a run can mark each one ✅ or ❌.
verification=$(awk '
  /^## / { in_section = (tolower($0) ~ /^## verification[[:space:]]*$/); next }
  in_section { printf "%d\t%s\n", NR, $0 }
' "$plan")
if [[ -n "$verification" ]]; then
  if ! cut -f2- <<<"$verification" | grep -qxF '**Check status:** ⏳ not run · ✅ passed · ❌ failed'; then
    fail "No verification legend. Add '**Check status:** ⏳ not run · ✅ passed · ❌ failed' above the checks."
  fi
  checkboxes=$(grep -E "^[0-9]+${TAB}- \[[ xX]\]" <<<"$verification" || true)
  if [[ -n "$checkboxes" ]]; then
    fail "Checkboxes in Verification. Start each check with '- ⏳ <number>.' instead:"
    sed "s/^\([0-9]*\)${TAB}/  line \1: /" <<<"$checkboxes"
  fi
fi

# 0e. Each failure row links to the checks that prove its recovery.
# The Check cell holds check numbers, such as "4" or "1, 4".
# awk keeps the maps, because Bash 3.2 has no associative arrays.
failure_links=$(awk '
  function trim(s) { sub(/^[[:space:]]+/, "", s); sub(/[[:space:]]+$/, "", s); return s }
  /^## / {
    section = tolower($0)
    sub(/^## +/, "", section)
    section = trim(section)
    next
  }
  section == "failures" && /^\|/ {
    n = split($0, cell, "|")
    if (!header_seen) {
      header_seen = 1
      header = ""
      for (i = 2; i < n; i++) header = header "|" trim(cell[i])
      if (header != "|Failure point|State left behind|Recovery|Check")
        printf "  line %d: the table must have the columns Failure point, State left behind, Recovery, and Check\n", NR
      next
    }
    if ($0 ~ /^[|:[:space:]-]+$/) next
    rows++
    row_line[rows] = NR
    row_check[rows] = trim(cell[n - 1])
    next
  }
  section == "verification" && /^- [^ ]+ [0-9]+\. `/ {
    number = $0
    sub(/^- [^ ]+ /, "", number)
    sub(/\..*/, "", number)
    check_exists[number] = 1
  }
  END {
    for (r = 1; r <= rows; r++) {
      where = "  line " row_line[r] ": "
      check = row_check[r]
      if (check !~ /^[0-9]+(,[[:space:]]*[0-9]+)*$/) {
        printf "%sthe Check cell has no check number\n", where
        continue
      }
      count = split(check, numbers, /,[[:space:]]*/)
      for (k = 1; k <= count; k++)
        if (!(numbers[k] in check_exists))
          printf "%sthe row links check %s, which is not in Verification\n", where, numbers[k]
    }
  }
' "$plan")
if [[ -n "$failure_links" ]]; then
  fail "Failure rows are not linked to verification checks. Give each row the numbers of the checks that reach its state left behind:"
  echo "$failure_links"
fi

# Each line of the section as "<line number><TAB><text>".
section=$(awk '
  /^## / { in_section = (tolower($0) ~ /^## signatures and responsibilities[[:space:]]*$/); next }
  in_section { printf "%d\t%s\n", NR, $0 }
' "$plan")

if [[ -z "$section" ]]; then
  fail "The plan has no '## Signatures and responsibilities' section."
  echo "Plan check failed with $errors error(s): $plan"
  exit 1
fi

# 1. A placement tree, drawn with tree branches.
if ! grep -qE "^[0-9]+${TAB}.*(├──|└──)" <<<"$section"; then
  fail "No placement tree. Add a \`\`\`text tree that starts at the root folder of the module's code, drawn with '├──' and '└──', and show only added, changed, and removed components."
fi

# 1a. Added, changed, and removed markers on the components.
if ! grep -qE '🟩|🟨|🟥' <<<"$section"; then
  fail "No change markers. Put 🟩 (added), 🟨 (changed), or 🟥 (removed) before each component in the tree and in the bullets."
fi

# 2. No file path for each class. The placement tree shows where a component lives.
paths=$(grep -E "^[0-9]+${TAB}.*([[:alnum:]_-]+/src/|src/(main|test)/|\.(java|kt|cs|ts|tsx|js|jsx|py|go|rb|php|tf)([^[:alnum:]]|$)|added at \`)" <<<"$section" || true)
if [[ -n "$paths" ]]; then
  fail "File paths found. Remove them and show placement in the tree:"
  sed "s/^\([0-9]*\)${TAB}/  line \1: /" <<<"$paths"
fi

# 2a. No test code. Implementation steps and Verification cover tests, builders, and fixtures.
test_code=$(grep -E "^[0-9]+${TAB}.*([A-Z][A-Za-z0-9]*(Tests?|Builder|Fixtures?|Fake)([^[:alnum:]]|$)|\(tests?\))" <<<"$section" || true)
if [[ -n "$test_code" ]]; then
  fail "Test code found. Show only production components, and put tests, builders, and fixtures in Implementation steps and Verification:"
  sed "s/^\([0-9]*\)${TAB}/  line \1: /" <<<"$test_code"
fi

# 3. No constructor, record, or dependency-injection signature diffs.
injections=$(grep -E "^[0-9]+${TAB}\+.*(I[A-Z][A-Za-z0-9]*|[A-Za-z0-9]*(Service|Repository|Handler))[[:space:]]+[a-z][A-Za-z0-9]*[,)]" <<<"$section" || true)
if [[ -n "$injections" ]]; then
  fail "Constructor, record, or dependency-injection signature changes found. Remove them:"
  sed "s/^\([0-9]*\)${TAB}/  line \1: /" <<<"$injections"
fi

# 4. Bounded size.
lines=$(cut -f2- <<<"$section" | grep -c '[^[:space:]]' || true)
if ((lines > MAX_SECTION_LINES)); then
  fail "The section has $lines non-empty lines (limit $MAX_SECTION_LINES). Describe components and responsibilities, not each method."
fi

# 5. Code only where the code is a decision.
code_blocks=$(cut -f2- <<<"$section" | awk '
  /^[[:space:]]*```/ {
    if (!open) {
      open = 1
      lang = $0
      sub(/^[[:space:]]*```/, "", lang)
      gsub(/[[:space:]]/, "", lang)
      if (lang != "text" && lang != "mermaid") n++
    } else {
      open = 0
    }
  }
  END { print n + 0 }
')
if ((code_blocks > MAX_CODE_BLOCKS)); then
  fail "The section has $code_blocks code blocks (limit $MAX_CODE_BLOCKS). Keep code for shared types, interfaces at seams, and state rules. Put entity changes in Domain model changes. Tag the placement tree as \`\`\`text, so it does not count."
fi

if ((errors > 0)); then
  echo "Plan check failed with $errors error(s): $plan"
  exit 1
fi

echo "Plan check passed: $plan"
