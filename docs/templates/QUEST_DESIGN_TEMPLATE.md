# Quest-design template

**Status.** The 17 fields are the owner's requirement (GDD §8A, B-5, 2026-11-01) `[ESTABLISHED]`. The
guidance under each field is `[PROPOSED]`.

**Use it for:**
- every main-story quest, including playable story operations (templates T1–T4, GDD §12.2), recruits'
  personal missions and Seraphina's personal quest;
- side quests too, but only once the main story plays end to end (B-10, Roadmap M18A).

Write the note **before** any level, dialogue or data work. Each important conversation it lists gets a
note in the [dialogue-design template](DIALOGUE_DESIGN_TEMPLATE.md). A filled-in example is in
[EXAMPLE_DRAVEN_WAREHOUSE.md](EXAMPLE_DRAVEN_WAREHOUSE.md).

`[PROPOSED]` Real notes go in `docs/quests/<quest_id>.md`. M7 created the folder for its non-canon demo
quest (`quest_demo_broken_seal.md`, with its dialogue note `dlg_demo_ferryman_letter.md` beside it).

## Rules before you start

- **Purpose and objective first, then approaches.** Never write the linear version and add choices
  afterwards (B-5).
- **Motive before choice** (owner, M14 addendum 3, G7). Before the player plans or commits to a mission, a natural
  story beat (a conversation, a letter, evidence, or a mix; never an explanatory panel) says who brought the
  information, why the place matters, what is believed to happen there, why Adrian acts, what he hopes to gain and
  what is still uncertain. Planning comes after it, gated by a flag.
- **Canon.** The [Narrative Bible](../NARRATIVE_BIBLE.md) is the source of truth.
  - Anything new is tagged `[PROPOSED]`.
  - Never settle an open question (GDD §17) inside a quest.
- **Level 2 approaches.** Where practical, offer two or three, and make each one play differently (B-6).
  - Not every quest needs every approach.
  - At least one approach is always available, so the main story cannot soft-lock.
- **No new mechanics.** Approaches are built from the four mission verbs and five templates (GDD §8.4,
  §12.2).
  - Conditions and consequences come from the closed lists (TDD §5.1, §8.4).
  - A quest that seems to need something else is escalated, not improvised.
- **Ids** follow TDD §5.2: `quest_…`, `obj_…`, `flag_…`, `item_…`, `csq_…` (consequences), `char_…`
  (characters; the prefix is proposed).

---

```markdown
# <quest_id>: <working title>
Act: <prologue | I | II | III | finale>   Critical path: <yes | no>   Templates: <T1–T4>
Status: [PROPOSED] design note, <date>
```

### 1. Quest ID and title
The id, a working title, the act, whether it is on the critical path, and the mission template(s) if it is
an operation.

### 2. Narrative purpose
One to three sentences:
- what the quest does for Adrian's arc (the stage, Narrative Bible §4);
- what it does for the central question (§6), for Clara, for Seraphina or for a family.

If the only purpose is moving the plot along, merge the quest into another or cut it.

### 3. Starting conditions
- The conditions that make it available, from the closed condition list. Since M11 that includes Adrian's
  intelligence tier on a family (`INTEL_TIER_IN`, approved by the owner, 2026-11-03); no other political state is a story condition.
- How the player learns of it: a briefing, rumour, scene or intelligence report.

### 4. Characters involved
One row per character, by id:

| Character | Id | Is (innocent human, knowing collaborator, vampire, recruit…) | Wants | Fears | Line they won't cross | Starting attitude |
|---|---|---|---|---|---|---|

- The "Is" column matters. Civilian Harm, kidnapping limits and Seraphina's hard line 2 depend on it
  (GDD §12.2, §12.7, Q-57).
- If Seraphina appears, she is there because she chose to be (GDD §7A.5).

### 5. Primary objective
One line, in Adrian's terms. It is usually the convergence point (field 15).

### 6. Required information and discoveries
- What the player must learn, and where each piece is: a clue, an NPC or Enhanced Senses.
- Evidence and key items involved (Q-20).
- What is optional, a bonus for a particular approach.
- **Required information never depends on one character or one approach.**

### 7. Dialogue opportunities
- The important conversations, each with a dialogue note.
- Which ones carry only Level 1 variations, and which open a Level 2 approach or decide a Level 3
  branch.

### 8. Available approaches

| Approach | Level | Verbs and template | Available if | What the player does differently | Cost or risk |
|---|---|---|---|---|---|

- **Level 2 means different gameplay**, not different words leading to the same gameplay.
- Mark which approach is **always available**.
- Sneaking uses light stealth (Q-19, decided by the owner on 2026-11-02; GDD §8.4): patrols, sight
  cones and alert states; an alarm becomes a fight or an escape.
- Each act still needs at least one meaningful combat encounter (Q-44).

### 9. Branching outcomes

| Outcome | Reached by | Information gained | NPC attitudes afterwards | Opportunities opened or closed |
|---|---|---|---|---|

- Mark any Level 3 branch and say why it earns that level.
- Each act has only one or two (GDD §8A.7).

### 10. Persistent state changes

| Id | Kind (flag, NPC attitude, quest approach or outcome, recruit state, choice tag, item) | Set by | Read by |
|---|---|---|---|

- **Every piece of state written here has a reader.** If nothing will ever read it, don't write it.
- Political state is not listed here; it goes in field 12.

### 11. Immediate consequences
What changes during the same night: reactions, alarms, items gained or spent, access opened or closed.

### 12. Delayed consequences
What changes at dawn or later, by kind:
- **Political effects,** from the closed `PoliticalEffectData` list (TDD §5.1 "As built (M11)"; approved by the
  owner, 2026-11-03), in the
  outcome's or response's consequence (`political_effects`) and applied at the next dawn (TDD §8.3):
  attributes, relations, standing, key figures, heads, crises, intelligence. Who is blamed for an attack is
  one of them (`RECORD_ATTACK`: attribution and exposure, GDD §12.4.4). War modifiers are not built yet.
- **Reputation** (`ADD_REPUTATION` effects), only for outcomes that others could learn about (Q-54).
- **Civilian Harm events,** with their severity, intent and circumstance, in the consequence's `harm`, also
  applied at dawn (GDD §12.7). Using innocents as leverage is always deliberate (Q-58).
- **Choice tags** read by recruit loyalty and by Seraphina.
- **Discovery rules** for any lie. They are deterministic and authored; there is no hidden roll.

Say where the player will **see** each consequence: a scene, a line, the dawn report or a briefing
(Narrative Bible §8; GDD §1A.5).

### 13. Relationships and faction effects
One line per system, referring to its rules rather than restating them:
- NPCs
- recruits, by their values (GDD §10.4)
- Seraphina: which hard lines or tolerated methods are touched (GDD §7A.6, §8A.6)
- families
- reputation

### 14. Failure and recovery conditions
- How the quest can fail: an alarm, dawn, a key NPC dead or hostile, a refusal.
- The fail-forward result (Q-21, decided): an authored consequence or a new situation, never a dead end
  or a hidden random failure.
- A recruit can die only if this is an explicitly story-flagged mission (Q-16, decided).
- Only a defector can betray, and only through conditions this quest authors, with warning signs shown
  first; never by chance or by low loyalty alone. Betrayal never kills (Q-60, decided).
- What can be recovered on a later night.
- Confirm that no failure blocks the main story.

### 15. Convergence point
- The objective every approach reaches.
- What is guaranteed to be true afterwards on every path.
- What stays different between paths (B-7).

### 16. Connection to subsequent quests
- What this quest unlocks.
- Which later quests or conversations read which state from field 10.
- Whether anything feeds the finale. Only Level 3 decisions and operations do (B-8).

### 17. Testing requirements
- **A GdUnit4 quest path test per approach** (TDD §8.4.5). Each one checks that the quest converges
  and that the state in field 10 is set.
- Tests for any discovery rule or condition-heavy branch.
- The content lint passes (ids resolve, at least one approach is unconditional).
- A save round trip at the next checkpoint.
- Every outcome in field 9 is reachable from the debug menu.
- A playtest check: the player can say why a delayed consequence happened.

---

## Checklist before review
- [ ] Purpose (2) and objective (5) were written before the approaches (8).
- [ ] The player learns the mission's motive in a story beat before planning or committing to it (G7).
- [ ] Each Level 2 approach plays differently; at least one is always available.
- [ ] Convergence (15) is guaranteed, and the decisions still differ afterwards.
- [ ] Every piece of state in field 10 has a reader; every delayed consequence has a place where it is seen.
- [ ] Nothing shows a number, a meter or a good/evil cue (Q-17, Q-51).
- [ ] Informed consent, innocents, kidnapping limits and Seraphina's boundaries have been checked.
- [ ] No open question is settled; new facts are `[PROPOSED]`.
- [ ] The quest fits its act's time target (GDD §13) and adds no new mechanic.
