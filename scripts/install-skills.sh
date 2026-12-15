#!/usr/bin/env bash
# Copies the skills of this repository into the .claude/skills folder of each repository listed in
# install-targets.txt at the root of this repository. A skill that already exists there is replaced.
# Other skills there stay untouched.
#
# install-targets.txt is gitignored, so each user keeps their own list. One repository root per line.
# Empty lines and lines that start with '#' are skipped.
#
# Usage: install-skills.sh
# Exit code: 0 when every repository got the skills, 1 otherwise.

set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_dir="$root_dir/skills"
targets_file="$root_dir/install-targets.txt"

missing_targets() {
  echo "ERROR: $1" >&2
  echo "Create $targets_file file and list there the root folder of each repository to copy the skills to, one per line. Example:" >&2
  echo "  C:/Repositories/my-project" >&2
  echo "  ~/projects/another-project" >&2
  exit 1
}

[[ -f "$targets_file" ]] || missing_targets "No install-targets.txt"

targets=()
while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line%$'\r'}"
  # Trim leading and trailing whitespace.
  line="${line#"${line%%[![:space:]]*}"}"
  line="${line%"${line##*[![:space:]]}"}"
  [[ -z "$line" || "$line" == \#* ]] && continue
  [[ "$line" == "~/"* ]] && line="$HOME/${line#\~/}"
  targets+=("$line")
done <"$targets_file"

((${#targets[@]} > 0)) || missing_targets "install-targets.txt lists no repository"

failed=0
for repo in "${targets[@]}"; do
  if [[ ! -d "$repo" ]]; then
    echo "ERROR: not a folder: $repo" >&2
    failed=1
    continue
  fi

  target="$repo/.claude/skills"
  mkdir -p "$target"

  for skill in "$source_dir"/*/; do
    [[ -d "$skill" ]] || continue
    skill="${skill%/}"
    name="$(basename "$skill")"
    rm -rf "${target:?}/${name:?}"
    cp -R "$skill" "$target/$name"
  done

  echo "Installed into $target"
done

exit "$failed"
