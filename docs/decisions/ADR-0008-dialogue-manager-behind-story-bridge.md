# ADR-0008: Dialogue Manager v4.1.0 behind the StoryBridge

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0008 |
| Date | 2026-11-02 (adopted, M5 plan D1); proposed 2026-11-01 |
| Status | Accepted |
| Provenance | Claude decided (delegated), under the spike procedure in TDD §8.1 and Roadmap M5, which the TDD and the plan call owner-approved |
| Supersedes | – |
| Superseded by | – |
| Affected systems | Dialogue and conversation state, quests, recruitment (consent), content pipeline |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
Player-driven dialogue is a core requirement (GDD §8A). Writing volume is the largest content cost, and a dialogue
system is a known time sink. Dialogue must not reach game state except through the closed condition and effect lists
(Q-53).

## Decision
- Adopt **Dialogue Manager v4.1.0** (Nathan Hoad, MIT; `addons/dialogue_manager/`, SHA-256 verified) **for lines and
  flow only**.
- Dialogue reaches game state **only through `StoryBridge`** (`systems/dialogue/story_bridge.gd`).
  `DialogueSession` (`systems/dialogue/dialogue_session.gd`) installs `DialogueManager.validate_member_access` so
  only the bridge's methods are callable at run time, and the dialogue lint rejects anything else statically.
  A denied call is reported and does nothing.
- The bridge started with four methods in M5; later milestones added methods. The current list: the dialogue system
  sheet and CLAUDE.md "Code rules".
- Never use the addon's self-update; turn its update check off per machine; re-spike at v4.2.x once it is at least
  two weeks old.

## Rationale
"Writing volume is the largest content cost, and plain-text dialogue is far quicker to write, review and diff than
nested `.tres`; the in-house runner would cost the most writing time … Safety comes from our side: the bridge, the
run-time filter and the lint" (TDD §13). Its unrestricted expressions would otherwise bypass the closed lists.

## Alternatives considered
From TDD §8.1: **Dialogic 2** (heavier; brings its own character and portrait system, which overlaps ours) and a
**custom system on Resources or JSON** (no dependency, but "weeks of work before any writing"; it stayed the
fallback if the spike failed).

## Consequences and trade-offs
- An external dependency, pinned and verified; known issues: editor leak noise on `--import`, a reference cycle with
  a `_unlink()` workaround (TDD §13; issue register).
- After editing a `.dialogue` file, run `--import`.
- Adding a bridge method widens what dialogue can do; it must stay within the approved condition and effect lists.

## Evidence
- [TDD §8.1](../TECHNICAL_DESIGN_DOCUMENT.md#81-dialogue-decided-dialogue-manager-v410-adopted-after-the-m5-spike); TDD §8.4.4; TDD §13 (2026-11-02 rows "M5 D1", "dialogue restricted to the bridge"; 2026-11-01 "Dialogue Manager kept as the first choice")
- `.claude/plans/m5-dialogue-spike.md`; `.claude/plans/m5-dialogue-and-game-state.md`
- `tests/m5/` (dialogue lint)
