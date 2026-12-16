# ADR template

Authority: the form every new ADR follows. Status: reference. Last reviewed: 2026-11-11.

Copy everything below the line into `docs/decisions/ADR-NNNN-<slug>.md` (the next free number; never reuse or
renumber one). Add a row to the [register](README.md) in the same change. Use only the status and provenance values
in the register's "How to read it". Write what the sources record. Where they don't record a date, an approval, a
rationale or the alternatives, write "not stated" or "not recorded"; never fill the gap.

A decision that has a Q-id stays a Q-id (GDD §17); it gets an ADR only if the owner asks for one. When an ADR is
replaced, set its status to Superseded, fill "Superseded by", and keep the text.

---

```markdown
# ADR-NNNN: <title, a short statement of the decision>

Authority: decision record. Status: current (historical once superseded). Last reviewed: <date>.

| Field | Value |
|---|---|
| Id | ADR-NNNN |
| Date | <date decided; "not stated" if unknown> |
| Status | Proposed · Accepted · Rejected · Superseded · Deferred |
| Provenance | Owner instructed · Owner approved · Claude proposed · Claude decided (delegated) |
| Supersedes | <ids, or –> |
| Superseded by | <id, or –> |
| Affected systems | <systems; links to docs/systems/ sheets> |
| Related requirements | <REQ ids, or "see ../project/REQUIREMENTS.md"> |

## Context
<The problem and the forces at the time, from the record.>

## Decision
<What was decided, in the decider's terms. Quote the owner where the owner decided.>

## Rationale
<Why, as recorded. "Not recorded" if no source gives a reason.>

## Alternatives considered
<As recorded, with why each was not chosen. "Not recorded" if none.>

## Consequences and trade-offs
<What this makes easier and harder; constraints it places on later work; known costs.>

## Evidence
- <owner brief, plan section, TDD/GDD row, code path or test that shows the decision and its implementation>
```
