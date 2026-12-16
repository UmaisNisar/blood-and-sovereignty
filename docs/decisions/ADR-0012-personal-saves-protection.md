# ADR-0012: The owner's personal saves are off limits

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0012 |
| Date | 2026-11-02 |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | – |
| Superseded by | – (extended by [ADR-0016](ADR-0016-hidden-and-silent-qa-runs.md)) |
| Affected systems | Save and load, test architecture, QA tooling, export, every agent brief |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
During M8 and M9, autosaves appeared in the real save folder and the owner could not tell whether they came from
their own play or from an agent's ad-hoc run.

## Decision
The owner's instructions:
- Do not restore, overwrite, delete or modify the existing autosave, the earlier saves or the backups; preserve the
  historical copies byte for byte, with timestamps, versions and SHA-256 hashes, in a permanent backup folder.
- "All ad-hoc game runs must use an isolated test save directory."
- "Agents must never use the owner's real save directory for testing."
- "Automated tests and test copies must not touch personal saves."
- "Any uncertainty about ownership of a save must result in preservation, never automatic restoration."

## Rationale
The owner could not establish who created a save; the rule removes the risk of losing their play.

## Alternatives considered
Not recorded.

## Consequences and trade-offs
- Tests use `user://test_saves/`; saves are reached only through `SaveManager` ([ADR-0009](ADR-0009-save-architecture-and-migrations.md)).
- Agents never open the real user-data folders, even to list them; safety is proven by test isolation.
- M13's export shared the project's user folder, which the owner called a conflict with this policy, and required an
  isolated owner-review build before the M14 evaluation (M13 plan §5, "owner-review build").
- The backup location is machine-specific and recorded in CLAUDE.md, not here.

## Evidence
- [OB-2026-11-02-m9-acceptance-autosave-preservation-and-q-60-handoff](../owner-briefs/OB-2026-11-02-m9-acceptance-autosave-preservation-and-q-60-handoff.md) §2
- [OB-2026-11-02-m8-acceptance-decision](../owner-briefs/OB-2026-11-02-m8-acceptance-decision.md) (item 5)
- [OB-2026-11-04-m13-reviewed-i-accept-…](../owner-briefs/OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte.md) (the export conflict)
- `CLAUDE.md` "The owner's personal saves (owner, 2026-11-02)"
