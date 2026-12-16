# KB intake: D2 (play systems)
Append-only. One line per item: what, where, evidence, suggested register and owner. Found while writing the play
system sheets on 2026-11-11, checked against the code. Items already listed in audit A or B are not repeated unless
something new was found.

## Stale or contradicted doc text
- GDD §9 M14 ability table, Enhanced Senses row ("on until toggled off, or until its context ends (dialogue, a menu, a location change, death)"): the code keeps Senses on through menus and dialogue (the look only suspends) and through location changes; only the toggle, death or a load turn it off (`systems/abilities/enhanced_senses.gd` header; M14 plan §5 QA pass 2 O1 lead decision). The table is marked "earlier state", but the §9 summary paragraph says only "on until toggled off". Suggest a one-line note. → D1 (GDD).
- GDD §9 proposed table, Health row ("No passive regeneration outside the HQ and feeding"): nothing regenerates Health anywhere, the HQ included; Health is restored to full by a save point, dawn, a load or a respawn (`core/main/respawn.gd`), and raised only by feeding. → D1 (GDD), or mark as unbuilt `[PROPOSED]`.
- GDD §9 "As built (M8)" Health row ("Full again after resting at a save point, a load or a respawn"): dawn also restores it since M9 (`respawn.gd` `_on_dawn_reported`). Minor. → D1 (GDD).
- GDD §4.1 (2026-11-11, Old Town list "the cathedral, the town council, …"): `content/world/gravenholm_map.tres` puts `place_council` in `dist_heights`, as NB §1 does. Audit A C6b now repeats in the new §4.1 text. Already ISS-097; add the §4.1 location to it. → D4, D1 to mark.
- GDD §4.1 and the map put a hospital on Scholars' Hill; NB §1 lists none (audit A C6c; covered by ISS-097). → D4, D1.

## Code-comment drift (debt; code is not D2's to edit)
- `core/main/respawn.gd` l.8–9: "story state, quests and Blood are kept" — Adrian's Blood meter was removed in M14 (G3). → D4 ISSUES (doc debt).
- `world/components/story_exit.gd` l.49 and `actors/npcs/npc.gd` l.85: "Adrian walks at about 90" — `player.gd` `max_speed` is 56 px/s. → D4 ISSUES (doc debt).
- `actors/npcs/npc.gd` l.8–11 and the "Only IDLE in M5; WANDER and PATROL arrive …" line: NPC frames exist since M13 and routines since M14 (`NpcRoutine`). → D4 ISSUES (doc debt).
- `actors/player/player_melee.gd` l.6: "draws a greybox slash arc … (no attack frames exist)" — the same file's M14 F9 block uses the `claw_<row>` frames and claw streaks. → D4 ISSUES (doc debt).
- `systems/combat/feedable.gd` l.37: `health_gain` "[PROPOSED] values in the M14 plan §5" — the plan §5 values (35/45 Blood, 20/30 Health) are superseded; the live values are the builders' `GUARD_FEED_HEALTH` 20, `KEEPER_FEED_HEALTH` 30, `CREW_FEED_HEALTH` 20. → D4 ISSUES (doc debt).

## Verification evidence
- ISS-010 (42 failing real-game `qa_*` cases at the addendum 3 integration): can be set to **Verified**. All 42 were stale tests, fixed; the 12 acceptance points pass in `tests/m14/qa3_*`; the 2,202-case full regression passed (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11, its addendum 3 bullet). → D4 or the lead (D2 does not edit ISSUES.md).
- (Withdrawn 2026-11-11: the three failing cases I read in `reports/full_m14d.log` were stale tests fixed in that QA, not regressions.)

## Limitations found (for ISSUES)
- Detail for ISS-030 ("the detail is not recorded"): the Factor's walk to the back stair is StoryExit's, and StoryExit has no door, so the stair door does not open for him (`tools/world/build_slice_warehouse.gd` l.428–431, the H1 audit comment). → D4 (amend ISS-030).
- The `KEY` item kind (`core/content/item_data.gd`) has no content: no item uses it. Info only. → D4 ISSUES (info) or GLOSSARY.
- The slice HQ's location id is `loc_demo_hq` (Adrian's room above the chandler's is the demo HQ scene gated by `flag_slice_active`); `Main.start_location` defaults to `loc_demo_street`, used only when Main runs without the title screen. Confusing names, not a bug. → D4 GLOSSARY.
- Blood Veil does not hide Adrian from a guard's cone (he stays targetable; only invulnerable). Not a defect; worth stating if anyone designs stealth around it. → D4 ISSUES (info) or none.

## Decision gaps
- Enhanced Senses, Health, investigation and exploration still have no current design section in the GDD (audit A M8, M11, M12); the sheets now hold the current state. Whether the GDD gets sections or the sheets suffice is a governance call. → lead.
