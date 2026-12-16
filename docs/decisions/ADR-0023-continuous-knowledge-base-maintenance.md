# ADR-0023: Continuous knowledge-base maintenance

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0023 |
| Date | 2026-11-11 |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | – |
| Superseded by | – |
| Affected systems | All documentation; every task, milestone and agent brief |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The knowledge base ([ADR-0022](ADR-0022-knowledge-base-and-governance.md)) goes stale unless it is kept current as
the project changes.

## Decision
"This is a permanent development requirement, not a one-time documentation task." Documentation is maintained as part
of the same task that changes the project: features, system changes, bug fixes, architectural decisions, APIs and
dependencies, gameplay behaviour, narrative content, art and audio assets, limitations and debt, meaningful QA,
milestone closure, and new owner feedback or approval. "Do not postpone all documentation updates until the end of a
milestone." Before declaring a meaningful task complete, perform a documentation impact review.

The full policy (the review checklist and how each register is updated): [GOVERNANCE.md](../governance/GOVERNANCE.md).

## Rationale
Recorded only as the owner's words above.

## Alternatives considered
Not recorded (the alternative the owner rules out is a one-time documentation pass).

## Consequences and trade-offs
- Every task costs some documentation time; decisions get a register row or ADR in the same change.
- New owner briefs are archived verbatim and their effects recorded here.
- The validator (`tools/docs/check_kb.py`) reports drift; it never rewrites.

## Evidence
- [OB-2026-11-11-mandatory-addendum-continuous-knowledge-base-and-governance-](../owner-briefs/OB-2026-11-11-mandatory-addendum-continuous-knowledge-base-and-governance-.md)
- [GOVERNANCE.md](../governance/GOVERNANCE.md)
