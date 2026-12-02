#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEMPLATES_DIR="$REPO_ROOT/templates"
INSTALL_SH="$REPO_ROOT/install.sh"

# ---------------------------------------------------------------------------
# 1. Parse the critical list from install.sh
# ---------------------------------------------------------------------------
# The for-loop looks like:
#   for _tmpl in "AGENTS.md" \
#                ".agent-context/layer1-bootstrap.md" \
#                ...
#                ".agent-context/skills/index.md"; do
# We extract it by reading only the continuation lines (ending with \ or ";"):
# - the header line: for _tmpl in "..."  \
# - subsequent lines: spaces + "..." \ or "..."; do
# mapfile is Bash 4+ only; use a portable read-loop instead.
CRITICAL_LIST=()
while IFS= read -r line; do
  CRITICAL_LIST+=("$line")
done < <(
  awk '/for _tmpl in /{
    do {
      line = $0
      while (match(line, /"[^"]+"/) > 0) {
        token = substr(line, RSTART+1, RLENGTH-2)
        if (token !~ /[ $]/) print token
        line = substr(line, RSTART+RLENGTH)
      }
      if ($0 !~ /\\[[:space:]]*$/) break
    } while ((getline) > 0)
  }' "$INSTALL_SH"
)

if [ "${#CRITICAL_LIST[@]}" -eq 0 ]; then
  echo "FAIL: could not parse the critical template list from install.sh" >&2
  exit 1
fi

echo "Critical list parsed from install.sh (${#CRITICAL_LIST[@]} entries):"
for entry in "${CRITICAL_LIST[@]}"; do
  echo "  $entry"
done
echo

# ---------------------------------------------------------------------------
# 2. Verify every critical entry actually exists under templates/
# ---------------------------------------------------------------------------
missing_files=0
for entry in "${CRITICAL_LIST[@]}"; do
  target="$TEMPLATES_DIR/$entry"
  if [ ! -f "$target" ]; then
    echo "FAIL: critical entry '$entry' listed in install.sh has no corresponding file at templates/$entry"
    missing_files=1
  fi
done

if [ "$missing_files" -eq 1 ]; then
  exit 1
fi
echo "PASS: all critical entries exist under templates/"
echo

# ---------------------------------------------------------------------------
# 3. Scan templates/ for "core" files not covered by the critical list
# ---------------------------------------------------------------------------
# Core files are defined as:
#   - templates/AGENTS.md
#   - templates/.agent-context/layer*.md   (direct children only, not memory/)
#   - templates/.agent-context/skills/index.md
#   - templates/.agent-context/knowledge-map.md
#
# memory/* is intentionally excluded.

uncovered=0

check_coverage() {
  local rel_path="$1"   # relative to templates/, e.g. "AGENTS.md"
  local found=0
  for entry in "${CRITICAL_LIST[@]}"; do
    if [ "$entry" = "$rel_path" ]; then
      found=1
      break
    fi
  done
  if [ "$found" -eq 0 ]; then
    echo "WARN: templates/$rel_path is a core file but is NOT in the critical list in install.sh"
    uncovered=1
  fi
}

# Root-level AGENTS.md
[ -f "$TEMPLATES_DIR/AGENTS.md" ] && check_coverage "AGENTS.md"

# .agent-context/layer*.md (direct children only)
# Use plain find | sort — no -print0/sort -z to stay Bash 3.2 / BSD portable.
# layer*.md filenames never contain spaces, so word-splitting is safe here.
while IFS= read -r f; do
  rel="${f#"$TEMPLATES_DIR/"}"
  check_coverage "$rel"
done < <(find "$TEMPLATES_DIR/.agent-context" -maxdepth 1 -name "layer*.md" | sort)

# .agent-context/skills/index.md
[ -f "$TEMPLATES_DIR/.agent-context/skills/index.md" ] && check_coverage ".agent-context/skills/index.md"

if [ "$uncovered" -eq 1 ]; then
  echo
  echo "FAIL: one or more core template files are not covered by the critical list in install.sh."
  echo "      Add the missing entries to the check_critical_templates() function in install.sh."
  exit 1
fi

echo "PASS: all core template files are covered by the critical list in install.sh."
echo

# ---------------------------------------------------------------------------
# 4. Decisions live in decisions/<id>.json — no installed file may route to the old array
# ---------------------------------------------------------------------------
# setup-decisions.json is a different file; the two prompts name decisions.json only to migrate it.
if grep -rnE '(^|[^-])decisions\.json' "$REPO_ROOT/context" "$TEMPLATES_DIR"; then
  echo "FAIL: the lines above still point at decisions.json; decisions live in decisions/<id>.json."
  exit 1
fi
[ ! -e "$TEMPLATES_DIR/.agent-context/decisions.json" ] || {
  echo "FAIL: templates/.agent-context/decisions.json must not ship; it would recreate the array."
  exit 1
}
echo "PASS: no installed file routes to decisions.json."

# `lessons.md=` is the TTL key in budget.conf, not a path; the other two lines are rules about the old layout.
if grep -rnE 'lessons\.md' "$REPO_ROOT/context" "$TEMPLATES_DIR" | grep -v -e 'budget\.conf:' -e 'memory-maintenance\.md:.*old layout' -e 'agent-delegation\.md:.*never appended'; then
  echo "FAIL: the lines above still point at lessons.md; lessons live in memory/lessons/<date>-<slug>.md."
  exit 1
fi
[ ! -e "$TEMPLATES_DIR/.agent-context/memory/lessons.md" ] || { echo "FAIL: templates still ship memory/lessons.md."; exit 1; }
echo "PASS: no installed file routes to lessons.md."
