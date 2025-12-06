# Contributing Guide

This repository is production-focused. Contributions must be clear, safe, and directly usable by on-call engineers.

## Standards for Runbooks
- Use the provided `runbook-template.md` structure.
- Be explicit: include commands, expected outputs, verification steps, and rollback instructions.
- Add MTTR/RPO/RTO targets when relevant.
- Keep version context (PostgreSQL/tool versions tested).
- Avoid placeholders like “TBD” or “Coming soon”. Ship complete steps.

## Writing Style
- Concise, imperative voice (e.g., “Run…”, “Verify…”).
- Prefer bullets and code blocks; avoid long prose.
- Add tables for pitfalls/prevention where useful.
- Use UTC for timestamps in examples.

## Naming Conventions
- Filenames: lowercase, hyphen-separated, descriptive (e.g., `pitr-recovery-procedures.md`).
- Scripts: snake_case for Python, lower-hyphen for shell; include shebangs where applicable.
- Directories follow the existing taxonomy (HA, backup-recovery, etc.).

## Scripts and Code
- Shell: POSIX-compatible where possible; include `set -euo pipefail` for safety.
- Python: target 3.11+, add basic argument parsing and logging; fail loudly on connection or safety issues.
- SQL: prefer readable CTEs; comment non-obvious logic; ensure compatibility with targeted PostgreSQL versions.

## Testing and Validation
- Run markdownlint for docs.
- Run shellcheck for shell scripts.
- Run sqlfluff (postgres dialect) for SQL snippets/files.
- For Python tooling, add pytest coverage where applicable.

## Pull Request Checklist
- [ ] Runbook uses the template and is complete (no gaps/placeholders)
- [ ] Safety checks and rollback steps are present and executable
- [ ] Commands have verification steps and expected outcomes
- [ ] Linting/tests executed locally (markdownlint, shellcheck, sqlfluff, pytest if relevant)
- [ ] Links to related runbooks/docs are valid
- [ ] Changelog entry added in the runbook if modified

## Versioning and Updates
- Update “Tested On” and “Last Updated” fields when changing procedures.
- For material changes, note rationale in the runbook changelog section.

## Scope Discipline
- Keep runbooks focused: if multiple branching scenarios exist, add a decision tree and link to specialized runbooks rather than bloating one document.
- If a new category is needed, propose the structure in the PR description.
