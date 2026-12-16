# System sheets
Authority: index of the current-state system sheets. The sheets are summaries; the GDD, TDD, NB, AB and decisions
they link to win on any disagreement. Status: current.
Last reviewed: 2026-11-11.

## What a sheet is
One page per system that says what exists **now**, checked against the code, and routes to the documents that
own the design (precedence in [AUTHORITY.md](../governance/AUTHORITY.md)). A sheet never describes planned or
proposed behaviour as built; that goes under "Planned or proposed".

**Implementation status** uses the fixed vocabulary: Not started · Planned · Implemented · Verified · Owner
accepted. "Verified" needs a passing suite or a recorded QA result, cited. Parts built in M14 addendum 4 are
"Implemented (verification in progress, …)" until its QA is recorded. Addenda 3 and 4 were verified on 2026-11-11
(M14 plan §5).

**Keeping them current:** whoever changes a system updates its sheet in the same change. If a sheet and its
source disagree, the source wins and the sheet is fixed. Stale text found in an authority goes to an intake or
the issue register, never silently into the sheet.

## Play systems (D2)

| Sheet | Covers |
|---|---|
| [player-movement.md](player-movement.md) | 8-way movement, facing, input blocks, the player state machine |
| [combat.md](combat.md) | The claw combo, hits, enemy stagger, Health damage, death and respawn |
| [stealth.md](stealth.md) | Sight cones, the four alert states, noises, bodies, the stealth takedown |
| [blood-veil.md](blood-veil.md) | The mist travel on the `dash` action (replaced the dash and Shadow Step) |
| [enhanced-senses.md](enhanced-senses.md) | The investigation mode: dimming, clue rims, enemy outlines, trails, notes |
| [blood-feeding.md](blood-feeding.md) | Feeding: targets, timing, Health gain, consequences, presentation and audio |
| [health.md](health.md) | Adrian's Health: damage, invulnerability, healing, restores |
| [enemies-and-perception.md](enemies-and-perception.md) | The brawler and guard archetypes, their brain, stances and the slice's enemies |
| [npcs-and-routines.md](npcs-and-routines.md) | NPC presence, leaving on foot, routines, witnesses, the entrance scene |
| [dialogue-and-conversation-state.md](dialogue-and-conversation-state.md) | The runner, the StoryBridge, memory, `#face`, clarification beats |
| [quests-and-objectives.md](quests-and-objectives.md) | Quest data and rules, objectives, approaches, outcomes, the objective notice |
| [investigation-and-evidence.md](investigation-and-evidence.md) | Clues, evidence, the investigate verb and disclosure |
| [journal-and-documents.md](journal-and-documents.md) | The notebook journal and the document reader |
| [pocket-items.md](pocket-items.md) | Items: evidence, keys, documents; the Pocket |
| [exploration-and-the-town.md](exploration-and-the-town.md) | Locations, doors, exits, interaction, the slice's places; the town vision (proposed) |
| [map.md](map.md) | The map of Gravenholm, knowledge, "you are here" |

## Meta and technical systems (D3)

| Sheet | Covers |
|---|---|
| [headquarters.md](headquarters.md) | The HQ, facilities, the Blood reserve |
| [recruitment-and-loyalty.md](recruitment-and-loyalty.md) | Recruits, consent, loyalty, turning |
| [family-simulation.md](family-simulation.md) | The four families, dawn events, intelligence tiers |
| [operations.md](operations.md) | The operations board and outcomes |
| [night-cycle-and-dawn-report.md](night-cycle-and-dawn-report.md) | The night timer, dawn and the dawn report |
| [save-and-load.md](save-and-load.md) | SaveManager, versions, migrations, checkpoints |
| [audio.md](audio.md) | AudioManager, cues, buses, settings |
| [ui-and-hud.md](ui-and-hud.md) | HUD, ability bar, notices, hints, menus, `PixelUi` |
| [input-and-controllers.md](input-and-controllers.md) | The input map and glyphs |
| [content-pipelines.md](content-pipelines.md) | Builders, registries, lints |
| [art-pipeline-and-licensing.md](art-pipeline-and-licensing.md) | The M3 art method, ledgers |
| [export-and-builds.md](export-and-builds.md) | Exports and the owner-review build |
| [test-architecture.md](test-architecture.md) | Suites, QA harnesses, restart tests |
| [autoloads-and-architecture.md](autoloads-and-architecture.md) | Autoloads, EventBus, Main, the router |

## The template
Every sheet uses exactly this skeleton (the knowledge-base plan §5A):

```
# <System>
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: <date> (against the code).
Sources: <links to the GDD, TDD, NB and AB sections, decision ids (Q-xx, ADR-NNNN)>
## Purpose
## Player-facing behaviour (as implemented now)
## Rules and constraints (each with its source link or decision id)
## Implementation (key scripts, scenes, autoloads, signals, data, content; paths only, no code dumps)
## Dependencies and interactions
## Status (implementation status from §3, the milestone, and whether verified, with the evidence)
## Known limitations (ISS ids, once D4 assigns them; until then, list them in your intake file)
## Tests (suites, with what they cover)
## Planned or proposed (clearly marked; never described as built)
## History (superseded designs, with links)
```

Numbers quoted in sheets are the code's current exports and constants. Unless a source says otherwise they are
`[PROPOSED]` balance values, tuned at the owner's full-game review.
