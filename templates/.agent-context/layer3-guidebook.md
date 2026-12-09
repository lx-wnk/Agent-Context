# Layer 3 — Guidebook

> When to load what. This is the single reference for navigating the knowledge base.

## Before You Start Any Task

1. Follow Layer 0 Session Routine (loads `memory/preferences.md`, searches `memory/lessons/` before a code change; loads `memory/todo.md` if it exists — local-only, gitignored)
2. If you're unsure which memory files exist or are relevant: read `memory/index.md`

Skip files that are empty or contain only comments.

## Load By Task Type

| Working on...                     | Read first                                                                                                               |
| --------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| Unfamiliar subsystem / onboarding | `map.json` exists → pick node → its `memory/map/<node>.md`; else offer discovery (`/discover` or "discover the project") |

<!-- TODO: Add your project's task-routing rules. Examples:
| Cart / checkout  | `memory/cart.md`, `skills/payment-flow.md` |
| API endpoints    | `memory/api.md`, `decisions/`              |
| Frontend styling | `memory/design-tokens.md`                  |

Note: When a domain stub grows beyond 15 lines, it expands into a directory.
e.g., `memory/cart.md` becomes `memory/cart/` with sub-files.
The original `memory/cart.md` stays as an index pointing to sub-files.
See `.agent-context/memory-maintenance.md` → Domain Expansion for rules.
-->

## Knowledge Map

External knowledge sources and task-based routing to project docs, architecture files, and other structured knowledge. Updated when knowledge sources change — see `.agent-context/memory-maintenance.md` → Knowledge Map Triggers.

@knowledge-map.md

## Skills Index

@skills/index.md

<!-- TODO: Add project-specific skills to skills/index.md -->

## Memory Files

Catalog (file → purpose → when to load) lives in `memory/index.md`. Architectural decisions: `decisions/` (one file each — search with grep, read the hits).

## Save As You Go (Not After)

> **Save the moment it happens** — not after finishing the task. Discoveries get lost if deferred. See Layer 0 → Self-Improvement Loop for triggers, routing, and the "When in Doubt, Save" heuristic.
