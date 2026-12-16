# Blood & Sovereignty: Claude Code instructions

A single-player, top-down 2D **gothic dark-fantasy action-adventure RPG with a central romance**, in
**Godot 4.7 + GDScript**, Windows first. Political intrigue is its differentiator: Adrian dismantles four
vampire families through political manipulation **and** aggressive operations. The four gameplay pillars
are Exploration, Recruitment, Manipulation and Combat. About 4–6 hours.

**Current state:** M1 (design foundation) and M2 (Godot 4.7.2 setup and technical trial) are complete
and approved by the owner. **M3 (art direction test) is complete and approved (2026-11-01)**
(`.claude/plans/m3-art-direction.md`, section 11). All six M3 asset files are `release-approved`, method
`ai-pixel-map`; `check_ledgers --release` passes. Changing an approved asset needs a new approval
(hashes in `assets/PROVENANCE.md`).
Renderer: Forward+. Pixel snapping: 2D transforms on. **M4 (player movement and world foundation) is
complete, accepted by the owner on 2026-11-01** on automated evidence (`.claude/plans/m4-world-foundation.md`).
The camera's visual check with real art in motion (TDD §2.2), physical-controller testing and the
movement-feel assessment are **deferred to the full-game review**, which is the owner's manual acceptance
gate: the owner does not playtest individual milestones. **M5 (dialogue and game state) is complete,
accepted by the owner on 2026-11-02** (`.claude/plans/m5-dialogue-and-game-state.md`); its visual and feel
checks are deferred to the full-game review too. Dialogue Manager v4.1.0 is adopted behind a narrow
bridge (TDD §8.1; four methods in M5, eight since M7, ten since M10, eleven since M11); reassess v4.2.x once it has matured. **M6 (save, load and debug tools) is complete,
accepted by the owner on 2026-11-02** (`.claude/plans/m6-save-load-and-debug.md`); keep its save
architecture and migration mechanism. Never delete the player's saves or other personal game data.
**M7 (quests, evidence and investigation) is complete, accepted by the owner on 2026-11-02**
(`.claude/plans/m7-quests-evidence-investigation.md` §6); its visual and feel checks are deferred to the
full-game review too. Q-20 (inventory scope) is confirmed by the owner (GDD §17). **M8 (combat core and
light stealth) is complete, accepted by the owner on 2026-11-02** (`.claude/plans/m8-combat-core-and-light-stealth.md`
§5, §6); it brought Shadow Step forward (owner's brief). Its playtester readability check (not yet assessed),
visual, feel and controller checks are deferred to the full-game review. **Decided by the owner on
2026-11-02:** Q-09 (four vampire rules established: sunlight, feeding, turning, transition; a failed turning
leaves the candidate human, never turnable again, never dead; death, ageing and folklore stay proposed),
Q-16 (deaths only: recruits die only in story-flagged missions and the finale), Q-18 (no calendar) and Q-21
(fail forward). Q-60 (recruit betrayal) was decided by the owner on 2026-11-02: option A, defectors only,
with return rule (ii) (GDD §10.3). Q-59 was decided by the owner on 2026-11-04 (no moral tag for feeding on hostile humans). **M9 (the night cycle and the HQ) is complete,
accepted by the owner on 2026-11-02** (`.claude/plans/m9-night-cycle-and-hq.md`). **M10 (recruitment and
loyalty) is complete, accepted by the owner on 2026-11-02** (`.claude/plans/m10-recruitment-and-loyalty.md`);
its carried-forward technical debt is in Roadmap M10. **M11 (the family simulation and the manipulation
loop) is complete, accepted by the owner on 2026-11-03** (`.claude/plans/m11-family-simulation.md` §5); all
its content is greybox and non-canon. Q-61 (exposure, option B: traced when victim Intelligence + exposure ≥
6, exposure 0–5) and six lead decisions were decided by the owner on 2026-11-03 (GDD §17, TDD §13). The owner
approved the API: `INTEL_TIER_IN`, 14 political effect types and 11 political condition types (TDD §5.1); no
new type without the owner's approval. Monitor Draven's balance; don't change its start without evidence and a
design decision.
**The milestone sequence was revised by the owner on 2026-11-03** (Roadmap "Current sequence"; it supersedes
the earlier M12–M19 ordering): M12 audio and sound design foundation; M13 vertical slice; M14 scope review,
hands-on evaluation and redesign (the owner's review gate: nothing is frozen after M13); M15–M17 main story
Acts I–III (the finale is in M17); M18 integration, polish and release preparation; M18A optional content (only
after the main story plays end to end and M14 is done). New plans use these numbers; older records keep theirs
(the Roadmap maps them). Completed milestones keep their names. **M12 (audio and sound design foundation) is
complete and accepted (2026-11-04)** (`.claude/plans/m12-audio-foundation.md`). Accepting it did not approve the
individual assets: its third-party audio stays `candidate` until the owner's listening review at M14. Keep the
current audio files and licence records (replace one only with a reason); its minor issues and script-size notes
carry forward, with no broad refactor. **M14 (the owner's evaluation and UX redesign) is in progress** (2026-11-07; plan `.claude/plans/m14-ux-redesign.md`;
every game run headless or hidden and silent through `tools/qa/hidden_run.py`). **M13 (vertical slice): implementation accepted by the owner** (creative content, art and the Factor stay subject to M14; authorized 2026-11-04; plan
`.claude/plans/m13-vertical-slice.md`). Owner
decisions for it (2026-11-04): Q-04 Clara's death is permanent; Q-37 mature but restrained (no gratuitous gore;
feeding as a close embrace and a brief blood flash; kidnapping through its aftermath); Q-50 the economic operator
drafted `[PROPOSED]`, reviewed at M14; Q-59 no moral tag for feeding on hostile humans; slice art by the M3
pixel-map method, new assets `candidate` until M14; no prologue; no art downloads; the first-time-player test is
deferred to M14. Third-party audio is
`candidate` until the owner approves it (so `check_ledgers --release` fails until then, by
design), and the owner judges the sound at M14.
Saves are version 7 (M14 §4C: the 6 → 7 step drops Adrian's old `vitals` Blood); keep the genuine M6, M7, M8, M9 and M10 save
fixtures (`tests/m7/fixtures/m6_genuine_*`, `tests/m8/fixtures/m7_genuine_*`,
`tests/m9/fixtures/m8_genuine_*`, `tests/m10/fixtures/m9_genuine_*`, `tests/m11/fixtures/m10_genuine_*`) and
their migration tests. The game
starts at the title screen (`ui/title/title_screen.tscn`, M13), which starts the persistent main scene
`core/main/main.tscn`; the autoloads, in order, are `EventBus`, `GameState`, `Quests`,
`Headquarters`, `Roster`, `NightCycle`, `Factions`, `SaveManager`, `SceneRouter`, `Audio` (M12; saves
nothing) and `DialogueManager` (the addon's).
**Adrian has no Blood meter** (owner, M14, 2026-11-08: the `Vitals` autoload and its save section are gone; feeding
restores Health; blood stays a narrative, visual and audio concept). `Headquarters` keeps the HQ's Blood reserve,
a separate HQ stock that turning a recruit spends; it never refilled Adrian. Don't add a replacement resource.
`tests/tech_trial/` and `tests/art_scene/` are disposable experiments, not game code. They are kept until
a milestone needs them gone (M4 plan D14). Check [docs/ROADMAP.md](docs/ROADMAP.md) for the current milestone before starting
any work.

Game-development agents live in `.claude/agents/` (gameplay, GDScript, Godot, UI, technical art, QA),
with Godot 4.7 notes in `docs/engine-reference/godot/`. Both are adapted from a third-party MIT source
(`.claude/agents/THIRD_PARTY_NOTICE.md`). Where the notes disagree with the installed engine or the
project validator, the engine and the validator win.

## Collaboration workflow (owner's standing instruction, 2026-11-01; applies to the whole project)

The owner reviews work with ChatGPT. Keep the handoffs between the two few and complete.

1. **Batch related work.** Finish every logically related task in the current approved milestone or
   phase before preparing a handoff. Don't ask for a review after each small step.
2. **Make routine decisions independently.** Implementation, technical and minor design choices are
   yours when they:
   - stay within the approved architecture and design;
   - don't contradict an established decision;
   - don't materially change scope;
   - are cheap to reverse.

   Record each one in the relevant plan or document.
3. **Escalate only these:**
   - a change to established game design or story canon;
   - an architectural decision with significant long-term consequences;
   - spending money, or adding an external dependency;
   - a real risk of losing work or breaking existing functionality;
   - a visual asset that needs the owner's explicit approval;
   - an ambiguity the existing documents cannot reasonably resolve.
4. **One consolidated handoff** when a review is needed. It covers:
   - what was completed and the important decisions made;
   - the files changed;
   - test and validation results;
   - screenshots or comparison sheets where relevant;
   - outstanding issues;
   - the specific decisions that need approval, all together rather than across separate messages.
5. **Checkpoints stay.** Never pass an explicit approval gate silently. Keep doing the work that doesn't
   depend on it. Never commit without explicit authorisation.
6. **Short progress updates.** Don't interrupt implementation with unnecessary status messages.
7. **Development progress over approval cycles** (owner, 2026-11-01). Work autonomously within the
   approved vision, architecture, canon and constraints:
   - complete whole milestones without intermediate reviews, and don't resubmit documentation for
     ChatGPT review;
   - resolve minor ambiguities from established decisions, and record the reasoning;
   - don't ask for approval for reversible, low-risk decisions;
   - keep the approval gates for major creative decisions, irreversible changes, spending and scope
     changes, and commit only when the milestone or task is authorised for commit.

## Read before working

| Before you… | Read |
|---|---|
| Write or change anything story-related (dialogue, characters, quests, lore) | [docs/NARRATIVE_BIBLE.md](docs/NARRATIVE_BIBLE.md), the source of truth for canon |
| Design a quest or an important conversation | [docs/templates/](docs/templates/): required for every main-story quest (GDD §8A) |
| Design or change a gameplay system | [docs/GAME_DESIGN_DOCUMENT.md](docs/GAME_DESIGN_DOCUMENT.md) |
| Write code, add scenes, autoloads, resources or saves | [docs/TECHNICAL_DESIGN_DOCUMENT.md](docs/TECHNICAL_DESIGN_DOCUMENT.md) |
| Touch art, UI visuals, lighting or add any asset | [docs/ART_BIBLE.md](docs/ART_BIBLE.md) |
| Start a task | [docs/ROADMAP.md](docs/ROADMAP.md): is it in the current milestone? |

Read the relevant sections, not just the headings. If a document does not cover what you need, say so
rather than guessing.

## Genre and creative identity

GDD §1A is the definition. Use it when judging any feature or design change:

- **Genre layers, in order:** Action, Adventure, Fantasy, Romance, Political intrigue. The order describes
  the game's identity. It does **not** override established decisions: combat stays mandatory but not
  dominant (about 25–35% of play time), the romance stays central, and the scope limits stay.
- **This is not a strategy, grand-strategy or management game.** Politics is delivered through Adrian:
  places, people, reports, scenes and missions. Do not add spreadsheet-style screens, number-heavy menus
  or long management phases. A new menu-driven management feature needs the owner's approval first.
- **HQ planning and report screens:** keep them to about 15% or less of total play time (GDD §1A.5). It is
  a soft target: if it is exceeded, simplify the interface or remove repetitive steps before cutting
  meaningful content.
- **Do not add mechanics just to fit a genre label.** The identity is achieved through existing systems,
  presentation and content.
- **Emotional identity (owner, 2026-11-03; applies to every milestone):** gothic dark fantasy that is also
  **cozy, comforting, beautiful and relaxing**: welcoming places, melancholic beauty, mystery and
  supernatural tension, and *occasional* genuine dread and danger. Never relentlessly dark, grim, oppressive
  or sinister. Gothic is not depressing; cozy is not childish. Gravenholm is a beautiful, functioning 1890s
  town with something deeply wrong underneath, a place players enjoy returning to. The HQ is a home and
  refuge. The contrast with supernatural places and danger is intentional, and calm returns after danger.
  Audio specifics: GDD §1A and the Art Bible's audio direction section.

## Canon and design rules

- **Respect established canon.** Statements tagged `[ESTABLISHED]` and the facts list (Narrative Bible
  §10) are fixed. Do not contradict them.
- **No major narrative changes without discussion.** Propose them, explain what they affect, and wait
  for the owner's decision.
- **Never silently turn a proposal into canon.** Anything you invent is tagged `[PROPOSED]`. Unresolved
  questions get an `[OPEN Q-xx]` entry in GDD §17. Only the owner promotes something to `[ESTABLISHED]`.
- **If an open question blocks the task** (see the roadmap's "Needs" lines), stop and ask. Do not pick
  an answer to keep moving.
- Do not use *Vampire: The Masquerade* vocabulary or mechanics (Narrative Bible §2 has the list).
- Do not build ahead of the current milestone.
- **Fixed points that code and content must never contradict** (the full list is Narrative Bible §10):
  - Turning requires informed consent. No feature, dialogue or code path lets Adrian turn anyone
    against their will.
  - A failed turning never kills: the candidate stays human and can never be turned again (Q-09).
    Recruits die only in explicitly story-flagged missions and the finale, never through ordinary play
    or a system (Q-16).
  - Only defectors can betray, only through authored conditions with warning signs first, never randomly
    or from low loyalty alone, and betrayal never kills (Q-60). A betrayer returns only through an
    authored storyline.
  - Seraphina cannot die and is not Adrian's sire. She is never on the roster and never takes orders.
    Her relationship with Adrian always becomes a romance in Act III and cannot be skipped; its
    outcome is the player's, and a happy ending is not guaranteed.
  - No family is eliminated before the finale.
  - Reputation, Civilian Harm, relationships, morality, family attributes and relations between
    families are never shown as player-facing numbers or meters. Release UI reads political state only
    as qualitative intelligence (GDD §12.4.8); raw numbers appear only in debug builds.
  - Accidental harm and deliberately targeting innocents are always treated differently.
  - Seraphina's hard lines are judged by authored scenes using severity and context, never by counting
    strikes.

## Code rules

- **Modular systems.** Follow the architecture in the TDD: few autoloads, components over inheritance,
  scenes do not own long-lived state, pure rules in `RefCounted` classes.
- **Keep scripts focused.** One responsibility each; over about 300 lines is a signal to split.
- **Prefer reusable scenes and resources.** Authored content is `.tres` data under `content/`. Never
  change authored resources at runtime (TDD §5.4).
- **Avoid unnecessary dependencies.** Godot-native first. Any addon needs a reason recorded in the TDD
  decision log before it is added.
- **Dialogue Manager addon:** never use its self-update (it overwrites the pinned, verified version);
  upgrades go through a new spike. Its editor update check is on by default and is set **per machine**:
  `"check_for_updates":false` in `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\dialogue_manager_user_config.json`
  (TDD §8.1).
- **Dialogue files** (`content/dialogue/*.dialogue`, TDD §8.1 "Dialogue file rules"):
  - State only through the bridge `story`: `story.has_flag`, `story.attitude_is`, `story.has_choice`,
    (M7) `story.has_item`, `story.quest_status_is`, `story.quest_approach_is`, `story.quest_outcome_is`,
    (M10) `story.recruit_state_is`, `story.loyalty_band_is` and (M11) `story.intel_tier_is` in conditions, and `do story.apply("csq_…")` as
    the only mutation. Never call an autoload.
  - (M14) `story.talks_with` (compared only with a whole number) and `story.talked_recently` in conditions.
    Memory that must survive a load is a flag set by a consequence; a `talked_recently` branch goes only where a
    repeat is meant. `[#face=<name>]` (neutral, warm, angry, afraid, sly, grim, startled) goes on lines, never on
    responses.
  - A response condition is `[if … /]`; a plain `[if …]` silently becomes response text.
  - Every response ends with exactly one `[#approach=<id>]`, and every choice keeps one response with no
    condition. Lines stay under 140 characters, responses at most 80 (one row of the box).
  - Speakers, flags, choice tags, consequences, items and quests use ids from the registries
    (`content/characters/`, `content/story/`, `content/consequences/`, `content/items/`, `content/quests/`).
  - Then run `--import` and the lint, `tests/m5/dialogue_lint_test.gd`.
- **Quest and item content** (TDD §5.1, §8.2; M7):
  - A main-story quest (and the M7 demo) has a design note in the quest template, in
    `docs/quests/<quest_id>.md`, before it is built (GDD §8A).
  - Ids: `quest_…`, `obj_…` (unique in its quest), `item_…`; approach and outcome ids are unique in their
    quest. Register each quest and item in `content/quests/` and `content/items/`. Renaming any of them
    after saves exist needs a save migration.
  - Quest state changes only through story effects in consequences; dialogue reads it through `story`
    (`has_item`, `quest_status_is`, `quest_approach_is`, `quest_outcome_is`).
  - An `Inspectable`'s consequence repeats on every use, so it may use only repeatable effects: flags,
    attitudes, items and starting a quest, never political effects or harm (M11)
    (`tests/m5/lead_inspectable_content_test.gd`).
  - Record the approach before, or in the same bundle as, the convergence objective: a quest with
    approaches completes only once one is recorded.
  - Then run `tests/m7/content_quest_lint_test.gd` (the quest and item lint) and the dialogue lint.
- **Combat** (TDD §4.3, §9; M8):
  - Combat runs on components (`Health`, `Hitbox`, `Hurtbox`, `Feedable`); no combat manager. Layers come
    from `CombatLayers`, never bare numbers.
  - Enemy scenes' exports are set by the demo builder and must stay stable: `feed_consequence`,
    `defeat_consequence` (M9: applied only on a combat death, never on feeding), `patrol_points`,
    `start_facing`, `alarm_radius`, `leash_range`. The builder fails on a renamed one; the
    corridor stores its tuning as instance overrides, so re-run the builder after changing a default.
  - What feeding on a target records is its `feed_consequence` (`csq_…`), authored content (M8 plan D7);
    feeding on a hostile human records **no** moral choice tag (Q-59, owner 2026-11-04); `fed_on_innocent` stays
    the moral concern.
  - Enemy tell rims ignore character occlusion; clue rims don't (`EnhancedSenses.add_highlight`'s
    `occluded_by_characters`).
  - Health is never saved (full at every checkpoint). Adrian has no Blood resource since M14 (G3).
- **Night cycle and HQ** (TDD §7, §8.3; M9):
  - Operations are authored `.tres` in `content/operations/`, registered in `operation_registry.tres`, each
    on one of the five templates; facilities likewise in `content/facilities/`.
  - Money, the Blood reserve and notoriety change only through outcome fields applied at dawn (and
    building, and since M10 a turning, which spends the Blood reserve), **never through dialogue or
    consequences** (Q-53).
  - Notoriety is never shown as a number outside the debug menu. No calendar (Q-18): no dates, times or
    weekdays, only the night number. No randomness in operation results (Q-21).
  - The night clock is held by pause, dialogue, menus, inspect notices, transitions and death.
  - The HQ is `loc_demo_hq`; its `rest` spawn is the dawn checkpoint (`NightCycle.HQ_LOCATION`,
    `HQ_SPAWN`).
  - Then run `tests/m9/content_operation_lint_test.gd` (the operation and facility lint).
- **Recruitment** (TDD §10 "As built (M10)"; M10):
  - Recruiting, informed consent and turning go **only through `RecruitmentFlow`**
    (`systems/roster/recruitment_flow.gd`): disclosure → ask → turn, in one flow. Consent must be current:
    a declined ask withdraws earlier consent, and a turning uses up the agreement.
  - **No story effect or bridge method may reach recruiting, consent or turning**
    (`tests/m10/vocab_consent_guard_test.gd` guards it; a new effect type or bridge method fails it until
    reviewed). Dialogue and consequences set only met, candidate and refused (`SET_RECRUIT_STATE`).
  - An operation outcome or a dialogue changes the `Roster` only that way and through the choice tags its
    consequence records (loyalty, by `content/roster/loyalty_rules.tres`).
  - Turning costs the HQ's Blood reserve (`Roster.TURNING_COST`), paid either way; its result is authored
    (`turning_fails_if`), never random. Nothing sets a recruit dead.
  - Betrayal only for defectors, through their authored `betrayal_conditions`, and only after a dawn at
    which they were already wavering (`warned`). Loyalty is shown only as a band word.
  - Recruits are `.tres` in `content/roster/`, registered in `recruit_registry.tres`. Then run
    `tests/m10/content_recruit_lint_test.gd` (the recruit lint) and the dialogue lint.
- **Family simulation** (TDD §10.1 "As built (M11)"; M11):
  - Political state changes only at dawn: a consequence's `political_effects` and `harm` are queued by
    `GameState` and applied by `Factions.run_dawn` (the debug menu and tests apply directly). No randomness
    anywhere, not even a seeded tie-break.
  - Political content is greybox and non-canon until the owner says otherwise: ids `*_demo_*`, titles the
    player sees end "(greybox)"; heads have no identity (Q-14), key figures no name (Q-50).
  - Release UI reads politics only as words (`Factions.assessment`, `intel_tier`, the report's lines); the
    numbers appear only on the debug Factions page (Q-51). No digit in player-facing political text.
  - No operation targets innocents or uses them as leverage (GDD §12.2, Q-42); a threat alone is the
    `threatened_innocent` tag, never harm (Q-57, Q-58).
  - Content is `content/factions/politics_content.tres`. Then run `tests/m11/content_factions_lint_test.gd`
    (the factions lint) and, for new operations, the operation lint.
- **Audio** (TDD §9 "Audio (M12)", §6.6; M12):
  - The `Audio` autoload plays ids only; what plays when is the `AudioDirector`'s (in `Main`), from signals
    that already exist, so gameplay scripts make no audio calls (plan G1); menus use `UiSounds`.
  - Ids come from the closed list in `AudioIds`; a new id is added there, then given content. Music never
    overlaps (one player, out then in); no randomness (round robin). Every cue with gameplay meaning keeps a
    visual counterpart.
  - **Audio settings are per machine** (`user://settings.cfg`), never in a save. **Tests set
    `Audio.settings_path` under `user://test_settings/`** and never use the real file; Main uses the real path
    only when it is the launched scene (and only reads it); the audio settings screen writes it, on close
    after a change. `tests/m12/director_settings_guard_test.gd` guards it. An ad-hoc run that launches Main as
    the main scene reads the real file and would write it if its audio settings were changed.
  - Content is `content/audio/audio_content.tres`, written by `tools/content/build_m12_audio.gd` (Commands).
    Every audio file needs its ledger row, licence proof in `art_source/audio_licences/` and, for CC BY or
    OGA-BY, regenerated credits. Then run the audio lint, `tests/m12/content_audio_real_test.gd`.
- **Vertical slice** (TDD §9 "The vertical slice (M13)"; M13):
  - The title (`ui/title/`) is `run/main_scene`; New Game reads `NewGameData` (`content/story/new_game.tres`).
    Never change `main.tscn`'s defaults: tests instance it. `tests/m13/flow_title_settings_guard_test.gd` guards it.
  - `flag_slice_active` (set by New Game) gates the demo: new demo-only content gets "not `flag_slice_active`";
    new slice content must never show in the demo (require the flag wherever the demo could reach it). Slice ids
    use `slice_` (`loc_slice_…`, `csq_slice_…`).
  - Characters get art through the `frames` export (null keeps the greybox). Inspect lines name keys only as
    `{action_name}` tokens, never as literal keys.
  - Export only with `tools/build/export_windows.ps1`; never launch the export from this project (shared user
    folder): QA runs it from a renamed copy.
  - `NIGHT_SECONDS` (960) and `FIRST_LIGHT_SECONDS` (120) are constants tuned for M14: 960 counted (unheld) seconds
    from leaving the HQ at dusk, first light when 120 remain. Saves clamp the clock on load, so changing them needs no
    migration.
- **M14 UX redesign** (TDD §9 "The UX redesign (M14)"; GDD §8, §9 "As built (M14)"):
  - Three abilities, all free (owner, M14 addendum 3): Blood Veil (Shift, on `dash`/`DASH`; a cooldown; it replaced the
    dash and Shadow Step), Enhanced Senses (Q; on until toggled off, Main's node) and Feeding (F; one press; restores
    Health). Blood Bolt, Predatory Grasp and Blood Frenzy were removed (archived in
    `R:\repos\bas-archive\m14-removed-abilities\`). Each ability is in group `player_ability` with `get_status() ->
    AbilityStatus`, `use_refused(reason)` and `hud_order`; UI, guidance and audio read only that contract.
  - Enemy exports the builder also sets (keep stable): `absent_when_flag`, `feed_health_gain`, `patrol_pair`. Feeding
    pays once per enemy; a fed or killed slice enemy stays down by its own flag. Guards perceive bodies, a missing
    partner and noises (unaware → suspicious → investigating → alerted; G8).
  - Hint (`flag_hint_*`) and visited (`flag_visited_*`) flags are registered and written only while `flag_slice_active`
    is held; hints are `HintData` in `content/hints/` (lint `tests/m14/guide_hint_lint_test.gd`).
  - `ItemData.kind`: `DOCUMENT` → the journal's Notes, `EVIDENCE`/`KEY` → Pocket; give `purpose` (and `body` for a document).
  - Every slice interactable produces a visible result in every story state, or isn't offered (`tests/m14/world_interaction_lint_test.gd`).
  - The world builder fails and rolls back every file on any error. **Every game run is headless, or hidden and
    silent through `tools/qa/hidden_run.py`.**
- **Never replace working functionality without understanding its dependencies.** Search for every user
  of a script, signal, id or scene before changing or removing it.
- Static typing everywhere (the project warns on untyped declarations).
- Follow the Godot GDScript style guide: `snake_case` files, functions and variables; `PascalCase`
  `class_name`s and node names; `UPPER_CASE` constants; signals named in the past tense; private
  members prefixed `_`; tabs for indentation.
- Content ids are stable `StringName`s with a type prefix (`recruit_…`, `quest_…`, `flag_…`). Renaming
  one after saves exist needs a save migration.
- An autoload script must not declare a `class_name` equal to its autoload name.
- Commit `.uid` files that Godot creates next to scripts and shaders. Never commit `.godot/`.
- **Saves only through `SaveManager`** (TDD §6): never write or read save files directly, and never add
  save-anywhere. A new manager section means `MANAGERS`, a `SAVE_VERSION` bump and a tested migration
  (TDD §6.4). Tests point `SaveManager.save_dir` at their own folder under `user://test_saves/` and delete
  it afterwards; they never touch `user://saves/`.
- Input only through named input actions, never physical keys.
- **Pixel-art rendering (approved M2 decisions, TDD §2 and §2.2):**
  - `snap_2d_transforms_to_pixel` stays on, and `snap_2d_vertices_to_pixel` stays off.
  - The camera only ever sits on whole pixels. Never enable `Camera2D.position_smoothing_enabled`.
  - Custom camera smoothing rounds with `floor(v + 0.5)`, not `round()`.
  - M4 must still validate the camera visually with real game assets in motion.
- **The family simulation stays lightweight** (GDD §12.8): it represents only the four families, their
  heads and key figures, their relations and authored events (never individual vampires or humans);
  world changes happen only at dawn and through mission outcomes; conditions and effects come from closed lists; new operations reuse the five mission
  templates. Adding a new mechanic, condition type or effect type needs the owner's approval first.

## Assets

- **The art, tool and asset budget is $0** (Q-22). Never buy anything, commission anyone, sign up for
  paid tools or services, or make any financial commitment. Do not download assets, contact anyone, or
  create placeholder art unless the owner asks.
- **Art pipeline (Art Bible §4.4, §10, §11):**
  - Art comes from the AI-assisted workflow below, owner-made art, or free third-party assets.
  - Third-party assets need a licence, read on **the asset's own page**, that allows commercial use and
    modification. Prefer CC0.
  - Keep everything cohesive; never mix sources or sets just to fill gaps.
  - Where nothing fits, use greybox or original placeholders under `assets/placeholder/`, flagged in the
    ledger and never presented as production art. Do not force the art direction.
  - Claude does the technical presentation (palette, import, checks, greybox, lighting, weather,
    shaders, effects, scene assembly).
- **AI-assisted art (Art Bible §10, §11.1):**
  - Reference images come from ChatGPT's built-in image generation, run by the owner with "Improve the
    model for everyone" turned off. Never sign up for other services or buy subscriptions.
  - Claude owns the conversion pipeline, image processing, palette validation, asset integration and
    documentation.
  - Generated images are references, never assumed to be production-ready pixel art. They become
    assets only through conversion, hand cleanup and automated checks.
  - Every asset made for the project has an entry in `assets/PROVENANCE.md` with its **actual
    production method**: `generative-ai`, `ai-assisted`, `procedural` or `human-made`. Never classify a
    procedural asset as generative AI by default. Where Steam's classification is unclear, record
    `uncertain: review`; never invent an answer.
  - Nothing made for the project ships until the owner approves it individually.
  - Never use copyrighted game characters, game sprites or other artists' work as generation
    references, and never name artists or games in prompts.
  - Never claim AI output is automatically copyrighted.
  - No AI images in store pages or marketing until Q-52 is decided.
  - AI-assisted programming is not AI-generated player-facing content.
- **Audio (owner, 2026-11-03; Q-24, Q-25):**
  - **Download permission, audio only.** Claude may download and use free audio under **CC0**, **CC-BY** or
    **OGA-BY** (credit for the last two), when the licence is verifiable on the asset's own page and allows
    commercial use and modification. Record its provenance. Ripped, unverifiable, NC, ND and personal-use-only
    audio is prohibited; paid audio needs separate approval. **This is not permission to download any other
    kind of asset.** Never sign up for a service to download (sources that need an account are out).
  - **No AI-generated audio** (music, effects or voices) without a separate owner decision. **No dialogue
    voice acting** (Q-25); non-verbal vocalisations (breathing, grunts, gasps, combat effort) are sound
    effects and allowed.
  - **Direction (Q-24, and the owner's cozy-atmosphere direction):** restrained gothic chamber music
    (strings, piano, organ, subtle low drones); inviting streets (rain, wind, harbour, distant bells, gas
    lamps); warm interiors (fires, clocks, wooden floors, room tone; since M14 no ticking clock, owner R6); the HQ warm and safe; unsettling textures
    only in supernatural places; tense, readable combat that calms afterwards. One cohesive identity: never
    mix unrelated audio styles to fill gaps. Details: the Art Bible's audio section, GDD §1A.
  - Audio follows the same ledgers as art: a row in `ASSET_LICENSES.md` (third-party audio enters as
    `candidate` until the owner approves it), `PROVENANCE.md` for anything made for the project (procedural
    placeholders under `assets/placeholder/`), licence proof archived outside the build.
  - Essential gameplay information never depends on audio alone; every cue has a visual counterpart.
- Every asset under `assets/` needs a row in [assets/ASSET_LICENSES.md](assets/ASSET_LICENSES.md) before
  it is committed. Licensing rules: Art Bible §10.
- Art source files go in `art_source/` (ignored by Godot's importer).

## The owner's personal saves (owner, 2026-11-02)

- `%APPDATA%\Godot\app_userdata\Blood & Sovereignty\saves\` (`user://saves/`) holds the **owner's personal
  saves**. Agents never use it for testing, never write, restore, migrate or delete anything in it.
- **Every ad-hoc game run** (a scratch script, a capture, a probe, a manual check) points
  `SaveManager.save_dir` at a folder under `user://test_saves/` **and** `Audio.settings_path` at a file under
  `user://test_settings/` before anything can save (and before Main is ready), or runs in a renamed project copy
  (its own user folder). The owner's audio settings (`user://settings.cfg`) are personal data too (M12 review). Automated tests and test copies never touch personal saves.
- **If it is unclear who made a save, preserve it; never restore automatically.** Restoring is the owner's
  decision.
- Preserved copies from 2026-11-02 (with hashes) are in
  `C:\Users\umais\Documents\Blood and Sovereignty save backups\2026-11-02\` (`MANIFEST.md`). Don't change
  them.

## Testing policy (owner, 2026-11-02; from M10 on)

Risk-based verification; tests give meaningful confidence, not a second development project. Never weaken or
remove tests or acceptance criteria to save time.
- **During implementation:** focused tests for the changed components, the relevant integration tests, the
  validator. Don't rerun the whole historical suite after minor changes.
- **At milestone completion:** one full regression run, the validator and `check_ledgers --release`, focused
  real-game scenarios for every new acceptance criterion (one QA agent owns test execution and evidence), an
  independent review of meaningful code and architecture risks (not a repeat of QA), and **selective
  mutation testing of critical new logic only**, in an isolated copy: save integrity and migration,
  player-state transitions, recruitment consent and turning, quest progression and consequential branching,
  resource accounting, security-sensitive validation, other high-risk new mechanics. A small representative
  set; stop once the confidence is there. Don't mutate UI presentation, static content, trivial accessors,
  code already well covered, or unchanged accepted systems.
- **Agents:** parallel implementation agents where it really helps; no duplicated responsibilities; agents
  don't rerun identical suites without a reason; concise reports; reuse fixtures and harnesses.
- **Report per milestone:** the full-suite result; focused integration and real-game QA results; the mutation
  scope and why; areas intentionally left untested; review findings; any remaining quality risk.

## Verifying work

- **Never claim a feature works without verifying it.** A clean parse is not a working feature.
- Test inside Godot where possible: run the scene, observe the behaviour, check the milestone's
  "Done when" list.
- Say exactly how something was verified: headless check, unit test, or played in the editor. If you
  could not run Godot, say so plainly.
- Pure logic (resolvers, loyalty rules, save migrations) gets unit tests.

### Commands

All verified in M2 (2026-11-01) with **Godot 4.7.2-stable**, from PowerShell in the project root. The
official Godot download is portable and has two executables:

- `Godot_v4.7.2-stable_win64.exe`: the GUI editor or game. It detaches from the terminal, so its output
  is lost. The commands below refer to it as `$env:GODOT_EDITOR`.
- `Godot_v4.7.2-stable_win64_console.exe`: the **same engine with console output**. Use it for anything
  whose output or exit code matters. The commands below refer to it as `$env:GODOT_BIN`, the variable
  GdUnit4's runner also reads.

**Machine-specific values** (where Godot is installed, this machine's GPU indices) live in
`CLAUDE.local.md`, which is git-ignored. Read it first and set both variables in each PowerShell
session. If it is missing, find the Godot 4.7.2 executables and ask the owner before installing anything.

| Task | Command (PowerShell) |
|---|---|
| Open the project in the editor | `& $env:GODOT_EDITOR --path . -e` |
| Re-import assets (after adding or moving files) | `& $env:GODOT_BIN --headless --path . --import`. **Not a validation step:** it exits 0 even on parse errors |
| **After editing a dialogue file** | The same `--import`. **Required:** until it runs, the game and the tests silently use the old text (`test_imported_dialogue_matches_its_source` catches it). A file with compile errors still exits 0; the lint reports them. Then run `tests/m5/dialogue_lint_test.gd` |
| **Validate the project (headless)** | `& $env:GODOT_BIN --headless --path . -s res://tests/tools/validate_project.gd`. Loads every script and scene outside `addons/`; **exit 1** if Godot reports any error |
| Parse-check one script | `& $env:GODOT_BIN --headless --path . --check-only -s res://path/to/script.gd` |
| **Run the unit tests** | `$env:APPDATA = "R:\repos\bas-review-sandbox\appdata_tests"; .\addons\gdUnit4\runtest.cmd --headless -a res://tests --ignoreHeadlessMode` (needs `$env:GODOT_BIN`; the sandbox `APPDATA` is mandatory for every headless run, owner 2026-11-11, TESTING_POLICY §4). Exit 0 means pass, 100 means fail; reports go in `reports/` (git-ignored). Add `-c` to continue after the first failure. Run it from PowerShell; calling the `.cmd` through Git Bash mangles its arguments |
| **Run the game** | `& $env:GODOT_BIN --path .` (since M13 starts the **title screen**, `ui/title/title_screen.tscn`: New Game begins the vertical slice from `content/story/new_game.tres`, Continue loads the newest save; it reads the real `user://settings.cfg` and New Game/Continue use the real `user://saves/`, so ad-hoc runs follow the rule below). `core/main/main.tscn` (defaults `loc_demo_street`) is what tests and harnesses instance |
| **Export the Windows build (M13)** | `.\tools\build\export_windows.ps1` (preset "Windows Desktop" in `export_presets.cfg`; output `builds\windows\BloodAndSovereignty.exe` + `.pck`, git-ignored; excludes tests, tools, gdUnit4, docs, reports, art_source and the Dialogue Manager's C# files). **Never launch the exported game for QA in this project's user folder**: it shares `Blood & Sovereignty`'s `user://` (the owner's saves and settings); **Since M14 the production exe is never launched at all** (`tools/qa/hidden_run.py` refuses any exe under `builds\windows`); QA of an exported build uses the owner-review build with a sandbox `APPDATA` |
| **Export the owner-review build (M13)** | `.\tools\build\export_owner_review.ps1 [-VerifyIn R:\repos\bas-review-sandbox] [-VerifyFailClosed]`. Preset "Windows Owner Review" (custom feature `owner_review`): output `builds\owner_review\BloodAndSovereignty_OwnerReview.exe` + `.pck` + `README.txt`. In that build only, `project.godot`'s feature-suffixed `use_custom_user_dir`/`custom_user_dir_name` put **all** its data (saves, settings, logs, caches) in `%APPDATA%\BloodAndSovereignty_OwnerReview\`, never the project's `Godot\app_userdata\Blood & Sovereignty\`; `OwnerReviewGuard` (EventBus and the title) quits before any save or settings read if the folder is wrong. `-VerifyIn` runs it headless with `APPDATA` pointed at a sandbox (the review folder is then created only there). **The owner reviews with this build, never the production export.** Any verification run of it is headless or silent (`--audio-driver Dummy`), off-screen and never steals focus |
| Run a scene | `& $env:GODOT_BIN --path . --scene res://path/to/scene.tscn` |
| **Run the game hidden and silent (M14; every non-headless run)** | `python tools/qa/hidden_run.py [--exe <exe>] [--timeout 120] [--env APPDATA=<sandbox>] [--keep-sandbox] [--wait-line <regex>] [--key <action\|VK>[:ms]]... [--capture <png>] [--stop] -- --path . --scene res://tests/<harness>.tscn [-- <harness args>]` (needs `$env:GODOT_BIN` without `--exe`); self-test `python tools/qa/hidden_run.py --self-test` (prints `HIDDEN_RUN_SELF_TEST PASS`, exit 0). Runs on the hidden desktop `BasHidden`, forces `--audio-driver Dummy`, input by PostMessage, capture by PrintWindow, kill-on-close job and hard timeout; kills the run if it ever takes the foreground. **Every run's APPDATA is a sandbox** (a temporary one per run, deleted afterwards, unless `--env APPDATA=<dir>` names one, which is kept), so `user://` is never the real user folder: harnesses write PNGs to `reports/` or an absolute folder; the API's `run.user_dir` is `user://` while the run lives. Refuses (exit 2) the production export, the editor, the real APPDATA (or above it), a bare scene or resource argument, a second `--scene`/`-s`, and any run that starts neither a `res://tests/`/`res://tools/` scene nor an exported build (`<exe>.pck`). Python API (`HiddenRun`) and limits at the top of the script |
| **Rebuild the demo locations (M4–M13)** (since M13 it also writes the slice's `loc_slice_docks` and `loc_slice_warehouse` via `tools/world/build_slice*.gd`, and the HQ's slice pieces and gating) | `& $env:GODOT_BIN --headless --path . -s res://tools/world/build_demo.gd [-- --dry-run]`. Since M14 it is **all or nothing**: any error puts back every file it wrote, removes the ones it created, prints `BUILD_DEMO FAILED` and exits 1; `--dry-run` builds in memory and writes nothing (`--fault=<stage>` is for its guard test). It **overwrites** the demo TileSets, prop scene, lighting presets, locations and registry listed at the top of the script; once a scene is edited in the editor, the scene is the source of truth. Since M5 it also places the yard's NPCs and the letter's consequence, and stops before writing anything if that content is missing. Since M6 it also places the study's save point with its `rest` spawn and writes the location names. Since M7 it also places the demo quest's clues (two with `SensesHighlight`, the Senses-only page with `SensesReveal`) and stops if their content is missing. Since M8 it also builds the greybox arena and corridor and the yard's two doors to them (`tools/world/build_demo_combat.gd`), stops if the feeding consequence is missing, and only warns (leaving the enemies out) if an enemy scene is missing. Since M9 it also builds the HQ, `loc_demo_hq`, and the yard's door to it (`tools/world/build_demo_hq.gd`); since M10 the HQ also gets the demo recruit's NPC and the roster desk, and since M11 the politics table (`MapTable`). An output whose text is unchanged apart from node ids **keeps its old bytes**, so a run changes only what really changed (the street and study stay byte-identical) |
| **M4 playthrough** | `& $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m4_playthrough/playthrough.tscn -- --capture=<absolute dir> [--frames=360] [--gif-every=3] [--measure]`, then `python tests/m4_playthrough/jitter_analyse.py <capture dir with --measure> --route <capture dir without>`. Exit 0 route complete, 1 a step failed, 2 bad arguments. Options and route are listed at the top of `playthrough.gd` |
| **M6 restart test** (two real game processes: set a flag, save at the checkpoint, quit; then a fresh start loads and checks) | `python tests/m6/qa_restart/run_restart_test.py` (needs `$env:GODOT_BIN`). Prints `RESTART_TEST PASS` and exits 0, or names the failed check and exits 1. Uses `user://test_saves/qa_restart/` |
| **M7 restart test** (two real game processes: play the quest to a mid-point, save at the study, quit; then a fresh start loads, checks the quest, items, flags and checkpoint, finishes the quest and checks the later line) | `python tests/m7/qa_restart/run_restart_test.py` (needs `$env:GODOT_BIN`). Prints `RESTART_TEST_M7 PASS: save phase exit 0, load phase exit 0` and exits 0, or names the failed check and exits 1 (2: no Godot). Uses `user://test_saves/qa_m7_restart/` |
| **M8 restart test** (two real game processes: start the M7 quest, spend Blood on a Blood Bolt in the arena, rest and save at the study, quit; then a fresh start loads and checks version 4 (3 in M8), Blood, full Health, the quest and the checkpoint, then fights in the arena) | `python tests/m8/qa_restart/run_restart_test.py [--godot <console exe>] [--window]` (needs `$env:GODOT_BIN` without `--godot`). Prints `RESTART_TEST_M8 PASS: save phase exit 0, load phase exit 0` and exits 0, or names the failure and exits 1 (2: no Godot). Uses `user://test_saves/qa_m8_restart/` |
| **M9 restart test** (two real game processes: the opening night to dusk, plan an operation and an assignment, build the Map room, save at the HQ at dusk, quit; then a fresh start loads and checks version 4, phase, night, money, Blood reserve, notoriety, the Map room and the plan, then plays on to a dawn) | `python tests/m9/qa_restart/run_restart_test.py [--godot <console exe>] [--window]` (needs `$env:GODOT_BIN` without `--godot`). Prints `RESTART_TEST_M9 PASS: save phase exit 0, load phase exit 0` and exits 0, or names the failure and exits 1 (2: no Godot). Uses `user://test_saves/qa_m9_restart/` |
| **M10 restart test** (two real game processes: save two slots at the HQ at dusk, one with the demo recruit recruited, consenting and planned as the assignee, one transitioning; a fresh start checks version 5, both roster entries and plans, that a loaded consent still opens on the disclosure, then plays to a dawn) | `python tests/m10/qa_restart/run_restart_test.py [--godot <console exe>] [--window]` (needs `$env:GODOT_BIN` without `--godot`). Prints `RESTART_TEST_M10 PASS: save phase exit 0, load phase exit 0` and exits 0, or names the failure and exits 1 (2: no Godot). Uses `user://test_saves/qa_m10_restart/` |
| **M11 restart test** (two real game processes; built in M11 by the QA agent) | `python tests/m11/qa_restart/run_restart_test.py` (needs `$env:GODOT_BIN`). Uses `user://test_saves/qa_m11_restart/`. Its options, checks and PASS line are at the top of the script |
| **M12 restart test** (two real game processes; built in M12 by the QA agent) | `python tests/m12/qa_restart/run_restart_test.py` (needs `$env:GODOT_BIN`). Uses test settings under `user://test_settings/qa_m12_restart/`, never `user://settings.cfg`. Its options, checks and PASS line are at the top of the script |
| **M13 restart test** (two real game processes from the title: New Game, the quay, save at the bench, quit through the pause menu; then a fresh start Continues from the title, checks the bench, quest, flags, items, night and clock, finishes the night by sneak + eliminate and checks the dawn and the end card) | `python tests/m13/qa_restart/run_restart_test.py [--godot <console exe>] [--window]` (needs `$env:GODOT_BIN` without `--godot`). Prints `RESTART_TEST_M13 PASS: save phase exit 0, load phase exit 0` and exits 0, or names the failure and exits 1 (2: no Godot). Uses `user://test_saves/m13_qa/restart/` and `user://test_settings/m13_qa/restart.cfg` |
| **Rebuild the audio content (M12)** | `& $env:GODOT_BIN --headless --path . --import`, then `& $env:GODOT_BIN --headless --path . -s res://tools/content/build_m12_audio.gd`. Step 1 makes every music and ambience file's `.import` loop as its table says; **if it had to change one, it stops (exit 1) once**: run `--import` and the builder again. Step 2 **overwrites** `content/audio/audio_content.tres` (an unchanged output keeps its bytes); it fails if a registered location has no profile in it. Then run the audio lint |
| Remake the audio placeholder (M12) | `& $env:GODOT_BIN --headless --path . -s res://tools/audio/make_placeholder_sounds.gd`, then `--import`. Deterministic (prints each file's SHA-256, recorded in `assets/PROVENANCE.md`); overwrites `assets/placeholder/audio/` |
| Regenerate the asset credits (M12) | `& $env:GODOT_BIN --headless --path . -s res://tools/audio/make_credits.gd` after any `ASSET_LICENSES.md` change. Writes `assets/CREDITS.md`; the audio lint fails while it is stale |
| **Any ad-hoc run of the real game** (a scratch script, a capture, a probe) | Point `SaveManager.save_dir` at a folder under `user://test_saves/` and `Audio.settings_path` at a file under `user://test_settings/` **before** anything can save or Main is ready, or run it in a renamed project copy (the safest, because Main launched as the main scene reads the real `user://settings.cfg`). A save point, the dawn autosave or the save menu otherwise write the owner's real `user://saves/` (during M9 on 2026-11-02 the real autosave was overwritten by a run of the M9 build that could not be identified; no test does it) |
| Choose renderer or GPU for a run | Add `--rendering-method forward_plus` or `gl_compatibility`, and `--gpu-index <n>` (Forward+ only; this machine's indices are in `CLAUDE.local.md`) |
| **Convert a reference image (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/convert_reference.gd -- --in=<png> --out=<png> --size=32x32 [--background=#RRGGBB --background-tolerance=N] [--trim] [--resize=area\|nearest] [--outline=#0B0E1A] [--sheet=<png>]`. Exit 0 converted, 1 failed, 2 bad arguments. All options are listed at the top of the script |
| **Check an asset (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/check_asset.gd -- --in=<png> --size=32x32 [--grid=16] [--baseline=N] [--atlas] [--max-bob=2] [--max-shift=3] [--no-frame-colours] [--no-pixel-scale] [--meta=<json>]`. Exit 0 valid, 1 invalid, 2 bad arguments. Rules: size, grid, palette, pure black or white, alpha, baseline (never inferred), pixel_scale (upscaled art), frames (animation-sheet consistency per row; use `--atlas` for tilesets and prop atlases) |
| **Render a pixel map (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=<art_source/...txt> --out=<assets/...png>`. Text pixel maps are the source of all M3 art (format at the top of `tools/art/art_pixel_map.gd`) |
| **Check the ledgers (M3)** | `& $env:GODOT_BIN --headless --path . -s res://tools/art/check_ledgers.gd [-- --release]`. Fails when a file under `assets/` has no `ASSET_LICENSES.md` row, a row is stale or invalid, or a project-made asset has no `PROVENANCE.md` entry. `--release` also fails on any file under `assets/` that is not `release-approved` (except `assets/placeholder/`) and on any asset referenced by game content (outside `tests/`, `tools/`, `addons/`) that is not `release-approved` |
| Regenerate the palette swatch | `& $env:GODOT_BIN --headless --path . -s res://tools/art/make_swatch.gd` (after any change to `art_source/palette/gravenholm.gpl`) |
| Run only the art-tool tests | `.\addons\gdUnit4\runtest.cmd --headless -a res://tests/art --ignoreHeadlessMode` |
| M2 trial (disposable) | `... --path . --scene res://tests/tech_trial/candle_room.tscn -- <options>`. For a jitter recording: `--fixed-fps 60` before `--scene`, then `-- --walk --pixel-camera --record=<absolute dir>`. `--snap=off` overrides the project setting. `--sprite=<png>` shows a PNG as the lit figure (feet at its origin; walks with `--walk`). Options are listed at the top of `candle_room.gd` |
| M3 art scene (disposable) | `& $env:GODOT_BIN --path . --scene res://tests/art_scene/art_scene.tscn [-- --location=street\|interior] [--falloff=smooth\|stepped]`. Captures with readability numbers: `--gpu-index 0 --fixed-fps 60` before `--scene`, then `-- --capture=<absolute dir>` (prints READABILITY lines, then CAPTURE_DONE). GPU timing: `-- --perf` (`--gpu-index 1` is the Radeon 610M). Options are listed at the top of `art_scene.gd` |

Before claiming a change works, run at least the validator and the unit tests, and say which ones ran.

After adding a script with a `class_name`, run the re-import command once, so Godot registers the class
before the validator or the tests run. The GdUnit4 runner always prints two "Remote Debugger ...
127.0.0.1:0" ERROR lines. They are harmless runner noise (exit code 0); judge a run by its exit code and
"Overall Summary" line. Likewise, every `--import` and editor shutdown prints **4 ERROR lines and 1
WARNING about leaks at exit** (RID allocations, ObjectDB instances, resources still in use,
PagedAllocator) from the Dialogue Manager addon's editor code: known noise (TDD §8.4.4), not a failed
import. Any other ERROR line is real. Game and test runs print none of these.

## Keeping documents current

- **Update documentation when architecture or design decisions change**, in the same piece of work as
  the change: the TDD decision log for technical decisions, the GDD decision log and §17 for design, the
  Narrative Bible change log for story.
- When the owner answers an open question, record the answer where the question lives, re-tag the
  affected statements, and update the roadmap's "Needs" lines.

## Git

- Work on a branch; never commit directly to `main` once the initial commit exists.
- Do not commit or push until the owner has tried the change and asked for it.
- Personal repo: commits use the owner's personal email, already set in the local git config. Never
  change it.
- The working branch is `development`. Do not push to any remote unless the owner asks.
