# Dialogue-design template

**Status.** The eight fields are the owner's requirement (GDD §8A, 2026-11-01) `[ESTABLISHED]`. The
guidance under each field is `[PROPOSED]`.

**Use it for** every important conversation: one that offers a meaningful choice, unlocks or closes an
approach, or decides a branch. Barks and flavour lines don't need a note.

A conversation belongs to a quest note ([quest-design template](QUEST_DESIGN_TEMPLATE.md), field 7) or to a
relationship scene (GDD §7A.2). A filled-in example is in
[EXAMPLE_DRAVEN_WAREHOUSE.md](EXAMPLE_DRAVEN_WAREHOUSE.md).

## Rules
- **Adrian is a fixed protagonist** (B-1, GDD §6, Narrative Bible §4).
  - Every response is something **he** would say.
  - Responses offer different readings of him, never a different person.
- **Two to four meaningful responses** in an important conversation (B-2).
  - They must be specific to this person and this moment.
  - If a response would fit any conversation, rewrite it.
- **Use the approaches that fit; not all six** (B-3, GDD §8A.2).
- **Sarcasm is seasoning** (Narrative Bible §8).
  - Offer a sarcastic or confrontational response when Adrian is afraid, grieving or provoked, not as
    a standing slot.
  - Offer it less often as the stakes rise.
- **No approach labels or colour coding** on responses (GDD §8A.2).
  - An option unlocked by evidence or information may show a small in-world cue.
  - Unlocks from reputation, loyalty or relationship state never show a cue.
- **Unlocks are deterministic** (B-4): conditions from the closed list only. There are no skill checks
  and no dice.
- **Short lines.** Under about 140 characters per line, and two or three lines per beat before a choice
  or a break (Narrative Bible §8).
- **No *Vampire: The Masquerade* vocabulary** (Narrative Bible §2).

---

```markdown
# <dialogue id>: <short name>
Quest: <quest_id> (field 7)   Level: <1 | 2 gateway | 3 decision>   Status: [PROPOSED]
```

### 1. Speaker
- The id, and their attitude at the start (GDD §8A.4).
- What they want from this conversation, and what they will not give up.

### 2. Context
- Where and when the conversation happens.
- What the player knows by now, and what Adrian wants from it.
- Which earlier state can change it: reputation level, an earlier decision, intelligence tier, loyalty.

### 3. Dialogue
- The opening lines.
- **Level 1 variants:** the same beat as the speaker would say it with a different attitude, a known
  reputation or an earlier decision. Each variant names its condition.

### 4. Player responses

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|

- Leaving or refusing is a response too, when it makes sense.
- Note which response, if any, is unlocked, and what unlocks it.

### 5. Conditions
- Every condition used, written from the closed list (TDD §5.1, §8.4; Q-53):
  - flag
  - a named NPC's attitude
  - quest approach or outcome
  - choice tag recorded
  - reputation level
  - intelligence tier on a family
  - recruit state or loyalty band
  - **not yet available:** item (deferred until Q-20) and Seraphina's relationship state (deferred until
    her M10 state design)
- Conditions may read internal values. **The text never shows them** (Q-51).

### 6. Consequences
- Each response's consequence bundle (`csq_…`), split into:
  - **local:** attitude, flags, quest progress, recruit state and choice tags; these happen at once (items
    once Q-20 is decided; no money effects for now, Q-53);
  - **political:** applied at dawn as part of the night's outcome.
- **Tone alone carries no reputation** (Q-54). Political effects belong to outcomes, not to wording.
- **Informed consent is never a consequence.** Only the recruitment flow records it, after explicit
  consent; intimidation and deception can never establish it (GDD §10.5, Q-53).

### 7. Follow-up dialogue
- The speaker's immediate reaction to each response.
- Where and when later lines read the state this conversation leaves, and who says them.

### 8. Characterization requirements
What must hold in **every** branch:
- Adrian stays in character.
- The speaker's want and fear stay visible.
- Seraphina's boundaries and agency are respected (GDD §8A.6). No response coerces her outcome, and
  she decides on screen.
- Innocents are never threatened through their families or used as leverage, unless the choice is a
  tagged hard-line choice, authored deliberately (GDD §7A.6). Leverage counts as Civilian Harm even
  without injury (Q-58); a threat alone is strain (Q-57).
