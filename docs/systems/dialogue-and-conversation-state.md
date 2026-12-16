# Dialogue and conversation state
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [GDD §8A](../GAME_DESIGN_DOCUMENT.md#8a-player-driven-dialogue-and-branching-quests) (8A.2 voice and
approaches, 8A.4 branch, converge, remember); [TDD §8.1](../TECHNICAL_DESIGN_DOCUMENT.md#81-dialogue-decided-dialogue-manager-v410-adopted-after-the-m5-spike),
[§8.4](../TECHNICAL_DESIGN_DOCUMENT.md#84-player-driven-dialogue-and-quests-proposed-the-dialogue-foundation-built-in-m5),
["Dialogue box"](../TECHNICAL_DESIGN_DOCUMENT.md#dialogue-box); [NB §8 character writing](../NARRATIVE_BIBLE.md#8-character-writing-guidelines),
[NB §3A](../NARRATIVE_BIBLE.md#3a-the-people-of-the-slice-m14-addendum-4-h2-all-proposed); [AB §5.3 portraits](../ART_BIBLE.md#53-portraits-proposed);
`docs/templates/DIALOGUE_DESIGN_TEMPLATE.md`; Q-10, Q-17, Q-51, Q-53; M14 plan §4C G11, §4D H3, contracts, §4G (F2;
[OB-2026-11-11 gameplay fun](../owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md) §4 "Dialogue and character reactions").
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0008](../decisions/ADR-0008-dialogue-manager-behind-story-bridge.md), [ADR-0010](../decisions/ADR-0010-consent-only-through-recruitment-flow.md).

## Purpose
Authored, branching conversations in Adrian's voice that read and change story state only through one narrow
bridge, remember what happened, and make irreversible choices deliberate.

## Player-facing behaviour (as implemented now)
- **The box:** a fixed 608×113 box at the bottom of the screen with the speaker's name, a 64×64 portrait (hidden
  when the speaker has none), the line typed out, then the responses. Up and down move one response per press and
  never wrap; `interact` chooses. Adrian is blocked (and invulnerable) while it is open.
- **Choices state Adrian's intent** in the line itself (dismissal, agreement, refusal, threat, negotiation,
  commitment); no approach labels are shown. Responses whose conditions fail are hidden, not greyed.
- **Clarification beats** (G11, content): before the slice's irreversible choices (Bram's threat; Ida's dismissal;
  the Factor's blackmail, lie and killing; the watch box if Adrian promised Ida) the other person names the price
  and Adrian can commit or step back. The step-back answer is listed first, and stepping back records nothing.
  Small choices get no warning. No confirmation pop-ups.
- **Memory** (H3): lines can depend on how many conversations Adrian has finished with someone
  (`story.talks_with`) and whether the last ended under 20 s ago (`story.talked_recently`), so a first meeting
  differs from later talks and a pestered character can say so. The count is saved; "recently" is not (false after
  a load or New Game).
- **Witnessing** (H4): lines can read `flag_seen_fight_<id>` and `flag_seen_body_<id>` ([npcs-and-routines.md](npcs-and-routines.md)).
- **Expressions** (H3 contract): a line tagged `[#face=<name>]` shows that expression portrait (neutral, warm,
  angry, afraid, sly, grim, startled), else the base portrait.
- In the slice's dialogue files: 74 `#face` tags, 22 memory conditions and 12 witness conditions (non-comment lines,
  grep, 2026-11-11, after the §4G pass). The demo files use none.
- **Voices** (M14 §4G, F2): every slice speaker follows a written voice profile
  ([NB §3A "As built (M14 §4G, F2): voice profiles"](../NARRATIVE_BIBLE.md#3a-the-people-of-the-slice-m14-addendum-4-h2-all-proposed)).
  For example, the Factor never uses a contraction, Bram counts instead of describing, and Ida keeps entries. No dash
  or ellipsis pauses, no "Something about…" openers, and no two speakers share a line. Repeat visits shorten, and
  a third visit to the Factor without a decision makes him curt.
- **Foreshadowing in the clarification beats** (§4G): before blackmail, the Factor says the quay will pay for his loss
  (the dawn's squeeze). Before a killing after a loud gate, he says his house won't have far to look (the loud outcome
  names Adrian).

## Rules and constraints
- Dialogue reaches game state only through `story`, a `StoryBridge`; the lint rejects any other call and a runtime
  member-access filter blocks it ([TDD §8.4.4](../TECHNICAL_DESIGN_DOCUMENT.md#844-the-dialogue-runner-addon-or-in-house)).
- The one write is `story.apply(<csq_id>)`, through `GameState.apply_consequence`.
- Nothing in dialogue recruits, records consent or turns anyone; only the recruitment flow does (Q-10, Q-53).
- Loyalty is read as bands, never numbers (Q-17); politics only as intelligence tiers (Q-51).
- Lines are authored and conditional, never random; essential information also goes to the journal (H3).
- Canon, consent and relationship rules are unchanged by G11 (M14 plan §4C).

## Implementation
- Runner: Dialogue Manager v4.1.0 (`addons/dialogue_manager/`, autoload `DialogueManager`).
- `systems/dialogue/dialogue_session.gd` (`DialogueSession`: steps, `#approach` and `#face` tags, the member-access
  guard), `dialogue_step.gd`, `dialogue_response_view.gd`, `story_bridge.gd` (13 methods: `has_flag`, `attitude_is`,
  `has_choice`, `apply`, `has_item`, `quest_status_is`, `quest_approach_is`, `quest_outcome_is`, `recruit_state_is`,
  `loyalty_band_is`, `intel_tier_is`, `talks_with`, `talked_recently`).
- `world/components/npc_talk_memory.gd` (`NpcTalkMemory`: counter `talks_<character id>` in StoryState; 20 s
  recency, static), `npc_hook.gd` (`counts_as_talk`).
- `core/content/character_data.gd` (`EXPRESSIONS`, `portrait_for`); `content/characters/`, `assets/portraits/`.
- `ui/dialogue/dialogue_box.gd`, `dialogue_box.tscn`.
- Content: `content/dialogue/slice_docks.dialogue`, `slice_hq.dialogue`, `slice_warehouse.dialogue`,
  `demo_yard.dialogue`, `demo_recruit.dialogue`; design notes in `docs/quests/dlg_*.md`.
- Signals: `EventBus.npc_talk_requested`, `dialogue_started`, `dialogue_ended`.

## Dependencies and interactions
[quests-and-objectives.md](quests-and-objectives.md), [npcs-and-routines.md](npcs-and-routines.md),
[pocket-items.md](pocket-items.md), [recruitment-and-loyalty.md](recruitment-and-loyalty.md),
[family-simulation.md](family-simulation.md), [save-and-load.md](save-and-load.md) (counters and flags save with
the story).

## Status
- Runner, session, bridge and lint: **Verified** in M5 (owner accepted 2026-11-02; RM M5, 337/337 tests); the M7,
  M10 and M11 bridge methods with those milestones (each owner accepted).
- G11 intent and clarification beats (addendum 3): **Verified** (M14 plan §5, addendum 3 final QA recorded 2026-11-11: the 12 acceptance points in `qa3_*`, full regression 2,202 cases); `story_intent_test`, `qa3_world`.
- Memory, witness lines, `#face` (addendum 4, H3–H4): **Verified** (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11: `qa4_living_test` 11/11, full regression 2,202 cases);
  `story_memory_test`, `qa4_memory_load_test`, `identity_*`. Not owner accepted (M14 in progress).
- The §4G voice pass (F2): **Implemented**, with its focused suites passing (`fun_f2_voice_test` 11/11, plus the
  dialogue, story and QA suites listed under Tests). The lead's integration regression is not recorded yet. Not
  owner accepted.

## Known limitations
- Dialogue Manager v4.1.0 prints leak noise on `--import`; workaround in place, re-spike v4.2.x (ISS-070). Its
  update check is set per machine (ISS-071).
- CLAUDE.md and TDD §8.1 state older bridge-method counts; the code has 13 (ISS-007).
- The letter at the HQ desk is read through dialogue, not the document page (accepted exception; ISS-038).
- Expression portraits: drawn for some characters only; the counts disagree (ISS-026, ISS-027).
- The two off-shift dockhands share one character id, so they share one memory count (ISS-028).

## Tests
- `tests/m5/dialogue_bridge_test.gd`, `dialogue_conversation_test.gd`, `dialogue_guard_test.gd`, `dialogue_lint_test.gd`,
  `ui_dialogue_box_test.gd`; `tests/m7/integration_dialogue_test.gd`; `tests/m10/vocab_consent_guard_test.gd`.
- `tests/m14/story_intent_test.gd` (G11), `qa3_world_test.gd` (stepping back records nothing), `story_memory_test.gd`,
  `living_memory_test.gd`, `qa4_memory_load_test.gd`, `identity_expressions_test.gd`, `content_voice_test.gd`.
- `tests/m14/fun_f2_voice_test.gd` (§4G covers the voice rules: the Factor's contractions, pauses and stock openers,
  shared lines. It also covers the added memory, impatience and foreshadowing lines).

## Planned or proposed
- Seraphina's relationship states and conditions (GDD §7A.3; TDD §10): designed, not built.
- Hearsay lines on existing flags, wherever N has not yet written them.

## History
- M5: runner spike and adoption; four bridge methods. M7: items and quests. M10: recruits. M11: intelligence tiers.
  M14: G11 intent rewrite (Ida, the Factor, every major slice choice); addendum 4 memory, witnesses, expressions;
  §4G voice pass (F2): voice profiles, cuts to the AI-sounding tells, and memory, impatience and foreshadowing on
  existing state.
