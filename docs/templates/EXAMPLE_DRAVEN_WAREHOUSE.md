# Worked example: the Draven warehouse (illustrative only)

> **Illustrative only.** This is not a real quest. It is not canon and not scheduled.
>
> - It shows both templates filled in, using the owner's own example from the requirement (GDD §8A).
> - Every id carries `_ex_` so it can never collide with real content.
> - The dockworker is an example character. Under Q-55 only named, important NPCs get an attitude; he is
>   treated here as one because he can become a recurring contact. A one-scene NPC would use flags.
> - The vertical slice's warehouse (Roadmap M13) is a Sable site and is a separate thing.
> - Lines of dialogue below are samples of the format, not approved writing.
> - **Vocabulary not yet available (Q-53):** the bribe needs money effects (excluded for now); a real quest
>   would record it with story flags. The side-door key and the evidence items need item conditions and
>   effects, **available since M7** (Q-20 decided: `ITEM_HELD`, `GIVE_ITEM`, `TAKE_ITEM`).

## Quest note

```markdown
# quest_ex_draven_warehouse: The Quiet Warehouse
Act: none (illustrative)   Critical path: n/a   Templates: T1 Investigation, then T2 Infiltration
Status: illustrative example, 2026-11-01
```

### 1. Quest ID and title
`quest_ex_draven_warehouse`, "The Quiet Warehouse". It is an investigation (T1) that leads into an
infiltration (T2).

### 2. Narrative purpose
- Adrian follows the disappearances he was investigating as a journalist (Narrative Bible §1, F-09) to a
  House Draven warehouse in the Lowtown Docks.
- It shows that he still works like a journalist.
- It tests how he treats a frightened human who knows something.

### 3. Starting conditions
- `flag_ex_warehouse_lead` is set, by a rumour or briefing that points to the warehouse.
- The operation is chosen at dusk (GDD §8.2).

### 4. Characters involved

| Character | Id | Is | Wants | Fears | Line they won't cross | Starting attitude |
|---|---|---|---|---|---|---|
| A dockworker | `char_ex_dockworker` | An innocent human. He works the quay and is not knowingly part of the establishment | To keep his job and keep his family safe | Draven; being seen talking | Won't go inside the warehouse himself | suspicious |
| Draven guards | (encounter, not characters) | Vampire enforcers and human hirelings | – | – | – | – |

Seraphina does not appear.

### 5. Primary objective
Get inside the warehouse and find out what the shipment is.

### 6. Required information and discoveries
- **Required, on every approach:** the shipment record inside the warehouse (`item_ex_shipment_record`,
  evidence). It ties the shipment to the disappearances.
- **Optional, from the dockworker:**
  - the guard rotation (`flag_ex_knows_rotation`), which makes sneaking easier;
  - the missing workers' names (`item_ex_missing_workers_list`);
  - the side-door key (`item_ex_side_door_key`).
- None of the required information depends on the dockworker.

### 7. Dialogue opportunities
- **The dockworker on the quay** (dialogue note below). Level 1 variations; it opens the Level 2
  side-door approach.
- **The gate guard:** a short bribe exchange (Level 2).
- **After convergence:** the dockworker again, if he is reachable. His lines read his attitude
  (Level 1).

### 8. Available approaches

| Approach | Level | Verbs and template | Available if | What the player does differently | Cost or risk |
|---|---|---|---|---|---|
| Sneak in | 2 | Sneak (Q-19) | **Always** | Reads patrols and slips through; the rotation tip opens a shorter route | An alarm turns it into a fight or an escape |
| Bribe the gate guard | 2 | Talk, plus money (money effects excluded for now) | Has enough money | A short conversation, then walks in through the front | The guard remembers Adrian (exposure) |
| Side-door key | 2 | Investigate, plus a key item (item conditions available since M7, Q-20) | `item_ex_side_door_key` | A quiet route through the back, past an evidence room | Implicates the dockworker if Draven investigates |
| Force the gate | 2 | Fight (T4-style encounter) | **Always** | A combat encounter at the gate | Loud: notoriety, and attributed to Adrian |

### 9. Branching outcomes (the dockworker conversation)

| Outcome | Reached by | Information gained | Dockworker afterwards | Opportunities |
|---|---|---|---|---|
| Contact | Diplomatic: offers protection | How the warehouse operates; the side-door key | cooperative | Later, a possible Docks informant (GDD §12.4.8) |
| Frightened witness | Intimidating | The guard rotation | fearful | None. He may become a hostile witness if the warehouse is hit loudly |
| False trust | Deceptive: claims to act for people who outrank Draven | The guard rotation; the night the shipment leaves | trusting, until the lie is discovered | The cover could be used once more |
| Connected case | Investigative: asks about the missing crew (unlocked) | The missing workers' names | neutral | Extra evidence for a stronger public exposure later |
| Silence | Adrian leaves | Nothing | suspicious | None |

None of these is Level 3. A Level 3 decision would come later, for example whether Adrian publishes the
shipment evidence or uses it to blackmail someone (GDD §12.2).

### 10. Persistent state changes

| Id | Kind | Set by | Read by |
|---|---|---|---|
| `char_ex_dockworker` | NPC attitude | The conversation; the discovery rule | Follow-up lines; the later informant opportunity |
| `flag_ex_dockworker_contact` | Flag | Contact outcome | The informant opportunity |
| `flag_ex_dockworker_deceived` | Flag | False-trust outcome | The discovery rule (field 12) |
| `flag_ex_deception_discovered` | Flag | The discovery rule | The dockworker's later lines |
| `quest_ex_draven_warehouse` approach | Quest record | The access approach used | Dawn-report wording; Draven's investigation |
| `item_ex_shipment_record`, `item_ex_missing_workers_list` | Evidence | Convergence; Connected-case outcome | The follow-up quest |
| `threatened_innocent` | Choice tag | Intimidating response (Q-57, decided) | Recruits' loyalty rules; Seraphina's reading of Adrian's record |

### 11. Immediate consequences
- The dockworker reacts at once, and his attitude changes.
- **Bribe:** money is spent.
- **Force:** a fight and an alarm.
- **Sneak or key:** nothing, if Adrian is unseen.

### 12. Delayed consequences
All of these apply at dawn, through `Factions`, as part of the night's outcome. As built in M11 each is
authored in the outcome's consequence: `RECORD_ATTACK` for who is blamed (with its exposure),
`ADD_REPUTATION` for the Butcher or the Ghost, and a `HarmEventData` in `harm` for any Civilian Harm.

- **Force the gate:**
  - notoriety rises, and the attack is attributed to Adrian;
  - Butcher reputation tags, only if the fight was bloody (GDD §12.6).
- **Sneak or key, unseen:**
  - attribution is unknown, and Ghost reputation tags are added;
  - Draven may run an Investigate event at a later dawn (GDD §12.4.4).
- **Deception discovered:** a deterministic rule.
  - It triggers if `flag_ex_deception_discovered` is not yet set, `flag_ex_dockworker_deceived` is set,
    and a Draven Investigate event fires for this break-in.
  - Then the flag is set and the dockworker becomes hostile.
  - There is no roll.
- **Frightened witness after a loud attack:** he reports Adrian, which adds exposure as a hostile witness
  (GDD §12.7).
- **Civilian Harm:** none, unless harm actually happens. If the dockworker is hurt in a fight, the harm
  event is authored as accidental or reckless, depending on the circumstances.

### 13. Relationships and faction effects
- **Dockworker:** his attitude, as in field 9.
- **Recruits:** under Q-57 (decided), `threatened_innocent` lowers loyalty for recruits who
  value protecting humans. Offering protection has no automatic effect, because loyalty is never gifted.
- **Seraphina:**
  - not present;
  - if she later learns he was threatened, she reads it as strain;
  - threatening his family would cross hard line 2, so it is not offered;
  - the Deceptive response never invokes her name or her contacts, which would cross hard line 4.
- **Families:** changes come only from the access approach's outcome, at dawn. The Draven–Sable
  relation does not change unless Adrian later leaks the evidence, which is a separate operation.
- **Reputation:** comes from the access outcome, never from how Adrian spoke to the dockworker (Q-54).

### 14. Failure and recovery conditions
- **Alarm:** a fight or an escape (Q-19). If Adrian escapes, the quest stays active for another night.
- **Dawn arrives first:** a partial result, and the quest stays active (fail forward, Q-21, decided).
- **Dockworker hurt, dead or hostile:** his information and the key approach are lost, but Sneak and
  Force still reach the shipment.
- No permanent failure.

### 15. Convergence point
- **Objective:** `obj_ex_find_shipment_record`. Every approach ends with Adrian holding
  `item_ex_shipment_record`.
- **What stays different between paths:**
  - the dockworker's attitude;
  - the extra evidence;
  - the access approach and its attribution;
  - whether a lie is waiting to be discovered.

### 16. Connection to subsequent quests
- It unlocks an illustrative follow-up: what to do with the shipment.
- That follow-up reads:
  - `flag_ex_dockworker_contact`: is there an inside helper?
  - the attribution: is Draven expecting Adrian?
  - `item_ex_missing_workers_list`: is a stronger exposure possible?
- Nothing here feeds the finale directly.

### 17. Testing requirements

**GdUnit4 quest path tests:**
- each dialogue outcome followed by the Sneak approach;
- Contact followed by the key approach;
- Force from the starting state.

Each test asserts convergence and the field 10 state.

**Other checks:**
- A discovery-rule test: the same state gives the same result every time.
- Lint: Sneak and Force have no conditions; every id resolves.
- A save round trip at dawn keeps the attitude, flags, items and approach.
- Each outcome is reachable from the debug menu.

---

## Dialogue note: the dockworker on the quay

```markdown
# dlg_ex_dockworker_quay: The dockworker on the quay
Quest: quest_ex_draven_warehouse (field 7)   Level: 1, and the gateway to a Level 2 approach
Status: illustrative example
```

### 1. Speaker
- `char_ex_dockworker`, starting attitude **suspicious**.
- He wants Adrian gone before anyone sees them talking.
- He won't set foot in the warehouse.

### 2. Context
- On the quay, at night, within sight of the warehouse.
- Adrian knows only the rumour. He wants to know what the shipment is and how to get inside.

### 3. Dialogue
- **DOCKWORKER:** "Not a good night to be asking questions here, friend."
- **Variant**, if the Butcher reputation is at least whispered: "I know what you are. I saw nothing. I
  swear it."

### 4. Player responses

| # | Approach | Adrian's line | Available if | Consequence | Next |
|---|---|---|---|---|---|
| 1 | Diplomatic | "Draven won't protect you when this goes wrong. I might." | Always | `csq_ex_dockworker_contact` | contact |
| 2 | Intimidating | "Look at me carefully. Then decide if I'm someone you refuse." | Always | `csq_ex_dockworker_frightened` | frightened |
| 3 | Deceptive | "I'm here for people who outrank Draven. They want this kept quiet." | Always | `csq_ex_dockworker_deceived` | false_trust |
| 4 | Investigative | "Three men off this quay never came home. You worked beside them." | `flag_ex_saw_missing_notices` (the notices on the quay; shows a cue) | `csq_ex_dockworker_case` | connected |
| 5 | – | (Leave) | Always | None | end |

Not offered: Empathetic and Sarcastic. Here they would repeat response 1, and sarcasm would be out of
place with a frightened man.

### 5. Conditions
- `reputation_level(butcher) >= whispered`, for the opening variant. **Not available to dialogue as built in
  M11** (Q-53 approved no reputation condition): a real note would read a flag that a family event sets.
- `has_flag(flag_ex_saw_missing_notices)`, for response 4.

### 6. Consequences
All of them are local. **This conversation changes nothing at dawn by itself.**

| Bundle | Effects |
|---|---|
| `csq_ex_dockworker_contact` | Attitude becomes cooperative; set `flag_ex_dockworker_contact`; give `item_ex_side_door_key` |
| `csq_ex_dockworker_frightened` | Attitude becomes fearful; set `flag_ex_knows_rotation`; record the `threatened_innocent` tag (Q-57) |
| `csq_ex_dockworker_deceived` | Attitude becomes trusting; set `flag_ex_dockworker_deceived` and `flag_ex_knows_rotation` |
| `csq_ex_dockworker_case` | Attitude stays neutral; give `item_ex_missing_workers_list` |

### 7. Follow-up dialogue
- **contact:** "Side door, by the crane. Don't make me regret this."
- **frightened:** "Guards change at the bell. Now go. Please."
- **false_trust:** "Nobody told me. It sails on the next tide, sir."
- **connected:** he names the crew, and Adrian writes the names down.
- **Later:**
  - his greeting follows his attitude;
  - if the lie is discovered, he refuses to speak to Adrian at all.

### 8. Characterization requirements
- **Adrian.**
  - The menace is presence, never a threat to the man's family.
  - The lie never uses Seraphina's name.
  - The investigative line is the journalist noticing a detail (Narrative Bible §4).
- **The dockworker.** Frightened and practical. He is not a villain, and every branch lets him stay
  human.
