# dlg_slice_hold_and_ida: The hold, the clerk, and the dusk after
Authority: design note for this quest or conversation (GDD §8A). The built content in `content/` is the truth about what exists; the Narrative Bible wins on canon. Status: proposal (`[PROPOSED]` content awaiting the owner's review). Last reviewed: 2026-11-11 (header only, D4).
Quest: quest_slice_factors_books (field 7)   Level: 1, records the Level 2 approach (`hold`); 1 with the
recruitment choice (`ida`); 1 (`ida_dusk`)   Status: [PROPOSED], 2026-11-04. Draft lines.

Titles: `hold` and `ida` in `content/dialogue/slice_warehouse.dialogue`; `ida_dusk` in `slice_hq.dialogue`.

## `hold`: Bram at the grate

### 1. Speaker
`char_slice_bram`, an innocent human held captive (flags only, Q-55). He wants everyone out alive and
won't leave anyone behind; he speaks for five others who sit together under blankets.

### 2. Context
- The hold, once both keepers are down (the grate's NpcHook, verb "Open", appears with
  `flag_slice_keeper_west_down` and `flag_slice_keeper_east_down`).
- **The Level 2 record happens here, first:** `do story.apply("csq_slice_record_fight")` if
  `flag_slice_quay_fight`, else `csq_slice_record_sneak`.

### 3. Dialogue
- BRAM: "You put the keepers down. Whoever you are, the lock's on your side of the grate."
  - **If `flag_slice_quay_fight`:** "We heard the gate from in here. Half the quay will have heard it too."
- BRAM: "Six of us. Five who'll walk out with you, and her in the corner, who they won't walk beside."

### 4. Player responses

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Empathetic | "Out by the canal hatch, quietly. Someone on the quay is waiting for you." | Always | `csq_slice_captives_freed` | freed |
| 2 | Investigative | "Before you go: who comes down here, and what does he carry?" | Always (once) | none | asked, then this choice again without 2 |
| 3 | Intimidating | "Not a word about tonight. To anyone. Understand?" | Always | `csq_slice_threatened_captives`, then `csq_slice_captives_freed` | freed_afraid |

- (2) BRAM: "The Factor. Once a night, with his good book under his arm. He counts us like sacks."

### 5. Conditions
`has_flag flag_slice_quay_fight` (opening variant, approach record). Presence of the hook: both keeper flags.

### 6. Consequences
- **Local:** the approach (`sneak` or `fight`); `flag_slice_captives_freed` and `obj_slice_free_captives`;
  response 3 records `threatened_innocent` (strain, not harm: Q-57; never through anyone's family).
- **Political:** none here. The approach's reputation (Ghost or Butcher +1) is queued when the quest completes.

### 7. Follow-up dialogue
- **freed:** BRAM: "We'll go quiet. We've had practice." The five leave as the box closes (presence by flag).
- **freed_afraid:** BRAM: "Understood." (He doesn't look at Adrian again.) On the quay, his reunion line is
  the fearful one, and Ida's offer is refused (below).

### 8. Characterization requirements
- The captives have dignity: they speak for themselves, they leave on their own feet, nobody begs.
- No cruelty is shown or described (Q-37); the hold is clean straw and a shared lantern.

## `ida`: the clerk (the recruitment choice)

### 1. Speaker
`char_slice_ida`, starting attitude **suspicious**. She wants the people she wrote down sent home, and to be
useful for something that isn't a ledger of people. She won't keep books on people again, for anyone.

### 2. Context
- The hold, after the others have gone; present while `recruit_slice_ida` is met (or unknown) and
  `flag_slice_ida_left` is not set. The first line meets her (`csq_slice_ida_met`).
- Read: `threatened_innocent` (if Adrian threatened the captives, she won't come), `flag_slice_ida_told`.

### 3. Dialogue
- IDA: "They've gone. Good. They'd not have walked out beside me, and I'd not have asked them to."
- IDA: "I kept the Factor's books for two winters. Then I stopped writing people down. Hence the straw."
  - **If `threatened_innocent` is recorded:** "You frighten people for a living, then. I've worked for one of those."

### 4. Player responses

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Investigative | "Kept them where? There's a true book, isn't there." | Not yet told | `csq_slice_ida_told` | told, back to this choice |
| 2 | Diplomatic | "I keep a house with a lock on the inside. Come and work for me." | Always | see next | `threatened_innocent` → refused; else promise |
| 3 | Sarcastic (confrontational) | "You wrote them down as cargo. Why should I care where you go?" | Always | `csq_slice_ida_left` | left |

- (1) IDA: "Pay desk, false bottom, left side. He'd sooner burn himself than that book."
- (2), threatened: IDA: "No. I've had one master who frightened people. I'll find my own boat."
  → `csq_slice_ida_refused` (recruit state refused).
- (3) IDA: "You shouldn't. I'll find a boat before Sable finds me." She leaves (attitude stays suspicious;
  she stays `met`).

**The promise**, after (2) when she accepts: IDA: "One thing. That book never goes back to Sable. Swear it."

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Diplomatic | "You have my word." | Always | `csq_slice_promised`, then `csq_slice_ida_candidate` | joined |
| 2 | Investigative (honest) | "I won't swear to what I might have to spend." | Always | `csq_slice_ida_candidate` | joined_honest |

### 5. Conditions
`has_choice threatened_innocent`, `has_flag flag_slice_ida_told`, `recruit_state_is recruit_slice_ida`.

### 6. Consequences
- **Local:** met; candidate (attitude `cooperative`, optional objective) or refused or left; the ledger
  tip; the promise flag. **Recruiting, consent and turning happen only at the HQ's roster desk, through
  `RecruitmentFlow`** (Q-10, Q-53): nothing here recruits her.
- Her loyalty (`honesty`, `protects_humans`, start 50) moves on the tags recorded after she is met:
  `broke_deal` −15 (frame after promising), `kept_word` +10 (blackmail or eliminate after promising).

### 7. Follow-up dialogue
- **joined:** IDA: "Then I'll find your house. Don't wait up. I know the back ways."
- **joined_honest:** IDA: "Honest, at least. That's rarer than the other thing. I'll find your house."
- **refused / left:** she is gone from the hold and never at the HQ in the slice.

### 8. Characterization requirements
- Ida is complicit and knows it (NB §7, theme 5); she neither grovels nor excuses herself. Adrian may judge
  her; every branch leaves her human.
- Consent: joining is her choice, asked again at the roster desk. Nothing coerces it.

## `ida_dusk`: by the stove, the dusk after

### 1–2. Speaker and context
`char_slice_ida`, cooperative, at the HQ while `recruit_slice_ida` is candidate or recruited. Before dawn she
only says: "Go on. I'll keep the stove in. I'm good at waiting up for bad news." After dawn
(`flag_slice_dawn_passed`) she reacts to the night.

### 3. Dialogue (one line per state, in this order)
- **Outcome:** blackmail: "So he's yours now. Mind he doesn't make you his. He's patient." Frame: "Draven
  bleeds for something it didn't do. I can't say I mind. I can't say I like it." Eliminate: "Sable will have a
  new Factor before the ice breaks. Same books, different hand." None: "He's still up there with his pen,
  then. There's always another night."
- **Promise:** if `broke_deal`: "And you gave them back the book. I remember what you swore." If `kept_word`:
  "The book's still with you. Good."
- **Approach:** if `fight`: "Half of Lowtown heard you at the gate. The other half will by noon."
- **The page** (holds `item_slice_casebook_page`): "That page in the back of his book. I logged it: bought
  off a quay runner, kept because it named the warehouse."

### 4. Player responses (only when the page line plays)

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Empathetic | "It's my sister's hand." | Always | none | sorry |
| 2 | Sarcastic (grief) | "Good to know what she was worth to him." | Always | none | worth |

- sorry: IDA: "Then I'm sorry. I never knew whose it was. I should have asked." worth: IDA: "Less than the
  paper. That's how he counts. It isn't how you should."
- Then: IDA: "If you mean to take me on, write me in properly. The desk by the door. I know how it's done."

### 5–8. Conditions, consequences, follow-up, characterization
- Conditions: `flag_slice_dawn_passed`, the three `quest_outcome_is`, `quest_approach_is ... fight`,
  `has_choice broke_deal` / `kept_word`, `has_item item_slice_casebook_page`, `recruit_state_is`.
- No consequences: the scene only reads. The roster desk then offers "Recruit" (her `recruit_conditions`:
  attitude cooperative or trusting).
- Ida's eliminate line voices the established lesson (F-05, F-34) through an insider, not a lecture.
- Clara is honoured, not used: no detail of her death; Ida did not know her (Q-03 stays open).

## As built (M14 rewrite, agent C, plan E6)
Every line in this note was rewritten by hand in M14 for natural speech and distinct voices (owner R9). The dialogue
file is now the source of the words; the lines quoted above are the M13 drafts and are kept as the design record.
Choices, conditions, consequences, flags, items and outcomes are unchanged except where listed here.
- Ida gives her name on first meeting ("Ida Kessel. I kept the Factor's books two winters."): the box already showed it.
- Her ledger tip now says exactly where (the pay desk in the counting-room, left-hand drawer, lift the bottom out).
- Bram's freed lines say how the captives leave (one at a time, by the canal hatch).

## As built (M14 addendum 3, agent N: G11)
- `hold`: the threat reads as one; the new `hold_threat` lets Bram name it, then Adrian means it (the old
  `hold_freed_afraid`, `threatened_innocent`) or takes it back (`hold_freed`, no tag).
- `ida`: the dismissal ("I owe you nothing") leads to the new `ida_dismiss`: Ida says she will leave alone; "Go, then."
  applies `csq_slice_ida_left`, "Wait." returns to her choice. The promise and its refusal say what they mean.
  Recruitment still sets only met, candidate and refused; consent stays at the roster desk.
