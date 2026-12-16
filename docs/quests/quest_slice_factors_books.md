# quest_slice_factors_books: The Factor's Books
Authority: design note for this quest or conversation (GDD §8A). The built content in `content/` is the truth about what exists; the Narrative Bible wins on canon. Status: proposal (`[PROPOSED]` content awaiting the owner's review). Last reviewed: 2026-11-11 (header only, D4).
Act: vertical slice (Roadmap M13; one night, Lowtown Docks)   Critical path: yes (the slice's spine)
Templates: T1 Investigation on the quay, then T2 Infiltration (`op_slice_warehouse`); the Level 3 decision
uses T3 (blackmail), T2 plant (frame) and T2 eliminate content inside that one operation.
Status: [PROPOSED] design note, 2026-11-04. Written before any build work (GDD §8A; CLAUDE.md "Read before working").

> **Owner direction this note follows (2026-11-04, for M13; the owner reviews the result at M14):** Q-04 A
> (Clara's death is permanent), Q-37 A (mature but restrained), Q-50 A (this note drafts Sable's economic
> operator; every part is `[PROPOSED]`), Q-59 A (feeding on hostile humans records no choice tag), no
> prologue (the slice starts at dusk in the HQ), and the cozy-gothic identity (GDD §1A.3a).
> **Everything invented below is `[PROPOSED]`** unless it cites an established source. The M11 greybox
> content (test lieutenant, demo events and rumours) is non-canon and is not used.
> Dialogue notes: [dlg_slice_factor.md](dlg_slice_factor.md), [dlg_slice_hold_and_ida.md](dlg_slice_hold_and_ida.md),
> [dlg_slice_quay_and_hq.md](dlg_slice_quay_and_hq.md).

### 1. Quest ID and title
`quest_slice_factors_books`, "The Factor's Books". One night: dusk at the HQ, the Lowtown quay, the Sable
warehouse, dawn back at the HQ, and a short dusk after it that ends the slice.

### 2. Narrative purpose
- Adrian (stage 4, responsibility, previewed: Narrative Bible §4) follows the disappearances to a House
  Sable warehouse and works like the journalist he was: he finds the book behind the books.
- It puts the central question (§6) to the player three ways: own a monster (blackmail), set monsters on
  each other (frame), or kill one and learn that the house will write in a new name (F-05, F-34).
- Clara: a page of her casebook, in her own voice, shows she was looking for the same book. Her cause
  becomes his. Nothing about her death is resolved (Q-02, Q-03 stay open).

### 3. Starting conditions
- A new game begins at dusk, night 1, at the HQ (`loc_demo_hq`, spawn `rest`). **Needs a lead decision:**
  as built, a new game starts in the clockless "opening night" (TDD §8.3); see "Decisions for the lead", D1.
- Reading the quay contact's packet on the HQ desk starts the quest (`csq_slice_intel_read`). Leaving the
  HQ with `op_slice_warehouse` planned also starts it (its `start_consequence`, `csq_slice_op_start`), so
  skipping the packet still works. `start_conditions`: none.

### 4. Characters involved

| Character | Id | Is | Wants | Fears | Won't cross | Start attitude |
|---|---|---|---|---|---|---|
| Adrian | `char_adrian` | Protagonist | The people in the hold, and the true book | (fixed) | Never threatens anyone through their family (GDD §7A.6) | – |
| The quay contact (a voice in a letter) | `char_slice_contact` | Innocent human informant, frightened | To be paid and never named | Sable | Won't come to the HQ in person | (no attitude, Q-55) |
| Hanne Toller, netmender | `char_slice_hanne` | Innocent human | Her brother home | Being "next" | Won't go near the warehouse | (flags only) |
| Bram Toller, lighterman, captive | `char_slice_bram` | Innocent human, held captive | To get everyone out alive | Being sold on | Won't leave anyone behind in the hold | (flags only) |
| Ida Kessel, former tally clerk | `char_slice_ida` | Human; a former knowing collaborator, now a captive (recruit candidate) | The people she wrote down sent home; to be of use to something that isn't a ledger of people | Sable finding her; being kept | Won't keep books on people again, for anyone | suspicious |
| The Factor (Anselm Wyck) | `char_slice_factor` | Vampire of House Sable; the economic operator (key figure `kf_slice_factor`) | To come out of every night ahead, and keep his post | Being found short by his own house | Never destroys a record, even to save himself | neutral |
| Sable quay guards (2) | (encounter: guard archetype) | Human hirelings, knowing collaborators | – | – | – | – |
| Sable hold keepers (2) | (encounter: brawler archetype) | Human hirelings, knowing collaborators | – | – | – | – |
| Five other captives | (no ids; non-talking NPCs) | Innocent humans | – | – | – | – |

Seraphina does not appear (Act II; Roadmap M13). No family head appears or is named (Q-14). The Factor's
full profile is in [dlg_slice_factor.md](dlg_slice_factor.md) §1 (Q-50 A).

### 5. Primary objective
Deal with the Factor, the Sable operator who runs the captive trade through the Lowtown warehouse
(`obj_slice_deal_with_factor`, the convergence point). Freeing the captives and finding his true ledger are
required on the way.

### 6. Required information and discoveries
- **Where:** the Sable warehouse at the east end of the quay. Given by the contact's packet and the board
  briefing; never hidden.
- **The true ledger (`item_slice_ledger`), required on every path to blackmail or frame.** Two routes:
  - **Investigate:** the fair-copy ledgers on the counting-room shelves are visibly "too neat" (an
    Inspectable hint); with Enhanced Senses, the pay desk's false-bottom drawer is revealed (`SensesReveal`
    on an NpcHook).
  - **Talk:** Ida tells Adrian where it is (`flag_slice_ida_told`), which makes the same drawer usable
    without Senses (a second NpcHook under a `PresenceCondition`).
  - Eliminating the Factor needs no ledger, so no Level 3 path is ever closed by a missed clue.
- **Clara's casebook page (`item_slice_casebook_page`)** is pinned inside the ledger's back cover: found
  with the ledger, on the same interaction (`csq_slice_ledger_found`). How it got there (draft): Sable's
  informant trade bought it from a quay runner and kept it because it names the warehouse. It says nothing
  of who killed her or when.
- **Optional:** the canal hatch (`flag_slice_found_hatch`): Senses-only drag marks on the quay, or Hanne's
  tip; it opens a third way in. The tally slip (`item_slice_tally_slip`, "Cargo, six. Kept dry.") on the
  quay unlocks one investigative line with Hanne and one with the Factor (Level 1).

### 7. Dialogue opportunities

| Conversation (dialogue file, title) | Where | Level | Note |
|---|---|---|---|
| The contact's packet (`slice_hq`, `contact_packet`) | HQ desk, dusk | 1 | Starts the quest; points to the board |
| Hanne at her lamp (`slice_docks`, `hanne`) | Quay | 1 (optional) | The hatch tip; humanises the quay |
| Bram at the grate (`slice_warehouse`, `hold`) | The hold, after the keepers | 1 + records the Level 2 approach | Frees the captives |
| Ida (`slice_warehouse`, `ida`) | The hold, after the others leave | 1 + **recruitment choice** | met → candidate, refused or turned away; the ledger tip; the promise |
| The ledger and the page (`slice_warehouse`, `pay_desk`) | Counting-room | 1 | Adrian speaks alone; Clara's page |
| The Factor (`slice_warehouse`, `factor`) | The office | **3 decision** | Blackmail, set up the frame, eliminate, or leave |
| The watch box (`slice_docks`, `watch_box`) | Quay, Draven's watch box | **3 (frame executed)** | Planting the ledger completes the frame |
| Bram and Hanne reunited (`slice_docks`, `reunion`) | Quay, after the rescue | 1 (bark) | Calm after danger |
| Ida at dusk (`slice_hq`, `ida_dusk`) | HQ, the dusk after | 1 | Reacts to the method and the promise; sends Adrian to the roster desk |

Seven conversations with choices plus two barks: under the ~10 budget. Notes: Factor and watch box in
[dlg_slice_factor.md](dlg_slice_factor.md); Bram, Ida and Ida at dusk in [dlg_slice_hold_and_ida.md](dlg_slice_hold_and_ida.md);
the packet, Hanne, the reunion and the page in [dlg_slice_quay_and_hq.md](dlg_slice_quay_and_hq.md).

### 8. Available approaches

**Level 2: getting into the warehouse** (quest approaches, recorded at the grate by Bram's conversation):

| Approach | Verbs | Available if | What the player does | Cost or risk |
|---|---|---|---|---|
| `sneak` | Sneak, Investigate | **Always** | Times the two quay guards' patrols to the front door; or takes one from behind (the stealth feed); or uses the canal hatch once found (Senses or Hanne) | None, if unseen. Ghost +1 at completion |
| `fight` | Fight | **Always** | Walks into a sight cone or attacks: the alarm brings both guards (`alarm_radius` covers the yard) | A second fight; Butcher +1; the frame becomes doubtful and a killing is blamed on Adrian |

- **Which one is recorded:** `fight` if any quay guard died in combat (`defeat_consequence`
  `csq_slice_quay_guard_fought` sets `flag_slice_quay_fight`), else `sneak`. Known gap without a code hook:
  a guard alarmed and then fed on, or an alarm escaped through the door, counts as `sneak` (D4).
- **The hold fight is not optional:** two keepers stand between Adrian and the grate on every path. This is
  the slice's meaningful combat encounter (Q-44); Level 2 decides whether there is a second one on the quay.

**Level 3: the Factor** (quest outcomes, the slice's one Level 3 branch, earned because it changes a key
figure's state, Sable's standing and relations, and Ida's view of Adrian):

| Outcome | Verb, template | Available if | What the player does | Cost |
|---|---|---|---|---|
| `blackmail` | Talk, T3 blackmail | Holds the ledger | One conversation: terms dictated over the ledger | The trade goes on elsewhere; the Factor squeezes the quay to cover his loss |
| `frame` | Talk + Sneak, T2 plant | Holds the ledger | Lies to the Factor (optional), then carries the ledger back across the quay and plants it in Draven's watch box | The ledger (leverage) is gone; Draven bleeds for it; if loud, Sable doubts it |
| `eliminate` | Talk, T2 eliminate | **Always** | Ends the conversation; the kill is off screen (Q-37) and shown by aftermath | The post refills; Sable hunts the killer; loud, it is blamed on Adrian |
| (leave) | – | Always | Walks away; the decision waits | Dawn gives a partial result (field 14) |

### 9. Branching outcomes

| Outcome | Reached by | Information gained | Attitudes afterwards | Opened or closed |
|---|---|---|---|---|
| `blackmail` | Factor, response 1 | Every buyer's name (the ledger stays with Adrian) | Factor `fearful` | Sable informant (intel reliable); `op_slice_factor_*` assignments never offered |
| `frame` (clean) | Factor response 2 (optional) + watch box | – | Factor (left) `trusting` (he believes the lie) | Ledger gone; Draven's military disrupted |
| `frame` (seen) | same, with `flag_slice_quay_fight` | – | as above | as above, plus Sable investigates; the frame is traced at the next dawn (post-slice) |
| `eliminate` (quiet / loud) | Factor, response 3 | – | – | The post is vacant (replacement after 4 nights); Sable prices the killer |
| none (partial) | Leaving the Factor; or dawn first | – | – | `op_slice_warehouse` stays on the board; `op_slice_factor_squeeze` and `op_slice_factor_removal` appear (fail forward) |

### 10. Persistent state changes

| Id | Kind | Set by | Read by |
|---|---|---|---|
| `quest_slice_factors_books` approach (`sneak`/`fight`) | Quest record | Bram's conversation | Journal; QA; Ida at dusk (one line) |
| `quest_slice_factors_books` outcome | Quest record | Factor / watch box | Dawn events and rumours; Ida at dusk; `op_slice_factor_*` requirements; later content (Seraphina, M16) |
| `flag_slice_quay_fight` | Flag | Quay guards' `defeat_consequence` | Bram's approach record; Factor opening variant; frame and eliminate bundles |
| `flag_slice_found_hatch` | Flag | Senses drag marks; Hanne | The hatch door's `PresenceCondition` |
| `flag_slice_keeper_west_down`, `flag_slice_keeper_east_down` | Flags | Keepers' `defeat_` and `feed_consequence` | The grate hook's `PresenceCondition` |
| `flag_slice_captives_freed` | Flag | Bram's conversation | Captives' and Bram's presence (hold vs quay); `op_slice_warehouse` partial; assignments |
| `flag_slice_ida_told` | Flag | Ida | The pay-desk hook without Senses |
| `flag_slice_ida_left` | Flag | Ida (turned away) | Ida's presence in the hold and at the HQ |
| `flag_slice_promised_ledger` | Flag | Ida (the promise) | Which promise bundle the method applies |
| `flag_slice_factor_deceived` | Flag | Factor (frame lie) | Factor's presence (he leaves); watch box line variant |
| `flag_slice_factor_dead` | Flag | Eliminate | Factor's presence; the office aftermath props |
| `flag_slice_frame_seen` | Flag | Frame (loud) bundle | `fe_slice_sable_doubts_frame` |
| `flag_slice_dawn_passed` | Flag | Every `op_slice_warehouse` outcome; every slice Sable event | End-of-slice note; Ida's dusk lines |
| `char_slice_ida` attitude; `char_slice_factor` attitude | NPC attitude | Ida, Factor conversations | Ida's later lines; Factor's line if met again |
| `recruit_slice_ida` state (met, candidate, refused) | Recruit state | Ida | Ida at HQ (presence, lines); roster desk (Recruit) |
| `threatened_innocent`, `kept_word`, `broke_deal` (existing tags) | Choice tags | Bram (threat); method + promise | Ida's loyalty (`protects_humans`, `honesty`, existing rows); Ida's consent to join; later Seraphina |
| `item_slice_contact_note`, `item_slice_tally_slip`, `item_slice_ledger`, `item_slice_casebook_page` | Evidence | Packet, quay, pay desk | Journal; Hanne/Factor lines; Level 3 gates; the end note |

No new choice tag: the method is read from the quest outcome, which later content can read too.

### 11. Immediate consequences
- Fight on the quay: alarm, two guards, `flag_slice_quay_fight`. The hold: two keepers, every path.
- Captives freed: they leave quietly by the canal hatch; Bram reappears at Hanne's lamp on the quay.
- Ida: joins the HQ (candidate, she is by the stove when Adrian returns), refuses, or walks off alone.
- Blackmail: the Factor stays at his desk, beaten. Frame lie: he takes his coat and leaves by the back
  stair. Eliminate: the conversation ends; the office shows an overturned chair and ink spilled across
  the desk; the Factor is gone.
- Frame planted: the ledger leaves Adrian's inventory.

### 12. Delayed consequences (applied at the slice's dawn)
All political parts are queued by the response's bundle and applied at dawn (TDD §8.3, 2b).

| Path | Political effects | Family event (Sable) | Attribution line (built text) | Rumour |
|---|---|---|---|---|
| Blackmail | `COMPROMISE_FIGURE kf_slice_factor`; `SET_INFORMANT family_sable`; Architect +3 | `fe_slice_sable_squeezes_quay` | none (no attack recorded: he hides it) | `rm_slice_new_master` |
| Frame, clean | `RECORD_ATTACK` sable, framed draven, exposure 0; Architect +3 | `fe_slice_sable_strikes_draven` (Draven Military −1, 2 nights) | "House Sable blames House Draven for the attack on it." | `rm_slice_handed_knives` |
| Frame, seen | as above, exposure 3; plus Butcher +1 from `fight` | `fe_slice_sable_doubts_frame` | same line; at the next dawn (post-slice) 5 + 3 ≥ 6 traces it | `rm_slice_handed_knives` |
| Eliminate, quiet | `REMOVE_FIGURE kf_slice_factor` (Resources −2, Stability −1); `RECORD_ATTACK` unknown, exposure 1; Ghost +2 | `fe_slice_sable_prices_killer` | "House Sable does not know who struck it." (traced next dawn: Sable's Intelligence 5) | `rm_slice_locked_door` |
| Eliminate, loud | as above but `RECORD_ATTACK` adrian; Butcher +2 | `fe_slice_sable_prices_killer` | "House Sable knows you were behind the attack on it." (standing → watchful) | `rm_slice_through_the_guards` |
| None (partial) | `DISRUPT_ATTRIBUTE` sable resources 1 for 2 nights (the empty hold) | none | none | none |

- Reputation reaches "whispered" (3) on the method's reputation, so each rumour is a reputation hint
  (rumour conditions: the outcome **and** `REPUTATION_LEVEL_IN`).
- **Operation line, the same on every success** (`op_slice_warehouse` success): "The Sable warehouse on the
  Lowtown quay stands open, and the people it held are home." Notoriety +5 on success and partial.
  **Notoriety cannot differ by method** with one playable operation (D3).
- Choice tags: the promise (`kept_word` with blackmail or eliminate, `broke_deal` with frame) and any
  `threatened_innocent` reach Ida's loyalty at once; she shows it as a band word once recruited.
- No Civilian Harm in any path: no innocent is hurt, threatened through family, or used as leverage. The
  slice offers no innocent to feed on (only Sable's hirelings are `Feedable`; Q-59 A: no tag).
- Where the player sees it: the dawn report (all of the table), Ida at dusk, the map table at dusk (blackmail:
  Sable reads "Reliable intelligence"), and on the quay (Bram home).

### 13. Relationships and faction effects
- **NPCs:** Ida's and the Factor's attitudes (field 9); Hanne and Bram by flags.
- **Recruits:** Ida values `honesty` and `protects_humans` (existing rows: `broke_deal` −15, `kept_word`
  +10, `threatened_innocent` −10). No method tag is added; she reacts to the method in words at dusk.
- **Seraphina:** absent. Nothing here crosses a hard line: no consent issue, no innocent targeted, no
  recruit treated as disposable, her name unused. The frame's cost falls on Draven (not innocents); the
  event text keeps the watch box empty.
- **Families:** Sable only, plus Draven through the frame. Draven–Sable start Hostile (GDD §12.4.2), so the
  frame's relation step changes nothing (it is at the floor); the event carries the visible effect (D8).
- **Reputation:** from outcomes only, never tone (Q-54): Architect, Ghost or Butcher as above.

### 14. Failure and recovery conditions
- **Death:** respawn at the last checkpoint (the quay bench if used, else the HQ); story state kept; enemies
  stand again when their location reloads. Never a game over.
- **Dawn first (forced retreat), or leaving without a decision:** `op_slice_warehouse` is partial if the
  captives are free, otherwise a failure; the quest stays active. The next dusk offers the operation again,
  and (if the captives are free and no outcome is recorded) the two fail-forward assignments
  `op_slice_factor_squeeze` (needs the ledger) and `op_slice_factor_removal`.
- **Ida turned away or refusing:** she is not lost; nothing blocks the quest. **Recruits never die here.**
- No failure blocks the slice's end: the end note needs only a dawn (`flag_slice_dawn_passed`).

### 15. Convergence point
- **Objective:** `obj_slice_deal_with_factor`. Guaranteed once the quest completes: the captives are free,
  the ledger and Clara's page were found (a required objective even when eliminate needs no ledger), the
  Factor is dealt with, and an approach and an outcome are recorded.
- **What stays different:** the outcome and approach; the Factor present/compromised/vacant; who Sable
  blames; Adrian's whispered reputation; whether he holds the ledger; Ida's state, attitude and loyalty.

### 16. Connection to subsequent quests
- Feeds M14's review and, if kept, Act II (M16): the casebook thread (`item_slice_casebook_page`), the
  Factor's state (or his replacement, `kf_slice_factor` after 4 nights), the Sable informant, the waiting
  attacks Sable will trace, and Ida on the roster.
- This is a Level 3 key-figure decision (B-8): it may feed the finale through Sable's state.

### 17. Testing requirements
- **Quest path tests** (real content): `sneak` + each of blackmail, frame, eliminate; `fight` + frame and
  eliminate (the loud variants); each asserts convergence, field 10 state and the queued political parts.
- **Dawn tests:** each of the six rows of field 12 gives its distinct event, attribution line and rumour, and
  no M11 demo event or rumour outranks them (D7). The partial row.
- **Lints:** dialogue, quest, recruit, operation, factions (`kf_slice_factor` with three approach ops, D5),
  inspectable (no quest progress in Inspectables: all objectives complete in conversations).
- **Save round trip** at the quay bench mid-night and at the dawn autosave.
- **Debug menu:** every approach and outcome reachable. **Done when** (Roadmap M13): every branch above
  reached once in an exported Windows build; a first-time player finishes without help.

---

## Beat-by-beat flow (target 20–30 minutes)

| # | Beat | Place | Minutes | Systems shown |
|---|---|---|---|---|
| 1 | Wake at dusk; Adrian's notebook (controls); the contact's packet starts the quest | HQ | 2–3 | Interact, dialogue, journal, items |
| 2 | Plan the warehouse on the board; optionally study Sable on the map table; save | HQ | 1–2 | Board, map table (limited intel), save point |
| 3 | Walk the lamplit quay; Hanne; the tally slip; Senses on the drag marks | Docks | 3–4 | Exploration, Senses, Talk |
| 4 | The gate yard: sneak (patrols, takedown, hatch) or fight | Docks | 2–4 | Sight cones, alert states, stealth feed, combat |
| 5 | The hold: two keepers | Warehouse | 1–2 | Combat: tells, dash, Bolt, Shadow Step, feeding |
| 6 | Bram at the grate (approach recorded); Ida (recruitment choice) | Warehouse | 3–4 | Level 1, recruit state, choice tags |
| 7 | Counting-room: fair copies, Senses or Ida's tip, the ledger and Clara's page | Warehouse | 2–3 | Investigation, evidence, Clara |
| 8 | The Factor | Office | 2–3 | Level 3 decision |
| 9 | (frame only) Back across the quay to Draven's watch box | Docks | +1–2 | Sneak, plant |
| 10 | Bram home at Hanne's lamp; walk back; sleep | Docks, HQ | 1–2 | Calm after danger; ending the night |
| 11 | Dawn report: result, attribution, Sable's event, the rumour; autosave | HQ | 1–2 | Dawn, politics in words |
| 12 | Dusk: Ida by the stove; roster desk (Recruit); the end note | HQ | 2–3 | Recruitment flow; end of slice |

Total about 21–32 minutes. **Free play at night is about 10–15 minutes** (the clock holds during dialogue,
menus and notices). The built night is 480 s: most first-time players would hit the forced retreat (D2).

## Onboarding: learning without outside help
Nothing new is built: prompts, notes, the journal and the systems' own feedback.
- **Move, interact:** the interaction prompt already names the key for the last device ("[E] Read").
- **Adrian's notebook** (HQ desk, Inspectable, verb "Read"), in his voice, one notice per page:
  attack and the third heavy hit; dash; Enhanced Senses ("everything dims; what matters burns red");
  feeding ("hold beside someone staggered, or unaware with their back to me"); Blood Bolt; Shadow Step;
  "Blood comes back only one way." Key names: see D9.
- **The journal:** the packet ends with Adrian noting it down; objective texts carry the hints ("The ledgers
  on the shelves are too neat. Look closer.").
- **The board and the door:** the packet's last line sends Adrian to the board; the board note names the
  warehouse; the door is beside it.
- **Senses before they matter:** the drag marks on the quay rim crimson; the decoy ledgers' text sends the
  player to Senses; the wind-up tell has its own visual (Senses optional in combat).
- **Stealth:** the guards' cones and "?"/"!" glyphs are built; the notebook's feeding line teaches the
  takedown; Hanne says "they never look at the water side".
- **First light:** the built notice ("First light. Get back to the HQ.") and the HUD word.
- **Recruiting:** Ida at dusk names the roster desk ("write me in properly"); the desk's verb is "Roster".

## Saving and checkpoints
- HQ save point (the reading chair, spawn `rest`) at dusk; the dawn autosave there (built).
- **New: a save point on the quay**, the seamen's mission bench under its lamp (spawn `rest`), a cozy
  checkpoint before the warehouse. Death mid-warehouse returns here, not to the HQ.
- No save-anywhere; no checkpoint inside the warehouse.

## The end of the slice
After the dawn report closes Adrian is at dusk, night 2, at the HQ. Ida (if candidate) speaks by the stove
and points to the roster desk. On the desk, where the packet lay, a new note (Inspectable, present when
`flag_slice_dawn_passed`, at the dawn spawn's reach): "The night is over, and so is this slice of
Gravenholm. Thank you for playing." / "You may keep walking Lowtown. The next night has no new story yet."
Clara's page lies beside it (prop, present when the page is held). An end screen is an option (D10).

## Content contract (ids)
All `[PROPOSED]`. Reused ids say so.

**Locations and spawns**
- `loc_demo_hq` (**reused**: `NightCycle.HQ_LOCATION` is a code constant, and turning checks it; a new id
  needs code and a migration). Redressed as the slice's HQ room. Spawns: `rest` (kept), `from_quay`
  (replaces `from_yard`; its door leads to `loc_slice_docks`/`from_hq`). The demo recruit NPC is left out of
  the slice build (D7).
- `loc_slice_docks`: one Lowtown quay section. Spawns `from_hq`, `rest` (mission bench), `warehouse_front`,
  `warehouse_hatch`.
- `loc_slice_warehouse`: one interior (loading bay, aisle, hold, counting-room, office). Spawns `front`,
  `hatch`.
- Audio: a `LocationAudioData` per new location (the audio lint requires it): docks `town`, stone (harbour,
  rain, lamps); warehouse `interior`, wood.

**Characters** (`content/characters/`): `char_adrian` (reused), `char_slice_contact`, `char_slice_hanne`,
`char_slice_bram`, `char_slice_ida`, `char_slice_factor`, and `char_clara` (the speaker of her page's
words; no portrait, never on screen; a lasting id for Act I onwards, so no `slice` in it).

**Recruit:** `recruit_slice_ida` (`char_slice_ida`): `HUMAN`, role `broker`, rating 3, values `honesty`,
`protects_humans`, start loyalty 50, `recruit_conditions`: attitude in cooperative or trusting,
`can_be_turned` false (D11). No new loyalty rows.

**Quest** `quest_slice_factors_books` (main_story true; convergence `obj_slice_deal_with_factor`):
- Objectives: `obj_slice_read_intel` "Read the quay contact's report."; `obj_slice_free_captives` "Free the
  people held in the Sable warehouse."; `obj_slice_find_ledger` "Find the Factor's true ledger. The ones on
  the shelves are too neat."; `obj_slice_hear_ida` (optional) "Hear out the clerk they locked in with them.";
  `obj_slice_deal_with_factor` "Deal with the Factor."
- Approaches: `sneak` (verb sneak, consequence `csq_slice_approach_sneak`), `fight` (verb fight,
  `csq_slice_approach_fight`); both unconditional, no objectives of their own.
- Outcomes: `blackmail`, `frame`, `eliminate`. `on_complete`, `on_fail`: none.

**Items** (`EVIDENCE`): `item_slice_contact_note`, `item_slice_tally_slip`, `item_slice_ledger` "The
Factor's true ledger", `item_slice_casebook_page` "A page in Clara's hand".

**Flags:** the twelve `flag_slice_*` in field 10.

**Consequences** (story effects; **bold** = has political parts, queued for dawn):
- Quay and HQ: `csq_slice_intel_read` (start quest, give note, objective), `csq_slice_op_start` (start quest),
  `csq_slice_found_hatch`, `csq_slice_tally_slip` (Inspectable-safe), `csq_slice_quay_guard_fought`.
- Hold: `csq_slice_keeper_west_down`, `csq_slice_keeper_east_down`, `csq_slice_captives_freed` (flag,
  objective), `csq_slice_record_sneak`, `csq_slice_record_fight`, `csq_slice_threatened_captives`
  (`threatened_innocent`).
- Ida: `csq_slice_ida_met` (met, attitude suspicious), `csq_slice_ida_told`, `csq_slice_ida_candidate`
  (candidate, cooperative, optional objective), `csq_slice_ida_refused` (refused, objective),
  `csq_slice_ida_left` (flag, objective), `csq_slice_promised`.
- Ledger: `csq_slice_ledger_found` (both items, objective).
- Methods: **`csq_slice_blackmail`** (outcome, objective, attitude fearful; COMPROMISE_FIGURE, SET_INFORMANT,
  Architect 3); `csq_slice_factor_deceived` (flag, attitude trusting); **`csq_slice_frame_planted`** (take
  ledger, outcome, objective; Architect 3); **`csq_slice_frame_clean`** (RECORD_ATTACK framed, exposure 0);
  **`csq_slice_frame_seen`** (flag; RECORD_ATTACK framed, exposure 3); **`csq_slice_eliminate`** (outcome,
  objective, flag; REMOVE_FIGURE); **`csq_slice_eliminate_quiet`** (RECORD_ATTACK unknown, exposure 1;
  Ghost 2); **`csq_slice_eliminate_loud`** (RECORD_ATTACK adrian, exposure 4; Butcher 2);
  `csq_slice_promise_kept` (`kept_word`), `csq_slice_promise_broken` (`broke_deal`).
- Approaches: **`csq_slice_approach_sneak`** (Ghost 1), **`csq_slice_approach_fight`** (Butcher 1).
- Dawn: `csq_slice_dawn_marker` (flag `flag_slice_dawn_passed`; used by the op's success and failure
  outcomes and by every slice Sable event), **`csq_slice_night_partial`** (marker flag; DISRUPT sable
  resources 1, 2 nights).
- Fail-forward assignments: `op_slice_factor_squeeze` reuses **`csq_slice_blackmail`**;
  `op_slice_factor_removal` uses **`csq_slice_removal_by_contacts`** (the effects of `csq_slice_eliminate`
  and `csq_slice_eliminate_quiet` in one bundle, since an outcome holds one consequence).

**Key figure** `kf_slice_factor`: family `family_sable`, title "the Factor of House Sable", supports
resources 2, replacement delay 4, vulnerability "He cannot bring himself to burn a record, and he would
sooner be bought than ruined.", approaches `op_slice_warehouse`, `op_slice_factor_squeeze`,
`op_slice_factor_removal` (D5).

**Operations**
- `op_slice_warehouse` (T2 Infiltration, objective `rescue`, metadata; `steal` if the lead prefers),
  location `loc_slice_docks`, briefing "The Sable warehouse at the east end of the quay. People are held
  there, and the Factor keeps his books upstairs." `start_consequence` `csq_slice_op_start`. Success: quest
  completed. Progress: `flag_slice_captives_freed`. Outcomes: success (line in field 12, notoriety +5,
  `csq_slice_dawn_marker`); partial ("The people in the Sable hold are free. The Factor's books are still
  open.", notoriety +5, `csq_slice_night_partial`); failure ("The Sable warehouse still holds its people.",
  `csq_slice_dawn_marker`).
- `op_slice_factor_squeeze` (T5, objective `blackmail`, difficulty 3) and `op_slice_factor_removal` (T5,
  `eliminate`, difficulty 4): requirements `flag_slice_captives_freed` and no outcome recorded (squeeze
  also `ITEM_HELD` ledger). Success consequences: `csq_slice_blackmail`, `csq_slice_removal_by_contacts`.

**Family events** (all `family_sable`, priority 10, cooldown 0, consequence `csq_slice_dawn_marker`):
- `fe_slice_sable_squeezes_quay` (recover): outcome blackmail; figure compromised. "House Sable's
  counting-house called in every small debt on the Lowtown quay before breakfast. Someone always pays."
- `fe_slice_sable_strikes_draven` (retaliate): outcome frame, `flag_slice_frame_seen` not set; effect Draven
  Military −1 for 2 nights. "Before first light, Sable's people burned a Draven watch box on the quay.
  Nobody was inside, this time."
- `fe_slice_sable_doubts_frame` (investigate): outcome frame, `flag_slice_frame_seen`. "House Sable has its
  ledger back from a Draven box, and its watchers are asking why Draven would be so careless."
- `fe_slice_sable_prices_killer` (react): outcome eliminate; figure vacant. "House Sable has put a price on
  whoever killed its Factor. Every informant in Lowtown is counting strangers."

**Rumours** (priority 50, cooldown 3; story condition on the outcome, political on the reputation level):
- `rm_slice_new_master` (blackmail; Architect whispered+): "On the quay they say the Factor has a new master,
  and nobody knows whose face it wears."
- `rm_slice_handed_knives` (frame; Architect whispered+): "Draven and Sable are at each other's throats again.
  A few wonder who handed them the knives."
- `rm_slice_locked_door` (eliminate; Ghost whispered+): "Dockhands swear the Factor's door was shut from the
  inside, and nobody passed the guards."
- `rm_slice_through_the_guards` (eliminate; Butcher whispered+): "There's talk of a stranger who walked
  through Sable's guards and up the Factor's stair."

**Dialogue files:** `content/dialogue/slice_hq.dialogue` (`contact_packet`, `ida_dusk`),
`slice_docks.dialogue` (`hanne`, `reunion`, `watch_box`), `slice_warehouse.dialogue` (`hold`, `ida`,
`pay_desk`, `factor`, `factor_after`).

**World nodes** (existing components only): Inspectables (notebook pages, tally slip, drag marks under
`SensesReveal`, decoy ledgers, office aftermath, end note); NpcHooks used as object conversations with
verbs "Read", "Search", "Open" (packet, pay desk ×2, watch box, grate); `PresenceCondition`s (captives,
Bram ×2, Ida ×2, Factor, aftermath props, hatch door, grate hook, end note, Clara's page prop); Doors;
two `SavePoint`s; enemies with `feed_consequence`/`defeat_consequence` as listed.

## Art list
1890s northern European port; cold navy by default, warm by exception, crimson only for blood and
story marks (Art Bible §1, §3). Sable accent: charcoal `#1C1A1F` + pewter `#9AA0A8`; its shape motif here:
a pewter tally-tag on a cord (proposed). Draven: olive drab + iron.

**Characters** (32×32, four directions; portraits per §5.3 tiers)
- **Adrian:** existing approved design.
- **The Factor:** tall, narrow vampire, looks about fifty; dove-grey frock coat, charcoal waistcoat with pewter
  buttons, ink-stained cuffs, half-moon spectacles, watch chain with a brass counterweight; cooled skin.
  Portrait: 3 expressions (courteous, calculating, afraid).
- **Ida Kessel:** human, about thirty; plain brown wool dress, black clerk's sleeve protectors, hair pinned
  and coming loose, a long grey shawl crossed and knotted in front (her silhouette). 4 expressions.
- **Hanne Toller:** human, forties; oilskin apron, fingerless mittens, net needle; sits by a bollard lamp. 1–2.
- **Bram Toller:** human, thirties; lighterman's jersey, rolled sleeves, cap held in his hands. 1–2.
- **Captives (5, non-talking):** ordinary working clothes (a seamstress, two dockhands, a sailor, an older
  man); sitting together under blankets; no chains on show, no injuries (Q-37: dignity).
- **Sable quay guard** (guard archetype): charcoal pea coat, pewter buttons, flat cap, shuttered lantern.
- **Sable hold keeper** (brawler archetype): heavier build, leather apron, sleeves rolled, short cosh.
- **Feeding:** a close embrace with a brief crimson flash; no gore (Q-37).

**Places** (hero props)
- **HQ room** (`loc_demo_hq`): the refuge. Upper room above a chandler's; iron stove and kettle, rain on a
  window with masts beyond, Adrian's desk with lamp, notebook and packet, corkboard of pinned notes (the
  board), a chart of Lowtown weighted with stones (the map table), a small writing desk (roster), curtained
  bed alcove, reading chair (save point).
- **Lowtown quay** (`loc_slice_docks`): cobbles and gas lamps along a canal, moored lighters, a cast-iron
  crane, stacked crates and barrels, nets drying on poles, the Anchor tavern's warm window, the seamen's
  mission porch and bench, Draven's olive-and-iron watch box with its lamp and roster box, the Sable
  warehouse: brick, dark upper windows, pewter-grey gate, fenced yard, a grey cart, the canal hatch.
- **The warehouse** (`loc_slice_warehouse`): bales and tackle in the loading bay; crate aisles (cover); the
  hold: timber pen, iron grate, clean straw, blankets, one shared lantern, a water bucket; counting-room:
  shelves of fair-copy ledgers, pay desk, brass scale; the Factor's office: desk, green-shaded lamp,
  strongbox, window on the canal. Aftermath variant: chair on its side, ink spilled over a closed book.

## For the lead: canon to record
- Owner decisions of 2026-11-04 (Q-04 A, Q-37 A, Q-50 A for this figure, Q-59 A, no prologue) are not yet
  in GDD §17 or Narrative Bible §5, §11; their "Needs" lines in Roadmap M13 too.
- Proposed facts introduced here, for the owner at M14: the Factor (name, look, personality, vulnerability,
  vampire); Ida Kessel (recruit; former Sable clerk); Hanne and Bram Toller; Sable's "true book" and fair
  copies; Sable's human hirelings; a Draven town-watch box on the quay (NB §3 proposes Draven holds the
  watch); the HQ as a rented room above a chandler's in Lowtown; the casebook page's text and how Sable
  came to hold it; "the grey cart".
- Nothing settles Q-01, Q-02, Q-03, Q-08, Q-14 or Q-32: the page names no killer, no date and no vampire;
  the Factor never mentions Clara; no head is named.

## Decisions for the lead (options)
- **D1 Start at dusk.** A: new game = dusk, night 1, at `loc_demo_hq`/`rest` (NightCycle.reset and
  Main.start_location; a change to accepted M9 behaviour and its tests). **Recommended.** B: keep the opening
  night: no clock, no board planning, the dawn has no operation line. Degrades the slice.
- **D2 Night length.** 480 s is too short for a first run (about 10–15 min of free play). A: slice tuning of
  `NIGHT_SECONDS` to about 960 (first light at 120). **Recommended.** B: keep 480 and accept many partial dawns.
- **D3 Notoriety per method.** An operation has one success outcome. A: same notoriety (+5) for all;
  attribution, standing, events and rumours carry the difference. **Recommended for M13.** B: outcome
  variants with conditions on `OperationData` (an operation-model change: owner approval).
- **D4 Loud or quiet.** A: `defeat_consequence` on the quay guards (designed; gaps in field 8). B: an
  `alarm_consequence` export on `Guard`, applied on first ALARMED (a new hook: lead, possibly owner).
  **B recommended** if allowed; the content is the same either way.
- **D5 Key-figure lint** (three distinct approach operations). A: the night operation plus two fail-forward
  assignments (designed). B: relax the lint for in-operation approaches (a rule change).
- **D6 Eliminate.** A: decided in conversation, shown by aftermath (designed; Q-37; no vampire death rule
  shown). B: a duel: the Factor as an enemy shown by `PresenceCondition` (untested on enemies: hidden enemies
  may still think and engage music) or a new spawn-on-flag behaviour.
- **D7 Demo content in the slice build.** The M10 demo recruit and M11 demo events, rumours and test
  lieutenant could fire or show at the slice's dawn (`fe_demo_sable_takes_notice` competes for Sable's
  slot). Recommended: the slice build uses slice content only; demos stay in tests/fixtures. Priorities 10
  and 50 above outrank them as a fallback.
- **D8 Frame and relations.** Draven–Sable start Hostile, so framing changes no relation. Accept (the event
  shows it), or start the slice with Draven–Sable Distrustful (a canon/balance change).
- **D9 Key names in notes.** A: a `{action}` token in inspect lines filled by `InputGlyphs` (small UI
  addition). B: write keyboard and pad names in the text (breaks on other layouts).
- **D10 End of slice.** A: the end note (designed). B: a small end screen after it.
- **D11 Ida and turning.** A: `can_be_turned` false (designed). B: true, with consent conditions the slice
  can't meet, so asking shows the disclosure and an honest "not yet" (shows informed consent; adds HQ time).
- **Also:** the map table's Sable phrases are M11 greybox; the slice needs a final-text pass for at least
  Sable, or accepts greybox text in the slice.

---

## As built (M13)
What the build does differently from this note (M13 plan H10 and §5 Record; TDD §9 "The vertical slice
(M13)", §10.1 "As built (M13)"). The design above is unchanged and stays `[PROPOSED]`.
- **Lead decisions (H10):** D1 A (New Game from the title screen begins at dusk, night 1, at `loc_demo_hq`/`rest`),
  D2 A (`NIGHT_SECONDS` 960 counted seconds from leaving the HQ, first light when 120 seconds remain, i.e. after 840; the "built night is 480 s" line above no longer holds), D3 A,
  **D4 A** (not the recommended B: loud or quiet comes from the quay guards' `defeat_consequence`, and the gap
  in field 8 stays), D5 A, D6 A, D8 accepted, D9 A (`{action_name}` tokens), **D10 both** (the end note and an
  end-of-slice card after the dawn report), D11 A.
- **D7 differently:** the demo content is not removed from the build. New Game applies `csq_slice_new_game`
  (not in the contract), which sets `flag_slice_active`; every demo operation, event and rumour, the demo
  recruit's NPC and the HQ's yard door require that flag unset. The slice operations require it set.
- **Two more flags** (fourteen `flag_slice_*`): `flag_slice_active`, and `flag_slice_work_pending`, set by New Game
  and cleared by freeing the captives or any slice dawn (`csq_slice_dawn_marker`, `csq_slice_night_partial`).
  While it is set the HQ bed offers no Sleep, so a new player can't sleep the night away.
- **`obj_slice_read_intel` is optional:** skipping the packet never blocks completion.
- **`fe_slice_quiet_morning`:** a shared event (no family), priority 1, once only, while `flag_slice_active` is
  set and `flag_slice_dawn_passed` is not. It applies `csq_slice_dawn_marker`, so a dawn with no operation and
  no method still ends the slice.
- **Rumours are priority 60,** not 50: 50 tied with a demo rumour.
- **The HQ keeps `from_yard`** (still the first spawn; its door is hidden in the slice) and adds `from_quay`; it
  does not replace it. Ida by the stove shows while she is candidate, recruited or active.
- **The fail-forward assignments** need `flag_slice_active`, the captives free and no outcome (squeeze also the
  ledger), with no separate "a dawn has passed" condition. Their outcomes carry notoriety the note didn't set:
  success 5 for both, failure 5 (squeeze) and 10 (removal), partial none.
- `slice_warehouse.dialogue` has more titles than listed (`hold_asked`, `hold_freed`, `hold_freed_afraid`,
  `ida_choice`, `ida_promise`, `factor_decision`), all reached from the listed ones.

## As built (M14 writing pass, agent C)
- Objectives and the summary rewritten so each objective's first sentence is the next step (the HUD tracker shows the
  first sentence, `GuidanceSteps.first_sentence`). Ids, order and optional flags unchanged.
- Readable papers are `DOCUMENT` items with `body` (plan E3): the letter, Clara's page, a new `item_slice_notebook` (given by
  the new `csq_slice_notebook_read`, Inspectable-safe) and a new `item_slice_ledger_entry` (Adrian's copy of the page, given
  with the ledger). The tally slip and the ledger stay `EVIDENCE` (the Pocket, R13). All have `purpose` and `found_at`.
- Nineteen hint cards in `content/hints/` (plan E4), one per ability among them (plan 4A); their `flag_hint_*` and every
  `flag_visited_<location>` registered.
- Plan 4A (all six powers open in the slice for testing): the notebook adds Blood Frenzy and Predatory Grasp and says
  Blood Veil costs Blood; it never says how long Adrian has had them ("Some of it I've only tried once"). The end card
  says the powers were open for testing and the full game may grant them more slowly.
- The events, rumours, operation lines and assignment texts in `tools/content/build_m13_slice.gd` rewritten; effects,
  conditions and priorities unchanged. The briefing no longer says "upstairs" (the office is on the warehouse floor).
- The notebook names Blood Veil on the dash key; Shadow Step is gone (plan E1).
- The Factor's on-screen exit (R10): `slice_world_hooks.md`, "The Factor after his conversation".

## As built (M14 addendum 3, agent N: G7 the warehouse motive, G11 dialogue intent, G2/G3 text)
Everything below is `[PROPOSED]` for the owner's review. Plan: `.claude/plans/m14-ux-redesign.md` §4C.

**G7, motive before the plan (field 3, beats 1–2).** The owner did not understand why Adrian takes on the warehouse. A
required beat now comes before the board offers it, delivered by a letter and a conversation, with no text panel:
- **Hanne Toller waits by the stove nook at dusk** (`HanneHq`, `slice_hq.dialogue` `hanne_hq`). A man on the quay
  pressed the letter on her for Adrian; she brought it up. Before the letter is read she only sends Adrian to it.
- **The letter** (`contact_packet`) now also says who it is for and why ("the newspaper man who pays for news of the
  gone ones"), that "five or six" are held, among them the grain-shed lads and the netmender's brother, that the true
  book names every buyer, and that the boat "could be tonight, could be a week". Adrian's last line sends him to Hanne.
- **Hanne's scene** covers the rest: her brother Bram is one of them; why a stranger writes to Adrian and not the watch
  (the watch on the quay is Draven's, and Draven's men drink with Sable's); why Adrian goes (he wrote about the missing
  once, his editor spiked it, he never stopped asking: Narrative Bible §4's proposed "why former"); what he hopes to
  gain (the people first, then the Factor's true book, whose buyers lead to whoever is paying); and what is uncertain
  (how many, when the boat comes, where the canal way is, and whether the letter is Sable's bait). One choice of stance
  (commit, cautious, sarcastic) with no state of its own.
- **The gate:** `flag_slice_briefing_pending`, set by New Game (`csq_slice_new_game`), cleared by Hanne's scene
  (`csq_slice_briefed`, which also sets `flag_slice_heard_hanne`) or by freeing the captives (`csq_slice_captives_freed`).
  A dawn does not clear it: if Adrian skipped her, Hanne is still by the stove the next dusk and the board still waits.
  `op_slice_warehouse` requires it unset; Hanne at the HQ is present while it is set; `hint_board` waits for it. A
  pending flag rather than a "briefed" one, so a save from before this change plans as before.
- **The guidance step:** a new first objective, `obj_slice_hear_hanne` ("Hear out Hanne Toller by the stove. She brought
  a letter for you: it's on your desk."), required. New Game now starts the quest, so the objective notice, the journal
  and the map's ring (`place_hq`) point to her from the first moment. Done by her scene or by freeing the captives.
  Old saves (quest active, step never done) stay safe: `csq_slice_ledger_found` and every method bundle (blackmail,
  frame planted, eliminate, the removal assignment) also complete it, before the convergence objective, so completion
  is never blocked. The cost: an old save loaded mid-night shows "Hear out Hanne" as its next step until the next of
  those bundles fires (a v7 save migration marking it done for active quests would remove that; not in my files).
- **On the quay** Hanne greets Adrian ("You came, then.") instead of telling Bram's story again once
  `flag_slice_heard_hanne` is set. Her tip and the hatch are unchanged.
- **The board's briefing** now says why: "Sable keeps people in its east-end warehouse till a boat takes them. Get them
  out. The Factor's true book names every buyer."
- `obj_slice_read_intel` stays optional in data: making it required would block completion in saves that skipped the
  letter. The beat is required in play because the board needs it, and `obj_slice_hear_hanne` is the required step. The quay door is not gated, so a player can still
  walk out without planning, as before (listed for the lead).
- **New `[PROPOSED]` facts:** Adrian pays quay informants for news of the missing; the contact gave the letter to Hanne;
  the contact counts "five or six" (the tally slip's "six" stays the count); Hanne knows Adrian by name and comes to
  his rooms; the letter might be Sable's bait (raised, never resolved: it is not).

**G11, intent and clarification beats.** No labels (GDD §8A.2 still holds): the line itself says what Adrian means.
Before each irreversible choice the other person reacts or states the terms back, and Adrian commits or steps back.
Every consequence, condition, flag, approach id and recruit state is unchanged; stepping back records nothing.
- **Bram** (`hold`): the threat reads as one ("Talk, and you'll answer to me"). New `hold_threat`: Bram names it a
  threat; "It is." records `threatened_innocent` as before; "No. Sable will come asking." frees them with no tag.
- **Ida** (`ida`): "You wrote them down as cargo. I owe you nothing." leads to the new `ida_dismiss`: she says she will
  take a boat alone and not be seen again; "Go, then." applies `csq_slice_ida_left` as before; "Wait." returns to her
  choice. The promise says what it binds ("Sable never gets that book back") and the refusal says why ("I may have to
  let that book go").
- **The Factor** (`factor`): "Count your losses. I'm going" says it is the way out. At the decision each line says what
  it is: terms over the ledger, the Draven lie, "I came here to end you", or leaving. Three new beats: `factor_terms`
  (he states the terms: "You'd own me."), `factor_draven` (he believes it, and says his house will answer Draven and the
  quay will pay), `factor_end` (his house will want the killer's name, and a new name goes in his chair: F-05, F-34).
  Each commits with the old consequences or steps back to `factor_decision`.
- **The watch box:** with the promise made, Adrian says before the choice that planting the book breaks it.
- **Audited, no change needed:** the packet, Hanne on the quay, the pay desk, Ida at dusk (small choices, no state);
  Ida's offer (its refusal follows an earlier threat, which now has its own beat).

**G2/G3, text.** The notebook (desk and item) teaches Blood Veil, Enhanced Senses and feeding only; feeding closes
Adrian's wounds (Health); no Blood meter or cost anywhere. Hints: `hint_blood_bolt`, `hint_blood_low` and
`hint_grasped` are out of play (moved to `R:\repos\bas-archive\m14-removed-content\`; their seen flags stay
registered for old saves); `hint_grasp` (agent E's gate-yard zone keeps the id) now teaches Blood Veil; `hint_hold`,
`hint_staggered` and `hint_senses` lose Frenzy, Blood and cost. Beat 5's "Bolt" and the onboarding notebook list above
are the M13 design record.

## As built (M14 addendum 4, agent N: H2 voice, H3 memory, H4 reactivity, H7 the Factor's entrance)
All `[PROPOSED]`; profiles in Narrative Bible §3A. Choices, consequences, flags, quest effects, approach ids and recruit
states of the earlier passes are unchanged; every addition is lines, branches and three memory flags.
- **Memory:** `story.talks_with("char_…")` (the saved `talks_<id>` counter; agent L's NpcHook records a talk's end)
  and `story.talked_recently` (not saved). Every quay person introduces themselves once, acknowledges Adrian after,
  and ends a pestering in character (Hanne after her tip, Pell, Marta, the dockhands, Bram, Ida, the Factor).
- **Told once (saved flags):** `flag_slice_factor_met` (`csq_slice_factor_met`, the entrance), `flag_slice_reunion_seen`
  (`csq_slice_reunion_seen`: the quay reunion, whether Adrian talks to Hanne or to Bram first; then `hanne_after`,
  `hanne_morning` and `reunion_again`), `flag_slice_ida_dusk_heard` (`csq_slice_ida_dusk_heard`: Ida's account of the
  night; then `ida_dusk_again`, `ida_on_the_books`).
- **Reactivity:** `flag_seen_fight_<id>` and `flag_seen_body_<id>` (agent L sets them) for Hanne, Pell, Marta and the
  dockhands; `flag_seen_fight_` for Bram and Ida in the hold. Hearsay: the loud gate (`flag_slice_quay_fight`), the
  captives home, and the next night's news by the quest outcome (`fishwife_news`, `hanne_morning`), worded as the
  rumours are.
- **H7, the Factor's entrance** (`factor_entrance`): agent L's office trigger plays it once (the manual talk does, if
  it never ran). He finishes his sum before looking up, then reacts to the hold (emptied or not), the gate (loud or
  quiet) and the ledger, and flows into `factor_offer` ("Name your figure"), which a later talk reaches after
  acknowledging the first ("You again", or "Back so soon?" right after).
- **Expressions:** `[#face=…]` on the lines where a face matters (agent V's portraits).

## As built (M14 §4G, F2: the voice pass)
- **Scope:** a voice pass across the three slice dialogue files, by profiles in the Narrative Bible ("As built (M14
  §4G, F2): voice profiles").
- **Bram's count corrected:** six in the hold plus Ida.
- **Foreshadowing:** the Factor names the quay squeeze before blackmail, and the loud attribution before a killing.
- **Memory and impatience:** Bram answers news of Hanne; Hanne recalls her doubt; Ida names a broken promise; the
  Factor turns curt on a third undecided visit; Hanne withdraws her welcome after a threat.
- All `[PROPOSED]`.
