# dlg_slice_factor: The Factor, and Draven's watch box
Authority: design note for this quest or conversation (GDD §8A). The built content in `content/` is the truth about what exists; the Narrative Bible wins on canon. Status: proposal (`[PROPOSED]` content awaiting the owner's review). Last reviewed: 2026-11-11 (header only, D4).
Quest: quest_slice_factors_books (field 7)   Level: 3 decision (`factor`), 3 frame executed (`watch_box`)
Status: [PROPOSED], 2026-11-04. Every line is draft writing for the owner's M14 review.

Titles: `factor` and `factor_after` in `content/dialogue/slice_warehouse.dialogue`; `watch_box` in
`slice_docks.dialogue`. Lines under 140 characters, responses at most 80.

## The Factor: profile (Q-50 A, all `[PROPOSED]`)
- **Identity:** Anselm Wyck, called **the Factor** on the quay: a vampire of House Sable, its economic
  operator for Lowtown (GDD §12.5). He keeps the house's accounts for smuggling, the informant trade and the
  captive trade through the Sable warehouses. Character `char_slice_factor`; key figure `kf_slice_factor`.
- **Appearance:** tall and narrow; looks about fifty; dove-grey frock coat, charcoal waistcoat with pewter
  buttons, ink on his cuffs, half-moon spectacles he does not need, a brass counterweight on his watch chain.
- **Personality:** courteous, unhurried, dry. Speaks in prices, never raises his voice, likes numbers more
  than blood. Contempt for waste (Draven); respect for anything that pays. Villains have reasons (NB §8):
  "Everything is bought. I only write it down."
- **Wants:** to come out of every night ahead, and to keep his post. **Fears:** being found short by his own
  house. **Won't cross:** he never destroys a record, not even to save himself.
- **Vulnerability (GDD §12.5):** his true book (every sale and buyer, across the houses) and his greed: he
  would sooner be bought than ruined.
- **Three approaches:** blackmail with the ledger (T3), plant the ledger to frame Draven (T2 plant),
  eliminate (T2 eliminate). Supports Resources 2; a replacement after 4 nights.
- He never mentions Clara or names the head of his house (Q-03, Q-14).

## `factor`: the office

### 1. Speaker
`char_slice_factor`, neutral at the start. He wants a deal that leaves him ahead; he will not give up the
book's existence or destroy it.

### 2. Context
- His office above the counting-room, lamp-lit, late. He heard the fight in the hold and chose to wait.
- Adrian usually holds the ledger and Clara's page by now; he may hold the tally slip; the quay may have
  been loud (`flag_slice_quay_fight`). Present unless `flag_slice_factor_dead` or `flag_slice_factor_deceived`.

### 3. Dialogue
- FACTOR: "You've cost me a hold and two good men. Sit, if you like. The chair is clean."
  - **If `flag_slice_quay_fight`:** "You came through my gate like Draven's dogs. Noisy. That will cost us both."
- FACTOR: "Everyone who climbs those stairs wants something. Let us see what it costs."
- **If he sees the ledger** (`has_item item_slice_ledger`): "And you have my book. Then this is a
  negotiation, not a robbery."
- FACTOR: "Name a figure. I pay better than revenge does, and sooner."

### 4. Player responses
**Choice A, his offer** (Level 1):

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Sarcastic | "You can't afford me. You've just lost your stock." | Always | none | B |
| 2 | Investigative | "'Cargo, six. Kept dry.' You price people like tea." | Holds the tally slip (in-world cue: the slip) | none | B |
| 3 | – | "Count your losses. I'll come back for the rest." | Always | none | end (the decision waits) |

Reactions: (1) "Stock is replaced. Reputations are harder. Yours is still cheap." (2) "Tea doesn't bargain.
People do, in the end. You will."

**Choice B, the decision** (Level 3):

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Diplomatic (cold) | "Every buyer's name is in this book. Keep your post, and close your hold." | Holds the ledger | `csq_slice_blackmail` (+ `csq_slice_promise_kept` if `flag_slice_promised_ledger`) | blackmail |
| 2 | Deceptive | "Draven sent me for your books. They'll be at the watch-house by morning." | Holds the ledger | `csq_slice_factor_deceived` | deceived |
| 3 | Intimidating | "No figure, Factor. Close your books." | **Always** | `csq_slice_eliminate`, then `_quiet` or `_loud` by `flag_slice_quay_fight` (+ promise kept) | eliminate |

No sarcasm at the decision: the stakes are highest here (NB §8). Without the ledger only response 3 shows,
and choice A's response 3 is the way out.

### 5. Conditions
`story.has_flag("flag_slice_quay_fight")`, `story.has_item("item_slice_ledger")`,
`story.has_item("item_slice_tally_slip")`, `story.has_flag("flag_slice_promised_ledger")`. Presence:
`PresenceCondition` negating `flag_slice_factor_dead` and `flag_slice_factor_deceived`.

### 6. Consequences
- **Local:** blackmail: outcome `blackmail`, objective, Factor `fearful`. Deceived: flag, Factor
  `trusting` (no outcome yet: the frame finishes at the watch box). Eliminate: outcome `eliminate`,
  objective, `flag_slice_factor_dead`. Promise kept: `kept_word`.
- **Political (queued, applied at dawn):** blackmail: `COMPROMISE_FIGURE`, `SET_INFORMANT` Sable, Architect
  3. Eliminate: `REMOVE_FIGURE`; quiet: `RECORD_ATTACK` unknown (exposure 1), Ghost 2; loud: `RECORD_ATTACK`
  adrian, Butcher 2. No tone carries reputation (Q-54).

### 7. Follow-up dialogue
- **blackmail:** FACTOR: "You understand I will never burn it. That is exactly what you're counting on."
  ADRIAN: "The hold stays empty. When I send word, you answer." FACTOR: "Steep. I've paid steeper. You have a
  merchant's word, for what that weighs."
- **deceived:** FACTOR: "Draven. Of course it's Draven." / "Tell your captain he'll be paid in kind." He takes
  his coat and goes down the back stair (absent from then on).
- **eliminate:** FACTOR: "Ah. Then I've misjudged the price." The conversation ends; the consequence applies
  as it closes, so he is gone when the box clears. The office shows the aftermath: chair on its side, ink
  spilled over a closed book (Inspectable: "His pen has rolled to the edge of the desk and stopped."). No
  wound, no body, no method of killing a vampire is shown (Q-37; NB §2 death rules stay proposed).
- **`factor_after`** (blackmailed, talked to again): "My hold is empty, as agreed. Don't make a habit of my
  stairs."
- Later readers: the dawn (event, line, rumour), Ida at dusk, the map table (blackmail: reliable intel).

### 8. Characterization requirements
- Adrian: cold and precise, never grandiose; the menace is in what he holds, not in speeches. No threat to
  anyone's family. The lie names Draven, never Seraphina.
- The Factor stays a merchant to the end: he bargains even at his death line; he is afraid only of being short.
- Nothing graphic. The kill is a cut and an aftermath.

## `watch_box`: planting the ledger (the frame)

### 1. Speaker
`char_adrian` alone, at Draven's watch box on the quay (an NpcHook with verb "Search").

### 2. Context
- On the quay, between the warehouse and the HQ. The watchman is at the Anchor until the bell (Hanne may
  say so). Adrian holds the ledger, and no outcome is recorded yet.
- The deceptive response to the Factor is optional: the box alone is enough to frame Draven.

### 3. Dialogue
- **Without the ledger, or once an outcome is recorded:** ADRIAN: "Draven's watch box. A cold pipe, a lamp,
  and a roster nobody reads." End.
- ADRIAN: "Draven's lamp, Draven's lock, and the watchman at the Anchor until the bell."
  - **If `flag_slice_factor_deceived`:** ADRIAN: "The Factor already believes it. Now his house has to."
- **If the quay was loud:** ADRIAN: "Sable's guards saw a stranger tonight, not a Draven coat. This may not hold."

### 4. Player responses

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Deceptive | "His ledger goes under Draven's roster. Sable reads its own quay." | Holds the ledger; no outcome | `csq_slice_frame_planted`, then `_seen` or `_clean`; `csq_slice_promise_broken` if promised | planted |
| 2 | – | "Not like this. Not yet." | Always | none | end |

### 5. Conditions
`has_item item_slice_ledger`; `not quest_outcome_is(...)` for each of the three outcomes;
`has_flag flag_slice_factor_deceived`; `has_flag flag_slice_quay_fight`; `has_flag flag_slice_promised_ledger`.

### 6. Consequences
- **Local:** the ledger is taken; outcome `frame`; the convergence objective; `broke_deal` if Ida was promised.
- **Political (dawn):** Architect 3; `RECORD_ATTACK` Sable framed Draven, exposure 0 (clean) or 3 (seen,
  also `flag_slice_frame_seen`). Sable's Intelligence is 5, so only a clean frame stays hidden after the
  next dawn (Q-61's rule; deterministic, and warned of in the line above).

### 7. Follow-up dialogue
- **planted:** ADRIAN: "Draven will swear it wasn't them. Sable won't care who swears what."
- The dawn shows `fe_slice_sable_strikes_draven` (clean) or `fe_slice_sable_doubts_frame` (seen). Ida at dusk
  reads the outcome and, if she was promised, `broke_deal`.

### 8. Characterization requirements
- Adrian knows exactly what he is doing and says it plainly; no self-justifying speech. The cost (Draven's
  people, Sable's retaliation) is in the dawn text, not lectured here.
- No innocent is put at risk on screen: the box is empty, and the event keeps it empty.

## As built (M14 rewrite, agent C, plan E6)
Every line in this note was rewritten by hand in M14 for natural speech and distinct voices (owner R9). The dialogue
file is now the source of the words; the lines quoted above are the M13 drafts and are kept as the design record.
Choices, conditions, consequences, flags, items and outcomes are unchanged except where listed here.
- `factor_decision` gained an unconditional **"Not tonight."** (diplomatic) that goes to the new title `factor_leave`,
  which choice A's "Count your losses" also uses. Before, the first two responses led into the decision with no way out,
  and without the ledger only "No figure" was offered: a player who only talked was forced into killing him (R10).
- The frame lie's `csq_slice_factor_deceived` now applies after his closing line ("I have a house to warn.") and
  Adrian's next step, so he leaves when the box closes; agent W shows him walking out by the back stair.
- New title `factor_aftermath` (Adrian, two lines), played by agent W after the eliminate fade. Wiring:
  `slice_world_hooks.md`, "The Factor after his conversation".
- Every ending names the next step (home before first light) in Adrian's words.

## As built (M14 addendum 3, agent N: G11)
- Choice A's way out says so: "Count your losses. I'm going, and I'll be back for the rest."
- The decision's lines state the intent (terms over the ledger; "Draven sent me for this book"; "I came here to end
  you"; "Not tonight. I'm leaving you to your books."). Each irreversible one goes through a clarification beat, then
  commits with the unchanged consequences or steps back to `factor_decision`: `factor_terms` (blackmail),
  `factor_draven` (the frame lie), `factor_end` (eliminate).
- `watch_box`: with `flag_slice_promised_ledger`, Adrian says before the choice that the frame breaks his word to Ida.
