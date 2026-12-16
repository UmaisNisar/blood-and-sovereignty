# ADR-0015: Closed political vocabulary; new types need the owner

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0015 |
| Date | 2026-11-03 |
| Status | Accepted |
| Provenance | Owner approved (the lists Claude prepared, trimmed) |
| Supersedes | M11 plan F3's 13 political condition types (two were removed before approval) |
| Superseded by | – |
| Affected systems | Family simulation, dialogue conditions, consequences, content pipeline |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
M11 added political effect and condition types. The owner held them back: "Do not treat the 14 political effects,
13 political conditions or new dialogue condition as permanently approved yet," and asked for each type's name,
purpose, parameters, state, an example, and whether existing functionality could do the same.

## Decision
The owner approved the API and closed M11 (GDD §18, 2026-11-03): the intelligence-tier dialogue condition
(`INTEL_TIER_IN`), **14 political effect types** and **11 political condition types** (TDD §5.1). "Attribute at most"
and "night at least" were removed, since a negated "at least" and authored story flags do the same. Adding a new
mechanic, condition type or effect type needs the owner's approval first.

## Rationale
"Keep the lists within the already implemented scope. Do not introduce additional types or expand the system."

## Alternatives considered
The 13-condition list (two types judged redundant and removed).

## Consequences and trade-offs
- Content can only use what the closed lists express; a new idea that needs a new type goes to the owner.
- Some older text still says 13 conditions (Roadmap M11 line, M11 plan limitations; issue register).

## Evidence
- [OB-2026-11-03-m11-consolidated-owner-decisions](../owner-briefs/OB-2026-11-03-m11-consolidated-owner-decisions.md) §3
- [OB-2026-11-03-final-m11-api-approval-and-closure-authorization](../owner-briefs/OB-2026-11-03-final-m11-api-approval-and-closure-authorization.md)
- GDD §18 (2026-11-03, "M11 complete and accepted"); [TDD §5.1](../TECHNICAL_DESIGN_DOCUMENT.md#51-authored-content-custom-resources); `systems/factions/political_effect_data.gd`, `political_condition_data.gd`
