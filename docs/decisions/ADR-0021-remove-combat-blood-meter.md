# ADR-0021: Remove Adrian's combat Blood meter

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0021 |
| Date | 2026-11-08 |
| Status | Accepted |
| Provenance | Owner instructed (the removal); Claude decided (delegated) (save version 7 and the migration, M14 plan §4C) |
| Supersedes | M8 plan D6–D9 (Blood costs, feeding +40 Blood, the `Vitals` autoload, the `vitals` save section); the Blood rows of GDD §9 and AB §9 |
| Superseded by | – |
| Affected systems | Combat, feeding, abilities, HUD, save and load, autoloads, recruitment (the reserve, unchanged), audio, tests |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
With the three remaining abilities free ([ADR-0020](ADR-0020-three-abilities-all-free.md)), "a numerical Blood
resource no longer serves a meaningful gameplay purpose" (the owner).

## Decision
The owner's instructions:
1. Remove the Blood meter from the HUD.
2. Remove Blood costs, regeneration, depletion and resource-management UI from active gameplay.
3. Blood Veil keeps its short cooldown; Enhanced Senses stays unlimited.
4. "Blood Feeding restores Health and has appropriate target restrictions, animation and vulnerability."
5. Feeding on innocents keeps every narrative consequence and consent rule.
6. "Preserve blood as a narrative, visual and audio concept."
7. "Preserve existing save compatibility. Existing saves must migrate or load safely."
8. "Do not introduce another resource to replace Blood." Keep the HUD minimal, Health primary.
9. Check whether the HQ's Blood reserve is used before removing shared systems; "Do not silently break or remove
   those systems."

As built (TDD §13, 2026-11-08): the `Vitals` autoload and the `vitals` section are removed; **save version 7**, whose
`6 → 7` step drops `vitals`; `AbilityStatus` loses its Blood fields. **The HQ's Blood reserve is kept** for turning and
operations.

## Rationale
Recorded as the owner's words above.

## Alternatives considered
Not recorded. The owner ruled out a replacement resource.

## Consequences and trade-offs
- Old text describing the meter, `Vitals` and `vitals` is marked superseded where it sits (GDD §9 and §11; AB §9;
  TDD and Roadmap by agent D4).
- The reserve's future is open: addendum 4 (2026-11-11) asked for it to be explained and simplified, or proposed for
  removal (an open owner decision, issue register).
- No genuine version-6 slice fixture exists; the `6 → 7` step is tested on made-up data (issue register).

## Evidence
- [OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete](../owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md)
- [OB-2026-11-11-m14-addendum-4-…](../owner-briefs/OB-2026-11-11-m14-addendum-4-living-characters-cinematic-personality-world.md) §8 (the reserve)
- GDD §18 (2026-11-08 row); TDD §13 (2026-11-08, "§4C"); `core/autoload/save_manager.gd` (`SAVE_VERSION`); `core/save/save_migrations.gd`; `project.godot` (no `Vitals`)
