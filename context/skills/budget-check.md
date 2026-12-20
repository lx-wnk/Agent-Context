---
name: budget-check
triggers:
  - token budget
  - always-on baseline
  - check the budget
  - map caps
description: Measure the always-on context budget and the discovery-map caps from `.agent-context/budget.conf` by reading files — no script. Used by the setup/update audit (Step 5e) and after building a discovery map.
---

# Budget Check

Two measurements, both driven by `.agent-context/budget.conf` (project-owned; read it, never edit it here).
Count by reading files with your file tools; `wc -l` / `wc -c` / `grep -c` are fine for raw numbers. Report exact numbers, never estimates.

## 1. Always-on budget

**File set** — what the agent loads at every session start:

1. Start at `.claude/CLAUDE.md` and `./CLAUDE.md` (whichever exist). Follow every `@<path>` import recursively, resolving each relative to the directory of the file that contains it. Ignore `@` inside inline code spans or fenced code blocks. An import that points at no file is reported as dangling and not counted.
2. Add each path in `SESSION_START_FILES` (relative to the project root).
3. Add each path in `INCLUDE_FILES`. For every one the walk did not reach, report `note: <path> is counted from INCLUDE_FILES but not @-imported` — that file never loads.
4. Count each file once.

**Effective lines** per file — every line counts as 1 except:

- blank lines;
- lines fully inside an HTML comment `<!-- … -->` (comments can span lines; `<!--` inside backticks does not open one);
- Markdown table separator rows (`| --- | :---: |`);
- horizontal rules (`---`, `***`, `===`).

**Characters** per file — `wc -c`, every byte counts. Lines alone miss a layer that grew by long lines: Claude Code warns once all instruction files of a session (these plus the user's own, such as `~/.claude/CLAUDE.md`) pass 150k characters, whatever their line count.

**Verdict** — lines against soft cap `MAX_EFFECTIVE_LINES` and hard cap `MAX_EFFECTIVE_LINES_HARD` (250 if absent; never below the soft cap), characters against `MAX_ALWAYS_ON_CHARS` (40000 if absent) and `MAX_ALWAYS_ON_CHARS_HARD` (60000 if absent; never below the soft cap). Each total > its hard cap → **FAIL**, > its soft cap → **WARN**, else **PASS**; the verdict is the worse of the two.

If the total is within 2 lines of either cap, count every file a second time before stating the verdict — a single miscounted line flips it there.

**Report** — a table (effective lines and characters per file), both totals with their caps and the verdict, every dangling import and every INCLUDE_FILES note, and how many of the total come from noted entries (those lines never load).

**Over a cap** — the usual cause is a project layer (1 or 2) that collected the rules or file paths of single areas. Move each such entry verbatim into `memory/<domain>.md` (domain rules) or a code-map file under `memory/`, add a row to the task routing in `layer3-guidebook.md` that names when to read it, and keep in layer 1/2 only what applies to every task. Recommend this; the layer files are project-owned.

## 2. Discovery-map caps

Run after writing `map.json` and once per sub-map (`memory/map/<area>/map.json`):

- total size in bytes (`wc -c`) ≤ `MAP_MAX_TOTAL_BYTES`;
- number of `"id":` occurrences ≤ `MAP_MAX_NODES`;
- longest line, ignoring its `"globs":[…]` array, ≤ `MAP_MAX_NODE_LINE_BYTES`.

Any cap exceeded → **FAIL**: split the largest area into a sub-map or trim labels — never truncate globs.
