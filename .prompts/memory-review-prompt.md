# Memory Review — Monthly Cron Prompt

> **⚠ SHARED FILE — DO NOT ADD PROJECT-SPECIFIC CONTENT.** This file is auto-updated and will be overwritten.

## Scheduling

To enable automatic monthly reviews, run `/schedule` and create a monthly trigger that executes this prompt.
Recommended schedule: 1st of each month at 9:00 AM. You can also run this prompt manually at any time.
The review edits, moves and deletes files. Where the default branch is protected — by a branch rule or an edit guard — run it on its own branch and merge the result as a pull request.
In Claude Code, `/doctor prompt-audit` complements this review: it checks instruction files (not memory) for stale references and contradictions.

## Your Task

Review all memory files in `.agent-context/memory/` for staleness, duplicates, and graduation candidates, and archive what has expired.
Report errors as they occur; output the final summary at the end.

## Step 1: Inventory

1. List all files in `.agent-context/memory/` (including sub-files in expanded domain directories like `memory/<domain>/`). Skip every `archive/` directory, `index.md` and `todo.md`. Each file in `memory/lessons/` holds one lesson.
2. If `.agent-context/memory/` does not exist, return `ok: false` with an error explaining the directory is missing.
3. For each file, count non-comment lines and extract all entries with dates
4. If any file cannot be read, include it in the summary under an "Errors" section rather than silently skipping it.
5. Determine today's date
6. If `.agent-context/memory/lessons.md` still exists, list it under "Errors" with "Legacy lessons.md found — run the Agent-Context update; if it already ran, move the remaining entries into memory/lessons/ by hand (one file per entry) and delete the file". Until it is gone, do not change that file or any file in `memory/lessons/`: report what Steps 2 to 4 find, and skip Steps 1b, 1c and 2c for lessons — the update compares each entry with its lesson file, and an edited or archived file would no longer match.

## Step 1b: Cross-Repo Relocation

Entries tagged `owner:<repo>` were parked here because the repo that owns them was not checked out (see `memory-maintenance.md` → Cross-Repo Fallback).

1. Collect every entry with an `owner:` tag across the memory files.
2. Look up `<repo>` under "Sibling Repos" in `.agent-context/layer1-bootstrap.md` and resolve its path relative to this repo.
3. **Path exists** → move the lesson file to `<path>/.agent-context/memory/lessons/` and drop the `owner:` tag (keep date, `ttl:`, `source:`, `conf:`). Create `lessons/` there when `<path>/.agent-context/memory/` exists and holds no `lessons.md`. If `memory/` is missing, a `lessons.md` is present (old layout) or a file of that name already exists, leave the entry parked and report it — never create another repo's memory layout, never overwrite a file.
4. **Name not listed or path missing** → leave the entry parked and list it under "Parked cross-repo entries".

## Step 1c: Lesson Scope Check

The scope in `**[scope[,scope]]**` is how a lesson is found, so it must name something that exists.

1. Build the list of valid scopes: `general`, plus the name of every domain in `.agent-context/memory/` — each `<domain>.md` and each `<domain>/` directory, without `index.md`, `todo.md`, `glossary.md`, `people.md`, `preferences.md`, `user.md`, `lessons/`, `archive/` and `map/`.
2. For each file in `memory/lessons/`, compare every scope with the list. Skip a file tagged `owner:` — its scope names a domain of the owning repo.
3. An unknown scope whose `ref:` paths or text point at exactly one valid scope → replace it in the file and count it as **scope corrected**. Otherwise leave it and flag it as **unknown scope** — do not guess.
4. A file whose content is not one entry line (plus indented continuation lines), or whose name does not match `^[a-z0-9][a-z0-9-]*\.md$` → flag as **malformed lesson** and leave it untouched.

## Step 2: Staleness Check

For each memory entry that has a date (format `YYYY-MM-DD`):

1. Extract inline TTL marker if present (e.g., `ttl:90d`, `ttl:infinite`, `ttl:30d`)
2. Apply TTL rules:

| TTL                        | Rule                                                                                                            |
| -------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `ttl:infinite`             | Never expires — skip staleness check                                                                            |
| `ttl:Nd` (e.g., `ttl:90d`) | Flag as **stale** when (date + 0.75×N days) < today; flag as **archive candidate** when (date + N days) < today |
| No TTL present             | Use the file's default TTL as `N` in the rule above; a file without a default never expires                     |

The default TTL per file — do not assume a value of your own. Read `MEMORY_TTL_DEFAULTS` in `.agent-context/budget.conf` before this step. The key is the file's basename; every file in `memory/lessons/` uses the key `lessons.md`. First match wins:

1. the key in `MEMORY_TTL_DEFAULTS`
2. the key in the table below
3. `*` in `MEMORY_TTL_DEFAULTS`
4. no default — the entry never expires

| Key (file basename, at any depth)                       | Default    |
| ------------------------------------------------------- | ---------- |
| `lessons.md` — every file in `memory/lessons/`          | `90d`      |
| `glossary.md`, `preferences.md`, `people.md`, `user.md` | `infinite` |

3. Entries without dates: flag as **undated** in summary (suggest adding date + TTL).

## Step 2b: Code Anchor Check

For each entry with a `ref:` tag, run `git log -1 --format=%cs -- <path>` for every comma-separated path:

- Path not in the repo (`git ls-files --error-unmatch <path>` fails) → flag as **broken ref**
- Last commit date after the entry date → flag as **drifted** — the entry must be re-verified against the code before it is trusted again
- Neither → the anchor holds; nothing to report

Entries without `ref:` whose text names a file path, class or function in this repo → flag as **unanchored** (suggest adding `ref:`).

## Step 2c: Archive Expired Entries

Archive every **archive candidate** from Step 2. Archiving moves an entry; it never deletes one.

- A file in `memory/lessons/` → create `memory/archive/lessons/` if it is missing, then move the file there under the same name (`git mv` when the file is tracked). If the archive already holds that name, leave the file and report it.
- An entry in any other memory file → append its lines unchanged to `memory/archive/<ISO-week>.md` (e.g. `2026-W49.md`) under a `## <source file>` heading, then remove them from the source file.

Afterwards confirm that each archived entry exists in the archive and no longer in its source. If a check fails, return `ok: false` and name the entry.

## Step 3: Duplicate Detection

Scan across all memory files for semantically duplicate information:

- Same fact stated in different files
- Information that is now discoverable from source code (check by grepping the codebase)
- Entries that contradict each other — flag as **conflict**, include both in summary. Higher `conf:` value wins; equal conf requires user resolution.

Flag duplicates in summary. If the codebase grep cannot be performed (wrong directory, timeout, or error), report the source-code discoverability check as "skipped" rather than reporting 0 duplicates. The other two checks (cross-file duplicates, contradictions) can still be performed from memory files alone.

## Step 4: Graduation Candidates

Identify lessons in `memory/lessons/` that should be promoted to `layer2-project-core.md`:

A lesson is a graduation candidate if:

- It has been applied 3+ times (look for `conf:high` tag or other indicators in the entry text)
- It describes a project-wide convention (not domain-specific)
- It has survived 2+ review cycles without being questioned

Flag candidates in summary — never auto-promote (user decision).

## Step 5: Domain Expansion Check

If any `memory/<domain>/` directories exist (expanded domains):

1. List all sub-files in each expanded domain directory
2. For each sub-file, count non-comment lines
3. Flag sub-files exceeding 30 lines as **skill candidates** — suggest graduating to `skills/<reference>.md`

## Step 6: Summary

Return `ok: true` with a summary (adapt counts to include expanded domain sub-files):

```
Memory Review: {total_files} files, {total_entries} entries
- {fresh} fresh, {stale} stale, {archived} archived
- {scope_corrected} scopes corrected, {unknown_scope} unknown scopes
- {undated} entries without dates
- {drifted} drifted, {broken} broken refs, {unanchored} unanchored
- {duplicates} potential duplicates
- {graduation} graduation candidates
- {parked} parked cross-repo entries ({moved} moved to their owning repo)
```

If any items need attention, list them:

```
## Items Needing Attention

### Stale
- `memory/commands.md`: "Docker port 8080 for API" (2025-11-15)

### Drifted
- `memory/lessons/2026-03-02-retry-only-on-503.md`: "[api] Retry only on 503" (2026-03-02) — `src/http/client.ts` changed 2026-05-14

### Graduation Candidates
- `memory/lessons/2026-01-10-always-seed-the-database.md`: "[testing] Always seed the database before integration tests" — consider promoting to layer2

### Duplicates
- "PHP 8.2 minimum" appears in both `memory/architecture.md` and `layer1-bootstrap.md`

### Parked cross-repo entries
- `memory/lessons/2026-09-28-order-list-pages-from-0.md`: "[api] Order list pages from 0" — owner `backend`, not listed under Sibling Repos
```
