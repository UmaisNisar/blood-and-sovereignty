# M13: Vertical slice

Status: **built and verified; not accepted by the owner yet** (lead, 2026-11-04). Authorized by the owner on 2026-11-04 after M12's acceptance. Not
committed. Testing follows CLAUDE.md "Testing policy". M14 (the owner's hands-on evaluation, listening review and
redesign) is not started.

## 1. Scope (owner-approved)
Roadmap M13: one night in the Lowtown Docks, about 20–30 minutes, integrating the existing systems (narrative,
exploration and Enhanced Senses, light stealth and combat, recruitment, the political simulation, the dawn
report, visuals and audio) into a representative, cohesive, polished playable experience; exported as a Windows
build. **Not** a chance to expand scope: no new mechanics, effect or condition types, bridge methods or operation
templates; no side quests; no prologue.

**Owner decisions (2026-11-04):** Q-04 Clara's death is permanent; Q-37 mature but restrained (no gratuitous
gore; feeding as a close embrace and a brief blood flash; kidnapping through its aftermath); Q-50 Sable's economic
operator drafted by the lead, every part `[PROPOSED]`, reviewed at M14 (M13 not blocked on it); Q-59 no moral tag
for feeding on hostile humans; slice art by the approved M3 pixel-map method, every new asset `candidate` until
M14; $0, no art downloads; the first-time-player test deferred to M14. These are direction for M13, not final
approval of its creative or artistic choices. Keep Gravenholm cozy and beautiful, not relentlessly dark.

## 2. Design
The quest-design note and dialogue notes are written first (GDD §8A): `docs/quests/quest_slice_*.md`,
`docs/quests/dlg_slice_*.md`. Its "Content contract (ids)" section is the content contract for the build.

## 3. Decisions (lead)
- **H1, starting the game:** a small **title screen** (`ui/title/`) becomes `run/main_scene`: New Game, Continue
  (the newest save), Quit, keyboard and gamepad. New Game resets the managers as a fresh process has them, applies
  `NewGameData.opening_consequence`, and swaps in Main with `start_location`/`start_spawn` overridden so Main is
  the current scene (it then reads the real audio settings, unchanged M12 rule). `main.tscn`'s defaults stay
  (`loc_demo_street`), so every existing test and harness is unchanged. The contract is `NewGameData`
  (`core/main/new_game_data.gd`, `content/story/new_game.tres`). Why not an inherited main scene or a feature
  tag: neither gives a first-time player New Game/Continue/Quit, and the roadmap requires playing without help.
- **H2, the slice's night (revised after the design note, D1/D2):** New Game begins **at dusk, night 1**, at the
  HQ (`NewGameData.start_night`, `start_at_dusk`, through existing NightCycle/GameState load APIs); a fresh
  process still starts in the opening night, so the demo and its tests are unchanged. The night clock runs:
  **`NIGHT_SECONDS` 480 → 960, first light 90 → 120 seconds *left*** (960 counted seconds, 16 minutes, from
  leaving the HQ at dusk, held during pause, dialogue, menus, inspect notices, transitions and death; first light
  after 840 counted seconds; `[PROPOSED]` tuning for M14: a first run needs 10–15
  minutes of free play; the clock holds during dialogue, menus and notices). The forced retreat stays the
  fail-forward (Q-21). When a dawn report closes with `flag_slice_dawn_passed` set, the **end-of-slice card**
  appears (`NewGameData.end_flag`): Continue playing (Ida at dusk, the roster desk, the end note) or Return to
  title.
- **H10, the design note's decisions** (`docs/quests/quest_slice_factors_books.md`, "Decisions for the lead"):
  D1 A (via New Game, above); D2 A (960/120); D3 A (same notoriety for every method; the difference is carried by
  attribution, standing, events and rumours); D4 A (loud/quiet from the quay guards' `defeat_consequence`; the gap,
  an alarm then a feed or an escape counting as sneak, is a known limitation: no new Guard hook); D5 A (the night
  operation plus two fail-forward assignments); D6 A (eliminate in conversation, shown by aftermath, Q-37); D7: the
  opening consequence sets `flag_slice_active`, and every demo piece that would show in the slice (the demo
  recruit and its NPC, the demo operations and assignments, the M11 demo events, rumours and test lieutenant's
  approaches, the yard door) is gated by that flag negated; the slice's events and rumours also outrank them; D8
  accept (Draven's start unchanged); D9 A (an `{action}` token in inspect lines, filled from the existing input
  glyphs; a small UI addition); D10: both the end card (H2) and the in-world end note; D11 A (Ida cannot be
  turned). The Sable map-table phrases get a final-text pass if they say "(greybox)".
- **H3, the HQ:** reuse `loc_demo_hq` (NightCycle, Roster, the autosave and turning all point at it), re-skinned
  with the slice's HQ art while keeping its tested structure (one each of SavePoint, OperationsBoardStation,
  HqBed, FacilitySlot, FacilityVisual, the `rest` spawn, the yard door round trip). A door to the docks is
  added. In the slice (a slice flag set by the opening consequence), the yard door, the demo recruit and other
  demo-only pieces are hidden by negated `PresenceCondition`s, and the bed's Sleep is gated on
  `flag_slice_work_pending` until the captives are freed (as built; the bed itself stays), so a new player can't sleep
  the slice away. The demo never sets the flag, so demo tests see the HQ as
  before.
- **H4, places:** new locations `loc_slice_*` built by `tools/world/build_slice.gd`, a sub-builder called from
  `build_demo.gd` (the one registry write), using the M13 atlases. Each gets an audio profile in
  `build_m12_audio.gd` (the docks `town`, the warehouse `interior`; no constant drones).
- **H5, the operator and politics:** Sable's economic operator is a new key figure (`[PROPOSED]` identity). The
  three methods are in-world conversation choices whose consequences use existing effect types, queued for dawn:
  blackmail (COMPROMISE_FIGURE …), frame (RECORD_ATTACK framed on Draven), eliminate (REMOVE_FIGURE +
  RECORD_ATTACK). Each also sets a story flag; one Sable family event per method keys on that flag (priority
  above `fe_demo_sable_takes_notice`), plus reputation rumours. **Sable–Draven already starts hostile**, so the
  frame changes no relation state: its visible difference comes from the event, the report's attribution line and
  the rumour; Draven's start is not changed (CLAUDE.md). The figure's lint-required three approach operations are
  real operations on existing templates, hidden during the slice by slice flags. All slice political content is
  written through `tools/content/build_m11_content.gd`. Slice ids use `_slice_`; player-facing titles don't say
  "(greybox)" (they are the slice's real content, `[PROPOSED]` for M14 review); the M11 demo content keeps its
  "(greybox)" rule.
- **H6, feeding and violence (Q-37):** feeding reads as a close embrace with a brief blood flash; no gore.
  Defeated enemies fall without blood pools. Feeding on Sable's men records no moral tag (Q-59).
- **H7, art:** characters and environments by the M3 pixel-map method, `candidate`. Enemies and NPCs gain
  optional sprite frames (greybox look when unset, so the demo and its tests are unchanged).
- **H8, export:** `export_presets.cfg` "Windows Desktop", excluding `tests/`, `tools/`, `addons/gdUnit4/`,
  `docs/`, `reports/`, `art_source/`, `builds/`, and the Dialogue Manager's C# files and its three C# example scenes (as built);
  output under `builds/` (git-ignored). The exported game shares the
  project's user folder, so **QA of the exported build runs only in a renamed project copy** (its own user folder),
  never against the owner's saves or `settings.cfg`.
- **H9, count pins:** tests that pin content counts (11 operations, 1 key figure) are updated with the slice
  content, with the reason recorded; no assertion is weakened.

## 4. Ownership (no overlaps)
| Agent | Owns |
|---|---|
| **E, flow and export** | `ui/title/**` (new), the end-of-slice card (`ui/title/` or `ui/hq/slice_end_card.*`), the minimal Main/new-game hooks it needs (report each), `project.godot` `run/main_scene`, `export_presets.cfg`, `.gitignore` for `builds/`, an export script under `tools/build/`; tests `tests/m13/flow_*` |
| **V, actor visuals** | Optional sprite frames for `Enemy`/`Guard` and `Npc` (`actors/**` visual code only), the SpriteFrames `.tres` for the new characters, the feeding presentation (Q-37); tests `tests/m13/visuals_*` |
| **C, content** | `content/**` for the slice (characters, recruit, quest, items, flags, choice tags, consequences, dialogue, `content/story/new_game.tres`), the slice part of `tools/content/build_m11_content.gd`, the count pins (H9); tests `tests/m13/content_*` |
| **W, world** | `tools/world/build_slice.gd` (new), its call in `build_demo.gd`, the HQ re-skin and gating in `build_demo_hq.gd`, `world/locations/**` outputs, the slice audio profiles in `tools/content/build_m12_audio.gd`; tests `tests/m13/world_*` |
| **Art (env, chars)** | `assets/environment/slice_*`, `assets/props/slice_*`, `assets/characters/<new>/`, `assets/portraits/<new>`, their `art_source/`, their ledger rows |
| **Lead** | This plan, the contracts (`NewGameData`), integration, docs, CLAUDE.md |
| **QA (end)** | `tests/m13/qa_*`, real-game scenarios for every branch, the slice restart test, the exported-build check in a renamed copy, selective mutation |

## 5. Record
- **Build decisions (agents, recorded by the lead):**
  - **Title and flow (E):** `Main.start_slot` (default -1) for Continue; `SaveManager.reset_playtime()`; the end card is
    once per session (memory only); the title plays `mus_hq`; the debug "just before first light" button follows
    `FIRST_LIGHT_SECONDS + 5`; the night retune updated the M9/M12 tests to the constants (the migration's 480
    literal and the genuine fixtures are unchanged); the export excludes the Dialogue Manager's C# files (19 export
    errors otherwise).
  - **Visuals (V):** `frames` (SpriteFrames) on Enemy/Guard/Npc and `start_facing` on Npc; a Sprite2D driven by
    `ActorFrames`, so the Senses rim and hit flash are unchanged; the react sheets give `staggered`, `defeated`,
    `wind_up`; feeding: Adrian's sprite draws to 6 px over 0.15 s and the target is tinted Crimson 5 for 0.1 s.
  - **Content (C):** the slice's politics in `tools/content/build_m13_slice.gd` (called by the M11 builder);
    `flag_slice_work_pending` (set by New Game, cleared by freeing the captives or any dawn) for the bed;
    `fe_slice_quiet_morning` (a once-only fallback so every slice dawn sets the end flag); slice rumours priority 60
    (50 tied with a demo rumour); `obj_slice_read_intel` optional.
  - **World (W):** per-atlas props (`PropAtlas`, backwards compatible), `SensesRim` reads a prop's own atlas; the
    HQ keeps every station, node name and the `from_yard` spawn first, adds `from_quay`; the yard door, its prop and
    the demo recruit show only without `flag_slice_active`, the quay door, packet and notebook only with it; the
    bed's Sleep is gated on `flag_slice_work_pending` (HqBed already refuses outside the night); only the pen's bars
    are solid. A Godot 4.7.2 crash: a `const` typed collection of packed arrays built from literals is corrupt and
    crashes on read (signal 11); the builders use plain arrays.
  - **Count pins (H9):** operations 11 → 14; key figures 1 → 2; M5 NPCs 3 → 8 and the absent list; the demo
    recruit's only gate asserted to be the negated slice flag; the M8 demo feeding rule scoped to `loc_demo_*`.
- **Review (independent):** 0 critical, 3 warnings fixed: the title/settings guards now cover every runner type and
  scene changes through constants, and the title refuses to read saves unless it is the started scene or `save_dir`
  is a test path (the guard caught `tests/m4_playthrough/window_capture.ps1`, which would have launched the title
  against the real settings; fixed); the missing slice politics suite was written; the night section clamps on load
  (cap 99,999) so a shorter night at M14 can't break saves. Info fixed: a refused Continue returns to the title; the
  end card resets on Continue; comment and test-name fixes; a dead `.uid`. Accepted: Ida's promise isn't recorded
  by the fail-forward assignments; old saves restored in their last 120 s skip first light.
- **QA (real game, simulated keyboard and gamepad):** every scenario passed: the title and New Game; all six
  branches (sneak + blackmail, sneak + frame clean, fight + frame seen, sneak + eliminate quiet, fight + eliminate
  loud, partial) with their distinct dawns and the end card; Ida candidate → recruited (never turnable), refused,
  turned away; a real timed sneak past the quay guards, stealth feeds, the hatch via Senses; the hold fight with the
  wind-up pose, telegraph and cue and the feeding embrace; the 960 s clock, its holds, first light, the forced
  retreat and fail-forward, respawn at the bench, the bed gate; save at the bench and Continue; audio profiles,
  footsteps by surface, no overlaps; the M13 two-process restart test; the export in a renamed copy (no tests,
  tools, docs or art sources in the .pck; boots to the title). Onboarding gaps found (Senses for the ledger,
  feeding is a hold, the journal and pause keys, going home to sleep, the desk's wording) were fixed in text.
- **Mutation:** 20 mutants in the renamed copy "BaS M13 Mutants" (New Game reset and dusk start, Continue's slot,
  the end card, demo gating, the bed gate, approach recording, the frame's attribution and events, Ida's
  conditions, the clock holds and first light), all caught (one by the existing gating test).
- **Final regression:** 1,724 cases, 0 failures (`reports/m13_final2`); validator 628 checked, 0 failed;
  `check_ledgers` valid (`--release` fails on the `candidate` audio and art, by design). The first full run found one
  real failure (the moved drag marks within reach of the hatch spawn, M6 rule), fixed by the lead.
- **Export:** `builds/windows/BloodAndSovereignty.exe` + `.pck` (git-ignored).
- **Limitations (for M14):** nothing heard or played by a person (headless; the first-time-player test is M14's);
  the slice's length is estimated, not measured; going home before freeing the captives leaves only waiting or
  the forced retreat (the bed is gated); loud/quiet misses an alarm followed by a feed (D4 A); notoriety is the
  same for every method (D3); the frame's tracing happens after the slice ends; portrait expressions are drawn but
  only the default shows; the fireplace and settee props are drawn but unused; the exported game shares the
  project's user folder, so its Continue lists the owner's earlier demo saves too; scripts over ~300 lines:
  `build_demo.gd`, `build_m11_content.gd`, `build_slice.gd`, `enemy.gd`, `build_m13_slice.gd`, `title_screen.gd`,
  `player.gd` and others (no refactor).
- **Owner-review build (owner, after accepting M13's implementation, 2026-11-04):** the production export shares the
  project's user folder (the owner's saves; the dawn autosave would overwrite theirs), so a separate preset
  "Windows Owner Review" (feature `owner_review`) moves all user data to `%APPDATA%\BloodAndSovereignty_OwnerReview\`
  via feature-suffixed `use_custom_user_dir`/`custom_user_dir_name`; `OwnerReviewGuard` (EventBus `_ready` and the
  title) fails closed. Verified first on a throwaway probe export (the override applies before the engine's log;
  without the feature the data went to the default folder), then on the real build: `-VerifyIn` with a sandboxed
  `APPDATA` (headless) and `-VerifyFailClosed` (an `override.cfg` pointing elsewhere: exit 1, no saves written).
  Independent review: 0 critical, 2 warnings fixed (the README's claim; a behavioural test that the title stops) and
  the info items (guard in the first autoload; no modal box when headless; the script's timeout and exit code; the
  runner guard now rejects any launch of the production exe; the review preset not runnable). Production preset
  byte-identical. Lesson: a windowed QA run of an exported build appeared on the owner's screen with sound; such
  runs must be headless or silent, off-screen and never take focus.
  - **Verified on the exported review build (independent QA, silent):** clean profile (Continue off); New Game and a
    manual save; leaving the HQ, the full 960 s night (first light shown at 120 s left), the forced retreat, the dawn
    autosave (night 2, dusk), the end card and Continue playing; quit; a fresh process with Continue available and
    loading the HQ at dusk; all data only in the sandbox review folder (saves, logs, shader and Vulkan caches; no
    `Godot` folder in the sandbox); the real `%APPDATA%` review folder absent. Runs used `--audio-driver Dummy`
    (verified on the export), a hidden Win32 desktop (Godot 4.7.2 pulls off-screen windows back on screen) and
    PostMessage input; a 50 ms foreground watchdog shows the game never took focus. One launch ran about 7 s without
    the Dummy driver (sandbox data, hidden desktop). Gap: a release build prints no save log lines, so which save
    Continue loaded rests on the timestamps and the tested newest-save rule (unit and M13 restart tests). Evidence:
    `R:\repos\bas-review-sandbox\evidence\verify_20261104\`.

