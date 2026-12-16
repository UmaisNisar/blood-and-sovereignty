# Blood & Sovereignty: Development Roadmap

Authority: the milestone sequence, each milestone's scope and its "Done when". Milestone status, acceptance and
evidence are indexed in the [milestone register](project/MILESTONES.md), which wins on status.
Status: current. Last reviewed: 2026-11-11.

> **Superseded (2026-11-11, by the KB governance framework, [OB-2026-11-11 KB brief](owner-briefs/OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram.md)):**
> the version line below. This is the owner-approved sequence (owner, 2026-11-03), not a draft. Current: the header above.

Version 0.1, 2026-11-01. Status: draft for owner review.

## Principles

- **Each milestone is small and independently testable.** It ends with something you can run in Godot
  and check against its "Done when" list.
- **Playable vertical slice before full production.** Milestones 2–14 exist to prove the game is fun and
  that the scope is affordable. Main-story production starts only after the M14 scope review.
- **Greybox first.** Gameplay milestones before the art test is done use Godot's built-in shapes
  (`ColorRect`, `Polygon2D`, debug drawing). That is not placeholder artwork, and none of it ships.
- **Decisions before they block.** Each milestone lists the open questions (GDD §17) that must be
  answered before it starts.
- **One milestone at a time.** Do not build features from a later milestone early.
- **Genre first.** Every milestone is judged against the genre identity (GDD §1A): it should play as a
  gothic action-adventure first. Political features are delivered through Adrian's perspective (places,
  people, reports, missions), never as spreadsheet-style management.

Estimates are deliberately not given. The developer is solo and the art budget is $0 (Q-22, Q-23), but
the release date is still open. Add estimates once the M3 outcome is known. [Not done as of 2026-11-11: no
estimates are recorded; M14 is to measure the slice's build time, [ISS-046](project/ISSUES.md#4-m14-owner-gates-open-until-the-owner-acts).]

## Current sequence (owner, 2026-11-03)

**Status lives in the [milestone register](project/MILESTONES.md)**; the table below is a summary as of 2026-11-11, and
where they differ the register wins. This section keeps the sequence.

The owner revised the sequence after M11 was built. **This is the owner-approved order from now on; the
earlier ordering of M12–M19 is superseded.** Completed milestones keep their names and records (M10 is
"Recruitment and loyalty" as built).

| Milestone | Status |
|---|---|
| M1–M9 | Complete and accepted |
| M10: Recruitment and loyalty | Complete and accepted |
| M11: The family simulation and the manipulation loop | Complete and accepted (2026-11-03) |
| M12: Audio and sound design foundation | Complete and accepted (2026-11-04); its third-party audio stays `candidate` until the owner's listening review at M14 |
| M13: Vertical slice | Implementation accepted by the owner (creative content, art and the Factor stay subject to the M14 review); owner-review build isolated and verified |
| **M14: Scope review, hands-on evaluation and redesign** | In progress (2026-11-07 to 08): the UX redesign from the owner's 20 observations, the ability addendum, addendum 2 (minimal HUD, free abilities, journal, map, feeding, claws) and addendum 3 (three abilities, no Blood meter, a notebook, the board, the motive scene, enemy awareness, notices, dialogue intent, the dawn report) are built and in final QA and review; not accepted (plan `.claude/plans/m14-ux-redesign.md` §4–§4C). Act I does not start before the owner reviews the improved slice. [2026-11-11: addendum 4 (plan §4D: living characters, conversation memory, reactivity, the Factor's entrance, stagger, feeding audio, the town vision) is implemented and, with addenda 1–3, verified on 2026-11-11 (full regression 2,202 cases); the consolidated handoff has not been sent and the owner has not accepted M14. See the [register](project/MILESTONES.md#m14-scope-review-hands-on-evaluation-and-redesign).] |
| M15: Main story, Act I | Planned |
| M16: Main story, Act II | Planned |
| M17: Main story, Act III | Planned |
| M18: Main story integration, polish and release preparation | Planned |
| M18A: Optional content | Deferred until the main story plays end to end and the M14 review is done |

**How the earlier numbers map** (for references written before 2026-11-03, such as decision-log rows and
earlier plans, which are left as written): old M12 (vertical slice) → **M13**; old M13 (slice review and
scope gate) → **M14**; old M14 (prologue and Act I) → **M15**; old M15 (Act II) → **M16**; old M16 (Act III)
and old M17 (finale) → **M17**; old M17A → **M18A**; old M18 (polish, audio, accessibility) and old M19
(release preparation) → **M18**, except the audio foundation, which is now **M12**. New plans use the
current numbers.

---

## Phase 0: Foundation

### M1: Design foundation and project setup ✅ (this milestone)
> **Superseded (2026-11-11):** "(this milestone)" dates from M1. M1 is Owner accepted; date not stated
> ([register](project/MILESTONES.md#m1-design-foundation-and-project-setup)).

- **Delivered:** GDD, TDD, Narrative Bible, Art Bible, this roadmap, project `CLAUDE.md`, an empty Godot
  4.7 project skeleton (folders, `project.godot`, git configuration, licence ledger).
- **Done when:** the owner has reviewed the documents and answered or deferred the open questions marked
  as blocking for M2–M3.

---

## Phase 1: Core technology (greybox)

### M2: Engine setup and technical spike
- **Status (2026-11-01): complete, approved by the owner.** Godot 4.7.2 and the export templates are installed; the project opens
  with no errors. Commands are in `CLAUDE.md`. GdUnit4 6.2.2 is installed and verified, collision layers
  are named, and a headless validator exists.
  - **Renderer:** Forward+, approved by the owner (TDD §2.1).
  - **Pixel snapping:** snap 2D transforms on, snap vertices off. This was decided from automated frame
    analysis rather than an eye test (TDD §2.2).
  - **Camera rules (approved):** whole-pixel camera, no built-in `Camera2D` smoothing, and custom
    smoothing rounds with `floor(v + 0.5)`. They are implemented and visually validated in M4.
  - **Testing:** GdUnit4 6.2.2.
  - **Optional, not blocking:** measure Compatibility on the integrated GPU.
  - **Clean-up:** delete `tests/tech_trial/` before M4 starts; its findings live in TDD §2.1 and §2.2.
    [SUPERSEDED by M4 plan D14 (owner, 2026-11-01): keep `tests/tech_trial/` and `tests/art_scene/` until a
    milestone needs them gone; the folder still exists ([ISS-067](project/ISSUES.md#6-deferred-to-the-full-game-review-owner-m4-onwards)).]
- **Goal:** prove the technical foundations before anything is built on them.
- **Includes:**
  - Install Godot 4.7.x and open the project. Fix anything in `project.godot` the editor flags.
  - Confirm the headless command that checks scripts and project loading, and record it in `CLAUDE.md`.
  - Resolution and camera test: 640×360 with integer scaling at 720p, 1080p and 1440p; camera smoothing
    with and without pixel snapping, judged on jitter. (Done: measured from recorded frames, TDD §2.2.)
  - Lighting test: a greybox room with about 10 `PointLight2D` lights and a `CanvasModulate`, in Forward+
    and Compatibility. Record the renderer choice.
  - Pick the unit-test addon (GUT or GdUnit4) by confirmed Godot 4.7 support; one passing sample test.
    (Done: GdUnit4 6.2.2, `tests/project_settings_test.gd`, checked once by deliberately breaking it.)
  - Name the collision layers in Project Settings (TDD §4.4).
- **Excludes:** gameplay, art, autoloads beyond what the tests need.
- **Done when:** the project opens with no errors; the headless check and the sample unit test run from
  the command line; renderer, snapping and test framework are recorded in the TDD decision log.
- **Needs:** nothing.

### M3: Art direction test and asset pipeline decision (can run alongside M4–M8)
- **Status:** **complete. Approved for closure by the owner on 2026-11-01** (consolidated review).
  - Approved: Adrian's sprites (front, back and side), idle and walk, portrait; 17 street tiles, 11
    interior tiles, 13 props and clues; the test scene; the pipeline, palette, lighting demonstration
    and automated validation. All six asset files are `release-approved`.
  - **Outcome: Mixed** (as recorded at review). The standards and style spec sheet are established (Art
    Bible §11.2), but converting generated references did not work at 32 px; art is authored as
    palette-locked text pixel maps instead.
  - **D11 decided:** Claude-made art is `ai-pixel-map` ("AI-authored pixel maps / deterministically
    rasterized"), disclosed on Steam as Pre-Generated AI content if shipped.
  - **Future work** (not M3): mirrored baked-in lighting; thin Enhanced Senses contrast margins; production light occluders; the placeholder font; animation polish (coat-hem movement); deleting the disposable M2/M3 test scenes when the relevant milestone requires it. The record is in the plan, section 11.

  The detailed plan, with a measurable definition of done, is in `.claude/plans/m3-art-direction.md`.
- **Goal:** a repeatable, **$0** art pipeline, and an honest answer on how far it can carry the Art
  Bible's look. It never blocks technical development: where the pipeline fails, use greybox or
  labelled placeholders.
- **Pipeline (decided, Q-22):**
  - AI-assisted: generated references are converted into pixel art, cleaned up and animated by hand in
    Pixelorama or LibreSprite, checked automatically, and approved individually.
  - Reference images come from ChatGPT's built-in image generation; no other services or
    subscriptions.
  - Each asset records its actual production method (generative AI, AI-assisted, procedural,
    human-made); uncertain Steam cases are flagged for review.
  - Free, commercially usable third-party assets where they fit.
  - A provenance ledger; Steam disclosure of shipped AI content; unapproved assets excluded from
    release (Art Bible §10, §11).
- **Includes:**
  - **Minimal tooling first:** palette files, the conversion script, and a first asset checker with
    tests.
  - **Experiment E1**, static references first:
    - **E1a:** a ChatGPT reference sheet for Adrian (front, side and back). Front and side are
      converted to 32×32 and cleaned up. Checks: proportions and silhouette, front and side
      consistency, palette and outline consistency, readability in the M2 trial room, and cleanup
      time.
    - **E1b** (only if E1a passes): two walk keyframes, to estimate four-direction animation
      feasibility and cost. No full walk cycle in E1.
  - **Environment path:** an AI-assisted tile test (E2) alongside time-boxed free-asset research; then
    one cohesive approach, or greybox.
  - **Full tooling:** the remaining checks, plus a ledger check that fails a release-mode run on
    placeholders or unapproved AI-assisted assets.
  - **The test scene:**
    - a Gravenholm street corner at night, and one candlelit interior;
    - Adrian idle and walking in four directions, plus a portrait;
    - rain, fog, and the **Enhanced Senses** effect (the world dims; clues turn crimson).
  - Deferred: the NPC and the attack-swing presentation test. No combat or animation-system work.
- **Done when:**
  - the owner approves the test scene;
  - every asset has a ledger row; every asset made for the project has a provenance entry with its
    production method and an individual approval status;
  - one outcome is recorded:
    - **A:** the standards are established and a style spec sheet is written, including the prompt
      template;
    - **B:** placeholders, with a limitations report;
    - **Mixed:** some of each.
- **Needs:** nothing blocking; Q-05 and Q-26 were decided on 2026-11-01.
  - Before E1a's first image, the owner turns off ChatGPT's "Improve the model for everyone" setting
    and confirms the live terms.
  - D12 (licence tolerance) is needed only if third-party assets are used.

### M4: Player movement and world foundation
- **Status:** ✅ **complete (accepted by the owner on 2026-11-01)** on the implementation, automated
  tests, scripted playthrough, validator and code review. Not yet committed.
  - **Deferred to the full-game review** (owner, 2026-11-01): the manual visual acceptance of the camera
    with real art in motion (TDD §2.2), physical-controller testing, and the final assessment of movement
    feel (including the 56 px/s walk speed). The owner reviews and plays the game once it is complete;
    that review is the manual acceptance gate.
  - Built: the `Main` scene, three demo locations (a street, a study and a yard) from the approved M3
    art, `SceneRouter` with fades, doors and edge exits, 8-direction movement with 4-direction facing,
    the whole-pixel camera, interaction (doors, inspectables, an NPC hook with no NPC placed), and the
    prompt and inspect notice. Details: TDD §2.2, §4, §7, §9 "Player"; decisions in TDD §13.
  - **New autoload: `EventBus`**, brought forward from M5 (TDD §7). M5 adds its own signals to it.
  - Walk speed 56 px/s is the lead's choice, to be tuned in the full-game review.
  - The record and known limitations are in `.claude/plans/m4-world-foundation.md`, section 5.
- **Includes:** the persistent `Main` scene; the location template; `SceneRouter` with fades, spawn
  points and exits; player movement in 8 directions with a 4-direction facing; the camera, which
  follows in whole pixels per the camera rules in TDD §2.2 (no `Camera2D` position smoothing); the
  `Interactable` component; the input map with keyboard **and** controller bindings.
- **Done when:** in a greybox two-location test (a street and an interior), the player walks between them
  through doors with keyboard and controller, arrives at the correct spawn point, and can trigger an
  interactable that prints a message. The camera follows the TDD §2.2 rules. The **owner validates it by
  eye** with real assets from the M3 art test (Adrian walking through a lit location) and sees no
  jitter, shimmer or player shake. This is the visual check that M2's measurements could not replace.
  (Owner, 2026-11-01: this check, physical-controller testing and the movement-feel assessment are
  deferred to the full-game review; M4 was accepted without them.)
- **Needs:** nothing outstanding. Q-27 was decided on 2026-11-01: controller support, keyboard and
  gamepad from M4.
- **Decided 2026-11-01:** there is no separate exploration milestone. M4 stays the world foundation
  (movement, camera, locations, scene transitions, doors, interactables, controller input), and
  Gravenholm's explorable content is built by the main-story milestones.

### M5: Dialogue and game state
- **Status:** ✅ **complete (accepted by the owner on 2026-11-02)** on the implementation, 337/337 automated
  tests, the real-game QA scenario, the validator and the independent code review (acceptance evidence:
  `.claude/plans/m5-dialogue-and-game-state.md` §5). Not yet committed.
  - **Deferred to the full-game review** (owner, 2026-11-02): the physical-controller test; NPC readability and final NPC art; NPC portraits and the final font; the
    dialogue box's position and other presentation refinements; and the final gameplay-feel and presentation
    review.
    Nothing visual from M5 is art-approved: the NPCs are greybox, the font is a placeholder.
  - **Dialogue Manager v4.1.0 stays** (TDD §8.1, §13). Its evaluation was planned in TDD §8.1/§8.4.4, and it
    is contained behind the four-method `StoryBridge` (lint plus a run-time filter). **Reassess v4.2.x** once
    it has matured: whether the import-time leak noise is gone and whether the `_unlink()` workaround can go.
  - Built: `GameState` (flags, counters, items, NPC attitudes, the choice record, the night, and its save
    section); the condition and story-effect types whose state `GameState` owns; `ConsequenceData`;
    the character, consequence, flag and choice-tag registries; Dialogue Manager behind a four-method
    `StoryBridge`; the dialogue box; greybox NPCs drawn in code; `PresenceCondition`; the demo
    conversation in the yard. Details: TDD §4.3, §5, §6.2, §7, §8.1, §8.4, §9; decisions in TDD §13.
  - **Dialogue Manager v4.1.0 is adopted** (TDD §8.1, §13). Its two known issues (editor leak noise on
    `--import`, a reference cycle worked around until v4.2.x) are recorded there.
  - **Moved out** (M5 plan D2, D3): quest conditions and effects to M7; recruit state, loyalty band and
    recruit-state effects to M10; intelligence tier and `ConsequenceData`'s political fields to M11.
  - The record and known limitations are in `.claude/plans/m5-dialogue-and-game-state.md`, section 5.
- **Includes:** the dialogue spike (TDD §8.1: Dialogue Manager addon or custom); `EventBus`; `GameState`
  flags, counters and items; a styled dialogue box with portrait slot, name, choices and text speed;
  `PresenceCondition`.
- **Done when:** talking to a test NPC offers a choice; one answer sets a flag; the flag changes that
  NPC's next line **and** makes a second NPC appear. The addon-or-custom decision is in the TDD log.
- **Player-driven dialogue** (GDD §8A, owner requirement 2026-11-01; TDD §8.4) `[PROPOSED]`:
  - **Also includes:**
    - the spike judged against the revised criteria (TDD §8.4.4);
    - `ConsequenceData` and story effects;
    - the condition and story-effect types approved under Q-53 (items waited for Q-20; built in M7);
    - NPC attitudes and the choice record in `GameState`;
    - responses that carry an approach.
  - **Also done when:**
    - the test NPC offers three responses with different approaches, one of them unlocked only by a
      story flag or a recorded choice tag;
    - two responses share one `ConsequenceData`;
    - the chosen response leaves a different NPC attitude, which changes a later line;
    - table tests cover every new condition and story-effect type, and the dialogue lint passes.
- **Needs:** nothing outstanding. Q-53, Q-54 and Q-55 were decided on 2026-11-01.

### M6: Save, load and debug tools
- **Status:** ✅ **complete (accepted by the owner on 2026-11-02)** on its implementation, 494/494 automated tests, the two-process restart test, real-game QA with corruption and recovery in the real menus, the independent review (0 critical, both warnings fixed) and a clean validator and release ledger. Not yet committed.
  - **Acceptance evidence:** `.claude/plans/m6-save-load-and-debug.md` §5, including the restart test
    (`tests/m6/qa_restart/`) and the corruption and recovery results (TDD §6.5).
  - **Kept as approved:** the save architecture (atomic write with a backup, reading that never trusts
    the file, state applied while the screen is black) and the migration mechanism (TDD §6).
  - **Deferred to the full-game review** (owner, 2026-11-02): physical-controller testing and all visual
    and feel review. Nothing visual from M6 is art-approved: the menus use the placeholder font and
    greybox presentation, and the debug menu is a developer tool.
  - Built: the `SaveManager` autoload (JSON, three slots plus the autosave, atomic writes with a backup,
    versioning with a migration chain, reading that never trusts the file); a `SavePoint` in the demo
    study as the stand-in checkpoint; the pause, load and save menus; the debug menu (flags, jump,
    items). Details: TDD §4.1, §4.3, §6, §7, §9 "Menus", §11; decisions in TDD §13.
  - **The save write never renames onto an existing file:** on Windows, Godot 4.7.2's rename deletes the
    target before moving (TDD §6.1).
  - **Migrations (D4):** M6 writes the first save format there has ever been, so no real migration exists.
    The mechanism is built and proven with a test-only `1 → 2` step on a hand-edited version-1 file,
    loaded through the real load path. The first real migration is written with the first real format
    change (TDD §6.4).
  - **The manual restart check is automated** (M6 plan §1): the owner doesn't playtest individual
    milestones, so two real game processes do it. One sets a flag, saves at the checkpoint and quits; a
    second starts fresh, loads and checks. QA was still writing this test when this was written. [Superseded:
    the test exists, `tests/m6/qa_restart/`.]
  - The record and known limitations are in `.claude/plans/m6-save-load-and-debug.md`, section 5.
- **Includes:** `SaveManager` (JSON, atomic writes, versioning, checkpoint saves); save and load menus;
  the debug menu for debug builds (set and clear flags, jump location, add items).
- **Done when:** a unit test does a save round trip of every current manager; manually, setting a flag,
  saving, quitting, restarting and loading restores the flag and the checkpoint location; a hand-edited
  old-version save file is migrated by a tested migration. The round trip includes NPC attitudes and the
  choice record (TDD §8.4.2).
- **From M5:** `GameState.to_save_data()` / `load_save_data()` already exist; M6 wired them in
  unchanged. **Confirmed in M6** (2026-11-02): the night is saved only in `game_state.night` (TDD §6.2;
  `checkpoint.night` was dropped in M5).

### M7: Quests, evidence and investigation
- **Status:** ✅ **complete (accepted by the owner on 2026-11-02)** on automated evidence: 730/730
  automated tests, both restart tests, real-game QA with simulated input, mutation testing, the independent
  review (0 critical, all 3 warnings fixed) and a clean validator and release ledger. Not yet committed.
  The record, the decisions as built and the known limitations are in
  `.claude/plans/m7-quests-evidence-investigation.md`, section 6.
  - **Acceptance evidence** (lead, 2026-11-02): 730/730 GdUnit4 tests; validator 251 checked, 0 failed;
    `check_ledgers --release` valid; both restart tests pass (M6, and M7's
    `tests/m7/qa_restart/run_restart_test.py`: a quest mid-way survives a real save, quit and fresh-process
    load); the M4 playthrough's camera numbers identical to M4. Real-game QA with simulated input, 13
    scenario tests (`qa_quest_scenario_test.gd` 9, `qa_migration_scenario_test.gd` 4), covered both
    approaches, Enhanced Senses, the journal, the debug quest controls, the three genuine M6 saves through
    the real load menu, and invalid version-2 files refused. Mutation testing in isolated copies: about 200
    deliberate breaks, all caught except one equivalent mutant. The independent review found 0 critical and
    3 warnings, all fixed (fail passes and the round limit, the journal's objectives, `GameState.reset()`
    resetting quests).
  - **Kept as permanent backward-compatibility evidence:** the genuine M6 save fixtures
    (`tests/m7/fixtures/m6_genuine_*.json`) and the M6-to-M7 migration tests.
  - **Closed on 2026-11-02:** Q-20 (inventory scope) is **confirmed by the owner** (GDD §17). The dialogue
    addon's editor update check is **off on this machine**: the lead set `"check_for_updates": false` in the
    per-machine config (CLAUDE.md, TDD §8.1), with the editor closed; only that key changed.
  - Built: the `Quests` autoload (after `GameState`) with `QuestBook` and the pure `QuestRules`;
    `QuestData`, `ObjectiveData`, `ApproachData`; evidence and key items (`ItemData`) with item and quest
    registries; the item and quest conditions and story effects and four more bridge methods; the follow-up
    order in `ConsequenceRunner`; save version 2 with the first real migration; Enhanced Senses
    (`senses`, the M3 look ported; `SensesHighlight`, `SensesReveal`); the journal (`journal`); the debug
    menu's item registry and Quests page; the non-canon greybox quest `quest_demo_broken_seal` with its
    design notes in `docs/quests/`. Details: TDD §3, §4, §5, §6, §7, §8.1, §8.2, §8.4, §9, §11; decisions
    in TDD §13.
  - **Not built, as planned:** the evidence cue on dialogue responses (GDD §8A.2 "may"); Blood costs for
    Senses (M8) and its story unlock (M14 [old numbering: now M15]); money (M9). The demo quest has no failure path; fixture quests
    prove failure and recovery.
  - **Deferred to the full-game review** (owner's standing instruction): visual, feel and
    physical-controller review. Senses use the M3-approved look with no new art; the journal is greybox
    presentation with the placeholder font.
- **Includes:** `Quests` autoload and `QuestData`; evidence and key items; a minimal journal; Enhanced
  Senses as an investigation mode (highlights clues); explicit content registries.
- **Done when:** a greybox investigation quest works from start to finish: find three clues (one visible
  only with Enhanced Senses), use the evidence in a dialogue to unlock an option, complete the quest, and
  have it survive save and load.
- **Branching quests** (GDD §8A; TDD §8.4) `[PROPOSED]`:
  - **Also includes:** quest approaches, a convergence objective, failure and recovery, recorded
    approaches and outcomes, quest path tests, and the content lint. **Moved from M5** (M5 plan D2): the
    quest status, approach and outcome conditions and the quest story effects (start, complete an
    objective, record the approach or outcome, fail), with their table tests and `StoryBridge` methods.
  - **Also done when:**
    - the greybox quest has a design note in the quest-design template;
    - it offers two approaches (for example Talk or Sneak) that converge on the same objective;
    - each approach leaves different state, which a later line reads;
    - a quest path test runs both approaches.
- **Needs:** nothing outstanding. **Q-20 (inventory scope) was decided on 2026-11-02**, by the lead under
  the owner's M7 delegation, and **confirmed by the owner** the same day (GDD §17): evidence and key items
  only, each held or not; money with the HQ (M9). It unlocked the deferred item conditions and effects (Q-53) that the
  evidence-in-dialogue check depends on.
- **From M6:** the `quests` save section is the first real format change. Add `Quests` to
  `SaveManager.MANAGERS`, bump `SAVE_VERSION` to 2 and write the first real migration with its test
  (TDD §6.3, §6.4). The debug menu's items take ids from the item registry once one exists. **Done in M7:**
  `SAVE_VERSION` 2, the `1 → 2` migration tested against three genuine M6 saves, and the debug menu's item
  registry.

### M8: Combat core and light stealth
- **Status:** ✅ **complete (accepted by the owner on 2026-11-02)** on 1,034/1,034 automated tests,
  real-game QA with simulated input, the two-process restart test, mutation testing in isolated copies and
  the independent review (0 critical, all 3 warnings fixed). The record, the decisions as built and the QA
  results are in `.claude/plans/m8-combat-core-and-light-stealth.md`, sections 5 and 6. Not yet committed.
  - **Not yet satisfied, deferred by the owner (2026-11-02):** the "Done when" item **"a playtester other
    than the developer finds the combat readable"** has not been assessed. It is deferred to the
    complete-game review, with all visual review, physical-controller testing and the gameplay-feel
    assessment.
  - **Kept open:** Q-09 (vampire rules; M8 depends on no vampire rule, and none is assumed; decided
    2026-11-02, after M8) and Q-59 (the choice tag for feeding on a hostile human, open until M12 needs it).
    [Superseded: Q-09 decided 2026-11-02 (option B); Q-59 decided 2026-11-04 (option A, no moral tag). GDD §17.]
    Every known limitation below stands.
  - **Evidence** (lead, 2026-11-02): 1,034/1,034 GdUnit4 tests in 104 suites; validator 343 checked, 0
    failed; `check_ledgers --release` valid; the M6, M7 and new M8 restart tests pass (M8: Blood spent, saved
    at the study, quit, and loaded in a fresh process); the M4 playthrough's camera numbers equal M4's
    (2,843/2,843 on the px rule, 0 shimmer, 0 blips); the M3 art scene captures with 0 errors; real-game QA
    with simulated keyboard and gamepad input: 24 scenario tests across the arena, corridor, abilities and
    death; mutation testing in isolated copies (all caught; details in plan §5). The independent review found 0 critical and 3 warnings, all fixed (an interrupted feeding no
    longer alerts the guard; enemy tell rims stay visible while Adrian overlaps the enemy; the corridor's
    alarm and leash reach).
  - **Built:** `Health`, `Hitbox`, `Hurtbox`, `DamageInfo`, `CombatLayers`, `Feedable` (no combat manager);
    the `Vitals` autoload with Adrian's Blood [SUPERSEDED by OB-2026-11-08 Blood decision: `Vitals`, Adrian's Blood
    and the `vitals` save section were removed in M14, save version 7]; the 3-hit combo, dash, Blood Bolt, **Shadow Step** and
    feeding; Enhanced Senses' Blood cost and combat tells; death and respawn at the last checkpoint; one
    enemy archetype (the brawler) with a readable wind-up and a stagger; one guard with a patrol, a sight
    cone plus line of sight, the three alert states, an alarm and a stealth takedown; hit flash, hit-stop,
    whole-pixel screen shake, 1×1 sparks; the HUD; the debug combat clock, hitbox overlay and Combat page;
    save version 3 with the `2 → 3` migration tested on four genuine M7 saves; the greybox arena and
    corridor, reached from the demo yard. Details: TDD §3, §4, §6, §7, §9, §11; decisions in TDD §13; GDD
    §8.4, §9; Art Bible §7, §8.3, §9.
  - **Scope addition:** Shadow Step (GDD §9, an Act II ability) was **brought into M8 by the owner's M8
    brief**. Like Enhanced Senses, all three abilities are available from the start until story unlocks
    exist (M14). [Old numbering: story unlocks are now M15 or later. SUPERSEDED by M14 (addendum 3 and the Blood
    decision, 2026-11-08): the dash and Shadow Step became Blood Veil; Blood Bolt was removed; Veil, Senses and
    Feeding are free. M14 plan §4C.]
  - **Not built, as planned:** Dominate; the non-combat uses of Blood Bolt (objects, switches) and Shadow
    Step (barred gates, gaps), which need sneak and puzzle content (M12 onward); story unlocks (M14); [old numbering:
    M12 → M13, M14 → M15] more
    archetypes, bosses and family behaviours; light/shadow visibility, noise and body hiding (Q-19); a
    screen-shake option (the options menu, M18; a debug toggle now); enemy pathfinding (enemies walk
    straight and slide along walls).
  - **Deferred to the full-game review** (owner, 2026-11-02, on accepting M8): "a playtester other than
    the developer finds the combat readable" (not yet assessed), and all visual, feel and physical-controller review. **No
    physical controller was tested.** Everything visual is greybox: enemies, attacks, bolt, Shadow Step,
    HUD, cone and glyphs are code-drawn palette shapes, nothing is art-approved, and the translucent sight
    cone blends off-palette pixels (for the art review).
  - **Known limitations** (accepted): a pause or menu cancels a running swing or dash (harmless); an unaware
    brawler can be fed on in principle, but with its 96 px aggro it practically always notices Adrian first,
    so only the guard's takedown is a real stealth feed; loading a save while dead revives Adrian at
    `load_finished`, after the fade-in, so he is seen in his defeated look for about 0.3 s; the corridor
    stores the guard's and brawler's tuning as instance overrides (re-run the demo builder if the defaults
    change); scripts over about 300 lines: `enemy.gd`, `save_manager.gd`, `debug_menu.gd`, `player.gd`.
  - **Open:** Q-09 stays open and wasn't needed (decided 2026-11-02, after M8). Which choice tag feeding
    on a hostile human records is a story decision, now Q-59 (GDD §17); the demo records a flag only. [Q-59
    decided 2026-11-04: no moral tag.]
- **Includes:** `Health`, `Hitbox`, `Hurtbox` components; the 3-hit combo, dash and Blood meter; Blood
  Bolt; feeding; one enemy archetype with a readable wind-up; one guard with patrol, sight cone and the
  three alert states.
- **Done when:** in a greybox arena, the player can defeat two enemies using melee, dash and Blood Bolt,
  refill Blood by feeding, and die and respawn at the checkpoint; in a greybox corridor, a guard notices
  the player only inside the sight cone and with line of sight, and an alarm starts a fight. A playtester
  other than the developer finds the combat readable.
- **Needs:** nothing outstanding. **Q-19 (stealth depth) was decided by the owner on 2026-11-02:** light
  stealth (GDD §8.4). **Q-09 (vampire rules) stays open and is not needed by M8** (owner, 2026-11-02): M8 is
  built without depending on any vampire rule, with one kind of damage, human greybox enemies, no sunlight,
  and feeding on humans as the established premise. (Q-09 was decided on 2026-11-02, after M8.)
- **Note:** Q-44 is decided: combat is mandatory but not dominant, about 25–35% of play time. This
  milestone adds the debug combat-time timer (TDD §11), and enemy variety comes from behaviour variants
  (GDD §9), not new mechanics.

---

## Phase 2: Game systems for the slice

### M9: The night cycle and the HQ
- **Status:** ✅ **complete (accepted by the owner on 2026-11-02)** on 1,208/1,208 automated tests, real-game
  QA covering every "Done when" item, the M9 two-process restart test, the genuine M8 save fixtures and the
  version 4 migration, a clean validator, a valid release ledger and the independent review (no unresolved
  critical issue). Mutation testing (isolated copy, stopped early by the owner's testing-efficiency directive and
  accepted): **28 of 28 mutants caught**: the resolver, dawn order, the clock and its holds, the begin and
  end night rules, the forced retreat, board availability, outcomes applied once, the night advance, the
  autosave order and the `night_cycle` save refusals. **22 not run:** Headquarters' rules, the 3 → 4
  migration literals and MANAGERS, `reset()`, Health at dawn, `defeat_consequence`, the world components'
  phase gates, the UI and HUD, and the content lint. **The principal remaining verification risk is the save
  and money paths** (unit-, fixture- and restart-tested, not mutation-tested). Details in plan §6. The plan and its decisions are in `.claude/plans/m9-night-cycle-and-hq.md`. Not yet committed.
  Visual, controller and feel review stay deferred to the complete-game review. M10 was blocked on Q-60 until
  the owner decided it on 2026-11-02.
  - **As built:** the `Headquarters` autoload (money 30, Blood reserve 20 of 100, notoriety 0 of 100,
    facilities) and the `NightCycle` autoload (phase, a 480-second night clock with first light at 90
    seconds left, tonight's plan, each operation's last result, dawn), both new and between `Vitals` [removed in M14] and
    `SaveManager` (D9, D11: a deviation from the TDD's plan, recorded in TDD §13); `OperationData` and
    `OutcomeData` with the five templates as an enum; the pure `OperationResolver`, `NightClock` and
    `DawnResolution`; the greybox HQ `loc_demo_hq` with the board, a save point, the bed and the Map room's
    slot; the operations board, the build prompt, the dawn report, the HUD's night row and the debug Night
    page with the HQ screen timer; save version 4 with the `3 → 4` migration tested on four genuine M8
    saves. Details: TDD §3, §5, §6, §7, §8.3, §9, §11, §13; GDD §8.2, §11, §11.1, §12.2.
  - **Decisions as built:** a new game starts in the opening night, with no deadline (D2); the clock is
    held by pause, dialogue, menus, inspect notices, transitions and death (D3); leaving the HQ at dusk
    begins the night, sleeping at its bed ends it, and running out of time forces a retreat to the HQ with
    partial results, never damage or a game over (D1, D4); deterministic results, with the expected result
    shown in words (D7, Q-21); the demo assignee "your contacts" until M10 (D8); the Map room, +1 intel
    (D10); dawn autosaves at the HQ and restores Health (D12); the demo uses T1, T2 and T5 (D15).
  - **Review decisions:** an enemy's `defeat_consequence`, so beating the corridor guard in combat also
    completes its operation (W1); a one-off operation leaves the board only after a success, or while a
    failure condition holds (W2); a death during the forced retreat waits for the respawn (I1); Health
    above 0 without a respawn releases the clock's hold (I2).
  - **From M8, resolved:** the Blood reserve lives in `Headquarters`, not `GameState`, and **does not
    refill Adrian** (D1, D9). Dawn restores Health, as resting at a save point does (the HQ has one); the
    study's save point stays as a demo checkpoint (D17).
  - **Known limitations** (accepted): `night_cycle.gd` is about 430 lines; after 3 refused trips to the
    HQ, dawn runs where Adrian stands (practically unreachable); the save checks don't compare sections.
- **Includes:** dusk → night → dawn flow; the HQ location (greybox); the operations board; `OperationData`
  with the five mission templates (GDD §12.2); `OperationResolver` (pure, unit-tested); money, Blood
  reserve and notoriety; one buildable facility; autosave at dawn.
- **Done when:** the player picks a playable operation at dusk, completes it, returns at dawn, sees the
  results of an assigned task and the resources change, builds a facility that visibly changes the HQ,
  and the whole loop survives save and load. Resolver tests cover success, partial success and failure.
- **Needs:** nothing outstanding. Q-18 (no calendar), Q-21 (fail forward) and Q-09 (vampire rules,
  including sunlight for the dawn deadline) were decided by the owner on 2026-11-02 (GDD §17).
- **From M8:** the HQ's **Blood reserve** is a faction resource, planned for `GameState` (TDD §6.2, §7). It
  is **not Adrian's Blood meter**, which M8 built in the `Vitals` autoload and saves in the `vitals` section.
  [SUPERSEDED by OB-2026-11-08 Blood decision: Adrian has no Blood meter since M14; the reserve is unchanged and
  its future is open, [ISS-022](project/ISSUES.md#3-m14-open-product-items).]
  M9 decides how the two relate, if at all (for example whether the reserve can refill Adrian), as a
  design proposal. The HQ is where Health regenerates (GDD §9, proposed); until it exists, M8's study save
  point stands in for it.

### M10: Recruitment and loyalty
- **Status (2026-11-02): complete, accepted by the owner on 2026-11-02** after two closure fixes: the
  disclosure tells a known failed turning as known, and an assignment's dawn report names whoever went
  (TDD §13). Test numbers, the real-game QA record, the restart test and the mutation scope are in plan §4. The plan and its
  decisions are in `.claude/plans/m10-recruitment-and-loyalty.md`. Not yet committed. Visual, controller and
  feel review stay deferred to the complete-game review.
  - **As built:** the `Roster` autoload (6, before `NightCycle`: a deviation from the TDD's plan, recorded
    in TDD §13) with recruit states, loyalty bands, consent, turning, transition and the betrayal warning;
    `RecruitData`, the recruit registry and the loyalty rule table; the pure `LoyaltyRules`,
    `TurningRules`, `BetrayalRules` and `RosterSection`; `RecruitmentFlow`, the only path to recruiting,
    consent and turning; `GameState.choice_recorded`, which feeds the loyalty rules; the
    `RECRUIT_STATE_IN` and `LOYALTY_BAND_IN` conditions, the `SET_RECRUIT_STATE` effect (met, candidate,
    refused) and two bridge methods; the HQ roster desk, roster panel and recruitment flow screen; the
    board's "Who goes" choice, the dawn report's roster lines and the debug Roster page; one demo human
    recruit (non-canon) with a conversation offering `kept_word` and `broke_deal`; save version 5 with the
    `4 → 5` migration tested on three genuine M9 saves; the recruit lint and the consent guard test; the
    design of Seraphina's relationship state (TDD §10; built in M15). Details: TDD §3, §5, §6, §7, §8.3,
    §8.4, §9, §10, §11, §13; GDD §10.3–§10.5.
  - **Decisions as built:** consent must be current: every turning goes disclosure → ask → turn, a declined
    ask withdraws earlier consent, and a turning uses up the agreement (lead); the turning result is
    authored through `turning_fails_if`, never random (E6, `[PROPOSED]`); turning costs 30 of the HQ's
    Blood reserve, paid either way, at dusk at the HQ, then 3 transition nights; only defectors betray, by
    authored conditions, after a Wavering dawn (E7, W3); a planned assignee who can no longer go is cleared.
  - **Review decisions:** the debug menu can't make transitioning or active except from those states (W1);
    a defector's betrayal needs a wavering band plus a non-negated condition not about its own state or a
    band (W2); betrayal only after a saved `warned` from an earlier dawn (W3); an unknown recruit has no
    band; `PresenceCondition` follows `Roster.changed`.
  - **Known limitations** (accepted): `roster_manager.gd` and `night_cycle.gd` are over the ~300-line
    guideline; `WorldView` and `ConsequenceRunner` find the `Roster` autoload themselves; `choice_recorded`
    comes after the quest fail checks (one change late; no content relies on it).
  - **Technical debt carried forward** (owner, 2026-11-02; not M10 work): the size of `roster_manager.gd`
    and `night_cycle.gd`, the direct `Roster` autoload coupling, and the missing real-game scenarios for
    a failed turning and a betrayal. Reassess each only when those systems are next modified.
  - **Not in M10** (plan §1): a demo defector or betrayal scene, leaving through low loyalty, personal
    storylines, the Infirmary, Seraphina's state as code (M15), families (M11).
- **Includes:** `Roster` with recruit states and loyalty bands; loyalty rules from tagged choices (pure,
  tested), with tags for both violent and manipulative methods; turning, with cost, recovery nights, the
  failed-turning outcome (Q-09: the candidate stays human, can't be turned again, never dies) and
  **informed consent** (no code path turns an unwilling character); the HQ roster panel; the design (not
  the content) of Seraphina's separate relationship state, including the Ruptured state and the violation
  record (GDD §7A.3).
- **Done when:** one test recruit can be met, recruited, turned, and assigned to an operation; two
  choices with different tags change loyalty in opposite directions (one of them a manipulation tag); a
  recruit who has not given informed consent cannot be turned by any in-game action; all of it survives save and load.
- **Also** `[PROPOSED]` (GDD §8A.5–8A.6):
  - Choice tags recorded by dialogue feed the loyalty rules.
  - Seraphina's state design reads the same tags.
  - Informed consent is recorded only by the recruitment flow after explicit consent; the lint and a
    test prove that no dialogue file or consequence bundle can record it (Q-53).
  - Seraphina's state design (M10) also settles the deferred Seraphina relationship conditions (Q-53).
  - The milestone is also done when a tag recorded by a dialogue response changes loyalty.
  - **Also includes, moved from M5** (M5 plan D2): the recruit state and loyalty band conditions and the
    recruit-state effects (met, candidate, refused), with their table tests and `StoryBridge` methods.
- **Betrayal** `[ESTABLISHED]` (Q-60, GDD §10.3): only defectors can enter the betrayed state, only through
  authored conditions evaluated without randomness, with warning signs first; low loyalty alone never
  triggers it, and betrayal never kills. No return rule in code. M10 builds and tests the rule without a
  demo betrayal scene.
- **Needs:** nothing outstanding. Q-60 (betrayal: option A, defectors only, with return rule (ii)), Q-16
  (deaths only) and Q-09 (turning, the failed-turning outcome, transition) were decided by the owner on
  2026-11-02 (GDD §17).
  Q-57 and Q-58 were decided on 2026-11-01. (Q-10 and Q-17 were decided on
  2026-11-01: informed consent is required, and there is no player-facing morality meter.)
- **Note:** Seraphina is not on the roster (Q-35, decided). Romance scenes are not built until M15.

### M11: The family simulation and the manipulation loop
- **Status: complete, accepted by the owner on 2026-11-03** (built and verified 2026-11-02; the owner's
  decisions and API approval 2026-11-03). The plan and its decisions are in
  `.claude/plans/m11-family-simulation.md` (F1–F10, closure §5); the test numbers, the real-game QA
  record, the balance run, the restart test, the mutation scope and the review are in plan §4. Q-61
  (exposure) and six lead decisions were decided by the owner on 2026-11-03 (below). Not committed. Visual, controller and feel review stay deferred to the complete-game review.
  - **As built:** the `Factions` autoload (8, after `NightCycle`, as the TDD planned) with a `PoliticsState`
    and the night's queue of political consequences; `PoliticsContent` with the four families (GDD
    §12.4.1–12.4.2's proposed profiles), one test key figure, six test events (one per category), rumours and
    assessment phrases; the closed `PoliticalEffectData` (14 types) and `PoliticalConditionData` (13 [11 approved by the owner on 2026-11-03, below]) lists
    and `HarmEventData`; `ConsequenceData.political_effects` and `harm`, applied at dawn; the `INTEL_TIER_IN`
    condition and the bridge's `intel_tier_is` (approved by the owner, 2026-11-03: `INTEL_TIER_IN`, 14 effect
    types, 11 condition types); the pure rules (`PoliticalEffectApplier`,
    `PoliticalConditionEvaluator`, `Attribution`, `FamilyTurn`, `Recovery`, `Crises`, `ReputationRules`,
    `CivilianHarmRules`, `IntelAssessment`, `PoliticsDawn`, `FactionsSection`); dawn's work moved into
    `DawnProcessor` with explicit dependencies, in the TDD §8.3 order; `StoryContext` in place of the story
    path's autoload lookups; six greybox assignments (the figure's three approaches, framing Morvane,
    striking at Morvane's head, watching Draven); the choice tags `civilian_harm_rose` and
    `targeted_innocent` with their loyalty rows; the HQ's politics table and screen, the dawn report's
    political lines and the debug Factions page; save version 6 with the `5 → 6` migration tested on four
    genuine M10 saves; the factions content lint. Details: TDD §3, §5, §6, §7, §8.3, §8.4, §9, §10.1, §11,
    §13; GDD §12.4–§12.8.
  - **Decisions as built:** no randomness: the family turn breaks ties by priority, then least recently
    fired, then id, **with no seeded random number** (F6; it replaces GDD §12.4.5's proposal, Q-21);
    attribution by F7 (blamed on Adrian: standing worsens at once; framed and unknown attacks are checked once
    at a later dawn, Intelligence + exposure ≥ 6; Q-61, decided by the owner on 2026-11-03); the replacement type by rule from the family's state; a
    succession of 3 dawns ending in a new head with no identity; slow recovery every 3 dawns; notoriety
    stays in `Headquarters` (F2); Civilian Harm by severity × intent + circumstance, bands from 2, 6 and 12,
    and a band rise reaching recruit loyalty through M10's rule table (F9); crisis and recovery lines in the
    dawn report only at reliable intelligence or better (F10); Draven starts isolated (a literal reading of
    GDD §12.4.2); no operation targets innocents or uses them as leverage. The numbers are the lead's
    `[PROPOSED]` tuning (TDD §13). **Decided by the owner on 2026-11-03:** the tie-break, notoriety in
    `Headquarters`, the reliable-tier crisis and recovery lines, Draven's isolated start (monitor its balance;
    change its starting position only on evidence and a separate design decision), paralysis at losses of 4
    within 2 nights, and a rule-placed civil war ending when the succession ends. All M11 content is greybox
    and non-canon.
  - **Q-61, decided by the owner on 2026-11-03 (option B):** exposure is the alarms, witnesses and evidence an
    attack left (0–5), and more of it is easier to trace: victim Intelligence + exposure ≥ 6 (threshold confirmed
    by the owner, 2026-11-03) traces a waiting attack (GDD §12.4.4).
  - **API approved by the owner (2026-11-03):** `INTEL_TIER_IN`, all 14 political effect types, 11 political
    condition types; `ATTRIBUTE_AT_MOST` and `NIGHT_AT_LEAST` were removed (a negated `ATTRIBUTE_AT_LEAST` and
    authored story flags do the same).
  - **Known limitations:** `factions_section.gd` (about 490 lines), the factions content lint (about 476) and
    `debug_menu.gd` (about 377) are over the ~300-line guideline; `night_cycle.gd` is still about 508 (the
    M10 debt, carried forward); the political dawn-report text is hard-coded in the rule classes, not
    content; informants and double agents exist only as state an effect sets (no content sets them); the
    the replacement figure reuses the original's vulnerability text; the war resolver and war modifiers are not built.
  - **Not in M11** (plan §1): `WarResolver` and war modifiers (the finale, M17 in the current sequence); the real eight key figures
    (Q-50); heads' identities (Q-14); events beyond the six tests; informant and double-agent gameplay;
    audio (M12); the vertical slice (M13); story acts; side quests. Also not built: playable versions of the figure's approaches (all
    three are assignments) and a reputation condition for dialogue (Q-53 approved none).
- **Goal:** prove the political layer in greybox before any content depends on it.
- **Includes:**
  - `Factions` state: family attributes, relations between families, standing toward Adrian, leverage,
    and key-figure states.
  - Attribution; assassination tiers and replacements (GDD §12.4.4).
  - Family crisis conditions (§12.4.6).
  - The dawn order (TDD §8.3).
  - `FamilyTurn` with about 6 test events, one from each category.
  - One test key figure with three approaches: one political, one violent, one other.
  - Qualitative reputation levels (§12.6).
  - Civilian Harm and its bands (§12.7).
  - The HQ politics board and the dawn report: rumours, intelligence reports, briefings. The board is
    presented as an in-world map table, following the guidelines in GDD §1A.5.
  - Intelligence assessments at three precision tiers (GDD §12.4.8). No release screen shows a
    political number.
  - Debug-menu controls for all of it.
  - The headless balance run (TDD §11).
  - **Also includes, moved from M5** (M5 plan D2, D3): the intelligence-tier condition, with its table
    tests and `StoryBridge` method; and `ConsequenceData`'s political fields (political effects,
    reputation tags, Civilian Harm), queued for dawn by `ConsequenceApplier`.
- **Done when:**
  - In greybox, the test key figure can be handled in three different ways, with different results that
    can be seen at dawn.
  - An assassinated key figure is replaced after the set delay, with the replacement type the rules
    predict.
  - Killing a test family head starts a succession crisis.
  - Framing one family changes a relation, and a later family event reacts to it.
  - Two reputations can be "known" at once, and each changes at least one dialogue line or rumour.
  - A Civilian Harm band change produces a dawn-report consequence and a recruit loyalty change.
  - With limited, reliable and excellent intelligence on the same family state, the board shows vague,
    specific and detailed assessments respectively, and no release screen shows a political number.
  - Everything survives save and load.
  - `[PROPOSED]` (GDD §8A.4) A dialogue or quest consequence that frames a family changes nothing until
    dawn, then shows in the dawn report. A response unlocked by the intelligence tier appears only at
    that tier.
  - The balance run finishes without runaway values for the all-violent, all-political and mixed
    strategies, and **no family is eliminated** in any run.
- **Needs:** nothing outstanding. Q-41 to Q-48 and Q-51 were decided on 2026-11-01.

---

## Phase 3: Audio, the vertical slice and the scope review

### M12: Audio and sound design foundation
- **Status: complete and accepted by the owner (2026-11-04).** Accepting M12 does not approve the individual
  audio assets: every third-party file stays `candidate` until the owner listens at M14. The minor issues and the
  script-size notes (plan §5) carry forward; no broad refactor. (Authorized by the owner on 2026-11-03;
  plan `.claude/plans/m12-audio-foundation.md`, G1–G7; the test numbers and the QA record go in plan §5). Not
  committed.
  - **As built:** the `Audio` autoload (11, after `SceneRouter`; it saves nothing) with the Master, Music,
    Ambience and SFX buses; music on one player that fades the old track fully out before the new one fades in
    (fast fades into combat, never a cut); ambience layers per location; pooled effects with round robin, voice
    limits and minimum intervals, no randomness; ducking of Music and Ambience under dialogue and menus. The
    `AudioDirector` in `Main` maps existing signals to sounds without changing any gameplay script: location
    music and ambience, combat music held 3 s after the last enemy disengages, the dawn piece, footsteps on
    stone or wood, combat and ability sounds, the enemy wind-up's own sound, guard alert cues, non-verbal
    vocalisations, interactions, doors, inspection, pick-ups, saving, building, and the night cues (leaving the
    HQ, first light, the forced retreat). The audio settings screen in the pause menu (Resume, Load, Audio,
    Quit): four volumes and Mute, applied at once, kept per machine in `user://settings.cfg`, separate from
    saves; UI sounds in every menu through one helper. `AudioContent` with a profile for every demo location;
    third-party audio from Kevin MacLeod (Wikimedia Commons, CC BY 3.0), Kenney (CC0), Work With Sounds
    (CC BY 4.0) and a few OpenGameArt items (CC0, one CC BY 3.0), each with a ledger row, archived licence proof
    and generated credits; one procedural placeholder; the audio lint. Details: TDD §3, §5, §6.6, §7, §9
    "Menus" and "Audio (M12)", §11, §13; Art Bible §14.7.
  - **Known limitations:** no captions until M18; MP3 loops may have small gaps at the seam; one placeholder
    (the gas lamp); every third-party file is `candidate` and needs the owner's approval before release, so
    **`check_ledgers --release` fails until then, by design**; Claude can't listen, so the files, the mix and
    the location profiles await the owner's ear at M14 (Art Bible §14.7 lists what to listen for); no demo
    place is uncanny, so the uncanny music and ambience are unheard in play.
  - **Not in M12** (plan §1): captions (M18); voice acting (Q-25: none); AI-generated audio (excluded); the full
    soundtrack and every final sound; advanced spatial mixing; new gameplay.
- **Goal:** a representative, integrated audio experience, not the complete soundtrack or every sound in the
  game.
- **Includes:**
  - centralised audio management;
  - Master, Music, Ambience and SFX buses, with volume controls;
  - environmental ambience for Gravenholm and the interiors;
  - footsteps, interactions, combat and vampire-ability sounds;
  - HQ and night / dawn audio transitions;
  - music integration and its transitions;
  - audio settings in the game's UI;
  - a documented, $0-budget audio asset pipeline with licensing recorded (the same discipline as the art
    ledgers).
- **Needs:** nothing outstanding. Q-24 (restrained gothic chamber music, cozy and inviting by default) and
  Q-25 (no dialogue voice acting) were decided by the owner on 2026-11-03, with explicit permission to
  download free CC0, CC-BY and OGA-BY audio (CLAUDE.md "Assets"; Art Bible §14).

### M13: Vertical slice
> **Superseded (2026-11-04, by [OB-2026-11-04 M13 acceptance](owner-briefs/OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte.md)):**
> the status line below. The owner accepted the M13 implementation and its verification results on 2026-11-04;
> the creative content, art and the Factor stay subject to the M14 review. Confirmed by the KB brief (2026-11-11).
> Current: [register](project/MILESTONES.md#m13-vertical-slice).

- **Status: built and verified; not accepted by the owner yet** (authorized by the owner on 2026-11-04; plan
  `.claude/plans/m13-vertical-slice.md`, H1–H10, §5 Record; quest note `docs/quests/quest_slice_factors_books.md`).
  Not committed. All new art and the Factor's character are `candidate` / `[PROPOSED]` for the owner's M14 review;
  the first-time-player test is deferred to M14.
- **Goal:** a representative playable section integrating the major systems: narrative, combat,
  recruitment, the political simulation, visuals and audio. About 20–30 minutes at **final quality** that
  shows all four pillars working together: Exploration, Recruitment, Manipulation and Combat. It must play
  as an **action-adventure first** (GDD §1A). The romance layer is not in the slice, because Seraphina
  arrives in Act II; it is first tested in M16.
- **Proposed content:** one night in the Lowtown Docks.
  1. Dusk at a small HQ room. Intel has identified a Sable **key figure**, the **economic operator**, who
     runs the captive trade through the warehouse.
  2. Investigate the warehouse where captives are held (Enhanced Senses, evidence).
  3. Sneak past guards, or fight when discovered.
  4. Rescue the captives; meet a recruit candidate and make a recruitment choice.
  5. Find a Sable ledger (leverage) and **a page of Clara's casebook**.
  6. Deal with the economic operator in one of **three ways**: blackmail with the ledger (political),
     plant the ledger to frame Draven (manipulation), or eliminate them (aggressive).
  7. Dawn: results, attribution, **one family event reacting to the method chosen**, a reputation hint in
     the rumour line, autosave.
- **Includes:** final art for that district section, one interior, the HQ room, Adrian, one recruit, two
  enemy types, one guard; the slice's audio, built on M12's foundation.
- **Designed first** `[PROPOSED]` (GDD §8A): the slice's night is written as a quest-design note before
  building, with dialogue notes for its important conversations.
  - Level 1: the conversations.
  - Level 2: getting into the warehouse (sneak or fight, step 3).
  - Level 3: the economic operator decision (step 6).
  - Done also requires every branch in that note to have been reached once.
- **Done when:** someone who has never seen the game can play it start to finish without help; the three
  approaches produce visibly different dawns; and the checklist of slice features is all observed
  working in an exported Windows build, not just in the editor.
- **Decided for M13 (owner, 2026-11-04):** no prologue (so Q-02 is not needed); Q-04 Clara's death is permanent;
  Q-37 mature but restrained; Q-50 for the economic operator drafted `[PROPOSED]` by the lead and reviewed at M14;
  Q-59 no moral tag for feeding on hostile humans; slice art by the approved M3 pixel-map method, every new asset
  `candidate` until M14; $0 and no art downloads. **The first-time-player test is deferred to M14** (a real person
  unfamiliar with the game). M13 completion is not final approval of its creative or artistic choices.
- **Needs (as written before the decisions):** Q-02 if the prologue is included; Q-37 (content rating); everything from M3–M12; Q-50 **for
  Sable's economic operator only** (the slice's key figure is fully developed first). **Production art:** if M3 ended with placeholders (outcome B), decide
  before M13 whether the slice is built at placeholder quality or production art is sourced first. The art
  budget is $0 unless the owner approves spending. The slice must include at least one meaningful combat
  encounter (Q-44).

### M14: Scope review, hands-on evaluation and redesign
- **Status: in progress** (2026-11-07). The owner played the M13 slice and reported 20 problems (direction and onboarding,
  audio, dialogue, interactions, the world's composition, the dash, enemy readability, the map). The redesign that
  fixes them is planned in `.claude/plans/m14-ux-redesign.md` (R1–R20, E1–E13, and §4A for the owner's ability addendum; later §4B addendum 2, §4C addendum 3 and the Blood
  decision, §4D addendum 4 (2026-11-11); status in the [register](project/MILESTONES.md#m14-scope-review-hands-on-evaluation-and-redesign)). The first-time-player test by an
  unfamiliar person stays part of M14. Act I is not started.
- **An owner review gate.** The owner personally plays and evaluates the game here, and may request
  improvements, redesigns or substantial changes based on the actual experience. **No system is assumed
  frozen after M13:** M14 leaves room to fix significant problems before main-story production begins.
- **Includes:** the owner's hands-on evaluation; playtests with at least 3–5 people; the time the slice took
  to build, compared with the GDD content budget (§16); the redesign work the review asks for.
- **Done when:** the owner has answered five questions, with the decisions recorded in the GDD: *Is it
  fun? Does it look right? Does it play as an action-adventure, with the politics felt through Adrian
  rather than through menus? (HQ planning and report time is measured against the soft target of about
  15% or less. If it is over, simplify the interface or cut repetitive management steps before cutting
  meaningful content.) Do players understand the family simulation from the dawn report? Is the remaining
  scope affordable at the measured pace?* If not, cut content (districts, recruits, key figures, family
  events, mission templates) **now**, before production. The redesigns the owner asks for are done.
- `[PROPOSED]` (GDD §8A.7) Also record:
  - whether players felt their choices mattered, and could say why a consequence happened;
  - how long the slice's branching quest took to design and build.
  - Then confirm the branching budget and set M18A's scope (Q-56 decided: optional content is deferred).

---

## Phase 4: Main story production

Each act is its own milestone, playable from start to finish before the next one begins.

| Milestone | Content | Needs before starting |
|---|---|---|
| **M15: Main story, Act I** | Human prologue; awakening; Clara's death; the first revenge and its lesson (the system replaces its dead); getting the HQ | Q-02, Q-03 (at least who knows what by the end of Act I), Q-04 [decided 2026-11-04: permanent], Q-06, Q-08, Q-12, Q-13, Q-14, Q-50 (key figures who appear in Act I) |
| **M16: Main story, Act II** | Recruits and their personal missions; the manipulation loop opens (key figures, family events); first operations against each family; Clara's casebook thread; Seraphina's introduction, relationship scenes RS-1 to RS-3, and the start of her personal quest | Q-01, Q-11, Q-30 (final name), Q-32, Q-38, Q-39, Q-40, Q-50 (key figures who first matter in Act II) |
| **M17: Main story, Act III** | Escalation through family events; the HQ raid; loyalty crises; the killer dilemma; reputation settles; family crises (overthrow, civil war); alliances locked in; romance scenes RS-4 and RS-5, and the end of her personal quest. **The finale** (planned earlier as its own milestone): war council, war modifiers from earlier operations, assignments, `WarResolver` (pure, tested with outcome tables), set-piece missions (at least one with playable combat), Seraphina's role (her own decision, based on the relationship) and RS-6, endings and epilogue cards | Q-07 (final) |

**Done when (each act):** the act plays start to finish from a save at its start; every branch listed in
its design note has been reached once using the debug menu; the act contains at least one meaningful
combat encounter (Q-44); no blocking bugs remain.

**Before each act starts** `[PROPOSED]` (GDD §8A):
- Every critical-path quest in the act has a note in the quest-design template, and its important
  conversations have notes in the dialogue template. Those notes are the act's "design note".
- Act milestones contain main-story content only (B-10, Q-56): core recruits' storylines, key-figure
  approaches, and the required operations, among which the player chooses which to pursue. Not every
  available operation has to be completed. Explorable content for the act's locations is built here too.

---

## Phase 5: Integration, polish and release

### M18: Main story integration, polish and release preparation
- **Integration and polish:** the three acts played as one game; the full audio pass on M12's foundation;
  the options menu (text speed, rebinding, screen shake, volume); accessibility; a performance check on a
  low-end Windows machine; credits generated from the licence ledgers.
- **Release preparation:** the Windows export pipeline; a save compatibility check between versions; store
  page assets (Q-52 decides whether AI-generated images may be used); any platform integration (for
  example Steam) only if Q-23 confirms a commercial release.

Release builds:
- **Include only `release-approved` assets.** Placeholders, and any asset made for the project that has
  not been individually approved (whatever its production method), are excluded. The ledger check runs
  in release mode.
- **Steam Content Survey:**
  1. Re-check Valve's current rules and each generation service's terms.
  2. Resolve every case in `assets/PROVENANCE.md` flagged `uncertain: review`.
  3. Disclose all shipped Pre-Generated AI content.

### M18A: Optional content (Q-56, decided 2026-11-01: only after the main story plays from start to finish)
- **Includes:** optional operations (extra rewards, discoveries, optional character content), side quests,
  side investigations and optional recruits, designed in the same templates. The budget stays as in GDD
  §16.1 (about 10–15 optional operations, 1–2 optional recruits).
- **Starts** only when M15–M17 play from start to finish (B-10) **and** the M14 scope review is complete.
  Like all content, it is subject to the M14 scope gate.
- **Needs:** nothing outstanding (Q-56 decided).

---

## Decision dependencies at a glance

| Decide by | Questions |
|---|---|
| **Before M3** | None outstanding (Q-05, Q-22 and Q-26 decided, Q-23 partly decided, 2026-11-01) |
| Before M4–M8 | None outstanding. Q-27 was decided on 2026-11-01. The dialogue-runner decision (TDD §8.1) was made in M5 on 2026-11-02: Dialogue Manager v4.1.0 is adopted. Q-20 was decided on 2026-11-02 for M7, by the lead under the owner's delegation, and confirmed by the owner the same day; it unlocked the deferred item conditions and effects. Q-19 was decided by the owner on 2026-11-02 (light stealth). Q-09 moved to M9–M10: M8 is built without it (owner, 2026-11-02) |
| Before M9–M10 | None outstanding. Q-09, Q-16 (deaths), Q-18, Q-21 and Q-60 (betrayal: defectors only, by authored conditions) were decided by the owner on 2026-11-02 |
| Before M11 | None outstanding (Q-41 to Q-48 and Q-51 were decided on 2026-11-01) |
| Closing M11 | None outstanding: Q-61, the six lead decisions and the API (14 effects, 11 conditions, `INTEL_TIER_IN`) were decided on 2026-11-03; M11 is closed |
| Before M12 | None outstanding (Q-24 and Q-25 decided by the owner on 2026-11-03) |
| Before M13 | None outstanding: Q-04, Q-37 and Q-59 decided, Q-50 for Sable's economic operator delegated (drafted `[PROPOSED]`, reviewed at M14), slice art by the M3 pixel-map method, no prologue (owner, 2026-11-04) |
| Before M15–M17 | The remaining story questions, including Q-01, Q-14 and the rest of Q-50; M18A's scope, set at M14 |
| Before M18 | Q-52 (AI-generated images in store pages and marketing) |
