# M10: Recruitment and loyalty

Status: **complete, accepted by the owner on 2026-11-02** after the closure fixes in §5. Not committed. Testing follows CLAUDE.md "Testing policy"
(risk-based).

## 1. Scope (Roadmap M10)
- **Includes:**
  - `Roster` with recruit states and loyalty bands;
  - loyalty rules from tagged choices (pure, tested), with violent and manipulative tags;
  - turning with cost, recovery nights and **informed consent** (no code path turns an unwilling character);
  - the HQ roster panel;
  - the **design** of Seraphina's relationship state (Ruptured, the violation record; GDD §7A.3);
  - the recruit-state and loyalty-band conditions and the recruit-state effects (met, candidate, refused),
    with table tests and `StoryBridge` methods (moved from M5);
  - choice tags recorded by dialogue feed the loyalty rules;
  - consent recorded only by the recruitment flow (lint and test prove no dialogue or consequence can).
- **Done when:**
  - one test recruit can be met, recruited, turned and assigned to an operation;
  - two choices with different tags (one a manipulation tag) change loyalty in opposite directions;
  - a tag recorded by a dialogue response changes loyalty;
  - a recruit without informed consent cannot be turned by any in-game action;
  - all of it survives save and load.
- **Decided rules:**
  - Q-09: turning is not guaranteed; a failed turning leaves the candidate human, alive, never turnable
    again; transition takes several nights.
  - Q-10/Q-53: consent only through the recruitment flow.
  - Q-16: no recruit death in M10.
  - Q-17: loyalty shown only as bands.
  - Q-21: no random results.
  - Q-60: only defectors betray, only through authored conditions; low loyalty alone never causes it;
    warning signs first; never kills; return only by authored storyline.
- **Not in M10:**
  - a demo betrayal scene or a demo defector (Q-60 says no);
  - recruits leaving through low loyalty (proposed, not in scope);
  - personal storylines;
  - the Infirmary;
  - building Seraphina's state (M15);
  - families (M11).

## 2. Decisions (lead)
- **E1, kinds:** `RecruitData.Kind` HUMAN (can be turned, or stays a human ally) or DEFECTOR (already a
  vampire). Only DEFECTOR can betray.
- **E2, states:** `RecruitState` (contract): unknown, met, candidate, refused, recruited, transitioning,
  active, lost (left or betrayed). Human allies and defectors stay `recruited`; turned recruits end `active`.
  Nothing sets dead.
- **E3, loyalty:** 0–100, starts at `start_loyalty`. Bands wavering < 34 ≤ steady < 67 ≤ devoted. Shown
  only as bands.
- **E4, loyalty rules:**
  - `LoyaltyRules` (pure) reads the content table `content/roster/loyalty_rules.tres` (value, tag, change).
  - `GameState` gains `signal choice_recorded(tag, source)`, sent for every recorded choice (dialogue,
    consequences, debug). `Roster` applies the table to every recruit from met to active.
  - Clamped to 0–100.
- **E5, informed consent (fixed point):**
  - `RecruitmentFlow` (`systems/roster/recruitment_flow.gd`) is the only code that recruits, records consent
    or turns.
  - It must first show the disclosure (the established "the hunger, the sunlight, the risk, the war they are
    joining", plus Q-09's failed-turning outcome and the recruit's `turning_risk_text`).
  - The candidate agrees only if their authored `consent_conditions` hold.
  - Only then does the flow make the `ConsentRecord` that `Roster.record_consent` requires.
  - No story effect, bridge method, dialogue file or consequence can record consent; the lint and a test
    prove it.
- **E6, turning:**
  - Needs: a HUMAN, `recruited`, `can_be_turned`, consent recorded, never failed before, dusk, at the HQ,
    and the Headquarters Blood reserve ≥ `TURNING_COST` (30). The cost is paid either way.
  - The result is **authored**: any `turning_fails_if` condition met → it fails. **No randomness**
    (Q-21), and the risk text is shown before the player confirms.
  - Success → `transitioning` for 3 dawns → `active`. Failure → still `recruited`, alive, never turnable.
  - This reading of "not guaranteed" without randomness is a lead design proposal.
- **E7, betrayal (Q-60):**
  - `BetrayalRules` (pure): at dawn, a DEFECTOR in recruited or active whose `betrayal_conditions` all hold
    → lost / betrayed, and its `betrayal_consequence` is applied.
  - The content lint requires every defector's conditions to include a `LOYALTY_BAND_IN` wavering (the
    visible warning) plus at least one other condition, and requires that no HUMAN has any.
  - No return rule in code.
- **E8, assignments:**
  - The plan gains an assignee: "your contacts" (M9's demo stand-in, still available) or one assignable
    recruit.
  - The resolver uses the recruit's `rating` and loyalty band.
  - Transitioning recruits can't be assigned.
- **E9, dawn order:** after M9's steps 1, 2 and 7, `Roster.run_dawn()` (transitions, then betrayal) runs
  before the autosave; its lines join the dawn report.
- **E10, saves version 5:**
  - The `roster` section, plus `night_cycle.plan.assignee`.
  - The 4 → 5 migration writes literals: `roster {}` and `assignee ""`.
  - Tested against the genuine version-4 saves captured from the unchanged M9 build
    (`tests/m10/fixtures/m9_genuine_*`).
- **E11, vocabulary:**
  - `ConditionData` gets `RECRUIT_STATE_IN` and `LOYALTY_BAND_IN`.
  - `StoryEffectData` gets `SET_RECRUIT_STATE` (met, candidate, refused only).
  - `WorldView` reads the Roster.
  - `StoryBridge` gets `recruit_state_is` and `loyalty_band_is`.
  - The dialogue lint allows them and still forbids consent.
- **E12, demo content (non-canon, greybox):**
  - One demo HUMAN recruit (`recruit_demo_recruit`, `char_demo_recruit`) who can be turned, at the HQ.
  - A short conversation that meets them, makes them a candidate, and offers two tagged choices:
    `broke_deal` (a manipulation tag, GDD §12.7 "breaking deals") lowers loyalty for their `honesty` value,
    and `kept_word` raises it.
  - The existing `threatened_innocent` lowers loyalty for `protects_humans`.
  - No defector in content.
- **E13, Seraphina's relationship state: design only** (written into TDD §10 by the documentation pass):
  - plain saved data outside the Roster;
  - the GDD §7A.3 states;
  - a violation record (line, severity, context tags, who was hurt, amends done);
  - transitions only at authored beats, reading the same choice tags;
  - the deferred Q-53 condition becomes one `RELATIONSHIP_IN` type, built with her state (M15). Nothing is
    coded in M10.

## 3. Ownership
| Agent | Owns |
|---|---|
| **D1, Roster core and saves** | `systems/roster/roster_manager.gd` (implements), `loyalty_rules.gd`, `turning_rules.gd`, `betrayal_rules.gd`, `recruitment_flow.gd`, `roster_section.gd` (new); `core/autoload/game_state.gd` (`choice_recorded`, `reset()`); `core/autoload/save_manager.gd`, `core/save/save_migrations.gd` (v5); `systems/operations/night_cycle.gd`, `night_cycle_section.gd`, `dawn_resolution.gd` (assignee, dawn step); tests `tests/m10/roster_*`, `save_*`, `night_*` and the M6–M9 tests that assume version 4 |
| **D2, vocabulary and content** | `core/state/` (evaluator, world view, applier, runner, the two enums already appended by the lead), `systems/dialogue/story_bridge.gd`, the dialogue lint (`tests/m5/dialogue_lint_test.gd` and helpers); content: `content/characters/char_demo_recruit.tres`, `content/roster/` (registry, the recruit, `loyalty_rules.tres`), `content/story/choice_tag_registry.tres`, consequences, a new `content/dialogue/demo_recruit.dialogue`, the HQ builder (`tools/world/build_demo_hq.gd`: the recruit NPC and a roster station); tests `tests/m10/vocab_*`, `content_*` (including the recruit lint) |
| **D3, UI** | `ui/hq/roster_panel.*`, `ui/hq/recruitment_flow_screen.*` (new), the board's assignee choice (`ui/hq/operations_board.*`), the dawn report's roster lines, `ui/debug/debug_roster_section.gd` + `debug_menu.gd`, `core/main/main.tscn`, `world/components/roster_station.gd` (new); tests `tests/m10/ui_*` |
| **Lead** | Contracts (above), the plan, integration, docs |
| **QA (end)** | `tests/m10/qa_*`, `qa_restart/`, a small selective mutation set in an isolated copy |

## 4. Record (lead, 2026-11-02)

**Verification** (risk-based policy): one full regression at the end, the validator, `check_ledgers --release`,
the M6–M10 restart tests (final numbers in the handoff). Focused suites were run during development.

**Real-game QA** (`tests/m10/qa_*`; injected keyboard and simulated gamepad; no physical controller):
- **The loop:** the demo recruit is met and made a candidate in the HQ dialogue, recruited through the panel,
  and turned through the flow (disclosure, ask, agree; reserve 30 → 0). It recovers over 3 dawns to active,
  is assigned on the board (Uncertain → Favourable), and the dawn report shows the result.
- **Loyalty:** `kept_word` +10 and `broke_deal` −15 (the manipulation tag) move it in opposite directions;
  the yard's `threatened_innocent` −10.
- **Consent refusals:** "Not now", then reopening; an agreement followed by "Not now" still needs the ask
  again; a wavering recruit declines and consent is withdrawn; not at dusk; short of Blood. "Not at the HQ"
  can't be reached in play.
- **The two-process restart test** passes (version 5, both roster entries with `warned`, both plans; a loaded
  consent still opens on the disclosure).
- **No loyalty number** appears on any release screen.

**Selective mutation** (isolated copy `BaS M10 Mutants`, kept):
- **Scope:** 17 mutants, all caught, chosen for the highest-risk new logic (consent, turning, betrayal, the
  roster save section, the 4 → 5 migration, Blood accounting).
- **Not mutated (policy):** UI presentation, content, getters.

**Independent review:** 0 critical, 3 warnings, 6 info.
- **Fixed:**
  - W1: the debug menu can't make transitioning or active from a stale consent.
  - W2: a defector's betrayal needs a non-negated authored condition beyond its own state or band.
  - W3 (lead decision): a defector betrays only after being wavering at an earlier dawn (saved `warned`).
  - Info: the planned assignee clears when the recruit can't go; an unknown recruit has no band;
    PresenceCondition follows `Roster.changed`.
- **Lead decisions:** consent must be current (re-ask every time; a decline withdraws it).

**Known limitations:**
- `roster_manager.gd` ~570 and `night_cycle.gd` ~520 lines (over the ~300 guideline).
- `WorldView` and `ConsequenceRunner` look up the Roster autoload when not given one.
- `choice_recorded` fires after the quest fail checks (no content depends on it).
- Not exercised in the real game: a failed turning and betrayal (no defector content, by Q-60's
  no-demo-scene rule); both are unit-tested.
- Seraphina's state is design only (TDD §10).

## 5. Closure (owner accepted, 2026-11-02)
- **Fix 1, known turning failure:** when a `turning_fails_if` condition already holds, `disclosure()` shows
  `DISCLOSURE_KNOWN_FAILURE` ("As things stand, this turning will fail...") instead of "not certain". The
  disclosure → ask → turn order and the authored result are unchanged; no randomness.
- **Fix 2, the report names the actor:** an assignment's report text uses `{who}` (`DawnReport.WHO`),
  filled by the dawn report screen from `DawnReport.assignee_name` (the recruit's name, or "Your contacts").
  The three demo assignments (restock, watch the quay, copy the ledger) use it, and their briefings say
  "Whoever goes". The operation lint rejects "your contacts" in an assignment's report text and `{who}` in a
  playable operation's.
- **Verification (focused, per the testing policy):** the validator; `tests/m9` and `tests/m10` (302 cases);
  the real-game QA loop, which now asserts the dawn report credits the demo recruit by name. New tests: the
  known-failure disclosure (`roster_consent_test`), the report placeholder (`ui_dawn_and_debug_roster_test`,
  `night_assignee_test`), the lint rule (`content_operation_lint_test`). Each fails without its fix (it
  asserts a constant, field, rule or line that did not exist before). No full regression: the changes are
  confined to the disclosure line, one report field and the demo operations' text.
- **Technical debt carried forward** (owner): the script sizes, the direct `Roster` autoload coupling, the
  missing real-game failed-turning and betrayal scenarios. Reassess only when those systems are next modified.
