# Decision Review — Daily Cron Prompt

> **⚠ SHARED FILE — DO NOT ADD PROJECT-SPECIFIC CONTENT.** This file is auto-updated and will be overwritten.
> Project-specific adjustments to the review logic belong in `layer2-project-core.md`.

## Scheduling

To enable automatic daily reviews, run `/schedule` and create a daily trigger that executes this prompt.
Recommended schedule: daily at 8:00 AM. You can also run this prompt manually at any time.

## Your Task

Review all decisions in `.agent-context/decisions/` and process expired entries based on their weight.
Report errors as they occur; output the final summary at the end.

## Step 1: Read & Parse

1. If `.agent-context/decisions.json` still exists, return `ok: false` with "Legacy decisions.json found — re-run the Agent-Context update to split it into decisions/". Do not review a half-migrated project.
2. Read every `.agent-context/decisions/*.json` — if the directory is missing or holds no such file, return `ok: true` with "No decisions to review"
3. A file that cannot be parsed as a JSON object goes under "Invalid Entries" with the parse error and its first 200 characters. Leave it untouched — a malformed file needs human review, not automatic repair. Continue with the other files.
4. Determine today's date

### Expected JSON Schema

Each file holds one decision, and the file name is `<id>.json`:

```json
{
  "id": "2026-03-15-use-redis-for-sessions",
  "date": "2026-03-15",
  "decision": "Use Redis instead of file-based sessions",
  "reasoning": "File sessions cause lock contention under load",
  "scope": "infrastructure",
  "weight": "high",
  "reviewDate": "2026-04-15"
}
```

Valid weights: `low`, `medium`, `high`, `critical`. The `reviewDate` determines when the decision is next evaluated.

## Step 1.5: Validate Entries

Before processing, validate each file:

1. Required fields: `id`, `date`, `decision`, `reasoning`, `scope`, `weight`, `reviewDate`
2. `weight` must be one of: `low`, `medium`, `high`, `critical`
3. `date` and `reviewDate` must match `YYYY-MM-DD` format
4. `id` must match `^[a-z0-9][a-z0-9-]*$` and equal the file name without `.json`

If entries have validation errors, include them in the final summary under an "Invalid Entries" section rather than silently skipping them. Continue processing valid entries.

## Step 2: Migration (One-Time)

If `.agent-context/memory/decisions.md` exists and contains content beyond stub comments (lines starting with `<!--`):

1. Parse each decision entry from the markdown
2. Generate an `id` from the date and a kebab-case slug of the decision; it must match `^[a-z0-9][a-z0-9-]*$`, otherwise report the entry as invalid and leave the markdown file untouched
3. Write each as `.agent-context/decisions/<id>.json` with `weight: "medium"` and `reviewDate` set to today + 30 days — skip entries whose file already exists
4. Replace the markdown file content with just the stub comment (preserving the file for backwards compatibility)
5. If the writes succeed but clearing the markdown file fails, report partial migration in the summary and return `ok: false`.

## Step 3: Process Expired Decisions

Filter for entries where `reviewDate <= today`. For each expired entry, determine the action based on `weight`:

| Weight     | Condition                                        | Action                                                          |
| ---------- | ------------------------------------------------ | --------------------------------------------------------------- |
| `low`      | —                                                | **Delete** — tactical decisions that weren't upgraded are noise |
| `medium`   | First review (`reviewDate` < `date` + 60 days)   | **Extend** — needs more time to prove itself                    |
| `medium`   | Second review (`reviewDate` >= `date` + 60 days) | **Ask** the user: graduate, extend, or delete                   |
| `high`     | —                                                | **Graduate** — proven important, move to persistent memory      |
| `critical` | —                                                | **Graduate** — foundational decision, move to persistent memory |

### For each action:

**Graduate:** Append a formatted entry to `.agent-context/memory/lessons.md`:

```
- **[{scope}]** {decision} — {reasoning} ({date}) ttl:infinite source:decision conf:high
```

Keep `({date})` in exactly this form and the `ttl:infinite` tag: `memory-prune.sh` reads the entry date from `(YYYY-MM-DD)` and would otherwise archive the graduated decision under the `lessons.md` default TTL.

Then delete the decision's file.

**Extend:** Set `reviewDate` in the decision's file to today + 30 days.

**Delete:** Delete the decision's file.

**Ask:** Present the decision to the user and ask: graduate, extend, or delete. Then apply the chosen action.

> **Unattended mode:** If running as a scheduled trigger with no interactive user, treat "Ask" decisions as **Extend** instead. Include them in the summary as "Deferred — needs user input" so the user can review manually.
> **Detection:** Runtime-dependent — for Claude Code, triggers created via `/schedule` are unattended; manual invocations are interactive.

## Step 4: Verify

Re-read every file changed in Step 2 or 3 and confirm it parses as a JSON object, and confirm every deleted file is gone. If either check fails, return `ok: false` with the error.

## Step 5: Summary

Return `ok: true` with a summary:

```
Decision Review: {graduated} graduated, {extended} extended, {deleted} deleted, {remaining} remaining active
```

If no decisions were due for review: `Decision Review: No decisions due for review. {total} active decisions.`
