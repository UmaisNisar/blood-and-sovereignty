# dlg_demo_ferryman_letter: The Ferryman and the letter
Authority: design note for this quest or conversation (GDD §8A). The built content in `content/` is the truth about what exists; the Narrative Bible wins on canon. Status: proposal (`[PROPOSED]` content awaiting the owner's review). Last reviewed: 2026-11-11 (header only, D4).
Quest: quest_demo_broken_seal (field 7)   Level: 1, the gateway to the Talk approach, and where evidence
records the Investigate approach   Status: [PROPOSED], non-canon greybox demo (M7 plan D10), 2026-11-02

Titles in `content/dialogue/demo_yard.dialogue`: `ferryman` (extended), `ferryman_settle` and
`ferryman_after` (new). The Lamplighter's witness beat (`lamplighter_witness`) is described in field 7.

### 1. Speaker
- `char_demo_ferryman`. No attitude is recorded for him: he reads as neutral. His opening line still
  follows the M5 `threatened_innocent` tag.
- He wants his fares and no questions. He will admit what he did once he can't deny it, but he will
  **not** say who gave him the letter.

### 2. Context
- The yard's landing, at night, after the Lamplighter has sent for him (M5 `flag_demo_ferryman_called`).
- By now Adrian has read the letter (the quest is active). He may also hold the notebook and the torn
  page, or the Lamplighter's testimony, or neither.
- Earlier state that changes it: the M5 threat (his opening line), the clue items, the two quest flags,
  and, once the quest is complete, the recorded approach and outcome.

### 3. Dialogue
- **Opening (M5, unchanged):** "The lamplighter says you wanted me. I don't ask why, and I don't wait."
- **Variant**, if `threatened_innocent` is recorded (M5): "The lamplighter's hands are shaking. I'll take
  your fare, not your company."
- **Once the quest is completed,** the opening is replaced by `ferryman_after` (field 7).

### 4. Player responses

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Diplomatic | "Then we'll get along. I'll find you at the gate." (M5) | Always | none | end |
| 2 | Sarcastic | "You don't ask why. How many fares does that buy you?" (M5) | Always | none | end |
| 3 | Investigative | "Someone opened a letter in the study tonight. Were you near the house?" | Holds the letter, the quest is active, not yet sent to the Lamplighter | `csq_demo_ferryman_deflected` | end: "Ask the lamplighter." |
| 4 | Sarcastic (confrontational) | "The lamplighter saw you take a letter to the study door. Try again." | The quest is active and the Lamplighter has testified | `csq_demo_seal_testimony` (records `talk`) | settle |
| 5 | Investigative | "This page was by the study desk. It came out of your notebook." | The quest is active, and Adrian holds the torn page **and** the notebook (**the evidence unlock**) | `csq_demo_seal_evidence` (records `investigate`, completes `obj_demo_evidence`) | settle |

- Responses 3 and 4 never show together (4 needs the testimony, which needs 3 first), so at most four
  responses are offered: one row each in the box.
- Response 5 is the one evidence unlocks. GDD §8A.2 allows a small cue naming the evidence; M7 leaves the
  cue out (plan §1, "Not in M7").

**`ferryman_settle`** (convergence), after either 4 or 5:
- FERRYMAN: "Who gave it to me stays with me. That's the one thing I keep."
- ADRIAN: "I didn't ask who sent it. I know who opened it."

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Diplomatic | "Keep your secret. Just bring the next one sealed." | Always | `csq_demo_seal_word_given` | end |
| 2 | Intimidating | "Open another letter of mine and you'll swim the crossing." | Always | `csq_demo_seal_warned_off` | end |

Not offered: Deceptive (nothing to lie about), Empathetic (he isn't asking for sympathy), and leaving: the
settle beat is short, and leaving would only bring the same choice back.

### 5. Conditions
All from the closed list, through the bridge (TDD §8.4.4):
- `story.has_choice("threatened_innocent")` (opening variant, M5);
- `story.has_item("item_demo_letter")`, `story.has_item("item_demo_torn_page")`,
  `story.has_item("item_demo_notebook")` (items, Q-20 decided for M7 and confirmed by the owner);
- `story.quest_status_is("quest_demo_broken_seal", "active" | "completed")`;
- `story.has_flag("flag_demo_ferryman_deflected")`, `story.has_flag("flag_demo_lamplighter_told")`;
- `story.quest_approach_is("quest_demo_broken_seal", "talk" | "investigate")` and
  `story.quest_outcome_is("quest_demo_broken_seal", "warned_off")` (in `ferryman_after`).

No text shows a condition or a number.

### 6. Consequences
All local; nothing happens at dawn.

| Bundle | Effects |
|---|---|
| `csq_demo_ferryman_deflected` | Set `flag_demo_ferryman_deflected` |
| `csq_demo_seal_testimony` | Record approach `talk` |
| `csq_demo_seal_evidence` | Record approach `investigate`; complete `obj_demo_evidence` |
| `csq_demo_seal_word_given` | Record outcome `word_given`; complete `obj_demo_settle` (the quest completes) |
| `csq_demo_seal_warned_off` | Record the `threatened_innocent` tag (Q-57); record outcome `warned_off`; complete `obj_demo_settle` |

### 7. Follow-up dialogue
- **3:** "I'm near the water, mostly. Ask the lamplighter. Nothing on this street gets past that ladder."
- **4:** "The lamplighter should mind the lamps." / "Fine. I brought the letter, and I opened it on the way.
  I like to know what I carry."
- **5:** "That's my tally. I thought the rain had it." / ADRIAN: "The rain had it by the study door. The
  page was inside, by the desk." / "...All right. I brought the letter, and
  I opened it on the way. I like to know what I carry."
- **Settle 1:** "Sealed. You have my word, for what a ferryman's word buys."
- **Settle 2:** "...Understood. My hands stay off your post."
- **Later** (`ferryman_after`, whenever Adrian talks to him after the quest):
  - `talk`: "Next time you want to know something about me, ask me. Not the lamplighter."
  - `investigate`: "You found a page I didn't know I'd lost. I'll keep the book closer."
  - then `warned_off`: "The gate, when you're ready. I haven't touched anything of yours."
  - or `word_given`: "The gate, when you're ready. Anything of yours crosses sealed."

### 8. Characterization requirements
- **Adrian:** the journalist. He answers with what he found or what he was told, not with speeches. The
  threat is about the Ferryman himself, never his family; the diplomatic
  reading lets a small wrong go.
- **The Ferryman:** practical and a little ashamed; he never grovels and never names who gave him the
  letter, in any branch. That keeps the sender out of canon.
- **The Lamplighter** (witness beat): tells the truth in every attitude; only the manner changes.
- No consent, no kidnapping, no leverage; Seraphina is absent.
