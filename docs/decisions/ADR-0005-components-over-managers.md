# ADR-0005: Components, not combat or NPC manager autoloads

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0005 |
| Date | 2026-11-01 (proposed); 2026-11-02 (built in M8) |
| Status | Accepted |
| Provenance | Claude proposed; Claude decided (delegated). No owner approval of this decision is recorded |
| Supersedes | – |
| Superseded by | – |
| Affected systems | Combat, enemies and perception, NPCs, abilities, autoloads |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The owner's first brief listed modules. The TDD had to decide which become global autoloads and which live in scenes.

## Decision
No `CombatManager` and no `NPCManager` autoloads. Combat and NPC behaviour are built from components on the scenes
and from scene data.

## Rationale
"Components and scene data cover these" (TDD §13, 2026-11-01).

## Alternatives considered
Manager autoloads for combat and NPCs (the module names in the brief). Why they were not chosen beyond the line above:
not recorded.

## Consequences and trade-offs
- Outcome recorded on 2026-11-02: "M8 built combat on components with no combat manager". M8's only new autoload,
  `Vitals`, held Adrian's Blood and no combat logic; it was removed in M14
  ([ADR-0021](ADR-0021-remove-combat-blood-meter.md)).
- Fights are placed by design, so there is no spawner to coordinate.
- Cross-enemy coordination (M14 addendum 3: guards that notice missing partners and call out) has to be built
  without a central manager. How it was built: TDD §9 "The UX redesign (M14)", addendum 3.
- The current autoload list: `project.godot` and the [autoloads sheet](../systems/autoloads-and-architecture.md).

## Evidence
- TDD §13: "No CombatManager or NPCManager autoloads" (2026-11-01, with its 2026-11-02 outcome)
- [TDD §7](../TECHNICAL_DESIGN_DOCUMENT.md#7-autoloads-singletons); `.claude/plans/m8-combat-core-and-light-stealth.md`
