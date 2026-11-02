# Blood & Sovereignty: Development Roadmap

Version 0.1, 2026-11-01. Status: draft for owner review.

## Principles

- **Each milestone is small and independently testable.** It ends with something you can run in Godot
  and check against its "Done when" list.
- **Playable vertical slice before full production.** Milestones 2–13 exist to prove the game is fun and
  that the scope is affordable. Content production starts only after the M12 review.
- **Greybox first.** Gameplay milestones before the art test is done use Godot's built-in shapes
  (`ColorRect`, `Polygon2D`, debug drawing). That is not placeholder artwork, and none of it ships.
- **Decisions before they block.** Each milestone lists the open questions (GDD §17) that must be
  answered before it starts.
- **One milestone at a time.** Do not build features from a later milestone early.
- **Genre first.** Every milestone is judged against the genre identity (GDD §1A): it should play as a
  gothic action-adventure first. Political features are delivered through Adrian's perspective (places,
  people, reports, missions), never as spreadsheet-style management.

Estimates are deliberately not given. The developer is solo and the art budget is $0 (Q-22, Q-23), but
the release date is still open. Add estimates once the M3 outcome is known.

---

## Phase 0: Foundation

### M1: Design foundation and project setup ✅ (this milestone)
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
- **Includes:** the persistent `Main` scene; the location template; `SceneRouter` with fades, spawn
  points and exits; player movement in 8 directions with a 4-direction facing; the camera, which
  follows in whole pixels per the camera rules in TDD §2.2 (no `Camera2D` position smoothing); the
  `Interactable` component; the input map with keyboard **and** controller bindings.
- **Done when:** in a greybox two-location test (a street and an interior), the player walks between them
  through doors with keyboard and controller, arrives at the correct spawn point, and can trigger an
  interactable that prints a message. The camera follows the TDD §2.2 rules. The **owner validates it by
  eye** with real assets from the M3 art test (Adrian walking through a lit location) and sees no
  jitter, shimmer or player shake. This is the visual check that M2's measurements could not replace.
- **Needs:** Q-27 (controller support).
- **Decided 2026-11-01:** there is no separate exploration milestone. M4 stays the world foundation
  (movement, camera, locations, scene transitions, doors, interactables, controller input), and
  Gravenholm's explorable content is built by the main-story milestones.

### M5: Dialogue and game state
- **Includes:** the dialogue spike (TDD §8.1: Dialogue Manager addon or custom); `EventBus`; `GameState`
  flags, counters and items; a styled dialogue box with portrait slot, name, choices and text speed;
  `PresenceCondition`.
- **Done when:** talking to a test NPC offers a choice; one answer sets a flag; the flag changes that
  NPC's next line **and** makes a second NPC appear. The addon-or-custom decision is in the TDD log.
- **Player-driven dialogue** (GDD §8A, owner requirement 2026-11-01; TDD §8.4) `[PROPOSED]`:
  - **Also includes:**
    - the spike judged against the revised criteria (TDD §8.4.4);
    - `ConsequenceData` and story effects;
    - the condition and story-effect types approved under Q-53 (items wait for Q-20);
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
- **Includes:** `SaveManager` (JSON, atomic writes, versioning, checkpoint saves); save and load menus;
  the debug menu for debug builds (set and clear flags, jump location, add items).
- **Done when:** a unit test does a save round trip of every current manager; manually, setting a flag,
  saving, quitting, restarting and loading restores the flag and the checkpoint location; a hand-edited
  old-version save file is migrated by a tested migration. The round trip includes NPC attitudes and the
  choice record (TDD §8.4.2).

### M7: Quests, evidence and investigation
- **Includes:** `Quests` autoload and `QuestData`; evidence and key items; a minimal journal; Enhanced
  Senses as an investigation mode (highlights clues); explicit content registries.
- **Done when:** a greybox investigation quest works from start to finish: find three clues (one visible
  only with Enhanced Senses), use the evidence in a dialogue to unlock an option, complete the quest, and
  have it survive save and load.
- **Branching quests** (GDD §8A; TDD §8.4) `[PROPOSED]`:
  - **Also includes:** quest approaches, a convergence objective, failure and recovery, recorded
    approaches and outcomes, quest path tests, and the content lint.
  - **Also done when:**
    - the greybox quest has a design note in the quest-design template;
    - it offers two approaches (for example Talk or Sneak) that converge on the same objective;
    - each approach leaves different state, which a later line reads;
    - a quest path test runs both approaches.
- **Needs:** Q-20 (inventory scope). It also unlocks the deferred item conditions and effects (Q-53), which
  the evidence-in-dialogue check above depends on.

### M8: Combat core and light stealth
- **Includes:** `Health`, `Hitbox`, `Hurtbox` components; the 3-hit combo, dash and Blood meter; Blood
  Bolt; feeding; one enemy archetype with a readable wind-up; one guard with patrol, sight cone and the
  three alert states.
- **Done when:** in a greybox arena, the player can defeat two enemies using melee, dash and Blood Bolt,
  refill Blood by feeding, and die and respawn at the checkpoint; in a greybox corridor, a guard notices
  the player only inside the sight cone and with line of sight, and an alarm starts a fight. A playtester
  other than the developer finds the combat readable.
- **Needs:** **Q-09** (vampire rules), **Q-19** (stealth depth).
- **Note:** Q-44 is decided: combat is mandatory but not dominant, about 25–35% of play time. This
  milestone adds the debug combat-time timer (TDD §11), and enemy variety comes from behaviour variants
  (GDD §9), not new mechanics.

---

## Phase 2: Game systems for the slice

### M9: The night cycle and the HQ
- **Includes:** dusk → night → dawn flow; the HQ location (greybox); the operations board; `OperationData`
  with the five mission templates (GDD §12.2); `OperationResolver` (pure, unit-tested); money, Blood
  reserve and notoriety; one buildable facility; autosave at dawn.
- **Done when:** the player picks a playable operation at dusk, completes it, returns at dawn, sees the
  results of an assigned task and the resources change, builds a facility that visibly changes the HQ,
  and the whole loop survives save and load. Resolver tests cover success, partial success and failure.
- **Needs:** Q-18 (calendar), Q-21 (fail-forward).

### M10: Recruitment and loyalty
- **Includes:** `Roster` with recruit states and loyalty bands; loyalty rules from tagged choices (pure,
  tested), with tags for both violent and manipulative methods; turning, with cost, recovery nights and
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
- **Needs:** Q-16 (deaths and betrayal). Q-57 and Q-58 were decided on 2026-11-01. (Q-10 and Q-17 were decided on
  2026-11-01: informed consent is required, and there is no player-facing morality meter.)
- **Note:** Seraphina is not on the roster (Q-35, decided). Romance scenes are not built until M15.

### M11: The family simulation and the manipulation loop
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

## Phase 3: Vertical slice

### M12: The vertical slice
- **Goal:** about 20–30 minutes at **final quality** that shows all four pillars working together:
  Exploration, Recruitment, Manipulation and Combat. It must play as an **action-adventure first**
  (GDD §1A). The romance layer is not in the slice, because Seraphina arrives in Act II; it is first tested
  in M15.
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
  enemy types, one guard; audio for the slice (Q-24).
- **Designed first** `[PROPOSED]` (GDD §8A): the slice's night is written as a quest-design note before
  building, with dialogue notes for its important conversations.
  - Level 1: the conversations.
  - Level 2: getting into the warehouse (sneak or fight, step 3).
  - Level 3: the economic operator decision (step 6).
  - Done also requires every branch in that note to have been reached once.
- **Done when:** someone who has never seen the game can play it start to finish without help; the three
  approaches produce visibly different dawns; and the checklist of slice features is all observed
  working in an exported Windows build, not just in the editor.
- **Needs:** Q-02 if the prologue is included; Q-24 and Q-25 (audio, voice); Q-37 (content rating);
  everything from M3–M11; Q-50 **for Sable's economic operator only** (the slice's key figure is fully
  developed first). **Production art:** if M3 ended with placeholders (outcome B), decide before M12
  whether the slice is built at placeholder quality or production art is sourced first. The art budget
  is $0 unless the owner approves spending. The slice must include at least one meaningful combat encounter (Q-44).

### M13: Slice review and scope gate
- **Includes:** playtests with at least 3–5 people; time how long the slice took to build; compare with
  the GDD content budget (§16).
- **Done when:** the owner has answered five questions, with the decisions recorded in the GDD: *Is it
  fun? Does it look right? Does it play as an action-adventure, with the politics felt through Adrian
  rather than through menus? (HQ planning and report time is measured against the soft target of about
  15% or less. If it is over, simplify the interface or cut repetitive management steps before cutting
  meaningful content.) Do players
  understand the family simulation from the dawn report? Is the remaining scope affordable at the
  measured pace?* If not, cut content (districts, recruits, key
  figures, family events, mission templates) **now**, before production.
- `[PROPOSED]` (GDD §8A.7) Also record:
  - whether players felt their choices mattered, and could say why a consequence happened;
  - how long the slice's branching quest took to design and build.
  - Then confirm the branching budget and set M17A's scope (Q-56 decided: optional content is deferred).

---

## Phase 4: Production

Each act is its own milestone, playable from start to finish before the next one begins.

| Milestone | Content | Needs before starting |
|---|---|---|
| **M14: Prologue and Act I** | Human prologue; awakening; Clara's death; the first revenge and its lesson (the system replaces its dead); getting the HQ | Q-02, Q-03 (at least who knows what by the end of Act I), Q-04, Q-06, Q-08, Q-12, Q-13, Q-14, Q-50 (key figures who appear in Act I) |
| **M15: Act II** | Recruits and their personal missions; the manipulation loop opens (key figures, family events); first operations against each family; Clara's casebook thread; Seraphina's introduction, relationship scenes RS-1 to RS-3, and the start of her personal quest | Q-01, Q-11, Q-30 (final name), Q-32, Q-38, Q-39, Q-40, Q-50 (key figures who first matter in Act II) |
| **M16: Act III** | Escalation through family events; the HQ raid; loyalty crises; the killer dilemma; reputation settles; family crises (overthrow, civil war); alliances locked in; romance scenes RS-4 and RS-5, and the end of her personal quest | Q-07 |
| **M17: Finale** | War council, war modifiers from earlier operations, assignments, `WarResolver` (pure, tested with outcome tables), set-piece missions (at least one with playable combat), Seraphina's role (her own decision, based on the relationship) and RS-6, endings and epilogue cards | Q-07 final |

**Done when (each act):** the act plays start to finish from a save at its start; every branch listed in
its design note has been reached once using the debug menu; the act contains at least one meaningful
combat encounter (Q-44); no blocking bugs remain.

**Before each act starts** `[PROPOSED]` (GDD §8A):
- Every critical-path quest in the act has a note in the quest-design template, and its important
  conversations have notes in the dialogue template. Those notes are the act's "design note".
- Act milestones contain main-story content only (B-10, Q-56): core recruits' storylines, key-figure
  approaches, and the required operations, among which the player chooses which to pursue. Not every
  available operation has to be completed. Explorable content for the act's locations is built here too.

### M17A: Optional content (Q-56, decided 2026-11-01: only after the main story plays from start to finish)
- **Includes:** optional operations (extra rewards, discoveries, optional character content), side quests,
  side investigations and optional recruits, designed in the same templates. The budget stays as in GDD
  §16.1 (about 10–15 optional operations, 1–2 optional recruits).
- **Starts** only when M14–M17 play from start to finish (B-10). Like all content, it is subject to the
  M13 scope gate.
- **Needs:** nothing outstanding (Q-56 decided).

---

## Phase 5: Polish and release

### M18: Polish, audio and accessibility
Full audio pass; options menu (text speed, rebinding, screen shake, volume); performance check on a
low-end Windows machine; credits generated from the licence ledger.

### M19: Release preparation
Windows export pipeline; save compatibility check between versions; store page assets (Q-52 decides
whether AI-generated images may be used); any platform integration (for example Steam) only if Q-23
confirms a commercial release.

Release builds:
- **Include only `release-approved` assets.** Placeholders, and any asset made for the project that has
  not been individually approved (whatever its production method), are excluded. The ledger check runs
  in release mode.
- **Steam Content Survey:**
  1. Re-check Valve's current rules and each generation service's terms.
  2. Resolve every case in `assets/PROVENANCE.md` flagged `uncertain: review`.
  3. Disclose all shipped Pre-Generated AI content.

---

## Decision dependencies at a glance

| Decide by | Questions |
|---|---|
| **Before M3** | None outstanding (Q-05, Q-22 and Q-26 decided, Q-23 partly decided, 2026-11-01) |
| Before M4–M8 | Q-09, Q-19, Q-20 (also unlocks the deferred item conditions and effects), Q-27 |
| Before M9–M10 | Q-16, Q-18, Q-21 |
| Before M11 | None outstanding (Q-41 to Q-48 and Q-51 were decided on 2026-11-01) |
| Before M12 | Q-04 (narrative), Q-24, Q-25, Q-37, Q-50 for Sable's economic operator (and Q-02 if the prologue is in the slice) |
| Before M14–M17 | The remaining story questions, including Q-01, Q-14 and the rest of Q-50; M17A's scope, set at M13 |
| Before M19 | Q-52 (AI-generated images in store pages and marketing) |
