# ADR-0022: Knowledge base and governance framework

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0022 |
| Date | 2026-11-11 |
| Status | Accepted (implementation in progress on 2026-11-11) |
| Provenance | Owner instructed (the requirement); Claude decided (delegated) (the structure in `.claude/plans/kb-governance.md`) |
| Supersedes | The agents' note "there are no ADRs"; the "v0.1 draft" headers of the GDD, AB and Roadmap |
| Superseded by | – |
| Affected systems | All documentation; agent workflow; milestone governance |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
Decisions, status and rules were spread over the GDD, NB, AB, TDD, Roadmap, CLAUDE.md and fifteen plans, with
drifting copies, free-text statuses and colliding plan-local ids (audits A and B, `.claude/plans/kb-audit-*.md`).

## Decision
The owner asked for: a single source of truth and precedence; a knowledge base by area; an ADR system ("Do not invent
dates, approval status or rationale when evidence is missing"; "Preserve existing decision identifiers … Do not
renumber them"; superseded decisions stay accessible); an owner decision-governance matrix (approval required, Claude
decides, proposal required); change management; agent governance; milestone governance; requirements traceability; a
known-issues and open-decisions register; onboarding; and knowledge validation.

The structure chosen (plan §1–§2): keep the existing authorities (NB canon, GDD design, AB art and audio, TDD
architecture, Roadmap sequence) and add a thin layer that routes to them: governance documents, this decision
register and its ADRs, the milestone, requirements, issue and glossary registers, current-state system sheets, the
owner-brief archive and a validator (`tools/docs/check_kb.py`). Stale text is marked where it sits, never deleted.

## Rationale
The owner's brief gives the goals (§1–§12). The thin-layer choice: "No restructuring and no mass rewrites" (plan
§1). Further rationale: not recorded.

## Alternatives considered
Restructuring or rewriting the existing documents (ruled out by the plan's principles). Others: not recorded.

## Consequences and trade-offs
- Every decision and status now has one index; the authorities stay where they were, so links don't break.
- The registers are indexes and never outrank their sources ([AUTHORITY.md](../governance/AUTHORITY.md)).
- Keeping the registers current is ongoing work ([ADR-0023](ADR-0023-continuous-knowledge-base-maintenance.md)).

## Evidence
- [OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram](../owner-briefs/OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram.md) (§3 for ADRs)
- `.claude/plans/kb-governance.md`; [docs/README.md](../README.md); [AUTHORITY.md](../governance/AUTHORITY.md); [GOVERNANCE.md](../governance/GOVERNANCE.md)
