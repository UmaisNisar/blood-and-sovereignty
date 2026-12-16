# NPCs and routines
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code).
Sources: [TDD §9 "NPC architecture"](../TECHNICAL_DESIGN_DOCUMENT.md#9-npc-architecture), ["The UX redesign (M14)"](../TECHNICAL_DESIGN_DOCUMENT.md#the-ux-redesign-m14);
[GDD §4.1](../GAME_DESIGN_DOCUMENT.md#41-the-town-vision-owner-m14-addendum-4-2026-11-11) (townsfolk with routines);
[GDD §18](../GAME_DESIGN_DOCUMENT.md#18-decision-log) (addendum 4 row); [NB §3A](../NARRATIVE_BIBLE.md#3a-the-people-of-the-slice-m14-addendum-4-h2-all-proposed);
[AB §5.4](../ART_BIBLE.md#54-character-identity-proposed-m14-plan-4d-h2); M14 plan E6, §4B F5, §4D H1–H4, H7.
Decisions: Q-ids in the [decision register](../decisions/README.md); [ADR-0005](../decisions/ADR-0005-components-over-managers.md).

## Purpose
Makes the town's people present and believable: they appear and leave by story state on screen, keep light
routines, react to what they could perceive, and are talked to through their hook.

## Player-facing behaviour (as implemented now)
- **Talking:** `interact` on an NPC opens its conversation; the NPC stops and turns to Adrian. See
  [dialogue-and-conversation-state.md](dialogue-and-conversation-state.md).
- **Presence by story state:** one location serves every chapter; a character is shown or absent by the story's
  flags, quests and recruit states. An absent character is hidden, not solid and can't be used.
- **Nobody vanishes in view** (H1, E6):
  - a character the story moves on while Adrian is there waits for the conversation to close, walks to the right
    exit, the door opens for them, they fade in the doorway (0.5 s) and the door closes. Hanne at the HQ and Ida
    leave this way;
  - staged exits: the captives leave the hold one at a time through the canal hatch (Bram last); the Factor walks
    to his back stair when deceived; his killing is a fade to black;
  - arriving in view works in reverse (in at the door, then a walk to their place);
  - on entering a location with the story already moved on, the change is instant.
- **Routines** (H4): a loop of authored stops, with a wait (default 4 s), a facing and an optional gesture at each.
  An NPC pauses while talking (and 1.5 s after), and stops and turns to Adrian when he comes within 40 px. Hanne
  (HQ), the quay's lamplighter, fishwife and two off-shift dockhands, and the Factor have routines. Deterministic.
- **Witnesses** (H4): the quay's townsfolk, Hanne and Bram on the quay, and Ida in the hold perceive a blow landing
  within 160 px with a clear line of sight, and a defeated body in view within 128 px. They startle, step 12 px back,
  stare for 4 s, then return to where they stood. Nobody flees out of sight. Bram in the hold is a plain figure: he
  records what he perceived (his line at the grate reads it) but plays no reaction.
- **Gestures and startles:** one-shot `gesture_<facing>` and `startle_<facing>` animations where drawn; otherwise
  the figure hops a few whole pixels so the beat still reads.
- **The Factor's entrance** (H7): walking into his office holds Adrian for a short beat (at least 0.6 s), the
  Factor turns and gestures, and the conversation `factor_entrance` opens. It fires once per story state (it never
  replays after the content sets `flag_slice_factor_met`; a load from before the scene allows it again).
- **Townsfolk** have a line or two each and can never be fed on. After the captives are freed, two freed dockhands
  stand at the Anchor's door (figures, no dialogue).
- **Voices and reactions** (M14 §4G, F2): each person reacts to what they witnessed in their own way, and no two
  share a line. Hanne tells Adrian to stand out of her lamp, Pell won't hear who he is, Marta has seen worse at a
  wedding, and the tired dockhand denies it. Profiles:
  [NB §3A voice profiles](../NARRATIVE_BIBLE.md#3a-the-people-of-the-slice-m14-addendum-4-h2-all-proposed). Hanne
  remembers the stove scene and a threat at the grate after the rescue. Bram at the grate hears that she is waiting.
  Her hatch directions shorten on a later visit.

## Rules and constraints
- Lines are authored and conditional, never random; a light coherent system, not a city simulation (owner, H3–H4;
  GDD §4.1, §12.8).
- Grounded in what each person could know: never omniscient (H4).
- A witness flag is set only when it is in the flag registry, so no line reads unregistered state (`npc_witness.gd`).
- No civilian feeding; townsfolk have no Feedable (M14 plan §4B F5).
- All slice characters added in M14 are `[PROPOSED]` canon (NB §3A).

## Implementation
- `actors/npcs/npc.gd` (`Npc`, `npc.tscn`: layer 3 `npc`; `walk_route`, `play_action`), `actors/npcs/*_frames.tres`,
  `actors/common/actor_frames.gd`.
- `world/components/presence_condition.gd` (`leave_path`, `arrive_path`, `exit_door`), `story_exit.gd` (WALK and
  FADE), `npc_routine.gd`, `npc_witness.gd`, `npc_entrance_trigger.gd`, `npc_hook.gd`, `npc_talk_memory.gd`,
  `door.gd` (`open_for_npc`, `close_for_npc`).
- Content: `content/characters/` (`CharacterData`), `content/story/flag_registry.tres` (`flag_seen_fight_*`,
  `flag_seen_body_*`).
- Placement: `tools/world/build_slice.gd` (`presence_on_foot`, `routine`, `witness`, `entrance`, `story_exit`),
  `build_slice_docks.gd`, `build_slice_warehouse.gd`, `build_demo_hq.gd`.
- Signals: `EventBus.npc_talk_requested`, `hit_landed`; `NpcHook.talk_started`, `talk_ended`.

## Dependencies and interactions
[dialogue-and-conversation-state.md](dialogue-and-conversation-state.md), [enemies-and-perception.md](enemies-and-perception.md)
(bodies), [exploration-and-the-town.md](exploration-and-the-town.md) (doors), [enhanced-senses.md](enhanced-senses.md)
(characters outlined; hidden NPCs excluded), [recruitment-and-loyalty.md](recruitment-and-loyalty.md) (recruit states
gate presence).

## Status
- PresenceCondition: **Verified** in M5 (owner accepted 2026-11-02; RM M5, 337/337 tests).
- StoryExit (M14 E6, F8): Implemented; QA pass 2 recorded (M14 plan §5).
- Leaving and arriving on foot, doors, routines, witnesses, gestures, the entrance scene (addendum 4, H1, H3, H4,
  H7): **Verified** (M14 plan §5, "Record: addendum 4 built, reviewed and verified", 2026-11-11: `qa4_living_test` 11/11, full regression 2,202 cases); `living_*`,
  `qa4_memory_load_test`. Not owner accepted (M14 in progress).

## Known limitations
- The Factor's back-stair door doesn't open for him: StoryExit has no door (`build_slice_warehouse.gd` comment; ISS-030).
- Both off-shift dockhands share one character id, so they share one talk count and one set of witness flags
  (ISS-028).
- The slice characters are `[PROPOSED]` and await the owner's review (ISS-039).
- `story_exit.gd` says "Adrian walks at about 90" (he walks at 56) and `npc.gd` still says no NPC art is approved
  and "only IDLE in M5" (comment drift; in the D2 intake).
- NPC routes are authored clear of furniture; there is no pathfinding.

## Tests
- `tests/m5/world_npc_test.gd`, `world_presence_condition_test.gd`, `qa_npc_content_test.gd`;
  `tests/m7/integration_presence_test.gd`.
- `tests/m14/world_story_exit_test.gd`, `living_presence_test.gd` (on foot, doors), `living_routes_test.gd`
  (routes clear of walls), `living_reactions_test.gd` (witnesses), `living_entrance_test.gd` (H7),
  `qa_characters_test.gd`, `qa4_living_test.gd`, `world2_population_test.gd`, `identity_frames_test.gd`.

## Planned or proposed
- Townsfolk with routines across a larger town and its central square (GDD §4.1, `[PROPOSED]`; M15–M17).
- Hearsay: what an NPC has heard about, authored on existing story flags (M14 plan §4D); only where N wrote it (the
  slice's quay people have it since addendum 4; F2's §4G pass kept it and added no new hearsay state).
- NPC WANDER and PATROL behaviours (TDD §9) are not built; routines replace them for now.

## History
- M5: greybox NPCs and PresenceCondition (instant). M13: sprite frames. M14 E6: StoryExit (R10, QA B3). Addendum 4:
  on-foot presence, routines, witnesses, gestures, the entrance scene. §4G (F2): the townsfolk's voice pass (lines
  only; no code change to `npc_talk_memory.gd`, `npc_witness.gd` or `npc_hook.gd`).
