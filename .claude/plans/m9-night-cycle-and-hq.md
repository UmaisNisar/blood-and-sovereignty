# M9: The night cycle and the HQ

Status: ✅ **complete, accepted by the owner on 2026-11-02** (record §6). Not committed.

## 1. Scope (Roadmap M9, read 2026-11-02)
- **Includes:** dusk → night → dawn flow; the HQ location (greybox); the operations board; `OperationData`
  with the five mission templates (GDD §12.2); `OperationResolver` (pure, unit-tested); money, Blood reserve
  and notoriety; one buildable facility; autosave at dawn.
- **Done when:** the player picks a playable operation at dusk, completes it, returns at dawn, sees the
  results of an assigned task and the resources change, builds a facility that visibly changes the HQ, and
  the whole loop survives save and load. Resolver tests cover success, partial success and failure.
- **Needs:** Q-18, Q-21, Q-09, all decided by the owner on 2026-11-02 (GDD §17).
- **Not in M9:** recruits, the Roster, loyalty, turning (M10); families, attribution, family turn,
  reputation, Civilian Harm, intelligence tiers (M11); story unlocks and chapters (M14); art (greybox only).

## 2. Owner decisions this milestone rests on (2026-11-02)
- **Q-09 (option B):** sunlight lethal over minutes, not seconds, and vampires sleep through the day;
  vampires require human blood, and animal blood sustains them but leaves them weak; turning (M10) and
  transition (M10). Death, ageing and folklore stay proposed: **M9 uses none of them.**
- **Q-18:** no calendar. Only the night number advances; no dates, weekdays, months, calendar UI or
  calendar-dependent system.
- **Q-21:** fail forward. Every result has authored consequences; not every operation succeeds; **no hidden
  random failure and no morality score.**
- **Q-16 (deaths):** nothing in M9 can kill a recruit (there are none).

## 3. Decisions (lead; routine and reversible unless marked)
- **D1, the vampire rules in M9.** *Sunlight* is the dawn deadline: a night clock, a warning at first light,
  and at dawn, if Adrian is still out, a **forced retreat** to the HQ (fade, partial results). Never damage,
  death or a game over (GDD §8.2, Q-21). *Feeding:* the HQ's Blood reserve is the faction's stored blood; in
  M9 it is one undifferentiated amount that operations add to or take from. It **does not refill Adrian**
  (M8's "only feeding refills Blood" stands). Its sources and the human/animal distinction (the weakness
  rule) wait for the recruits it feeds and the Blood store (M10 onward). Design proposal.
- **D2, phases.** `dusk` (at the HQ: plan, build, save), `night` (in Gravenholm), `dawn` (transient: resolve,
  report, autosave). A save holds dusk or night, never dawn. **A new game starts in the opening night**
  (phase night, clock stopped, night 0), exactly where M4–M8 start (the street): the opening has no
  deadline because it never had a dusk. The game's real opening is story content (M12/M14). Night 0 ends
  when Adrian sleeps at the HQ; dawn then advances to night 1's dusk.
- **D3, the night clock.** 480 s of play per night (`NightCycle.NIGHT_SECONDS`), first light at 90 s left.
  It runs only in the night phase after a dusk, and is **held** while the tree is paused, a dialogue or menu
  is open, a scene transition runs or Adrian is dead. Saved as whole seconds left. Numbers are tuned at the
  full-game review.
- **D4, beginning and ending the night.** Leaving the HQ at dusk begins the night (NightCycle follows
  `SceneRouter.location_changed`): phase night, the clock starts full, and the planned playable operation's
  `start_consequence` applies. Adrian ends the night by sleeping at the HQ's bed (verb "Sleep", night only).
  The clock reaching 0 outside the HQ forces the retreat; at the HQ, dawn starts in place. Entering the HQ
  at night does not end it. Playable operations are reached on foot (the board names the location); TDD
  §8.3's "choosing one sends Adrian there" is not built.
- **D5, the plan.** At dusk the board plans at most one playable operation (T1–T4) and at most one
  assignment (T5), either optional and changeable until Adrian leaves. Saved with dusk saves.
- **D6, `OperationData` and `OutcomeData`** (`systems/operations/`, lead contract). Playable results come
  from authored conditions (the existing closed list, read through `GameState.world_view()`): success (all
  met), failure (any met), progress (any met → partial), else failure. **Resource changes are outcome
  fields, never story effects**, so Q-53's exclusion of money effects from dialogue and consequences holds.
  An outcome may also name a `csq_…` for story effects. The five templates are an enum; M9 content uses T1,
  T2 and T5.
- **D7, `OperationResolver`** (pure, static, `systems/operations/operation_resolver.gd`):
  - `resolve_playable(succeeded, failed, progressed)`: failed → failure; succeeded → success; progressed →
    partial; else failure.
  - `resolve_assignment(difficulty, rating, loyalty_band, intel)`: score = rating + intel + the band's
    modifier (wavering −1, steady 0, devoted +1; the bands are GDD §10.4's). Score ≥ difficulty → success;
    difficulty − 1 → partial; else failure. **Deterministic**: Q-21 rules out hidden random failure, and
    the board shows the expected result in words before the player commits.
- **D8, the assignee.** No Roster until M10, so the only assignee is a demo stand-in, "your contacts"
  (`NightCycle.DEMO_ASSIGNEE_RATING` 2, band steady). Not a character, not a recruit. M10 replaces it.
- **D9, `Headquarters`** (a new autoload, order 5, after `Vitals`): money (start 30), the Blood reserve
  (start 20, max 100), notoriety (0–100, start 0), the facilities built. **Architecture:** TDD §7 planned
  money and the reserve in `GameState` and notoriety in `Factions` (M11). They are faction resources, not
  story state, so like `Vitals` (M8) they get their own small autoload and section, which keeps M5's
  `StoryState` unchanged. M11 decides whether notoriety moves to `Factions` (with a migration). Money and
  the reserve are shown as numbers (resources); **notoriety never is** (GDD §1A.5): the dawn report says it
  in words, and the debug menu shows the number.
- **D10, the facility: the Map room** (`facility_map_room`, cost 40): +1 intel to every assignment's score
  (GDD §11.1 "better intel"). Built at dusk only, at the HQ's facility slot, through a build prompt. Once
  built, the slot shows a greybox map table. Chosen over the Blood store because its effect is testable now
  (the resolver), while the Blood store's "ethical supply" needs recruits to feed and the reserve's sources,
  which are not decided (D1).
- **D11, `NightCycle`** (a new autoload, order 6): phase, clock, plan, each operation's last result
  (`records`); runs dawn. Contract in `systems/operations/night_cycle.gd`.
- **D12, dawn** (TDD §8.3 order; M11 adds steps 3–6): 1 resolve the assignment; 2 resolve the playable
  operation; 7 apply each outcome (Headquarters changes, then its consequence through
  `GameState.apply_consequence`), record results, build the `DawnReport`; then advance (night + 1), begin
  dusk (clock stopped and full, plan cleared), autosave at the HQ (`loc_demo_hq`, `rest`) and send
  `dawn_reported`. Adrian's Health is restored at dawn (a checkpoint, M8 D9): `Respawn` follows
  `dawn_reported`.
- **D13, saves: version 4** adds two sections after `vitals`: `headquarters` {money, blood_reserve,
  notoriety, facilities: []} and `night_cycle` {phase, clock: {running, seconds_left}, plan: {operation,
  assignment}, records: {op_id: {result, night}}}. The 3 → 4 migration writes literals: headquarters
  {money 30, blood_reserve 20, notoriety 0, facilities []}, night_cycle {phase "night", clock {running
  false, seconds_left 480}, plan {"", ""}, records {}}: an older save is in the opening night. Tested
  against **four genuine version-3 saves** captured from the unchanged M8 build before any M9 change
  (`tests/m9/fixtures/m8_genuine_*`: mid-quest slot 1 and its autosave with Blood 80, completed slot 2,
  failed slot 3).
- **D14, the HQ location** `loc_demo_hq` (greybox, non-canon: no building identity, GDD §11.1 leaves it
  open), built by `tools/world/build_demo_hq.gd` from `build_demo.gd`; a door from the yard's back wall.
  Holds: the save point (`rest` spawn), the operations board, the facility slot, the bed, the door back.
- **D15, demo content** (non-canon, greybox text):
  - `op_demo_broken_seal`, T1 Investigation, the street: starts the M7 quest; success = the quest completed;
    failure = the quest failed; progress = a clue held.
  - `op_demo_quiet_guard`, T2 Infiltration (eliminate), the corridor: success = the guard fed on (a new flag
    set by the guard's own feed consequence; it also sets M8's demo flag).
  - Three T5 assignments with difficulty 2, 3 and 4, so the demo assignee reaches success, partial and
    failure without the Map room, and one step better with it.
- **D16, presentation.** The board, the build prompt and the dawn report are menus (`menu_opened`), so the
  player is blocked and the clock held. The HUD shows the phase and, while the clock runs, the night left as
  a bar (no clock time: Q-18), with a first-light notice. A debug-build HQ screen timer (TDD §11) counts time
  on the board, the build prompt and the dawn report.
- **D17, the M6 study save point stays** a demo checkpoint (it stood in for the HQ and chapter starts).
  Saving there at night stores the night and its clock, so nothing is lost. Whether it stays in the slice is
  decided with the slice's checkpoints (M12).

## 4. Contracts (lead, written before parallel work)
- Data classes: `OperationData`, `OutcomeData`, `OperationRegistry` (`content/operations/operation_registry.tres`),
  `OperationResult`, `NightPhase`, `DawnReport` in `systems/operations/`; `FacilityData`, `FacilityRegistry`
  (`content/facilities/facility_registry.tres`) in `systems/headquarters/`.
- Autoload skeletons with the full API: `systems/headquarters/headquarters.gd` (`Headquarters`) and
  `systems/operations/night_cycle.gd` (`NightCycle`), registered in `project.godot` after `Vitals`.
- `EventBus.operations_board_requested`, `EventBus.facility_slot_used(facility_id)`.

## 5. Ownership
| Agent | Owns (creates or edits) |
|---|---|
| **C1, core and saves** | `systems/headquarters/headquarters.gd` (implements); `core/autoload/save_manager.gd`, `core/save/save_migrations.gd` (version 4, the 3 → 4 step); `core/autoload/game_state.gd` (`reset()` only); `core/main/respawn.gd` (Health at dawn); tests `tests/m9/save_*`, `tests/m9/headquarters_*`, `tests/m9/respawn_dawn_test.gd`; the M6–M8 tests that assume version 3 |
| **C2, the night cycle** | `systems/operations/night_cycle.gd` (implements), `operation_resolver.gd`, `night_clock.gd`, `dawn_resolution.gd` (new); tests `tests/m9/operation_*`, `night_*`, `dawn_*` |
| **C3, the HQ and content** | `tools/world/build_demo_hq.gd` (new), `tools/world/build_demo.gd` (hook), the generated `world/locations/demo/hq.tscn` and `yard.tscn`, `content/locations/location_registry.tres`; `world/components/operations_board_station.gd`, `facility_slot.gd`, `facility_visual.gd`, `hq_bed.gd` (new); `content/operations/`, `content/facilities/` (new), `content/consequences/consequence_registry.tres`, `content/story/flag_registry.tres`, `tools/world/build_demo_combat.gd` (the guard's consequence only); tests `tests/m9/content_*`, `tests/m9/world_*`; the M8 content test for the guard |
| **C4, UI and debug** | `ui/hq/` (new: the board, the build prompt, the dawn report, the HQ screen timer); `ui/hud/` (the night indicator, inside `UI/Hud/Box`); `ui/debug/debug_night_section.gd` (new), `ui/debug/debug_menu.gd`; `core/main/main.tscn`; tests `tests/m9/ui_*`, `tests/m9/debug_*`; the M8 HUD and debug tests if the layout changes |
| **Lead** | Contracts, this plan, `docs/` and `CLAUDE.md`, integration, final verification |
| **QA (after the build settles)** | `tests/m9/qa_*`, `tests/m9/qa_restart/` |

## 6. Record (lead, 2026-11-02)

**Verification:** GdUnit4 1,208 cases (final numbers in the handoff); validator 414 checked, 0 failed;
`check_ledgers --release` valid; restart tests M6, M7, M8 and **M9** pass (two real processes each); M4
playthrough equals M8 (2,843/2,843 on the px rule, 0 shimmer, 0 blips; QA). The whole suite was run once in a
renamed project copy: it writes nothing to `user://saves`.

**Real-game QA** (`tests/m9/qa_*`, injected keyboard and simulated gamepad; no physical controller): the
Done-when loop (opening night → dusk → plan the broken seal and an assignment → play the quest → sleep → dawn
report: success, partial, money 30 → 60, reserve 20 → 25 → build the Map room, table appears, expectations
improve one step); save and load in-process and across processes; a mid-night study save restores the
clock; partial and failure; the forced retreat in the street, mid-fight, with holds and while dead; phase
rules; no notoriety number, clock time or date on release screens. Frame times: HQ 3.44 ms process avg,
street with the clock 5.15 ms.

**Review (independent):** 0 critical, 4 warnings, 6 info.
- Fixed: W1, a combat defeat of the quiet guard now counts (`Enemy.defeat_consequence`); W2, a one-off
  operation leaves the board only after a success or while a failure condition holds; I1, a death mid-retreat
  waits for the respawn; I2, Health above 0 without a respawn releases the dead hold; I5, formatting.
- W3: QA's tests cover it. W4: the docs were updated.
- I3 and I4 accepted as limitations (below).

**QA bugs fixed by the lead:**
- Clock holds survived a new game (`reset()` clears them).
- The report said "forced you back" when dawn arrived at the HQ; it now depends on where dawn caught Adrian.

**Lead additions:** an inspect notice holds the clock; the broken seal briefing shortened.

**Incident:** the owner's real `user://saves/autosave.json` was overwritten at 15:32:10 by a version-4 save
(opening night, the notebook, at the HQ save point, 26 s of play). Only this session's M9 build writes
version 4. No test does it (proven in a renamed copy). The writer was not identified: logs had rotated, and no
editor activity was recorded. The rotation pushed the 08:26 original backup out; copies of the 08:26 and 12:05
files are in the session scratchpad. Nothing was restored (owner's instruction). CLAUDE.md now requires
ad-hoc game runs to redirect `save_dir` first.

**Mutation testing** (isolated copy `BaS M9 Mutants`, kept; stopped early under the owner's
testing-efficiency directive):
- **Run:** 28 mutants, all caught. They covered the resolver boundaries, dawn order, the clock, every clock
  hold, the begin and end night rules, the forced retreat (including death mid-trip and the retry limit),
  board availability after each result, outcomes applied once, night advance, the autosave order and the
  `night_cycle` save refusals.
- **Not run (22 of 50):** the Headquarters rules, the 3 → 4 migration literals and MANAGERS, `reset()`,
  Health at dawn, `defeat_consequence`, the world components' phase gates, the UI and HUD, and the content
  lint.
- **Partly covered by other means:** the genuine-fixture migration tests, the restart tests and the
  agents' deliberate-break checks cover some of these. No mutation evidence exists for them.
- **The copy predates the last two QA fixes. Verified against the final diff:** those fixes only added lines
  (the hold reset in `reset()`, `_dawn_caught_outside`) and changed the `forced_retreat` assignment, which
  was not mutated. All 15 mutated lines of `night_cycle.gd` appear unchanged in the live file. The other 19
  mutated files match the live files by hash.
- **The principal remaining verification risk is the save and money paths:** Headquarters' accounting and
  validation, the 3 → 4 migration and MANAGERS. They are covered by unit tests, the genuine-fixture migration
  tests and the four restart tests, but not by mutation. From M10, such logic gets focused tests and review
  under the risk-based policy (CLAUDE.md).
- Accepted by the owner (2026-11-02). The copy (`scratchpad/m9_mutants/project/`) and its user folder (`BaS
  M9 Mutants`) are kept. No further mutation run.

**Known limitations:**
- `night_cycle.gd` is ~440 lines (~285 of code); the forced-retreat state machine could be its own class.
- After 3 refused trips to the HQ, dawn runs where Adrian stands, and the next door he uses begins the night.
- The save checks don't compare sections with each other.
- The 480 s night, 90 s first light and the demo numbers are untuned; the HQ screen-time share can only be
  judged when a person plays. Greybox only; nothing art-approved.
- Save rows show a real-world save time (M6 behaviour), not an in-game date.
