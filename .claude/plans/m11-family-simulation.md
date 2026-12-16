# M11: The family simulation and the manipulation loop

Status: **complete, accepted by the owner on 2026-11-03** (built and verified 2026-11-02; closure §5). Authorized by the owner on 2026-11-02, five stages, autonomous.
Not committed. Testing follows CLAUDE.md "Testing policy" (risk-based). M12 is not started.

## 1. Scope (Roadmap M11; the five stages of the M10 closure handoff)
1. **Foundation:** the `Factions` autoload and `PoliticsState`; save version 6 with `5 → 6`, tested on the
   genuine M10 saves captured before any M11 change (`tests/m11/fixtures/m10_genuine_*`: slot 1 = the
   recruited, consenting assignee at dusk; slot 2 = transitioning, reserve 0; the autosave and its `.bak`);
   TDD §8.3's dawn order; political consequences queued and applied at dawn; the intelligence-tier condition
   (`ConditionData.INTEL_TIER_IN`, `StoryBridge.intel_tier_is`); dawn processing extracted from
   `night_cycle.gd`, explicit dependencies for the roster and the factions.
2. **Political simulation:** deterministic `FamilyTurn` with six authored test events (one per category),
   attribution, one test key figure with three approaches (political, violent, other), assassination tiers,
   replacements, succession crises; the four families stay relevant (never eliminated, Q-46).
3. **Reputation and Civilian Harm:** four reputations in levels; Civilian Harm by severity × intent; its band
   changes reach recruit loyalty through M10's loyalty rule table; harm, leverage and threats kept apart
   (Q-57, Q-58); Seraphina's hard line 2 recorded as a choice tag; no meter.
4. **Presentation:** the HQ map table (politics screen) with three tiers of qualitative intelligence;
   political lines and rumours in the dawn report; a debug Factions page. No release screen shows a political
   number (Q-51).
5. **Balance and verification:** a deterministic headless balance run (all-violent, all-political, mixed;
   60 nights): no elimination, values in range, no runaway, succession consistent, dawn order, identical
   repeats, save round trips.

**Not in M11:** `WarResolver` and war modifiers (the finale, M17 in the owner's revised sequence of 2026-11-03); the real eight key figures (Q-50); story heads'
identities (Q-14); events beyond the six tests; informant and double-agent *gameplay* (only the state and the
effects that set it); M12 (audio and sound design); M13 (the vertical slice); story acts; side quests.

## 2. Decisions (lead)
- **F1, canon boundary:** the four families and their names are established (Narrative Bible §3); their
  starting attributes and relations are GDD §12.4.1–12.4.2's proposed profiles. **Every event, rumour,
  phrase, key figure and operation M11 adds is greybox and non-canon** (ids `*_demo_*`, titles end
  "(greybox)" where the player sees a title). Heads have no identity: a state (present / succession) and a
  generation count.
- **F2, state:** `Factions` (autoload 8, after `NightCycle`, before `SaveManager`, as TDD §7 planned) holds a
  `PoliticsState` (plain values, contract in `systems/factions/politics_state.gd`) and the night's queue.
  **Notoriety stays in `Headquarters`** (no migration of an accepted section; Factions reads it) — this
  settles TDD §6.2's open question. **Decided by the owner, 2026-11-03.** Content is one `PoliticsContent` (`content/factions/politics_content.tres`).
- **F3, vocabulary:** two new closed lists in `systems/factions/`: `PoliticalEffectData` (14 types) and
  `PoliticalConditionData` (13 types as built; 11 after the owner's review), plus `HarmEventData`. `ConsequenceData` gains `political_effects` and
  `harm`. `ConditionData` gains only `INTEL_TIER_IN` (the Roadmap's moved-from-M5 item); dialogue reads no
  other political state. The owner approved `INTEL_TIER_IN`, the 14 effect types and 11 condition types on
  2026-11-03 (§5). **Attribution rides on the `RECORD_ATTACK` effect** (victim, attribution, framed
  family, exposure), so operations and dialogue share one path; `OutcomeData` is unchanged.
- **F4, dawn order** (TDD §8.3), in a new `DawnProcessor` (`systems/operations/dawn_processor.gd`) that
  `NightCycle.run_dawn` delegates to, with explicit dependencies (headquarters, roster, factions, game state,
  registry, autosave):
  1. resolve the assignment; 2. the playable operation; then apply both outcomes (HQ changes, then their
  consequences, which queue political parts) — M9's step 7 work moves here, before politics;
  2b. `Factions.run_dawn`: apply the queue (effects, then harm), oldest first;
  3. attribution: attacks recorded on an **earlier** night are investigated (victim Intelligence + exposure ≥
  `Politics.TRACE_THRESHOLD` → the truth comes out: standing worsens one step); 4. the family turn; 5. recovery and crises;
  6. reputation levels and the Civilian Harm band (a rise records `civilian_harm_rose`), rumours;
  then the story consequences of fired events and the choice tags through GameState;
  6b. the roster's dawn (M10; after politics, so loyalty changes from harm count before the betrayal check);
  7. the report, the night advances, dusk, the autosave, `dawn_reported`.
- **F5, explicit dependencies:** `DawnProcessor` gets every manager it uses passed in. The scattered
  `WorldView.find_roster()` lookups are replaced by one `StoryContext` (`core/state/story_context.gd`:
  roster, factions) that `GameState` builds once per change and passes to `ConsequenceRunner`,
  `ConsequenceApplier` and `WorldView`; tests pass their own. Targeted: no other system is redesigned.
- **F6, determinism:** no randomness anywhere. **The family turn's tie-break is not a seeded random number**
  (GDD §12.4.5 proposed one) but: priority (high first), then the night it last fired (never first, then
  oldest), then id. Same state, same dawn; nothing to reroll (Q-21, the owner's "no hidden probability").
  **Decided by the owner, 2026-11-03.**
- **F7, attribution:** `adrian` → standing worsens one step now. `framed` → the victim's relation with the
  framed family worsens one step now, and the attack waits for investigation. `unknown` → waits. At a later
  dawn each waiting attack is checked once: Intelligence + exposure ≥ `Politics.TRACE_THRESHOLD` (6,
  `[PROPOSED]` tuning) → the truth comes out (standing worsens one step, a report line); otherwise it stays
  unsolved and is dropped. **Q-61, option B, decided by the owner on 2026-11-03:** exposure is alarms,
  witnesses and evidence (0–5), so more is easier to trace; Intelligence 5 still misses exposure 0, and
  Intelligence 0 never traces. Demo: careful frame 3 and sloppy frame 4 on Draven (Intelligence 2: hidden,
  traced), clean ambush 3 (hidden), Morvane head strike 3 (Intelligence 3, lowered to 2 for 2 nights by
  `fe_demo_morvane_contenders` on the strike's dawn: 5, unsolved). Exposure is capped at `Politics.EXPOSURE_MAX`
  (5); the applier and the lint refuse more. `worsened`: unaware → watchful →
  hostile → at war; courted → watchful; allied → courted; coerced stays (only authored effects break
  blackmail).
- **F8, assassination and recovery** (GDD §12.4.4 tables): ordinary members are `DISRUPT_ATTRIBUTE` (back after
  `nights`); `REMOVE_FIGURE` takes the figure's supports, Stability −1, vacancy for its delay (−1 night at
  Resources ≥ 4, +1 at Stability ≤ 1); the refill's type is the first that applies of less competent
  (Resources ≤ 1: supports come back one lower), more aggressive (standing hostile or at war, or the Butcher
  known), politically vulnerable (Stability ≤ 1, or the figure was compromised), like for like.
  `REMOVE_HEAD`: Stability −2, the succession crisis, normal events suspended (`during_succession` events
  still fire), 3 dawns, then a new head (generation + 1). Slow recovery every 3 dawns (Politics constants).
  **Attributes clamp to 0–5; no rule removes a family, its seat or its head slot (Q-46).**
- **F9, Civilian Harm and loyalty:** weight = severity × intent + circumstance (≥ 1); bands none / noticed (2)
  / feared (6) / infamous (12). A band rise records `civilian_harm_rose` through `GameState.record_choice`, so
  M10's loyalty rules apply it (new rule rows: `protects_humans` −10). Deliberate harm or leverage records
  `targeted_innocent` (hard line 2; `protects_humans` −15) and adds intent weight to the Butcher. A threat
  alone stays `threatened_innocent` and is never harm.
- **F10, presentation:** a "Map table" station at the HQ opens the politics screen: per family, its name,
  Adrian's tier in words, and `Factions.assessment(family)` phrases. Limited shows vague phrases only; reliable
  adds specific attributes, relations and crises; excellent adds the figure's vulnerability and likely
  reactions. The dawn report adds the political lines after the operations, before the roster lines.

## 3. Ownership (no overlaps)
| Agent | Owns |
|---|---|
| **A, foundation and integration** | `systems/factions/faction_manager.gd` (implements the lead's API), `factions_section.gd` (new: save shape and validation); `core/autoload/save_manager.gd`, `core/save/save_migrations.gd` (v6, `5 → 6`); `systems/operations/dawn_processor.gd` (new), `night_cycle.gd`, `dawn_report.gd` (`political_lines`); `core/autoload/game_state.gd`, `core/state/story_context.gd` (new), `world_view.gd`, `condition_evaluator.gd`, `consequence_applier.gd`, `consequence_runner.gd`, `systems/dialogue/story_bridge.gd`, the dialogue lint (`tests/m5/`); tests `tests/m11/foundation_*`, `save_*`, `dawn_*`, and the M5–M10 tests the version bump or the refactor breaks |
| **B, political rules (pure)** | `systems/factions/politics_state.gd` (implements), `political_effect_applier.gd`, `political_condition_evaluator.gd`, `attribution.gd`, `family_turn.gd`, `recovery.gd`, `crises.gd`, `reputation_rules.gd`, `civilian_harm_rules.gd`, `intel_assessment.gd`, `politics_dawn.gd` (new); tests `tests/m11/rules_*` |
| **C, content and lint** | `content/factions/` (politics content, families, the test figure, six events, rumours, phrases), new `content/operations/op_demo_*` for the figure's approaches, the framing and the head strike, `content/story/consequences` for them, the operation registry, `content/story/choice_tag_registry.tres` (the two tags), `content/roster/loyalty_rules.tres` (the two rows); `tests/m11/content_*` (the factions lint with planted problems) |
| **D, UI** | `world/components/map_table.gd` (new), `ui/hq/politics_screen.*` (new), `ui/hq/dawn_report.gd` (political lines), `ui/hq/hq_screen_clock.gd` (SCREENS), `ui/debug/debug_factions_section.gd` (new), `debug_menu.gd`, `core/main/main.tscn`, `tools/world/build_demo_hq.gd` and `hq.tscn`, `EventBus` (`politics_requested`); tests `tests/m11/ui_*` |
| **Lead** | Contracts (`systems/factions/politics.gd`, the data classes, `politics_state.gd` fields, `politics_dawn_input.gd`, `politics_report.gd`, `faction_manager.gd` API, the `ConsequenceData` and `ConditionData` appends, the autoload line), this plan, integration, docs |
| **QA (end)** | `tests/m11/qa_*`, `qa_restart/`, `balance_*`, the real-game scenarios, selective mutation in an isolated copy |

## 4. Record (lead, 2026-11-02)

**Verification** (risk-based policy): focused suites per agent during development; one full regression at the
end: 1,467 cases (`reports/m11_final3`), 1,465 passed; the two failures were the M8 arena QA's real-time waits during a host suspension (recorded durations of hours), and `tests/m8/qa_arena_test.gd` passes 8/8 rerun. An earlier run's M8 respawn timing failure (114 < 120 ms: the suite's first frame counted in its timer) was fixed by starting the death on a fresh frame, assertion unchanged, and passes in the full run; validator 531 checked, 0 failed; `check_ledgers --release` valid; restart tests
M8, M9, M10 and the new M11 pass.

**Real-game QA** (`tests/m11/qa_*`; injected keyboard and simulated gamepad; no physical controller), every
Roadmap "Done when" item PASS: the test lieutenant handled three ways (blackmail: compromised; ambush: vacant,
"does not know who struck it"; turning his soldiers: Draven–Sable better, Stability −1), three different
reports; the vacancy refilled after the predicted 4 dawns as the predicted type; the Morvane head strike's
succession resolving after 3 dawns (generation 2); the frame worsening Draven–Morvane and
`fe_demo_draven_retaliates` reacting; Diplomat and Ghost known at once, each with its rumour; a Civilian Harm
band rise reported in words and the demo recruit's loyalty 60 → 50 (still "steady", no number); the same
Draven state at limited, reliable and excellent showing vague, specific and detailed assessments, no digit on
the politics screen; the intel-gated response only at reliable or excellent; a political consequence queued
at night changing nothing until dawn; all of it through save and load; the two-process restart test.
Debug shortcuts: money for the Map room, reputation buttons for the rumour test, `StoryBridge.apply()` for the
queue test (no authored dialogue frames a family).

**Balance run** (`tests/m11/balance_run_test.gd`, pure, 60 nights × all-violent, all-political, mixed): the Q-46
invariants every night; no digit in any line; no family flatlined; recovery in the violent run (57 rises);
every succession 3 nights, generation + 1; refills per F8; the dawn order (a wrong-order rebuild differs on 56
nights); identical repeats; a save round trip at night 10 continuing identically. Observations (tuning, not
runaways): Draven starts and mostly stays isolated (GDD §12.4.2 literal); Draven ends at war in all three
scripted strategies (repeated sloppy frames are traced back).

**Selective mutation** (isolated copy `BaS M11 Mutants`, scratchpad `m11_mutants`, kept): 25 mutants, all
caught — the factions save section (four), the `5 → 6` migration (two), `DawnProcessor` order (two), the queue
applied early, attribution (three), the family turn's cap, per-family limit and tie-break, the replacement
order, clamps and the Q-46 invariant (three), harm weight, leverage, the band rise, tags recorded twice, the
intel window, the civil-war lift. Thin (one test each): the saved `harm_band` (only the balance round trip),
the dawn order (one scenario). Not mutated (policy): UI, content, getters.

**Independent review:** 0 critical, 3 warnings, 6 info. Fixed: W1 the inspectable lint ignored political effects
and harm; W2 a rule-placed civil war never lifted (now ends with the succession; decided by the owner, 2026-11-03); W3 a save naming retired
content ids failed to load (now dropped with a warning); paralysis from a single kill (`PARALYSIS_BLOWS` 3 → 4: four within two nights, decided by the owner,
2026-11-03);
the lint flags crisis effects that do nothing; the replacement lieutenant can be approached again
(`fe_demo_draven_names_lieutenant`); cleanups. Accepted: an event's `INTEL_TIER_IN` sees the tier from before the
queue; GameState queues on the autoload by path (tests only); hard-coded political report text.

**Lead decisions during the build:** crisis and recovery lines reach the report only at reliable or better on
that family (**decided by the owner, 2026-11-03**); Draven starts isolated (literal GDD; **decided by the owner,
2026-11-03:** monitor Draven's balance in future development; don't change its starting position without
evidence and a separate design decision); hard-coded political report text accepted for M11; the
`exposure` wording opened as **Q-61** (GDD §17), **decided by the owner on 2026-11-03: option B** (§2 F7).

**Known limitations:** `night_cycle.gd` ~508 lines (the M10 debt: only the dawn body moved); `factions_section.gd`
~490, `debug_menu.gd` ~377, the factions lint ~476; political report text in scripts; informants and double
agents are only state set by effects; standing transitions are not validated (`SET_STANDING` sets any value);
the replacement figure reuses the original's vulnerability text; the war resolver and war modifiers are not
built; the new condition and effect types (14 political effects, 13 political conditions, `INTEL_TIER_IN`) are
lead decisions under the M11 authorization, listed for the owner's confirmation (CLAUDE.md asks for approval of
new types): approved by the owner on 2026-11-03, with two conditions removed (§5).

## 5. Closure (owner, 2026-11-03)
- **Decided by the owner:** Q-61 option B (traced when victim Intelligence + exposure >= 6; exposure 0–5;
  threshold 6; the sloppy frame 1 -> 4, other demo outcomes unchanged; boundary tests kept); the six lead
  decisions (fixed tie-break, notoriety in Headquarters, crisis and succession lines at reliable or better,
  Draven starts isolated and is monitored, paralysis at four blows in two nights, a rule-placed civil war ends
  with the succession); the revised milestone sequence (Roadmap "Current sequence").
- **API approved:** `INTEL_TIER_IN`; all 14 political effect types; 11 political condition types.
  **Removed:** `ATTRIBUTE_AT_MOST` (the two demo events now use a negated `ATTRIBUTE_AT_LEAST` 2) and
  `NIGHT_AT_LEAST`; their tests moved to the remaining types, the lint covers a negated `ATTRIBUTE_AT_LEAST`.
- **Final verification:** all of `tests/m11` (130 cases, including real-game QA and the 60-night balance run,
  whose figures are unchanged) pass; validator 531 checked, 0 failed; the M11 restart test passed after Q-61.
  The milestone's full regression (§4) stands; the closure changes touched only M11 files.
- **M11 is complete and accepted.** Not committed. Next authorized milestone: M12, audio and sound design
  foundation (not started).

