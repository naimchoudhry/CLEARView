---
kind: process
ticket: PROC-1
approved_by: Naim Choudhry 2026-12-08
---
Why: CLEARView is a new app, built under CLEAR 1.3 from its first file.

What this adds:
- `clear/` with the rules, role files, environment facts, tiers, models and dependency policy, and the `clear`
  command (0.2.0, from Markdown Studio's 0.1.0, updated for 1.3: NOT RUN results, per-test time limits, one clause
  per tag line, `clear/docs`, `clear/hygiene`, `clear approve`, and `clear worktree auditor --export`).
- One Swift package, `units/`, with a contract, implementation and audit target per unit, and `app/` as the
  composition root. `vendor/` holds the copied Markdown Studio scripts as a separate package.
- AGENTS.md and CLAUDE.md, each pointing every agent tool at `clear/rules.md`.
- The day-one minimum: ignore rules before any file, `.githooks/prepare-commit-msg` for role trailers, role settings
  per worktree (`extensions.worktreeConfig`), and a local `clear check-pr`.

Known gaps, accepted for now (one-person team, Tier 2 and 3 only):
- Builder and auditor are different models from the same vendor (Opus and Sonnet). CLEAR prefers another vendor.
- No CI. The auditor's evidence phase runs in an exported sandbox with stub implementations; the backward check is
  a fresh sub-agent session. Isolation is a convention, not a boundary.
- No auditor qualification set yet (`clear/qualification/`), so the auditor's catch rate is unmeasured.
- No signing identities per role; the role is recorded in commit trailers only.
- `clear/approvals` runs in report-only mode until the owner has recorded the first approvals.
