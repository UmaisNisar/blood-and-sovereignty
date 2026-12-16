# dlg_slice_quay_and_hq: The contact's packet, Hanne, the reunion, Clara's page
Authority: design note for this quest or conversation (GDD §8A). The built content in `content/` is the truth about what exists; the Narrative Bible wins on canon. Status: proposal (`[PROPOSED]` content awaiting the owner's review). Last reviewed: 2026-11-11 (header only, D4).
Quest: quest_slice_factors_books (field 7)   Level: 1 (all four)   Status: [PROPOSED], 2026-11-04. Draft lines.

Titles: `contact_packet` (`slice_hq.dialogue`); `hanne`, `reunion` (`slice_docks.dialogue`); `pay_desk`
(`slice_warehouse.dialogue`). These carry no Level 2 or 3 choice, so each note is short.

## `contact_packet`: dusk at the HQ
1. **Speaker:** `char_slice_contact`, the quay contact: a voice in a letter, frightened, hedging (NB §8,
   "intelligence reads like intelligence"). Never seen; signs with a drawn fish. Then `char_adrian`.
2. **Context:** the HQ desk at dusk, night 1 (NpcHook, verb "Read"). The first story beat of the slice.
3. **Dialogue:**
   - CONTACT: "The warehouse at the east end of the quay. Sable's. They keep people in it between the boats."
   - CONTACT: "The one who runs it they call the Factor. Upstairs, nights, with his books. He keeps two kinds."
   - CONTACT: "Two men walk the gate yard. There's a way in from the canal side; my lad couldn't say where."
   - CONTACT: "Burn this. Don't send for me."
   - ADRIAN: "Two kinds of books. One for the house, and one for the truth."
4. **Responses** (Level 1; no state of their own):

   | # | Approach | Adrian's line | Available if | Consequence |
   |---|---|---|---|---|
   | 1 | Investigative | "A man who keeps two books is afraid of one of them." | Always | `csq_slice_intel_read` |
   | 2 | Sarcastic | "'Don't send for me.' Signed with a fish. Very brave." | Always | `csq_slice_intel_read` |

5. **Conditions:** once the quest is active, re-reading gives the lines without the choice.
6. **Consequences:** starts the quest, gives `item_slice_contact_note`, completes `obj_slice_read_intel`.
7. **Follow-up:** ADRIAN: "The board first. Then the door." (onboarding: the board stands beside it).
8. **Characterization:** sarcasm here is light and early; it thins as the night gets serious.

## `hanne`: the netmender's lamp (optional)
1. **Speaker:** `char_slice_hanne`, an innocent human (flags only). Wants her brother home; won't go near
   the warehouse.
2. **Context:** the quay, under a bollard lamp, on the way to the warehouse. A warm, ordinary corner of a
   working port (GDD §1A.3a).
3. **Dialogue:**
   - HANNE: "Mind the nets. Mind that warehouse too, if you've sense. Nobody walks that end after the lamps."
   - HANNE: "My brother went that way three nights back. 'Gone to sea,' they told me. Bram's never been to sea."
4. **Responses:**

   | # | Approach | Adrian's line | Available if | Consequence |
   |---|---|---|---|---|
   | 1 | Empathetic | "Tell me about the warehouse. I'm going to fetch him." | Always | `csq_slice_found_hatch` |
   | 2 | Investigative | "'Cargo, six. Kept dry.' I found this by their gate." | Holds the tally slip (cue: the slip) | `csq_slice_found_hatch` |
   | 3 | – | "Keep the lamp lit." | Always | none |

5. **Conditions:** `has_item item_slice_tally_slip`. Present until `flag_slice_captives_freed` (then `reunion`).
6. **Consequences:** the hatch becomes usable (`flag_slice_found_hatch`); local only.
7. **Follow-up:** (1) HANNE: "The gate's watched. Lightermen use the canal hatch when it's shut. They never
   look at the water side." (2) HANNE: "Six. Bram and the grain-shed lads make five... God. The canal
   hatch, then; they never look at the water side." (3) HANNE: "I always do." Later she may add: "The watch
   box? Its man's at the Anchor till the bell."
8. **Characterization:** practical, warm, frightened; no one threatens her (no intimidating option fits).

## `reunion`: Bram home (bark)
- Present at Hanne's lamp once `flag_slice_captives_freed` is set (Bram's hold copy is then absent).
- BRAM: "Hanne kept the lamp lit. She says you asked after me before you'd ever seen my face."
  - **If `threatened_innocent`:** BRAM: "I've said nothing. To anyone. You can go." (He keeps his eyes down.)
- HANNE: "Go careful. The quay owes you a supper, whenever you're hungry."
- No choice, no state: the calm after danger, and the threat's cost shown on a face, not a number.

## `pay_desk`: the ledger and Clara's page
1. **Speakers:** `char_adrian`, then `char_clara` (the page in her words; no portrait; she is not present).
2. **Context:** the counting-room's pay desk. Two NpcHooks (verb "Search") open it: one under
   `SensesReveal` (the false bottom shows only with Enhanced Senses), one under a `PresenceCondition` on
   `flag_slice_ida_told`. Re-opened after the ledger is taken: ADRIAN: "The drawer's empty now. The book's
   with me." End.
3. **Dialogue:**
   - ADRIAN: "A false bottom, and under it the real thing. Every sale, every buyer, in one patient hand."
   - ADRIAN: "Something's pinned inside the back cover. A page torn from a notebook."
   - ADRIAN: "I know this hand. I taught it to join its letters."
   - CLARA: "The quay by the grain sheds. Third time I've seen the grey cart. It never comes before the lamps are lit."
   - CLARA: "Nobody here says 'taken'. They say 'gone to sea'. Half of them have never been to sea."
   - CLARA: "A. would say I'm writing too much down and not enough of it is proof. A. isn't here. So I write it all."
   - CLARA: "If they keep books, then someone has written every one of them down. Find the book."
4. **Responses** (Adrian's grief; Level 1, no state):

   | # | Approach | Adrian's line | Available if | Consequence |
   |---|---|---|---|---|
   | 1 | Empathetic | "You found it first. Of course you did." | Always | `csq_slice_ledger_found` |
   | 2 | Sarcastic (grief) | "Still telling me off, Clara." | Always | `csq_slice_ledger_found` |

5. **Conditions:** `has_item item_slice_ledger` (the empty-drawer line).
6. **Consequences:** gives the ledger and the page, completes `obj_slice_find_ledger`.
7. **Follow-up:** (1) ADRIAN: "I'll finish it. Your way: all of it written down." (2) ADRIAN: "No. You were
   right. You usually were." Readers: Ida at dusk; the page on the HQ desk at the end; Act II (M16).
8. **Characterization (NB §5 "Rules for writing Clara"; Q-04 A):**
   - Written by someone now dead, and it reveals something new: she was looking for the same book, and was
     good at it. Her cause becomes his.
   - She has her own opinions and a dig at her brother; she is not a saint.
   - No shock, no detail of her death, no date (Q-18), no killer, no family named for it, no word on what
     she knew of vampires (Q-02, Q-03, Q-08 stay open).
   - Adrian's grief is short and restrained; sarcasm here is his defence, not a joke.

## As built (M14 rewrite, agent C, plan E6)
Every line in this note was rewritten by hand in M14 for natural speech and distinct voices (owner R9). The dialogue
file is now the source of the words; the lines quoted above are the M13 drafts and are kept as the design record.
Choices, conditions, consequences, flags, items and outcomes are unchanged except where listed here.
- The packet ends with Adrian's next step: pin the warehouse on the board as tonight's work, then the quay door.
- Hanne's tip says plainly: not the gate (two guards with lanterns), the canal hatch past the crane, nobody watches
  the water side.
- Bram's reunion line no longer assumes Adrian spoke to Hanne first; Hanne's goodbye says to get home before first light.
- After the ledger and the page, Adrian points to the Factor's office (unless the Factor is already dead or gone).
- The letter is written by a frightened, barely schooled hand (fragments, "my lad seen it"); apostrophes are kept so
  it never reads as a typo.

## As built (M14 addendum 3, agent N: G7)
- `contact_packet` gains the who (for the newspaper man who pays for news of the missing), the count ("five or six"),
  what the true book is worth and the boat's uncertainty. While Hanne waits at the HQ, Adrian's last line sends him to
  her, not the board.
- New title `hanne_hq` (Hanne by the HQ stove at dusk, before the board offers the warehouse): the motive scene. Notes
  in `quest_slice_factors_books.md`, "As built (M14 addendum 3)".
- `hanne` on the quay greets Adrian instead of retelling Bram's story once `flag_slice_heard_hanne` is set.
