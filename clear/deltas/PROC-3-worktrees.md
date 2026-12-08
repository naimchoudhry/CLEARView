---
kind: process
ticket: PROC-3
approved_by: Naim Choudhry 2026-12-08
---
Why: on 7 December 2026, Markdown Studio's PROC-6 found that `git worktree add` copies the `config.worktree` of the
checkout it runs in into the new worktree (seen with git 2.54). CLEARView keeps its role settings there too, so a
worktree made from the owner's checkout starts with the hook on and `clear.role person`, and with the owner's tool
and model. An agent that commits there without setting its own role commits as `person`, and the roles check lets
`person` write anything: it couldn't catch, say, a builder's commit under `tests/audit/`.

What this changes:
- `clear/rules.md` says so under Commits: before a new worktree's first commit, set its own role, tool and
  model, or give all three with each commit (`git -c clear.role=… -c clear.tool=… -c clear.model=… commit`), as
  CV-6's role commits were made.

Left as they are:
- The auditor's role file, which sets no git config, and its sandbox, which `clear worktree auditor --export` makes
  as a copy of files, not a checkout.
- Reports, approvals and hand checks: no fingerprint covers `clear/rules.md` or `clear/deltas/`, so none goes stale.
