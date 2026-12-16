# quest_demo_broken_seal: The Broken Seal
Authority: design note for this quest or conversation (GDD §8A). The built content in `content/` is the truth about what exists; the Narrative Bible wins on canon. Status: proposal (`[PROPOSED]` content awaiting the owner's review). Last reviewed: 2026-11-11 (header only, D4).
Act: none (greybox demo)   Critical path: no   Templates: T1 Investigation (Investigate + Talk, GDD §8.4)
Status: [PROPOSED] design note, 2026-11-02. **Non-canon greybox demo content** (M7 plan D10, M5 plan D13).

> **What this is.** The M7 proof quest: three clues, one only under Enhanced Senses, two approaches that
> converge, evidence that unlocks a response, and state that a later line reads (M7 plan §1 "Done when").
> - It establishes nothing about Gravenholm, the families, vampires or anyone's past. The letter's
>   contents and its sender are never stated, and stay unknown on purpose.
> - It uses only the M5 demo cast (Adrian, the Lamplighter, the Ferryman), the three demo locations
>   (street, study, yard) and props from the approved M3 atlas. No new characters, art or canon.
> - Every id carries `demo` so it can never collide with real content.
> - `main_story` is left `true` so the content lint holds it to the main-story rules (a convergence
>   objective and an unconditional approach). It is not part of the main story.

### 1. Quest ID and title
`quest_demo_broken_seal`, "The Broken Seal". A small investigation (T1) across the three demo locations.

### 2. Narrative purpose
- Adrian finds a letter whose seal was broken before he got to it, and does what a journalist does: finds
  out who, from traces or from witnesses (Narrative Bible §4, "asks questions and notices details").
- It tests how he treats an ordinary man caught doing something small and wrong: a word, or a threat.
- Purpose for the project: the M7 proof (plan §1). It carries no arc stage and no family thread.

### 3. Starting conditions
- `start_conditions`: none. The quest starts when Adrian reads the study letter: the letter's existing
  consequence `csq_demo_read_letter` keeps its M5 flag and now also gives `item_demo_letter` and starts the
  quest (`START_QUEST`).
- How the player learns of it: the letter itself ("The seal is already broken"), then the journal.
- Reading the letter again changes nothing: starting a quest that has already started is a silent no-op
  (a debug-build `[quest]` print only).

### 4. Characters involved

| Character | Id | Is | Wants | Fears | Line they won't cross | Starting attitude |
|---|---|---|---|---|---|---|
| Adrian | `char_adrian` | The protagonist | To know who read his post | (fixed protagonist) | Threatens no one through their family (GDD §7A.6) | – |
| The Lamplighter | `char_demo_lamplighter` | An innocent human: lights the yard's lamps | To finish the lamps and be left alone | Trouble; being blamed | Won't lie about what was seen | Whatever M5 left: neutral, cooperative or fearful |
| The Ferryman | `char_demo_ferryman` | An innocent human: rows people and parcels across | His fares, and no questions | Losing the work | **Won't say who gave him the letter** (this also keeps the sender out of canon) | neutral (no attitude is recorded for him) |

Seraphina does not appear. No one is a vampire, as far as Adrian can see.

### 5. Primary objective
Find out who opened the letter, and settle it with them. This is the convergence point (field 15).

### 6. Required information and discoveries
- **Required, on every path:** the Ferryman carried the letter to the study and opened it on the way.
  - **Investigate:** the notebook by the study door (visible) is a ferryman's tally with a page torn out;
    the torn page on the floor by the study desk (**Enhanced Senses only**) puts its owner inside the study.
  - **Talk:** the Lamplighter saw the Ferryman go to the study door with a letter. No Senses involved.
  - So the required information never depends on Senses or on one approach (Art Bible §4.3, plan D7).
- **Evidence items (Q-20, decided for M7 and confirmed by the owner):**

  | Item | Kind | Where | Found by |
  |---|---|---|---|
  | `item_demo_letter` "Letter with a broken seal" | evidence | Study floor, by the desk (the M5 letter) | Inspect; always visible |
  | `item_demo_notebook` "Rain-swollen notebook" | evidence | Street, outside the study door (the M4 notebook) | Inspect; always visible |
  | `item_demo_torn_page` "Torn page" | evidence | Study floor, by the desk (left of it, on open boards) | Inspect; **visible and usable only with Enhanced Senses** (`SensesReveal`) |

- Clues can be found in any order, before or after the quest starts: the inspections only give items, so
  nothing is lost by finding a clue early.
- Optional: nothing else. The visible clues also carry a Senses rim (`SensesHighlight`), as a hint.

### 7. Dialogue opportunities
- **The Ferryman and the letter** (dialogue note: [dlg_demo_ferryman_letter.md](dlg_demo_ferryman_letter.md)).
  Level 1 variations; the gateway to the Talk approach; the evidence response that records Investigate;
  the convergence choice that records the outcome.
- **The Lamplighter as witness** (`lamplighter_witness`): reached only after the Ferryman points Adrian at
  the Lamplighter. Level 1: the same testimony in three attitudes. It completes the Talk objective.
- **The Ferryman afterwards** (`ferryman_after`): the later line that reads the approach and the outcome.
- The M5 conversations are unchanged; every M5 line and path still plays as before.

### 8. Available approaches

| Approach | Level | Verbs and template | Available if | What the player does differently | Cost or risk |
|---|---|---|---|---|---|
| `talk` | 2 | Talk (T1) | **Always** (no conditions) | Questions the Ferryman, is sent to the Lamplighter, comes back with her testimony | The Ferryman knows the Lamplighter talked, and says so later |
| `investigate` | 2 | Investigate (T1) | **Always** (no conditions; Senses are free and available from the start in M7, plan D6) | Searches the street and the study, turns on Senses to find the torn page, comes to the Ferryman with proof | The Ferryman knows Adrian searched, and says so later |

- They play differently: Talk is a round trip between two people in the yard; Investigate is exploration
  of two other locations and use of Senses, and needs no witness.
- If both are prepared, the response Adrian uses at the Ferryman is the approach recorded (plan D2 allows
  a switch while the quest is active).
- No Sneak or Fight approach: there is nothing here to sneak past or fight, and the demo adds no mechanic.

### 9. Branching outcomes

| Outcome | Reached by | Information gained | NPC attitudes afterwards | Opportunities opened or closed |
|---|---|---|---|---|
| `word_given` | Diplomatic, at convergence: "Keep your secret. Just bring the next one sealed." | Who opened the letter | Unchanged | None |
| `warned_off` | Intimidating, at convergence: "Open another letter of mine and you'll swim the crossing." | Who opened the letter | Unchanged (his fear is in his later line); the choice record gets `threatened_innocent` (Q-57: a threat is strain, not harm) | None |

No Level 3 branch: this is a demo, and nothing here earns one.

### 10. Persistent state changes

| Id | Kind | Set by | Read by |
|---|---|---|---|
| `flag_demo_read_letter` (M5) | Flag | The letter | The Lamplighter's M5 investigative response |
| `item_demo_letter` | Evidence | The letter | The Ferryman's Talk gateway response (`has_item`); the journal |
| `item_demo_notebook` | Evidence | The street notebook | The Ferryman's evidence response; the journal |
| `item_demo_torn_page` | Evidence | The Senses-only page | The Ferryman's evidence response; the journal |
| `flag_demo_ferryman_deflected` | Flag | The Ferryman sends Adrian to the Lamplighter | The Lamplighter's witness branch; hides the gateway response |
| `flag_demo_lamplighter_told` | Flag | The Lamplighter's testimony | The Ferryman's testimony response; stops the witness branch repeating |
| `quest_demo_broken_seal` approach | Quest record: `talk` or `investigate` | The response Adrian uses at the Ferryman | `ferryman_after`, first line |
| `quest_demo_broken_seal` outcome | Quest record: `word_given` or `warned_off` | The convergence choice | `ferryman_after`, second line |
| `threatened_innocent` (M5 tag) | Choice tag | `warned_off` | The Ferryman's M5 opening line (until the quest completes); later, recruits' loyalty and Seraphina's reading of Adrian's record |

### 11. Immediate consequences
- Items appear in the journal as they are found; the quest and its objectives appear when the letter is read.
- `talk`: the Lamplighter's testimony completes `obj_demo_witness`.
- `investigate`: showing the evidence completes `obj_demo_evidence`.
- Convergence completes the quest.
- **No approach consequence and no `on_complete`.** The clues stay in the world and can be inspected
  again, so an item taken at completion (for example the notebook handed back) would be given back by the
  next inspection; and a "quest done" flag would only repeat the quest's status. Everything completion
  changes is already in the bundles above. The mechanism is proven by the fixture quests (plan D10).

### 12. Delayed consequences
- None at dawn: no political effects, reputation tags or Civilian Harm events (the demo has no families,
  and nothing here is something others would learn about).
- Choice tags: `warned_off` records `threatened_innocent`, which later systems read (M10).
- The player **sees** the consequence in the Ferryman's next line: what he says depends on the approach
  and on the outcome.

### 13. Relationships and faction effects
- **NPCs:** no attitudes change; the Ferryman's later lines carry the result. The Lamplighter's attitude
  from M5 colours how she testifies.
- **Recruits:** none in M7. `threatened_innocent` is read by their values once they exist (GDD §10.4).
- **Seraphina:** not present. Threatening an innocent is strain to her, not a hard-line crossing (Q-57);
  no option threatens anyone's family or uses her name.
- **Families and reputation:** none (demo).

### 14. Failure and recovery conditions
- **No failure.** Nothing in the demo would naturally fail this: no dawn deadline, no alarm, no one can
  die or leave. `fail_conditions` and `on_fail` are empty.
- It is always completable (GDD §8A.4 "always reachable"): `talk` has no conditions, needs no Senses, and
  every step is repeatable until done.
- Failure and recovery are proven by fixture quests in the quest tests (plan D10), not by this demo.

### 15. Convergence point
- **Objective:** `obj_demo_settle`, "Settle it with whoever opened the letter." Both approaches end at the
  Ferryman, who admits it and then refuses to name who gave him the letter; Adrian chooses how to leave it.
- **Guaranteed on every path:** the quest is completed, the outcome recorded, Adrian knows who opened it,
  and he still holds the letter.
- **What stays different:** the recorded approach and outcome; which flags are set; whether Adrian holds
  the torn page and the notebook; the Ferryman's later line.

### 16. Connection to subsequent quests
- Unlocks nothing; no later quest exists. The Ferryman's later line (`ferryman_after`) is the reader.
- Nothing feeds the finale (B-8).

### 17. Testing requirements
- **Quest path tests,** with the real content (`tests/m7/content_quest_talk_test.gd`,
  `content_quest_investigate_test.gd`): from a new game, the real inspectables' consequences and real
  `DialogueSession`s choosing responses by index; each asserts convergence, completion, the field 10 state
  and the later line, which differs between the two.
- **Edge cases** (`content_quest_edges_test.gd`): clues found before the letter; the evidence response
  hidden until both clue items are held and the quest is active; switching approach; the Talk gateway
  hidden without the letter; re-reading the letter after completion changes nothing; the M5 conversations
  unchanged with the quest active.
- **Content lint** (`content_quest_lint_test.gd`): every quest, objective, approach, outcome and item id
  referenced by content resolves; main-story quests have a convergence objective and an unconditional
  approach; every item is given and read; no duplicate ids.
- **Save round trip:** the completed state survives a save-data round trip (in the Talk path test); the
  real game round trip is QA's (plan §4, phase 2).
- **Debug menu:** both outcomes and approaches are reachable through the debug menu's quest controls
  (plan D9).
- **Playtest check:** the player can say why the Ferryman's later line is what it is.

---

## Checklist before review
- [x] Purpose (2) and objective (5) were written before the approaches (8).
- [x] Each Level 2 approach plays differently; at least one is always available (both are).
- [x] Convergence (15) is guaranteed, and the decisions still differ afterwards.
- [x] Every piece of state in field 10 has a reader; every delayed consequence has a place where it is seen.
- [x] Nothing shows a number, a meter or a good/evil cue (Q-17, Q-51).
- [x] Informed consent, innocents, kidnapping limits and Seraphina's boundaries have been checked: no
      consent, no kidnapping, Seraphina absent; the one threat is to an innocent's person, recorded as
      `threatened_innocent` (Q-57), never through his family.
- [x] No open question is settled; new facts are `[PROPOSED]` and non-canon.
- [x] It adds no mechanic: only the M7 closed lists and the existing components (Inspectable,
      SensesReveal, SensesHighlight, the demo NPCs).
