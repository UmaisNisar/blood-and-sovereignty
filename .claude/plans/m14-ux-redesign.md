# M14: Owner feedback, UX redesign and vertical-slice improvement

Status: **in progress** (lead, 2026-11-07). Authorized by the owner on 2026-11-07 after their first hands-on
evaluation of the M13 slice (their 20 observations are this plan's requirements R1–R20). Not committed. Testing
follows CLAUDE.md "Testing policy". **Act I is not started.**

## 1. Goal and scope
Make the slice intuitive, atmospheric, visually cohesive and enjoyable without the player guessing what to do.
Fix every owner observation by its cause (each agent records the cause it found). No new systems beyond what the
owner listed; reuse the architecture. Story outcomes, relationships, vampire rules and the political simulation's
mechanics do not change. Art by the M3 pixel-map method, `candidate` until the owner approves; $0; no art
downloads (free CC0/CC-BY/OGA-BY **audio** stays permitted, CLAUDE.md). The first-time-player test stays a person's.

**Data safety (owner, mandatory):** never the real saves or settings; isolated test folders and the owner-review
profile only. **Every game run is headless, or hidden and silent** (a hidden Win32 desktop, `--audio-driver Dummy`,
no focus changes) through `tools/qa/hidden_run.py`; never a visible window or sound on the owner's desktop; never
the production export. No commits.

## 2. Requirements (owner's list, abbreviated)
R1 clear objectives and progression; R2 what planning does; R3 a useful journal; R4 contextual controls, every key
explained, no meaningless prompts; R5 the warehouse understandable (guards, combat, rescue); R6 no ticking clock;
R7 a visible animated fireplace with light; R8 a soft typing sound (with a setting); R9 natural dialogue, distinct
voices; R10 the Factor doesn't vanish unexpectedly; R11 every prompt works; R12 documents re-readable; R13 a pocket
of items (what, where, why); R14 the "black mat" building visual; R15 composed, believable environments; R16 a
visible canal hatch; R17 intentional architecture; R18 Blood Veil instead of the dash; R19 enemy visual language;
R20 an illustrated, interactive map of Gravenholm. Acceptance: the owner's 14 criteria (brief §8).

## 3. Decisions (lead)
- **E1, Blood Veil replaces the dash and absorbs Shadow Step (R18).** Shadow Step is already a short teleport
  through enemies with arrival invulnerability and a cooldown, which is what Blood Veil describes; two such
  abilities would duplicate each other. So: one ability, **Blood Veil**, on the existing `dash` action (keyboard
  Shift and L, gamepad right trigger; the action id stays `dash` for stability; the player sees "Blood Veil"):
  Adrian dissolves into crimson-black mist, travels a short way in the chosen (movement, else facing) direction
  through enemies but not walls, and reforms; invulnerable while mist; **no Blood cost**; a **cooldown** with a
  visible cue (`[PROPOSED]` starting values: about 72 px over about 0.22 s, cooldown about 1.6 s; tuned by feel
  in QA). The `shadow_step` action and its O/gamepad binding are removed; Shadow Step's planned non-combat uses
  (barred gates, gaps; GDD §9) move to Blood Veil. Blood Bolt, Senses and feeding are unchanged. Recorded for the
  owner as a design change made under their direction.
- **E2, one journal (R1, R3, R12, R13, R20):** Tab/J opens the journal with tabs **Objectives** (the active quest:
  why, the next step and where to go; done and failed steps), **Notes** (every document Adrian has read, re-readable
  in full), **Pocket** (items held: what it is, why it matters, where it came from) and **Map** (E8). A one-line
  **objective tracker** on the HUD shows the next actionable step; it updates with a soft animation, hides in
  dialogue and menus.
- **E3, items and documents (R12, R13):** `ItemData` gains `purpose` (why it matters / what it's for) and `body`
  (the full readable text, for documents) and a third kind, `DOCUMENT`. Reading a document grants its item, so it
  lands in Notes; a pick-up shows a short toast ("Picked up: X — Journal › Pocket"). Still binary possession, no
  quantities, no use (Q-20). No new save section.
- **E4, contextual hints (R4, R5):** data-driven hint cards (`HintData` under `content/hints/`): short, with
  input tokens, shown once per save when their trigger fires (a `HintZone` area placed in the world, or a game
  event: first pick-up, first sight of a guard, first engagement, first staggered enemy, first time behind an
  unaware enemy, first Blood use, the captives' grate...). Shown as a small card that doesn't pause or block,
  dismissed by moving on. Seen hints persist as registered `flag_hint_*` flags. A "Hints" on/off setting (per
  machine). The notebook's pages stay as a reference (Notes), not the only teacher.
- **E5, planning explained (R2):** the operations board explains in plain words what planning does (choose the
  night's operation; it sets tonight's objective, briefs where to go and what success means; its outcome is
  resolved at dawn), and the planned operation feeds the objective tracker.
- **E6, dialogue rewrite (R9, R10):** every line of the slice's dialogue, inspect text, objectives and item text is
  rewritten in context for natural speech and distinct voices (Ida, the Factor, Hanne, Bram, the contact, Adrian,
  Clara's page), preserving every choice, consequence, condition and canon fact. The Factor stays where he is after
  his conversation unless the story moves him, and when it does the scene shows it (he leaves on screen; the
  aftermath appears after a fade with a line), never a silent vanish.
- **E7, interaction audit (R11, R12):** every interactable in the slice produces a visible result on every use,
  or isn't interactable. One-shot reads become documents (re-readable from Notes; the object then says "Read
  again"); objects with nothing left to say hide their prompt. A lint enforces it where it can.
- **E8, the map of Gravenholm (R20):** an illustrated pixel-map of the town (the five `[PROPOSED]` districts of
  Narrative Bible §1, the canals and the harbour), opened from the HQ chart table and the journal's Map tab.
  Selecting a district or place shows words, not numbers: the family presence Adrian knows (confirmed / rumoured /
  unknown, from the intelligence tiers, GDD §12.4.8), known buildings, discovered places (`flag_visited_<location>`
  set on first arrival) and the current mission destination. Nothing Adrian hasn't learned is shown (Q-51).
- **E9, audio (R6, R7, R8):** the ticking clock is removed from every ambience profile (the HQ first); room tone
  becomes fire and soft rain; the fireplace crackle comes from the visible fireplace; a soft, quiet text sound
  while dialogue types (rate-limited, round robin, never every character), with a "Text sounds" setting (per
  machine).
- **E10, enemy visual language (R19):** posture and animation carry the state (patrol walk with head turns; idle
  look-around; suspicious lean and head toward the noise; alert weapon raised and quicker gait; wind-up pose
  kept), cones coloured by state (calm, suspicious, alert), the "?"/"!" glyphs kept as a second cue; hold keepers
  get a visible awareness arc too; a **takedown cue** (a subtle crimson rim and the feed prompt) when Adrian is
  behind an unaware enemy within reach.
- **E11, the world (R14–R17):** the quay, the warehouse and the HQ are recomposed: every prop has a reason to be
  where it is (cargo by the crane and the warehouse doors, nets by the boats, the anchor at the chandler's or on a
  boat), clear paths and entrances, buildings as layered architecture (plinth, walls, cornice, roofline, chimneys,
  framed doors and windows, signage), a **visible canal hatch** (a grated trapdoor in the quay with a ladder, the
  interaction on the hatch itself), an **animated fireplace** with flickering light in the HQ, and the "black mat"
  found and redesigned.

## 4. Ownership (no overlaps)
| Agent | Owns |
|---|---|
| **H, hidden-run tool** | `tools/qa/hidden_run.py` (hidden desktop, Dummy audio enforced, PostMessage input, PrintWindow capture, timeouts, kill on exit), its README section, a self-test |
| **G, guidance and journal** | `ui/journal/**`, `ui/hud/**` (objective tracker), `ui/notice/**` (pick-up toast, hint cards), the board's explanation in `ui/hq/operations_board*`, `core/content/item_data.gd` (E3 fields), `HintData` + `HintZone` component + a `GuidanceDirector` in `core/main/main.gd`/`main.tscn` (hints, tracker, `flag_visited_*`), the "Hints" setting; tests `tests/m14/guide_*` |
| **C, writing and content** | every dialogue file, `content/**` text and data (items' purpose/body, documents, hints' text, objectives, `flag_hint_*`/`flag_visited_*` registration), `tools/world/slice_texts.gd` (once W extracts it), `tools/content/build_m13_slice.gd` text, the quest notes; tests `tests/m14/content_*` |
| **W, world** | `tools/world/build_slice*.gd`, `build_demo_hq.gd` slice parts, `world/**` (props, components, locations), HintZone placement, presence/aftermath wiring for the Factor; tests `tests/m14/world_*` |
| **A1, environment art** | new environment/building/prop/fireplace/hatch art (`assets/environment/slice_*`, `assets/props/slice_*`), their sources and ledger rows |
| **A2, character and VFX art** | enemy posture frames, Blood Veil mist frames, takedown/awareness cue art (`assets/characters/**`, `assets/vfx/**`), ledger rows |
| **A3, map art** | the Gravenholm map illustration and its icons (`assets/ui/map/**`), ledger rows |
| **B, combat** | Blood Veil (`systems/abilities/**`, `actors/player/**` ability and presentation), the removal of Shadow Step and its action, enemy visual language (`actors/enemies/**`, `actors/common/**`), takedown cue; `project.godot` input map; tests `tests/m14/combat_*` |
| **M, map UI** | the map screen (`ui/map/**`), its data class and `content/world/gravenholm_map.tres`, the HQ chart table opening it, the journal's Map tab content (G hosts the tab); tests `tests/m14/map_*` |
| **U, audio** | `systems/audio/**`, `AudioIds`, `tools/content/build_m12_audio.gd`, new audio files and ledger rows, the typing hook in `ui/dialogue/dialogue_box.gd`, the "Text sounds" setting in `ui/menus/audio_settings_screen*`; tests `tests/m14/audio_*` |
| **Lead** | this plan, contracts, integration, CLAUDE.md, Roadmap |
| **QA, review, docs (end)** | `tests/m14/qa_*`, hidden real-game scenarios and the review build; an independent review; the as-built docs |

Shared files (re-read immediately before each small edit): `assets/ASSET_LICENSES.md`, `assets/PROVENANCE.md`
(rows inside the main tables), `core/autoload/event_bus.gd` (append signals only), the flag registry (C).

## 4A. Addendum: Adrian's vampire ability set (owner, 2026-11-07)
The owner approved six abilities as the intended direction, all **playable and available from the start of the slice
for testing** (not a canon decision that Adrian starts with them; future progression stays flexible): Blood Feeding,
Blood Veil, Blood Bolt, Enhanced Senses, **Blood Frenzy** (new), **Predatory Grasp** (new). The basic three-hit combo
stays. One resource: Blood. Starting costs (`[PROPOSED]` balance values, reviewed in real encounters): Bolt 20, Veil 15,
Frenzy 30 (over its duration), Grasp 15, Senses its existing drain, Feeding restores Blood and Health. No infinite
feeding loop.
- **E1 revised:** Blood Veil now **costs Blood (15)** as well as its cooldown, and shows clear feedback when
  unavailable. Its consolidation with Shadow Step stands.
- **E12, the abilities:** Feeding: stealth takedown from behind, or on a weakened (staggered) enemy in combat; Adrian
  is vulnerable while feeding; recovery varies by enemy type (`Feedable` amounts); feeding on innocents keeps its
  consequences, on hostiles no moral tag (Q-59). Bolt: interrupts selected enemy actions (a wind-up), with distinct
  projectile, impact and enemy reaction. Senses: also reveals nearby enemies, blood trails and evidence, hidden
  entrances and mechanisms, distinguishes important interactables, and may add a short line about an important
  character or object, never information Adrian hasn't learned. Frenzy: for a few seconds faster and stronger melee,
  draining Blood, with activation, active and expiry feedback, not trivialising combat. Grasp: crimson-black tendrils
  pull a light enemy to Adrian and briefly interrupt it; medium enemies are pulled partly; heavy ones resist; it opens
  a feeding opportunity (Grasp → Feed → recovery) without a guaranteed loop (cooldown, cost, a fed or grasped enemy
  can't be farmed, per-enemy feeding once).
- **E13, the ability bar:** a compact HUD bar listing every ability with its key or button, Blood cost, cooldown
  sweep, active effect timer and an unavailable state (dimmed, with the reason flashed on a refused press). The
  journal gets an Abilities page. Each ability is taught by a contextual hint the first time it is useful.
- **Input** (`[PROPOSED]`; keyboard right-hand cluster, gamepad): attack K / X; Blood Veil Shift or L / RT; Blood
  Bolt I / RB; **Predatory Grasp O / LB** (Shadow Step's freed bindings); **Blood Frenzy U / R3**; Senses Q / Y;
  feed F / LT; interact E / A.
- **Contracts (lead):** `systems/abilities/ability_status.gd` (`AbilityStatus`, the group `player_ability`,
  `get_status()`, the `use_refused(reason)` signal, `hud_order`). On `Enemy` (agent B implements):
  `@export var grasp_resistance: int` (0 light: pulled fully and left open to feeding; 1 medium: pulled partly and
  interrupted; 2 heavy: resists, a flinch only), `func interrupt(source: StringName) -> bool` (cancels a wind-up or
  attack if interruptible; true if it did), `func pull_toward(point: Vector2, max_distance: float) -> float` (moves the
  enemy toward `point`, never through walls, scaled by resistance; returns the distance moved). Brawlers (the hold
  keepers) are medium, quay guards light, unless balance says otherwise.

| Agent (addendum) | Owns |
|---|---|
| **B** (extended) | Blood Veil now with its Blood cost; the enemy API above (`interrupt`, `pull_toward`, `grasp_resistance`) and the enemies' reaction poses/flinches; enemy visual language; the takedown cue |
| **B2, abilities** | Blood Frenzy and Predatory Grasp (new nodes under `systems/abilities/`, added to `player.tscn`), Blood Bolt's improvements (interrupt via `Enemy.interrupt`, impact and reaction), feeding's improvements (`feeding.gd`, `feed_targeting.gd`, `feedable.gd`: combat openings, vulnerability, per-type recovery, anti-loop), every ability's `AbilityStatus`, the new input actions, balance values; tests `tests/m14/ability_*` |
| **B3, senses** | Enhanced Senses' improvements (`enhanced_senses.gd`, `senses_*`), the world components it needs to reveal (trails, hidden entrances), contextual lines; tests `tests/m14/senses_*` |
| **G2, ability bar** | `ui/hud/ability_bar*` and the journal's Abilities page content (G hosts the page), unavailable feedback; tests `tests/m14/abilitybar_*` |
| **A2** (resumed) | Frenzy, Grasp tendrils, Bolt projectile/impact/reaction, feeding improvements, ability icons |
| **U** (resumed) | the new abilities' sounds and the unavailable cue |

`player.tscn`/`player.gd` are shared by B and B2: small edits, re-read immediately before each edit; B2 adds its
ability nodes, B owns the Veil node.

## 4B. Addendum 2: HUD, ability controls, journal, map and gameplay polish (owner, 2026-11-08)
This is part of M14, not a new milestone. The direction is **minimal interface, maximum game visibility, clear
hierarchy and responsive play.** The owner's efficiency policy (2026-11-08) applies: five implementers, then one QA
and one reviewer. The lead integrates, writes the docs and makes the small fixes, and each brief carries only what its
agent needs.

**Decisions (lead):**
- **F1, minimal HUD:**
  - Health and Blood become compact, unobtrusive indicators. The night row stays, compact.
  - No large top banner, and no boxed panel behind small pieces of information.
  - The objective tracker is one subtle line. An objective change shows briefly as a notification, then settles.
  - The ability bar is compact: icon, key and cooldown sweep. Only the abilities that cost Blood show a cost.
  - Hint cards are small and temporary, and stale hints are dropped (QA B2): one card at a time, at most about 2
    waiting, no hint after its moment has passed, no hint from another location.
  - No permanent instructional panels.
- **F2, ability costs** (the owner's explicit change to §4A):

  | Ability | Blood | Limit |
  |---|---|---|
  | Blood Veil | none | a short cooldown, about 2.5 s `[PROPOSED]` |
  | Enhanced Senses | none, no drain | none: stays on until toggled off (SensesDrain is removed from play) |
  | Feeding | none; restores Health and Blood | its animation, its targets (hostiles, once per enemy), a takedown or an opening |
  | Blood Bolt | 20 | unchanged |
  | Blood Frenzy | 30 | unchanged |
  | Predatory Grasp | 15 | unchanged |

  The `AbilityStatus` contract doesn't change. A free ability has `blood_cost = 0` and `drain = 0`, and the bar and
  the journal hide a cost of 0.
- **F3, visual hierarchy:** one role-based system in `PixelUi`: `Role`, `role_color`, `style_role` and the type
  scale (written by the lead). Every surface styles its text by role. Hierarchy comes from role, size, spacing,
  contrast and sparse icons, never from more borders.
- **F4, feeding:**
  - A decisive grab, a vampire bite and a brief crimson effect.
  - Clear Health and Blood restoration: the HUD bars pulse, with no numbers.
  - A satisfying sound.
  - Short: about 1.0 s or less from the press until Adrian can move again (`[PROPOSED]`).
  - Still interruptible, and Adrian is still exposed while he feeds.
- **F5, population:**
  - The new feeding opportunities are **hostiles** whose presence the story explains: the Sable crew in the warehouse,
    a lookout on the quay.
  - Townsfolk are added as ambient humans who **cannot be fed on**.
  - No civilian feeding is added. The consent and Civilian Harm rules don't change.
  - A willing donor is the owner's decision.
- **F6, the map:** redrawn as an old cartographic document:
  - geography first, then the streets, waterways, docks, landmarks and buildings;
  - district boundaries and a wash of each family's territory;
  - confirmed, rumoured and unknown information drawn differently;
  - districts, territories and locations can be selected, and the intelligence is in words only;
  - the mission marker doesn't cover the map.
- **F7, the journal:** Adrian's field notebook, with a layout for each tab:
  - **Objectives:** the active mission, main and optional objectives, progress, the next step, context.
  - **Notes:** organised, new and read entries told apart, everything re-readable.
  - **Pocket:** a grid or list of items, each with an icon, a name, a description and its purpose.
  - **Abilities:** one card per ability: what it does, its key, cost and cooldown, and whether it is available now.
  - **Map:** F6.
- **F8, interactions (a mandatory acceptance criterion):**
  - A prompt shows only when its action is available, and the key does exactly what the prompt says.
  - Stale prompts go away, repeated uses behave sensibly, and every kind of object behaves the same way.
  - Checked by a lint and a walk through the real game.
  - QA B3 (the captives and Ida vanishing) is fixed with StoryExit.
  - The hints QA found missing are added: the bench save, first light, the roster, Build, the family reports.
- **F9, the claw attack:**
  - A claw-slash animation in the attack's direction, with anticipation, follow-through and a restrained claw trail.
  - Impact feedback and enemy hit reactions.
  - The three-hit combo's timing and damage don't change.
- **F10, text overflow:**
  - The logical canvas is always 640×360 (viewport stretch, integer scale), so the layout is checked once on that
    canvas. The window sizes 1280×720, 1920×1080 and 1366×768 (letterboxed) only change the scale and are spot-checked.
  - Text wraps or scrolls and is never clipped, at readable sizes.
  - Every screen works with the keyboard and the gamepad.

**Shared context for every agent** (read this section, your own files and the named docs sections; don't read whole
docs):
- **Godot 4.7.2:**
  - Set the binary: `$env:GODOT_BIN = "C:\Users\umais\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"`.
  - Tests: `.\addons\gdUnit4\runtest.cmd --headless -a res://tests/m14/<file> --ignoreHeadlessMode -c -rd reports/<dir>`.
  - Validator: `& $env:GODOT_BIN --headless --path . -s res://tests/tools/validate_project.gd`.
  - Re-import after adding files: `& $env:GODOT_BIN --headless --path . --import`.
- **Code rules:** CLAUDE.md "Code rules". Typed GDScript, scripts aim for 300 lines or fewer, `##` doc comments, no
  `class_name` on autoloads. The palette is Art Bible §2 (the hex table); the UI is §9.
- **Art:**
  - The M3 pixel-map method: palette pixels drawn by code, with the scripts in `tools/art/` or `art_source/`.
  - $0, no downloads.
  - Every new file gets a `candidate` row in `assets/ASSET_LICENSES.md` and in `assets/PROVENANCE.md`. Both files are
    shared: re-read before each small edit, and add the rows inside the main tables.
- **Safety:**
  - Never touch `%APPDATA%\Godot\app_userdata\Blood & Sovereignty` or `%APPDATA%\BloodAndSovereignty_OwnerReview`.
  - Never launch `builds/windows`.
  - Run the real game only through `py tools/qa/hidden_run.py` (hidden, silent, sandboxed).
  - No `git add` and no commits.
- **Shared files:** `player.tscn` and `player.gd`, `main.tscn`, `event_bus.gd` (append only) and the ledgers. Re-read
  each one just before a small edit.
- **Report in five parts:** what changed; key decisions; tests and results (counts, and details only for failures);
  remaining problems; files. No logs.

| Agent | Owns |
|---|---|
| **UI: design system and HUD** | **Files:** `ui/prompt/pixel_ui.gd` (the values, not the role names); `ui/hud/**` except `ability_page*`; `ui/notice/**`; the look of `ui/prompt/interaction_prompt*`; `ui/dialogue/**`, `ui/menus/**`, `ui/title/**`, `ui/hq/**`, `ui/transition/**`; the hint queue in `systems/guidance/guidance_director.gd` (the queue only). **Work:** F1 and F3; F10 for those screens; QA B2 and B4; the empty portrait frame. **Tests:** `tests/m14/ui_*`. |
| **J: journal** | **Files:** `ui/journal/**`, `ui/hud/ability_page*`. **Work:** F7 (the Map tab hosts M's map) and F10 for the journal. **Tests:** `tests/m14/journal_*`. |
| **M: map** | **Files:** `ui/map/**`, `content/world/gravenholm_map.tres`, `assets/ui/map/**`, `art_source/map/**`. **Work:** F6 and F10 for the map. **Tests:** `tests/m14/map_*`. |
| **B: combat and feeding** | **Files:** `systems/abilities/**`, `systems/combat/**`; `actors/player/**` except `interactor.gd`; `actors/enemies/**` (hit reactions); `assets/characters/adrian*`, `assets/vfx/**`; the feed and claw sounds (their rows in `tools/content/build_m12_audio.gd`, with new audio from CC0 packs already on disk, or synthesised). **Work:** F2, F4 and F9. **Tests:** `tests/m14/combat2_*`. |
| **W: world** | **Files:** `actors/player/interactor.gd`, `world/**`, `tools/world/**`, `actors/npcs/**`; the slice's content (`content/dialogue/**`, `content/hints/**`, flags); the new characters' frames. **Work:** F5 and F8; QA B3; the missing hints. **Tests:** `tests/m14/world2_*`. |
| **Lead** | The `PixelUi` roles, `GuidanceSteps` (QA B1, done), integration, docs, this plan. |
| **QA, then review (at the end)** | One hidden real-game QA run of the acceptance list, then one independent review. |

## 4C. Addendum 3 and the Blood decision (owner, 2026-11-08)
Part of M14. Acceptance is the owner's 12 points (map location, three abilities, polished abilities, a notebook
journal, intuitive reading, a clear board, the warehouse motive, enemy awareness, no persistent objective, readable
notes, fair dialogue choices, a narrative dawn report). The efficiency policy applies: six implementers with disjoint
files (the owner added two change sets at once), then one QA, one reviewer and the lead.

**Decisions:**
- **G1, map location:** a distinctive "you are here" marker for Adrian's current place, else his district, never an
  undiscovered place. It is drawn differently from the mission ring, the discovered places, territory and the
  selection. It updates with location changes, and the map opens on it.
- **G2, three abilities:** Blood Veil (Shift), Enhanced Senses (Q) and Feeding (F) only.
  - **Blood Bolt, Predatory Grasp and Blood Frenzy are removed from play.** Frenzy (U) is not named in the owner's
    removal list, but their table says "exactly three", so it goes too and Q-62 becomes moot. Their actions, bar
    slots, hints, notebook text and journal cards go.
  - **Their code leaves the project.** Correction (A1): git holds only M1–M3, so everything since M4, Bolt included,
    is untracked. Every deleted file is first copied to `R:\repos\bas-archive\m14-removed-abilities\` (outside the
    project and the build), and pre-edit copies of modified files go to `_pre_edit_snapshots\`.
  - The Enemy API `interrupt`, `pull_toward` and `grasp_resistance` may stay if E uses them; otherwise they go.
- **G3, no Blood meter** (owner):
  - Adrian's numerical Blood is removed: the `Vitals` autoload, its `vitals` save section, the HUD bar, the costs and
    the debug controls.
  - **Save version 7:** a migration drops `vitals` from older saves. Every genuine fixture still loads.
  - `AbilityStatus` loses `blood_cost`, `drain` and `REASON_BLOOD`.
  - Feeding restores **Health only**. `feed_blood_gain` and its builder exports go.
  - Blood stays a narrative, visual and audio concept: the bite, the crimson effects, the words.
  - **The HQ's Blood reserve is kept unchanged.** It is a separate HQ stock that never refilled Adrian: turning a
    recruit spends it (`Roster.TURNING_COST`, inside the consent flow), the restock operation fills it, and the dawn
    report, board and roster show it. Removing it would break recruitment and turning. Listed for the owner.
  - No replacement resource.
- **G4, the three abilities feel like Adrian** (`[PROPOSED]` values):
  - **Blood Veil:** a flowing crimson-black mist transformation with smooth travel, reformation, strong visual and
    audio feedback, responsive, a meaningful cooldown (2.5 s).
  - **Enhanced Senses:** a distinctive activation (a pulse or ripple outward) and an atmospheric but restrained
    treatment that never obscures the view; on indefinitely.
  - **Feeding:** one press, about 1.0–1.2 s (longer than the 0.6 s version, never tedious); a powerful vampiric bite,
    blood effect and sound; Health recovery feedback; vulnerable throughout; a clean return of control.
- **G5, the notebook journal:**
  - Aged paper with a subtle texture, sparse ink annotations, a page-like layout per section and subtle page turns.
  - **Reading:** one document presentation (the paper page) used both when Adrian reads an object in the world and when
    he reopens it from Notes. Every read document stays in Notes, and new and read entries are told apart.
  - No "Read" prompt or label when there is nothing new to do. No nested menus.
- **G6, the operation board:**
  - A physical planning surface: headings, explanatory text, intelligence and risks look like information.
  - Choices are cards, with a clear selected and unavailable state, and a distinct confirm control.
  - It shows what is planned, why, the approaches, what Adrian knows, the risks and what the choice changes.
- **G7, the warehouse motive:** before planning, a natural story beat (a conversation, a letter, evidence, or a mix)
  establishes who brought the information, why the warehouse matters, what is believed to happen there, why Adrian
  intervenes, what he hopes to gain and what is uncertain. It is required, not optional. No explanatory panel. All
  new canon is `[PROPOSED]`.
- **G8, enemy awareness:**
  - The states are unaware, suspicious, investigating and alerted.
  - Guards notice a downed colleague they can see, a missing patrol partner (paired beats), and noises (combat, a
    body falling). They investigate, become cautious (search, a slower and wider look) and raise the alarm to nearby
    guards when it is warranted.
  - Never omniscient: only what they could perceive, with line of sight and range.
  - Readable glyph, posture and cone, plus audio. Stealth stays fair.
- **G9, objectives:** no persistent objective on the HUD. A change shows a tasteful notification that fades. The
  journal holds the full list (main and optional told apart).
- **G10, notices:**
  - On screen for a time scaled to the text's length.
  - One at a time, never stacked.
  - Deferred during combat and dialogue; only critical ones may interrupt.
  - The player can dismiss them.
  - Important discoveries also land in the journal.
- **G11, dialogue intent:**
  - Choices state Adrian's intent (dismissal, agreement, refusal, threat, negotiation, commitment, indifference)
    without spoiling outcomes.
  - Before an irreversible choice, a natural clarification beat: the other person reacts and Adrian can clarify or
    commit. No confirmation pop-ups.
  - Small choices get no warning.
  - Rewrite the clerk (Ida) and the Factor, and audit every major choice in the slice. Canon, consent and relationship
    rules are unchanged.
- **G12, the dawn report:** a narrative report Adrian reads, with a hierarchy: night summary, important events,
  operation outcome, attribution and consequences, family developments, rumours, recruits, next steps. Important items
  stand out; detail is secondary.

**Shared context:** as in §4B (commands, code rules, art method, ledgers, safety, the report format). In addition:
- `PixelUi` roles remain the styling contract.
- No new save section. The only save change is G3's version 7, owned by A1.

| Agent | Owns |
|---|---|
| **A1, Blood and ability removal** | **Code:** `systems/combat/vitals_manager.gd` (removed); `core/autoload/game_state.gd` (Vitals parts); `core/autoload/save_manager.gd`; `core/save/save_migrations.gd` (version 7); `project.godot` (the Vitals autoload; the Bolt, Grasp and Frenzy actions); `systems/abilities/` Bolt, Grasp, Frenzy, `grasp_targeting`, `senses_drain`, `ability_status.gd`; `ui/debug/**`; Blood or removed-ability cues in `systems/audio/**` and `AudioIds`; the Blood refs in `systems/guidance/guidance_director.gd`. **Tests:** every existing test that needs the removed systems; the restart tests. |
| **A2, ability feel** | **Code:** `systems/abilities/` Veil, Senses, feeding, `feed_targeting`, `veil_mist`, `senses_*`; `systems/combat/feedable.gd`; `systems/combat/fx/**`; `actors/player/**` except `interactor.gd`. **Art:** `assets/characters/adrian*`, `assets/vfx/**`. **Audio:** the three abilities' rows in `tools/content/build_m12_audio.gd` (shared with A1). **Tests:** `tests/m14/ability3_*`. |
| **E, enemy awareness** | **Code:** `actors/enemies/**` (including removing `feed_blood_gain`); the enemy and patrol parts of `tools/world/build_slice_docks.gd` and `build_slice_warehouse.gd`. **Audio:** its cues (`AudioIds` and the audio builder are shared: append only). **Tests:** `tests/m14/aware_*`. |
| **N, narrative and content** | **Content:** `content/**` (dialogue, hints, items, quests, story flags, operation text), `tools/world/slice_texts.gd`, `tools/world/build_demo_hq.gd`, `tools/content/build_m13_slice.gd`, `docs/quests/**`. **Work:** G7 and G11; removing the Bolt, Grasp, Frenzy and Blood text. **Tests:** `tests/m14/story_*`. |
| **J2, notebook, reading and map** | **Code:** `ui/journal/**`, `ui/hud/ability_page*`, `ui/map/**`, the new `ui/document/**`, the document path in `world/components/inspectable.gd`. **Art:** `assets/ui/journal/**`. **Work:** G1 and G5. **Tests:** `tests/m14/notebook_*`. |
| **UI2, screens** | **Code:** `ui/hud/**` except `ability_page*`; `ui/notice/**`; `ui/hq/**`; the notification part of the `GuidanceDirector`. **Work:** G6, G9, G10 and G12; a Health-only HUD; the ability bar for three free abilities. **Tests:** `tests/m14/screens_*`. |

## 4D. Addendum 4: living characters, personality, reactivity, town identity (owner, 2026-11-11)

Owner's ten points, abbreviated (H1 to H10):
- **H1, physical presence:** nobody vanishes when a conversation ends (Hanne at the HQ did). A character who leaves
  walks to the right exit; doors open and close; characters go to their next activity or stay. A cut is only for
  movement that can't practically be shown. Audit every important NPC interaction.
- **H2, distinctive characters:** strong silhouettes, exaggerated but intentional expressions, body language,
  characteristic gestures, idle and movement animations, mannerisms and speech patterns, dramatic reactions at big
  moments. Recognisable without a name on screen. The inspiration is the broad Metal Gear Solid character-design
  philosophy; no imitation and no copied designs.
- **H3, conversation memory:**
  - A first meeting establishes who someone is; later talks acknowledge it.
  - Big conversations don't repeat; promises, decisions and events are remembered; replies change with circumstances.
  - Interrupting someone repeatedly can annoy them; busy people may end a talk politely.
  - Lines are authored and conditional, never random. Essential information stays in the journal.
- **H4, reactivity:** NPCs react to disturbances, violence, suspicious acts, events they saw or heard about, and
  Adrian's earlier actions: suspicious, frightened, annoyed or curious. People have routines rather than standing still.
  Grounded in what each one could know. A light, coherent system, not a city simulation.
- **H5, feeding audio:** a distinctive start, bite and drink sounds, a subtle supernatural layer, clear Health
  feedback and a satisfying end. Restrained, not graphic. Synced to the real animation timing.
- **H6, stagger:** a clear stagger animation, posture and loss of balance, a recovery and an impact sound. Stagger
  must read differently from a hit, a death and a full knockdown, and the body tells it, not icons or text.
- **H7, the Factor's entrance:**
  - Entering his office starts a scene: he notices Adrian, reacts to the intrusion, and the talk begins naturally.
  - Control returns promptly.
  - It triggers once per story state and never replays wrongly after a load.
- **H8, the Blood reserve:** explain where it comes from, where it shows, what spends it, whether it's still needed
  and whether a player can understand it. Simplify; propose removal if it has no purpose. Don't break recruitment or
  turning.
- **H9, town vision:** Gravenholm is a larger, lived-in 1890s northern European town. The inspiration is the feel of
  Stardew Valley's central square; nothing is copied. It has:
  - a central square;
  - shops, cafés and markets;
  - residential streets;
  - a church and civic buildings;
  - a university and a hospital;
  - the harbour and docks;
  - taverns.

  The vampire families work inside a functioning town. Lowtown is one district, not the whole town. Don't build the
  town in M14: the slice shows its own district well, and the map and the docs carry the larger design, with the
  central square as a major future place.
- **H10:** keep the canon, the vampire rules and consent; authored dialogue; the $0 budget and the M3 art method;
  new assets are `candidate`; QA covers H1, H3, H4, H5, H6 and H7; hidden and silent; isolated profiles; no commits;
  no Act I.

**Lead findings, H8:** the reserve is `Headquarters._blood_reserve`. It starts at 20, caps at 100 and is saved.
- **Sources:** only the demo's `op_demo_restock_reserve` (+15 or +5). No slice operation changes it.
- **Spent by:** turning only (`RosterManager.TURNING_COST` is 30). No slice recruit can be turned
  (`recruit_slice_ida` has `can_be_turned = false`).
- **Shown on:** the board's resources line, the roster panel, the dawn report (as a change), the turning cost text,
  and debug.

In the slice it is a number with no source and no use, and nothing explains it.
- **Lead action:** hide it wherever the current game has no way to use it, which means no recruit can be turned and no
  available operation changes it. The demo keeps it.
- **Owner decision:** keep it for turning, with a narrative frame (the household's cellar stock of bought or given
  blood), or replace the turning cost with a story requirement and remove the resource.

**Contracts (fixed by the lead):**
- **Conversation memory:**
  - The saved talk count uses the existing StoryState counter `talks_<character id>`, so there is no new save section.
  - L adds `story.talks_with(character) -> int` (completed talks before this one) and
    `story.talked_recently(character) -> bool` (the last talk with them ended under 20 s ago; not saved) to
    `StoryBridge`.
  - The count goes up when a conversation ends.
- **Witnessing:**
  - When an NPC could perceive violence (a fight noise in range and line of sight, or a defeated body in view), L sets
    the story flag `flag_seen_fight_<character id>` (or `flag_seen_body_<character id>`).
  - N writes lines conditioned on those flags.
  - Hearsay (what an NPC has heard about) is authored by N on existing story flags.
- **Expressions:**
  - A line tagged `[#face=<name>]` shows `CharacterData.expressions[<name>]`, falling back to the base portrait.
  - The names are neutral, warm, angry, afraid, sly, grim and startled. Existing variants map onto them (calculating
    becomes sly, wary becomes grim, determined becomes grim, relieved becomes warm).
  - V owns the mechanism; N tags the lines.
- **NPC animations:** frames may add `gesture_<facing>` (a one-shot characteristic gesture) and `startle_<facing>`
  (a one-shot reaction), named like ActorFrames' idle and walk. `Npc` plays them when present and falls back
  cleanly when they're missing. V draws them; L plays them.
- **The Factor's entrance:** L builds the trigger (on entering the office, once per story state, safe across loads).
  N writes the dialogue title `factor_entrance` and the following beats.

| Agent | Owns |
|---|---|
| **L, living presence** (new) | **Code:** `actors/npcs/npc.gd` (behaviour, routines, walking, playing gestures and reactions); `world/components/presence_condition.gd` (leaving and arriving on foot); `door.gd` (opening and closing for NPCs); `npc_hook.gd`; new `world/components/npc_*` and scene-trigger components; `systems/dialogue/story_bridge.gd`; the NPC placement and routine parts of `tools/world/build_*.gd` (E keeps the enemy parts). **Work:** H1, H4 (non-enemy), the H3 and H7 mechanics. **Tests:** `tests/m14/living_*`. |
| **V, character identity** (new) | **Art:** `assets/characters/**` except `adrian*`; `assets/portraits/**`; `actors/npcs/*_frames.tres`; the map art. **Code:** `core/content/character_data.gd` (expressions); the portrait part of `systems/dialogue/dialogue_session.gd`; `ui/dialogue/**`; `ui/map/**` and `content/world/gravenholm_map.tres` (H9). **Docs:** the Art Bible's character and town sections. **Tests:** `tests/m14/identity_*`. |
| **N, narrative** (resumed) | **Content:** `content/**` except `gravenholm_map.tres`, `slice_texts.gd`, `build_m13_slice.gd`, `docs/quests/**`. **Docs:** the Narrative Bible's people (personality, speech, mannerisms) and districts. **Work:** H2 voice, H3, H4 lines, H7 scene, face tags. **Tests:** `tests/m14/story_*`. |
| **E, enemies** (resumed) | `actors/enemies/**` and its cues: H6. |
| **A2, ability feel** (resumed) | The feeding files as in §4C and its cues: H5. |
| **Lead** | H8 (`ui/hq/**`), the GDD and TDD H9 town sections, integration, the record. |
| **QA and the reviewer** | Resumed after the addendum 3 pass. |

## 4E. The illustrated map of Gravenholm (owner, 2026-11-11)

The brief is `docs/owner-briefs/OB-2026-11-11-the-current-gravenholm-map-is-visually-unsatisfactory-i-want.md`. The
owner calls the current plate a zoning diagram: hatching, a grid of blocks, generic buildings, disconnected water,
competing layers, no atmosphere. They want an illustrated, hand-crafted map of the whole town, in the spirit of a
Stardew Valley town map, Eastward's environmental pixel art and antique Victorian cartography. Principles only;
nothing is copied. Map functionality and canon are kept. The owner's screenshot did not reach the session; the lead
judged from `assets/ui/map/gravenholm_map.png` and the code.

**Lead's design proposal (the brief asks for one before building; the build continues on it):**
- **Format kept.** One whole-town plate at 1:1, 400×224, never panned. This keeps the GDD §12.4.8 "shown whole"
  rule, the MapScreen and journal layouts, and every interaction API. The pipeline is the same: a generated plate PNG
  (`illustration`), a hidden district mask PNG (`mask`, for territory and clicks), and the data in
  `content/world/gravenholm_map.tres`.
- **Composition (new geography, all `[PROPOSED]`, inside the NB §1 proposal).** These stay as they are:
  - the five districts and their families;
  - Old Town "inside the old moat" with the cathedral and the great square round the old well;
  - the Heights' mansions, council, bank and domed opera house;
  - the Garrison Quarter's barracks, parade ground and the fort on the headland;
  - Scholars' Hill's university, observatory, hospital and asylum "above the smoke";
  - Lowtown's canals, warehouses, taverns and slums, with home above the chandler's, the quay, and the Sable
    warehouse at the east end of the quay;
  - the harbour, the river and the canals.

  New: organic streets that follow the terrain and the water (no grid), alleys, bridges at the crossings, a
  shoreline with quays and jetties, the river curving through, and the great square as a clear open hub where the
  main streets meet. District edges follow streets and water, not straight lines.
- **Illustration style.**
  - **Buildings:** a three-quarter bird's-eye. Roofs and gables are drawn as small clusters per block, and
    landmarks are distinct silhouettes: the cathedral spire, the opera dome, the fort's star, the observatory dome,
    the university quad, the barracks round the parade ground, cranes and warehouses on the quay.
  - **Ground and streets:** top-down, with streets as pale paths.
  - **Water:** tinted, with a few shore highlights.
  - **The rest:** trees and gardens in the Heights, and a restrained aged-paper border with a small compass rose,
    a scale bar and a title cartouche.
  - **What's gone:** no hatching, no repeated patterns, no dense texture.
  - **Palette and method:** the Gravenholm palette only, and the M3 method (a drawing script writes palette pixels;
    `candidate`).
- **Knowledge stays off the plate (Q-51).** The plate shows only public geography and public landmarks, and private
  places are anonymous buildings: the Sable warehouse is one warehouse among many, Adrian's rooms are a roof in a
  row. Names, marks and family information come only from the knowledge overlay.
- **Hierarchy (the owner's order):**
  1. **Geography and streets:** the plate.
  2. **Landmarks:** the plate.
  3. **District names and boundaries:** restrained text labels. A boundary shows only as a thin dotted line, and
     inks fully when its district is selected.
  4. **Places:**
     - discovered: a small inked plaque or marker;
     - rumoured: dotted;
     - unknown: nothing;
     - the destination: the crimson ring and pennant.
  5. **Territory:** a family seal by the district name (hollow when rumoured, filled when confirmed) and a faint
     family-colour edge band along the boundary, never a wash or hatch. Details are in the info column.
  6. **Adrian's pin and the selection,** on top. The pin stays unique in colour and shape.
- **Tests and docs:** existing map tests are kept or updated; new tests cover the hierarchy rules, Q-51 on the plate
  data, the position updates and navigation. Docs updated: the Art Bible's map section, `docs/systems/map.md`, the
  requirements, the issues and the decision register.

| Agent | Owns |
|---|---|
| **MA, map art and composition** | `art_source/map/**` (the generator and sources), `assets/ui/map/**`, `content/world/gravenholm_map.tres` (polygons, mask colours, anchors, place positions and footprints, `drawn`; never the knowledge flags' meaning), the ledgers' map rows, the Art Bible's map section, a before and after sheet |
| **MU, map renderer** | `ui/map/**` (canvas, overlay, legend, info, knowledge only if needed), map tests `tests/m14/map2_*` and updates to the existing map tests, `docs/systems/map.md` |
| **Lead** | Integration, the plan, the requirements, issues and decisions entries, the export |
| **QA and the reviewer** | Resumed afterwards |

> **Superseded (2026-11-11, by §4F):** the owner rejected the §4E plate: better rendering, wrong direction. The
> §4E "roof clusters per block" drawing is what they mean by a city-planning map. The functionality, the layers and the
> pipeline above stay.

## 4F. An illustrated game-world map, not a city plan (owner, 2026-11-11)

Brief: `docs/owner-briefs/OB-2026-11-11-i-am-rejecting-the-latest-map-redesign-it-is-an-improvem.md`. The two
screenshots it mentions did not reach the session (no image in the message, checked in the transcript). The lead
compared the current plate (`assets/ui/map/gravenholm_map.png`) with Stardew Valley's in-game valley map as known
from the game. Principles only; nothing is copied.

**The differences (lead's analysis):**
1. **Ground.** Ours is parchment, so it reads as a document. Theirs is living ground (grass, dirt, sand, rock), so it
   reads as a place.
2. **Buildings, count and size.** Ours has several hundred 3–6 px roofs, hash-varied, with the landmarks drowned in
   them. Theirs has about twenty buildings of 12–30 px, each one its own design.
3. **View.** Ours is a plan: roofs seen from above. Theirs shows buildings in elevation (a front wall with a door and
   windows under the roof) on top-down ground, and identity comes from the facade and silhouette.
4. **What dominates.** Ours: the river, moat and canals, then the street grid. Theirs: buildings and natural masses
   (forest, cliffs, lake, beach), with water as one feature among several.
5. **Open space.** Ours has none; every block is filled. Theirs has clearings, fields, plazas and shore, and the
   space frames the buildings.
6. **Edges.** Ours is a framed sheet with a border, cartouche and scale bar, which says "document". Theirs runs out
   to forest, sea and mountain, a natural vignette.
7. **Contrast.** Ours is one mid value everywhere. Theirs gives each building a dark outline and a drop shadow, so
   buildings pop off the ground.
8. **Paths.** Ours: a uniform street network. Theirs: a few winding paths between destinations.
9. **Focus.** Ours has none. Theirs centres on the town square.

**Is the rendering approach the blocker? No: the authoring method is.**
- **Not the engine.** A static plate at 1:1 with overlay layers is also how Stardew's map works. 400×224 is more
  pixels than Stardew's valley map (about 300×180), and the 640×360 viewport integer-scales cleanly.
- **The causes are in `draw_gravenholm.py`:**
  - it fills blocks with roofs in a loop, which is the density;
  - it draws a plan view;
  - the ground is parchment;
  - the frame furniture says "sheet".
- **So the generator is replaced, not tuned.** The renderer, the mask, the data, the knowledge rules, the layers and
  the interaction all stay.

**The new direction (Claude proposed; for the owner's hands-on review; geography `[PROPOSED]`):**
- **A world, not a sheet.** Green ground (Moss 3 with Moss 2 tufts), packed-earth and cobbled paths, sand and rock
  at the shore. The edges are woods and hills to the north, and the sea to the south and south-east.
  - No border, cartouche or scale bar. One small compass may sit in the sea.
- **Elevation buildings with outlines.** Each building shows its front wall (windows, door) under a roof, with a 1 px
  dark outline and a short shadow to the south-east.
  - **Landmarks** are large and unique (about 24–44 px).
  - **Background houses** are a small hand-placed set (dozens, not hundreds) of 8–14 px houses in each district's
    idiom, lining the streets that matter.
- **Open space on purpose:** squares, gardens, the park and the parade ground. The old moat becomes a ring
  promenade: a green walk with trees and one remaining curved stretch of water. This is period-true, after the filled
  moats of northern European towns, and keeps NB §1's "inside the old moat" without a water ring dominating.
- **Water is one feature:**
  - one river, about 6–8 px, with stone embankments and three bridges;
  - the harbour with piers and ships;
  - no canal network, at most one canal in Lowtown. **Corrected (2026-11-11, after the review's S2):** this
    contradicted canon (NB §1 and the Art Bible: Lowtown's canals) and the playable slice (the quay runs along a
    canal). Lowtown now has two or three narrow canals, and the slice's places sit together on the canal quay.
- **Composition (400×224):**
  - **Old Town** in the centre, the focal point. The great square is about 70×44 px: the cathedral (twin spires,
    rose window) on its north side, a fountain in the middle, market awnings, the café row and the newspaper office.
    A ring of gabled townhouses surrounds it, inside the moat promenade.
  - **The Heights,** west and north-west: three or four mansions in walled gardens, a tree-lined avenue, a park with
    a pond and bandstand, the domed opera house, the columned bank, and the council hall with its clock tower.
  - **Scholars' Hill,** north-east on raised ground: the university quad (cloister and chapel), the library, the
    observatory dome on the crest, the long-winged hospital, and the asylum set apart behind its wall among dark
    trees.
  - **The Garrison Quarter,** east and south-east: barracks round a sandy parade ground, the watch house by Old
    Town, walls, and the star fort on the headland.
  - **Lowtown Docks,** south and south-west: the harbour, piers, moored ships, cranes, long warehouses on the quay
    (the Sable warehouse an anonymous one at the quay's east end), the Anchor tavern, the fish market, narrow terraces,
    and home above the chandler's (anonymous).
- **Hierarchy kept (§4E):** the plate (geography, then landmarks); quiet district names and dotted boundaries; place
  markers; territory seals and band; then the selection and the pin.
  - Undrawn places keep their diamonds.
  - Q-51 holds: private places are anonymous on the plate.
  - The water contract (Night 6 and 7 are water only) and the forbidden plate colours (Night 5, crimson, the home
    candle, family accents) hold.
- **The method:** a new generator, `art_source/map/compose_gravenholm.py`, writing the same text maps and the same
  `--data` sync.
  - **Sprites:** an architectural sprite grammar (walls, roofs, towers, spires, domes, colonnades, windows) composed
    into each named landmark by hand.
  - **Placement:** an explicit list for every building, tree group and path. No loop fills an area with roofs.
  - `draw_gravenholm.py` is archived in `R:\repos\bas-archive\m14-map-v2\`.

**Prototype first (the brief's step 5).** The lead evaluates two things before the full plate:
- a block-out of the whole plate (flat zones, landmark boxes, paths), to check the composition;
- the centrepiece at true scale (Old Town, the square and its ring, about 160×110 px).

| Agent | Owns |
|---|---|
| **MC, map art (new)** | `art_source/map/**`, `assets/ui/map/**`, `content/world/gravenholm_map.tres` (geometry only: anchors, positions, footprints, `drawn`, mask), the ledger rows, the before and after sheet, the Art Bible's map section |
| **Lead (coordinator)** | The prototype evaluation, visual integration, renderer tweaks in `ui/map/**` if the new plate needs them, test updates, the docs, the export |
| **QA and the reviewer** | Resumed afterwards |

## 4G. Gameplay fun and engagement (owner, 2026-11-11)

Brief: `docs/owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md` (owner
instructed: implement end to end, no phased approvals). **Excluded:** hidden routes and landmark secrets, and any
equivalent. Also out: inventory, crafting, loot, new currencies, number management, open world, Act I, canon
changes.

**Baseline (lead's review, 2026-11-11):**
- **Layer 1 already exists in good part,** from addenda 1–4: claw phases, the stagger, timed feeding with
  sound, the mist Veil with its cooldown ring, Senses trails and notes, stances, witnesses and talk memory. Layer 1
  work is therefore targeted: observe the game first (hidden runner captures), name the visible gaps, fix those.
  Don't rebuild what works.
- **The slice is one night** (20–30 min) and ends at dusk on night 2 ("the next night has no new story yet").
  **Claude decided (delegated), reversible:** layers 2–3 work from night 1 where they fit (leads, patrols, Senses)
  and make nights 2+ a free-play continuation. There, informant reports, a small pool of authored night events,
  leads, dawn territory changes and contacts keep Lowtown alive. No new story beats on the critical path, no new
  playable locations (only the HQ, the quay and the warehouse).

**Governance:**
- **Owner instructed** by this brief: the mechanics themselves. This covers the new political effect and
  condition types they need (informants, district holders); each is recorded.
- **No new autoload.**
- **Saves are additive only:** each system keeps its own section; saves of the current version (7) made before this work load with defaults. A
  save-version change goes through the lead.
- **Canon:**
  - reuse the slice cast (the contact, Hanne, Bram, Ida, the Factor, Clara) and the named places;
  - anything new is `[PROPOSED]`;
  - no deaths, identities or relationships changed;
  - Q-51 (words, never numbers, nothing undiscovered), Q-37 (restrained feeding), Q-09 (vampire rules), Civilian
    Harm and consent hold.

**Shared contracts (stubs added by the lead before the launch):**
- `QuestData.kind` (`STORY`, `LEAD`): a lead is a quest that began with a rumour. The journal and the map show it
  apart from missions.
- `ObjectiveData.map_place`: an objective's own map place, used when the map's `objective_places` has no entry.
- `Roster.informant_district`, `informant_problem`, `assign_informant`, `informant_status` (agent 5 implements; agent
  3's dossier calls).
- `Factions.district_holder` and `district_note` (agent 5; the map reads).
- `Headquarters.safehouses` and `is_safehouse` (agent 5; the map reads).
- World layers: `tools/world/build_slice.gd` `LAYERS`/`apply_layers`. Each agent's world content lives in its own
  layer script (`tools/world/layers/<name>.gd`, `apply(location_id, location)`, made with `(builder, slice)` and
  using the slice helpers). The location builders stay unshared.

**Ownership (no overlaps; a change in a file you don't own goes to the lead as an exact request):**

| Agent | Owns |
|---|---|
| **F1, combat, abilities and feeding** | `actors/player/**`; `systems/abilities/**`; `systems/combat/**`; in `actors/enemies/`: `enemy.gd` (hit, stagger, death; additive hooks for F4 allowed), `enemy_visuals.gd`, `enemy_stagger_look.gd`, `enemy_look.gd`, `strike_telegraph.gd` and the frames `.tres`; `world/components/senses_*.gd`; `assets/vfx/**` and the combat, ability and character art sources; the combat and ability sound sources. Docs: combat, blood-feeding, blood-veil, enhanced-senses, health, player-movement. **Also:** audit the strategic Blood reserve, report only (ISS-022) |
| **F2, narrative and dialogue** | `content/dialogue/slice_docks`, `slice_hq`, `slice_warehouse`; `tools/world/slice_texts.gd`; `world/components/npc_talk_memory.gd`, `npc_witness.gd`, `npc_hook.gd`; the voice profiles (NB); the dialogue tests. Docs: dialogue-and-conversation-state, npcs-and-routines. **Last:** a voice pass over F4's and F5's new `.dialogue` files once they report done |
| **F3, roster and map UX** | `ui/map/**`; `content/world/gravenholm_map.tres` (data, not the plate art); `ui/hq/roster_panel*`, `recruitment_flow_screen*`; `world/components/roster_station.gd`; character portraits (new art, `candidate`); `tools/world/layers/hq_people_layer.gd`. Docs: map, recruitment-and-loyalty (UI) |
| **F4, investigation and exploration** | In `actors/enemies/`: `enemy_brain`, `enemy_stance`, `enemy_noise`, `guard*.gd`, `sight_cone`, `patrol_route`, `alert_glyph`, `awareness_ring`; `systems/quests/**` (lead logic); `content/quests/**` (leads); `ui/journal/**` (leads); `tools/world/layers/investigation_layer.gd`; new `content/dialogue/slice_leads.dialogue` and `slice_night_events.dialogue`. Docs: stealth, enemies-and-perception, investigation-and-evidence, quests-and-objectives, exploration-and-the-town |
| **F5, organisation and city influence** | `systems/factions/**`, `systems/roster/**` (logic), `systems/headquarters/**`, `systems/operations/**` (`night_cycle.gd` included); `ui/hq/` operations board, operation card, dawn report, politics screen, hq_screen, hq_note, hq_text; `content/{factions,operations,consequences,roster,facilities}/**`; `tools/world/layers/city_layer.gd`; new `content/dialogue/slice_contacts.dialogue`. Docs: family-simulation, operations, night-cycle-and-dawn-report, headquarters, recruitment-and-loyalty (logic) |
| **Lead (coordinator)** | `core/autoload/**`, `project.godot`, `tools/world/build_*.gd`, the event bus, the save format, the GDD, TDD, decision register, requirements, issues and milestones, integration, the export |
| **QA and the reviewer** | After integration. QA edits no implementation while verifying |

**Rules for every agent:**
- Shared docs (the Art Bible, NB, GDD, TDD): only additive edits in your own clearly titled "As built (M14 §4G,
  F<n>)" blocks; re-read the file before each edit. The GDD and TDD go to the lead, as exact text in your report.
- Tests: `tests/m14/fun_<agent>_*.gd`. Focused suites as you go; real-game checks only through
  `tools/qa/hidden_run.py` (hidden desktop, no audio, sandbox APPDATA). Never the production export, never real saves
  or settings. Update an existing test only when the behaviour it checks changed on purpose; never weaken one.
- Rebuild the world with `-s res://tools/world/build_demo.gd` when you change content layers. If it fails because
  another agent was building at the same moment, rerun it.
- Report: what you changed and why (the observed gap); files; tests and results; doc updates; decisions you made
  (Claude decided, delegated) and any that need the owner; the GDD/TDD text for the lead. Never claim the owner
  approved anything.

## 5. Record
- **Causes found (by area):** R1 nothing on screen named the next step and the board never explained planning; R3/R12/R13
  inspect pages were one-shot with nowhere to keep them, items had no "why it matters", a pick-up only played a sound;
  R6 `amb_room` was a ticking-clock loop in the HQ, study and warehouse; R7 the study had fire ambience with no fire, the
  HQ had no fireplace; R10 the Factor's PresenceCondition hid him the instant a flag was set inside his conversation,
  and without the ledger killing him was the only way out; R11 the end note sat on the packet's spot (the tie-break
  replayed the letter) and the emptied drawer kept "Search"; R14 the "black mat" was the HQ Map-room build slot's floor
  mark, an unlit 40x14 Stone 1 rectangle (matched to the owner's capture coordinates); R15 the M13 quay put props in
  the roadway (the anchor, a cart, barrels); R16 the hatch door sat on the canal coping with nothing drawn there; R18
  the dash was 36 px / 0.18 s with a 0.5 s cooldown and no cost (chainable every ~0.7 s), and Shadow Step duplicated it;
  R19 the hold keepers are brawlers that notice Adrian within 96 px in every direction but showed nothing; framed
  enemies only switched idle/walk.
- **Ability values (`[PROPOSED]`, balance-tested on the slice's encounters with a bot at 0.2 s reactions):** Blood Veil
  72 px over 0.22 s, invulnerable as mist + 0.1 s, 15 Blood, 1.6 s cooldown, 0.15 s input buffer; Blood Frenzy 30 Blood
  over 6 s (needs 30 to start), 8 s cooldown, swings 1.35x faster, damage 1.2x (a full combo still leaves a keeper
  staggered); Predatory Grasp 15 Blood, 4 s cooldown, 96 px, 50 degrees each side, light pulled to 12 px and staggered
  1.2 s, medium half way and interrupted, heavy flinch only; Blood Bolt 20 Blood (unchanged), interrupts a wind-up or
  strike; feeding quay guard 35 Blood / 20 Health, hold keeper 45 / 30, once per enemy; enemies stay down after leaving
  and returning (`Enemy.absent_when_flag`). Keyboard/gamepad: attack K/X, Veil Shift or L/RT, Bolt I/RB, Grasp O/LB,
  Frenzy U/R3, Senses Q/Y, feed F/LT, interact E/A.
- **Senses:** enemies through walls within 128 px (stance colours); trails; hidden entrances that stay found; important
  objects gold, evidence crimson; short gated lines (12 written).
- **Test decision:** an M8 arena assertion (the strike overlapped the dashing player) became "never hit while hittable",
  since the veil leaves the strike area; the i-frames under a real overlapping hit are proven in the M14 scene test.

### Record: QA pass 1 and addendum 2 kickoff (2026-11-08)
- **QA pass 1** (real game, hidden and silent; stopped early when addendum 2 arrived):
  - **B1, S2, fixed by the lead:** after the Factor, the tracker never said "go home". `GuidanceSteps.tracker_line` now skips tonight's operation once its success conditions hold (`is_done`, given `GameState.world_view()`). `qa_opening_test` passes.
  - **B2, S2:** stale and queued hints. Routed to the UI agent.
  - **B3, S3:** the captives and Ida vanish instantly. Routed to W.
  - **B4, S3:** the tracker is empty after the end. Routed to UI.
  - **Smaller items:** an empty portrait frame (UI); the missing hints for the bench, first light, roster, Build and reports (W); the silent clock prop (W's call).
  - **Not done:** the mutation run and the full regression (redone at the end), and a fight in the exported build.
  - **Twelve QA files added:** `tests/m14/qa_*`, plus `qa_restart/` (`RESTART_TEST_M14 PASS`).
- **Addendum 2 team (the efficiency policy):** five implementers in parallel with disjoint ownership (UI, J, M, B, W); the lead integrates and writes the docs; then one QA and one reviewer.

### Record: addendum 2 as built (2026-11-08)
- **UI:** role-based `PixelUi`; the minimal HUD (icons, thin bars, a gain pulse); a one-line tracker with a transient "New objective"; a compact ability bar showing a cost only above 0; the hint queue (one at a time, max 2 waiting, 8 s max wait, location drop, re-check before showing); B4 `FREE_ROAM` (`[PROPOSED]` wording); no empty portrait frame; menus restyled by role, keeping their frame; `tests/m14/fixtures/ui_overflow.gd`.
- **Journal:** five layouts (`journal_layout.gd`); Notes marked read with `flag_read_<item>` (registered for the four slice notes); per-kind pocket icons drawn by code; ability cards showing what Adrian will find on closing the journal (BUSY while it is open).
- **Map:** redrawn as a town plan (`art_source/map/draw_gravenholm.py`); knowledge overlay (two-tone ribbons, contested alternation, a hatch for rumoured, faded for unknown); one mission ring; mouse selection; info scroll actions in `project.godot` (moved there by the lead from runtime registration). The old `art_source/ui/map/`, `map_icons.png` and `map_overlays.png` were removed.
- **Combat:** Veil free with a 2.5 s cooldown; Senses free and indefinite (`senses_drain.gd` unreferenced; deletion awaits approval); feeding by press, 0.6 s (press to control 0.633 s), with grab, motes and a gain ring; a claw sheet and three-streak trails, rake marks and flecks; enemies flinch on every survived hit; combo timing and damage pinned. Synthesised claw and feed sounds (`tools/audio/make_m14_combat_sounds.gd`), not listened to. The old swishes and the fast heartbeat are no longer played but remain on disk.
- **World:**
  - the interactor works only while Adrian is free;
  - StoryExit for the captives (Bram last) and Ida, ending quietly when the location is freed;
  - hints for the bench, first light, roster, Build and reports;
  - townsfolk (lamplighter, fishwife, two dockhands) who can't be fed on;
  - a tallyman and a loader, each with a down flag, outside the keepers' notice;
  - **no quay lookout**, because the yard guards' 400 px alarm would pull it into the gate fight;
  - all new characters `[PROPOSED]`;
  - the bench hint moved off the spawn;
  - the cost and "hold" text updated.
- **Lead fixes:** B1 (`GuidanceSteps.is_done`); a guard's cone hidden while he is fed on (`tests/m14/lead_guard_cone_feed_test.gd`, mutant killed); `qa_warehouse` updated to the stale-hint rule (a grate hint is dropped once the captives are freed, never shown late); docs (TDD M14 "As built: addendum 2", Art Bible §11.4 map and addendum-2 art, GDD §9 table and log).
- **The World agent stalled** (stream watchdog) before reporting. The lead verified its work directly: the validator passed (777 checked, 0 failed); 73 of 73 tests passed across its 15 affected suites, after the `qa_warehouse` update; `check_ledgers` passed.
- **Script sizes over 300 lines:** `journal.gd` 513, `journal_view.gd` 317, `ability_page.gd` 322, `gravenholm_map.gd` about 330.

### Record: independent review of addendum 2 (2026-11-08)
- **Result:** no S1 or S2; three S3 and five S4. All but one fixed by the lead. Each fix has a test that fails without it (all six checked by reverting the fix).
  - **S3: hints and the toast ran out under an inspect notice** (the notebook). The card now holds during an inspect, and reading time doesn't count as waiting. Test: `ui_hints_test` "inspect notice holds the card".
  - **S3: dialogue text jumped 76 px between speakers with and without a portrait.** The text stays at `TEXT_LEFT`; only the frame hides. Tests: `ui_hud_test`, `m5/ui_dialogue_box_test`.
  - **S3: nothing in play said the tallyman and loader were Sable's.** Their Senses notes now do ("Sable's tallyman. He counts them like cargo." / "Sable's loader. He carried the captives in.", `[PROPOSED]`). Their cones and stance already read as hostile. Whether they should be feedable at all is listed for the owner.
  - **S4: the Feed card said "Ready" with nobody in reach while the journal was open.** The reach check now comes before "busy". Test: `combat2_feed_test`.
  - **S4: passing through Notes read the top note.** A note now counts as read after `read_after_seconds` (1 s) on show, or once its page opens. Test: `journal_notes_test`.
  - **S4: with 5 s cards and an 8 s limit, the second waiting hint always expired.** `max_wait_seconds` is now 16. Test: `ui_hints_test` "two waiting".
  - **S4: an optional errand at home hid the mission's ring.** Optional home objectives are now skipped. Test: `map_knowledge_test`.
  - **S4, accepted and recorded:** a version-6 save from before addendum 2 has no visited, read or hint flags. The map may miss a place Adrian visited, every note shows as new, and early hints may show again. Nothing breaks.
- **Also:** `feedable.gd` comments updated for the press; four `\` line continuations restored (shell heredocs strip them).

### Record: QA pass 2 (addendum 2) and the start of addendum 3 (2026-11-08)
- **QA pass 2**, stopped early for addendum 3:
  - **Suites:** M14 `qa_*` 29/29; M13 `qa_*` 26/26; `RESTART_TEST_M14 PASS` (harness updated for the free Veil); validator 781/0.
  - **New real-game scenarios** (`tests/m14/qa2_*`): 9 of 10 pass. The 10th fails on purpose, reproducing B1.
  - **Exported build (13:20):** opening, fight, save, quit and Continue, at three window sizes with no clipping.
  - **Mutation:** six of six critical mutants killed (down flag, feed-once, hint re-check, read-flag registration, `is_done`, interactor busy). `is_done` was caught only by `qa_opening`, so the lead added `tests/m14/lead_guidance_steps_test.gd` (its mutant is killed).
- **Findings routed:**
  - **B1, S3:** combat-moment hints showed after their moment. Routed to UI2 (a shelf life for event hints; combat hints are never deferred) and N (content).
  - **B2, S4:** "New objective" was announced on Continue. Routed to UI2.
  - **O1:** Senses turned off on menus, dialogue and location changes. Routed to A2. Lead decision: it persists, suspending its overlay while a menu or conversation is open, and turns off only on the player's toggle, death or a load.
- **Addendum 3 team** (six implementers, because the owner added two change sets at once): A1 Blood and ability removal; A2 ability feel; E enemy awareness; N narrative and content; J2 notebook, reading and map; UI2 screens.

### Record: A1 (Blood and ability removal) and N (narrative), 2026-11-08
- **A1, done:**
  - `SAVE_VERSION` is 7, and a 6→7 migration drops `vitals` (`tests/m14/blood_removal_test.gd`; its mutant is killed).
  - `vitals` is gone from `MANAGERS` and `GameState.reset`; the debug Blood controls are gone.
  - The Blood and ability events are gone from the `GuidanceDirector` (`guidance_ability_watch.gd` was archived, then
    deleted), and so are the 8 Bolt, Frenzy and Grasp AudioIds.
  - About 40 tests were updated and 7 deleted, with reasons. The "too new" fixture is now version 99.
  - A version-6 save with a malformed `vitals` section now loads, because the section is dropped before validation.
- **A1, blocked:** deleting the Bolt, Frenzy and Grasp scripts, their nodes, actions and VFX, the Vitals autoload and
  the `AbilityStatus` fields waits on A2's player files. The lead finishes it.
- **QA B1 coverage:** the Grasp-based scenario for B1 (stale combat hints) was removed. UI2 re-covers it.
- **Data safety:** git holds only M1–M3, so all M4–M14 work exists only on disk. The lead made a backup outside the
  repo (not a commit), `R:\repos\bas-archive\snapshots\2026-11-08_m14c_midwork\`. The handoff recommends that the
  owner authorise a commit at M14 acceptance.
- **N: G7, the motive:**
  - Hanne waits by the HQ stove at dusk with the contact's letter, which now says who it is for, what is held and why
    it matters.
  - Her scene covers who brought the news, the captives (her brother Bram among them), Draven's quay watch, Adrian's
    spiked story, his hope (the people, then the buyers' names) and what remains uncertain.
  - The board offers the warehouse only after her scene. A New Game flag gates it; her scene, freeing the captives or
    freeing the captives clears it (not a dawn: corrected after review); old saves have no flag, so they still plan.
- **N: G11, intent:**
  - Choices now say what Adrian means.
  - The irreversible choices get a beat in which the other side names the price before Adrian commits or steps back,
    with the step-back answer listed first:
    - Bram's threat;
    - Ida's dismissal ("I owe you nothing" → she says she will take a boat alone → "Go, then" or "Wait");
    - the Factor's blackmail, lie and killing;
    - the watch box, if Adrian had promised Ida.
  - All consequences are unchanged, and stepping back records nothing.
- **N: text:**
  - The notebook teaches only Veil, Senses and feeding.
  - The Bolt, low-Blood and grasped hints were moved to `R:\repos\bas-archive\m14-removed-content\`.
  - `hint_grasp` keeps its id and now teaches the Veil.
- **N: canon, all `[PROPOSED]`:**
  - Adrian pays quay informants for news of the missing.
  - The letter came via Hanne.
  - The contact counts "five or six" held; the tally slip's six stays the real count.
  - Hanne knows Adrian.
  - The letter may be bait.
  - Adrian's editor spiked his story.

  These go in the Narrative Bible change log, which the lead updates.
- **N: open items:**
  - The quay door is not gated: the player can leave without planning.
  - The empty board says "Nothing to play tonight." without pointing to Hanne.
  - `qa_start` "notebook names real keys" needs J2's page.
  - `qa2_feed_test` still expects the removed hints.

### Record: addendum 3 integration (2026-11-08)
- **Implementers done:** A2, E, J2 and UI2 (A1 and N recorded above).
  - **Lead:** finished A1's blocked removal. The Bolt, Frenzy and Grasp scripts, the vitals script, the VFX and frenzy sprites and their 27 ledger rows were deleted, each byte-checked against the archive first. The Vitals autoload and the three actions are gone, and so are the `AbilityStatus` Blood fields and the QA driver helpers.
  - **Lead:** the migration now also marks `obj_slice_hear_hanne` done for active-quest saves (`tests/m14/lead_migration_hanne_test.gd`; its mutant is killed).
  - **Lead:** `abilitybar_real_test` fixed. Senses is Main's node, and an Array of StringName doesn't sort alphabetically.
  - **Lead:** the warehouse briefing now uses UI2's tagged dossier lines.
  - **Lead:** docs updated: CLAUDE.md, TDD, GDD (Q-62 moot), Art Bible, the Narrative Bible change log, the Roadmap.
- **Full suite** (the integration pass): 2132 cases, 42 failing, all in real-game `qa_*` suites whose drivers predate the redesigned screens. The validator passes (810 checked, 0 failed). The failures were handed to the final QA agent for triage (harness drift or product bug).
- **Owner-review exe re-exported** at the owner's request (about 15:25), before QA, as a preview.
- **Final QA and the independent review** are running in parallel.

### Record: independent review of addendum 3 (2026-11-08)
- **No S1 or S2; three S3s and two S4s.** All were fixed by the lead except the two cosmetic items noted below.
  - **S3:** at the watch box, the irreversible frame was listed first, so mashing E planted it. The step-back is now first. Ida's "Swear it" beat keeps its order: both of its answers keep her a candidate, and the beat is hers.
  - **S3:** a New Game never announced its first objective. `GameStart.begin_new_game` now sets the one-shot `GuidanceDirector.announce_new_game`, and the director's first read announces; a load doesn't. Test: `screens_notice_test` "a New Game announces its first objective once" (its mutant is killed).
  - **S3:** three documents read in the world through dialogue stayed "new" in Notes. `csq_slice_intel_read` and `csq_slice_ledger_found` now set their `flag_read_*` (`tests/m14/lead_world_read_marks_test.gd`). The letter at the desk stays a dialogue reading, recorded as an exception to G5's one presentation: Adrian's lines frame it.
  - **S4:** stale comments about a dawn clearing the briefing gate, and dead references to the removed abilities and Vitals, corrected.
  - **S4, accepted:** the hint zone keeps the node name `HintGrasp` with the id `hint_grasp` (it now teaches the Veil). An addendum-2 save that already saw the old Grasp hint won't see the Veil hint again.
- **Info, accepted:** there is no genuine version-6 slice fixture, so the 6→7 Hanne step is proven with made-up data. Fifteen scripts are over 300 lines (listed by the review). Player `State.ABILITY` can no longer be reached and is kept for the enum's stability.

### Record: addendum 4 built, reviewed and verified (2026-11-11)
- **Built:**
  - **L, presence:** NPCs leave and arrive on foot; doors open for them; routines; witnesses; conversation memory;
    the Factor's entrance trigger.
  - **N, dialogue:** memory and the entrance scene; the lamplighter and the fishwife named `[PROPOSED]`.
  - **V, art:** 13 NPCs redrawn in two passes with varied builds; gesture and startle animations; 13 new expression
    portraits; `[#face=]`; the great square and seven places on the map.
  - **E, stagger:** the stagger look and its cue.
  - **A2, feeding:** four feeding cues, the restore pulse and the HUD heart.
  - **Lead:**
    - H8 `ReserveUse` and `Roster.can_turn_someone`;
    - a feed pressed during a swing is kept for 400 ms (QA S4);
    - the empty board names the next objective (QA S3);
    - the GDD §4.1 town vision, and the GDD and TDD log rows.
- **Lead findings, H8 (the Blood reserve):**
  - It is in the HQ autoload: it starts at 20 and is capped at 100.
  - Its only source is the demo's restock operation, and its only use is turning (30).
  - No slice recruit can be turned and no slice operation touches it, so the slice screens now hide it.
  - Owner decision: keep it for turning with a narrative frame, or replace it with a story requirement.
- **Independent review:** one S2 and two S4s, all fixed.
  - S2: the entrance could reopen a settled outcome. Fixed with a builder outcome gate and dialogue routing.
  - S4: "just talked" survived a load. Fixed with `forget_recent` on reset and load.
  - S4: witnesses drifted and turned away mid-talk. Fixed.
- **QA:**
  - **Full regression:** 2202 cases; 5 stale tests fixed, and the re-run is 29/29.
  - **Validator and ledgers:** validator 839/0; ledgers valid (non-release).
  - **Real-game scenarios:** `qa4_living_test`, 11/11, covering H1, H3, H4, H5, H6 and H7.
  - **New test:** `qa4_memory_load_test`.
  - **Mutants:** three, all killed.
  - **Exe smoke test:** title → letter → Hanne walks out → board → quay → bench save, then Continue, then a
    version-6 save loaded and re-saved as version 7. Passed on the 09:19 build.
- **The owner-review build was re-exported at 10:05** with the review fixes, and verified in a sandbox (deleted
  afterwards).
- **Open, for the handoff:**
  - None of the sounds has been listened to.
  - Stagger arms-out frames aren't drawn.
  - The Factor's back-stair door doesn't open.
  - Captives still close to one template; the seamstress's bundle reads as a box.
  - Expression budgets exceeded (Art Bible §5.3).
  - About 50 s of back-to-back notices at the start of the game (QA S4).
  - The dockhands share one character id.
  - The quay townsfolk are far from the gate fight.
  - Scripts over 300 lines.
  - L passed its size budget.
- **The addendum 3 final QA (same day, recorded here because it was missing):**
  - All 42 real-game failures from the integration run were stale tests, and none was a product bug. The causes were
    the dawn sections, the first-light notice, the Health bar, the one-press feed, the 13 NPCs, Senses persisting, the
    notice queue and the board order. Each is fixed in the drivers or suites.
  - The 12 acceptance points pass in `qa3_board_map`, `qa3_senses_docs` and `qa3_world` (13 cases).
  - Six mutants were run; one survived the real-game check (notice deferral) but is killed at unit level.
  - The 14:29 exe smoke test was partial.
  - The full addendum 3 and 4 regression is the 2202-case run above.

### Record: the illustrated map (§4E), 2026-11-11
- **MA (art):**
  - **The plate:** a new illustrated whole-town plate and district mask, from a rewritten deterministic generator
    `art_source/map/draw_gravenholm.py` (1,051 lines). It has a curving river, Old Town as an island inside the moat
    round the great square, Lowtown's canals and quays, the Heights' estates, and the Scholars' Hill precincts on the
    slope. The fort is on the headland, with a lighthouse mole.
  - **Style and rules:** three-quarter roofs per district, distinct landmarks, an aged-paper border, a compass, a scale
    and a cartouche, and no hatching. The palette is respected (Night 6/7 for water only), and private places stay
    anonymous (Q-51).
  - **A calming pass for the north,** plus landmark footprints from the reserved rects.
  - **Records:** ledgers updated (`candidate`); the Art Bible map section rewritten; the old plate archived in
    `bas-archive/m14-map-v1`.
- **MU (renderer):**
  - **Gone:** no wash, hatching or fog.
  - **Boundaries:** dotted, inked solid only when selected or hovered.
  - **Territory:** a faint family band only for known holders; seals by the names.
  - **Names:** labels on soft plaques.
  - **New `MapMarks` layer:** places, the destination (an oval ring), the seals, the selection, then the pin, truly
    last.
  - **Legend:** five entries.
  - **Tests:** `map2_hierarchy` and `map2_interaction`; mutation-checked 5 times.
- **Lead:**
  - the place rule: `flag_slice_active` and set `flag_visited_*` flags read as seen;
  - review S4: a keyboard or pad move clears the mouse hover (mutation-checked);
  - QA S3: a visit flag counts only once set, so the warehouse stays dotted before the visit;
  - the REQ-UX-43 to 45 rows, ISS-127, the TDD note and the map sheet.
- **Review:** no S1 or S2; S3 (landmark click targets) and two S4s fixed. Open: the colour-based water detection
  coupling (S4, recorded).
- **QA:**
  - focused regression: 43 suites, 287 cases, 0 failures;
  - validator 843/0; ledgers valid;
  - real-game `qa5_map_test`: the pin follows HQ → quay → warehouse, the seals only for known holders, a landmark
    edge click, the D-pad reaching all 25 targets in both contexts, no digits;
  - one S3 found and fixed.
- **The owner-review exe was exported at 15:28** and verified in a sandbox.
- **Open for the owner:**
  - the look is for the owner to judge hands-on;
  - the Heights' middle band is still the busiest area;
  - the cranes are small;
  - the destination ring sits on the quay, because the warehouse operation's location is the docks (design
    observation);
  - the new geography is proposed canon (the river course, Old Town as an island, the mole and lighthouse, the
    places' positions).

### Record: the game-world map (§4F), 2026-11-11
- **Prototype (MC, phase 1):** a block-out and the Old Town centrepiece, in `reports/m14/map3/`, from the new
  `art_source/map/compose_gravenholm.py`; deterministic, standard library only.
- **The lead's evaluation:** the direction is right. At 1× the cathedral, fountain, newspaper office and bridges
  read; the square is the focal point; buildings stand off the ground (outline and shadow); the promenade reads as
  the old moat without a water ring.
- **Sent back for phase 2:**
  - the ground was too dark and flat;
  - wandering thin paths;
  - market stalls and parasols that read as lumps;
  - too few townhouse types;
  - two district anchors on the sea (anchors are seals and targets: land only);
  - first-draft generic halls for the neighbouring landmarks;
  - regular promenade trees.
- **Phase 2 (MC):** the full plate, mask, `--data`, ledgers, the Art Bible §11.4 block; the old generator archived
  in `R:\repos\bas-archive\m14-map-v2\`.
- **Lead:**
  - district edges sent back to follow drawn features: a hedge, lanes, roads, the promenade, the river;
  - the names' plaques removed (`map_canvas.gd`, `StyleBoxEmpty`);
  - descriptions brought into line.
- **Review** (code-reviewer): 0 S1; one S2, the plate scattered the slice's canal-quay places, against canon and the
  slice; two S3s, stray mask fragments and stale canon docs; three S4s.
  - All fixed: Lowtown has its canals again; the quay row (terraces, mission, Anchor, home, watch box, Sable
    warehouse at the east end) runs along one canal; the mask is sampled at pixel centres with a fragment check; the
    water check runs both ways; the generator's command line is strict.
  - The lead's §4F "at most one canal" was the mistake behind the S2; it is corrected above.
- **Canon amendments, Claude proposed** (`[PROPOSED]`, for the owner): the cathedral's twin spires (was "tower"); the
  square's fountain over the old well (the owner's brief asks for a fountain); the old moat as a tree-lined
  promenade (no island).
- **Verification:**
  - 12 map suites, 61/61;
  - validator 843/0;
  - `check_ledgers` valid;
  - the owner-review build exported and its sandbox check passed;
  - a hidden exe run (sandbox APPDATA, `bas-review-sandbox/evidence/m14c/map3/`) showed the map from the journal at
    New Game and from the chart table after planning, with the pin on home and the ring on the canal quay.
- **Open notes:**
  - Lowtown's canal quarter is a cramped corner (12% of the plate), and the slice's buildings are small there;
  - the journal spine crosses the legend (ISS-128, pre-existing);
  - not owner accepted.
- **Owner, on the 16:xx build:** "text not readable, else looks good." The district names (ink with a pale halo, no
  plaque) blurred on the grass. They are now pale capitals with a Night 1 outline on a soft dark plaque
  (`map_canvas.gd`). Map suites 61/61, the capture's checks OK, re-exported at 16:57.

### Record: §4G gameplay fun and engagement (2026-11-11)
- **Governance and baseline (lead):**
  - the brief archived;
  - the authority and approval matrix read;
  - Layer 1 found largely present (targeted work only);
  - the slice is one night, so nights 2+ became free play (Claude decided, delegated);
  - shared contracts stubbed before the launch, so the agents never shared files.
- **Built in parallel:**
  - **F1:** hit outcomes, two falls, telegraph and opening tells, Veil evade, feed break and struggle, six Senses
    mark kinds, five sounds wired.
  - **F2:** a voice pass with a profile per speaker, memory, impatience and foreshadowing.
  - **F3:** roster dossiers with the informant chooser; map leads, people, safehouses, holders and filters.
  - **F4:** three leads, three night events, witnessed violence, wariness, replacement lookouts.
  - **F5:** informants, dawn district changes ("The town"), the mission safehouse, contacts, four city operations,
    a dawn rumour that starts a lead, and dawn lines for lead and event outcomes.
- **Lead integration:**
  - flags registered;
  - the rumour added to `build_m13_slice.gd`;
  - the QA driver's `chain_attack` re-place threshold fixed (re-placing mid-chain cancelled the swing);
  - the GDD and TDD as-built blocks;
  - REQ-FUN-01–13;
  - ISS-129–135.
- **The independent review:** 0 S1/S2, 2 S3 (an event figure vanishing mid-talk; recall and re-post resetting an
  informant's warning), 5 S4. All fixed, each with a test that fails without its fix.
- **QA round 1:**
  - the loop works in the build: an event confirms a district on the map, a lead opens an operation, the safehouse
    shelters an informant, a dawn rumour starts a lead;
  - the regression was not clean: an order-dependent freed-object cast in `map_sources`, and four restart tests
    (M7, M9, M10, M12) stale since addenda 2–4;
  - the review build was older than the fixes;
  - the new Senses marks were not placed;
  - a stale "Tonight" toast after dawn;
  - plus S3s: a clipped risk line, silent outcomes at dawn, journal filter discoverability, the cart text against
    its prop, stacked lookouts, the drained body not pale. All fixed by their owners.
  - The experience notes (leads like a checklist, an empty night-2 board, thin informant reports) were addressed:
    leads now need a second place or a person; a repeatable "Keep watch on the Sable gate"; reports point at
    actions.
- **Data safety:** owner brief §9 settled ISS-121. Every headless run now uses a sandbox `APPDATA` (TESTING_POLICY
  §4, GOVERNANCE change log). QA round 1's GdUnit runs had still used the real `APPDATA` (only `test_saves` and
  `test_settings`, and the owner's saves untouched by rule); this is reported.
- **Stopped by the owner** (2026-11-11, after about 135 minutes: "this is too much"). QA round 2 was stopped
  mid-run. Not done:
  - the final full regression on the settled tree;
  - re-running the four repaired restart tests together;
  - the in-build re-check of the round-1 fixes.

  Each fix was verified only by its owner's focused suites, with a test that fails without it. The 21:41
  owner-review build holds every fix.
