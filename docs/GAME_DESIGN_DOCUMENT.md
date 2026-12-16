# Blood & Sovereignty: Game Design Document

**Working title.**
Authority: game design (the GDD's `[ESTABLISHED]` statements and its current sections; story canon defers to the
Narrative Bible; see [AUTHORITY.md](governance/AUTHORITY.md)). Status: current. Last reviewed: 2026-11-11 (decision
status reconciled against the [decision register](decisions/README.md)).

Version 0.1, 2026-11-01. Status: draft for owner review. `[SUPERSEDED 2026-11-11 by the header above (ADR-0022)]`:
the document has carried owner decisions since 2026-11-01. Each part's status is its tag, its "As built" note and
its entry in the [decision register](decisions/README.md).

Related documents:
[Narrative Bible](NARRATIVE_BIBLE.md) (story canon, source of truth) ·
[Technical Design](TECHNICAL_DESIGN_DOCUMENT.md) ·
[Art Bible](ART_BIBLE.md) ·
[Roadmap](ROADMAP.md)

## How to read this document

| Tag | Meaning |
|---|---|
| `[ESTABLISHED]` | Decided by the project owner. Build to it. |
| `[PROPOSED]` | A design suggestion. Prototype it if useful, but it is **not decided**. |
| `[OPEN Q-xx]` | Unresolved. See the master list in §17. |

Story facts are summarised here. The **Narrative Bible is authoritative** for anything about story or
characters.

---

## 1. Game overview

| | |
|---|---|
| Genre | Gothic dark-fantasy **action-adventure RPG** with a central romance narrative; political intrigue is the differentiator (§1A) `[ESTABLISHED]` |
| Perspective | Top-down 2D, pixel art `[ESTABLISHED]` |
| Players | Single-player only `[ESTABLISHED]` |
| Platform | Windows PC first `[ESTABLISHED]` |
| Engine | Godot 4.x with GDScript `[ESTABLISHED]`; 4.7 specifically `[PROPOSED]` (latest stable as of 2026-11-01 is 4.7.2) |
| Length | About 4–6 hours for the main story `[ESTABLISHED]` |
| Tone | Stylised gothic: atmospheric, character-driven, morally ambiguous; beautiful rather than grim or muddy `[ESTABLISHED]` |

**One-sentence description** `[ESTABLISHED]` (§1A): *A gothic action-adventure RPG where a newly turned
vampire builds an independent faction, wages war against four ancient vampire families, and navigates a
dangerous romance while deciding what kind of ruler he will become.*

**Design references** `[ESTABLISHED]` (inspiration only; we copy no characters, art, story or assets):

| Reference | What we take from it |
|---|---|
| Stardew Valley | Readable top-down perspective; approachable exploration |
| Eastward | Detailed pixel-art environments and atmosphere |
| Moonlighter | Accessible top-down action combat |
| Vampire: The Masquerade | Vampire politics, factions, moral ambiguity, supernatural society (see the vocabulary guardrails in Narrative Bible §2) |

---

## 1A. Genre and creative identity

`[ESTABLISHED]` (owner, 2026-11-01)

**Blood & Sovereignty is a gothic dark-fantasy action-adventure RPG with a central romance narrative.**

> *A gothic action-adventure RPG where a newly turned vampire builds an independent faction, wages war
> against four ancient vampire families, and navigates a dangerous romance while deciding what kind of
> ruler he will become.*

### 1A.1 The genre hierarchy
`[ESTABLISHED]`

| # | Layer | What it means | Where the design delivers it |
|---|---|---|---|
| 1 | **Action** | Real-time combat, supernatural abilities, encounters and satisfying player control | Combat pillar; §9 (combat, abilities, enemies) |
| 2 | **Adventure** | Top-down exploration of Gravenholm: locations, secrets, characters and the hidden vampire world | Exploration pillar; §8 (night cycle, investigation, Enhanced Senses) |
| 3 | **Fantasy** | Vampires, supernatural powers, ancient families, gothic atmosphere and dark-fantasy worldbuilding | Narrative Bible §1–3; Art Bible |
| 4 | **Romance** | Adrian and Seraphina's relationship: central and unavoidable, developing romantically in Act III. The player influences how it develops and ends | §7A |
| 5 | **Political intrigue** | Recruitment, espionage, manipulation, faction rivalries and warfare. This is what sets the game apart from a conventional action-adventure RPG | Recruitment and Manipulation pillars; §10–§12, §14 |

### 1A.2 What the game is not
`[ESTABLISHED]`
- The political systems are a major differentiator, but this is **not primarily a political strategy
  game, a grand-strategy game or a management simulator**.
- Players experience the political conflict **through Adrian's perspective**: exploring the world,
  investigating, talking to characters, recruiting allies, carrying out operations and fighting enemies.
- The game stays **approachable as an action-adventure**. Political systems support the adventure and the
  story; they do not overwhelm them with spreadsheets, menus or complex management mechanics.

### 1A.3 The intended experience
`[ESTABLISHED]`
- Exploration and discovery.
- Engaging real-time action combat.
- Character-driven storytelling.
- Supernatural dark-fantasy worldbuilding.
- Meaningful recruitment and player choices.
- Political intrigue and faction conflict.
- A central romance with outcomes the player influences.

### 1A.3a Emotional identity
`[ESTABLISHED]` (owner, 2026-11-03; applies to every milestone and every discipline)
- Blood & Sovereignty is gothic dark fantasy that is also **cozy, comforting, beautiful and relaxing**. It
  combines gothic dark fantasy, cozy and welcoming places, melancholic beauty, mystery and supernatural
  tension, and *occasional* genuine dread and danger.
- It is **never relentlessly dark, grim, oppressive or sinister.** Gothic does not mean depressing; cozy
  does not mean childish.
- Gravenholm is a beautiful, functioning 1890s town with something deeply wrong underneath: a place players
  enjoy returning to, although its world holds violence, tragedy and supernatural danger.
- The HQ is a home and a refuge. Ordinary streets and rooms are atmospheric and inviting. Supernatural places
  bring unsettling textures as an intentional contrast. Danger can be tense and threatening, and calm returns
  when it passes.
- **Audio direction** (Q-24, Q-25, decided 2026-11-03): restrained gothic chamber music (strings, piano,
  organ, subtle low drones); streets with gentle piano and strings, rain, wind, harbour, distant bells and
  warm gas lamps, and no constant ominous drones; interiors with fires, clocks, wooden floors and quiet room
  tone; the HQ warm, gentle and lived-in; unsettling textures and lower tones only in supernatural places;
  combat clear, readable, tense and energetic. No dialogue voice acting; non-verbal vocalisations are sound
  effects. No AI-generated audio without a separate owner decision. Details: Art Bible §14.
- **As built (M12):** the audio foundation and the demo's sounds; what was chosen and what to listen for at
  M14 are in Art Bible §14.7, the architecture in TDD §9 "Audio (M12)". Nothing in it is approved yet.
- **As built (M14): the HQ as a refuge** (owner's R6–R8, 2026-11-07; TDD §9 "The UX redesign (M14)"; `[PROPOSED]`
  presentation, art `candidate`):
  - **No ticking clock anywhere** (owner, R6). Interior room tone is now soft rain heard through the walls. This
    narrows the "clocks" in the audio direction above to what is seen, not heard. The tower clock that strikes
    as Adrian leaves the HQ at dusk is a one-off cue and stays.
  - **A visible, animated fireplace** on the HQ's back wall, with a warm light that follows the flames (R7). The
    crackle plays only while a fire is visible in the room; the study, which shows no fire, no longer plays one.
  - **A soft typing sound** while dialogue text appears (R8): quiet, never on every letter, silent on spaces and
    punctuation, with a "Text sounds" on/off setting (per machine).
  - The HQ is recomposed as a lived-in upper room: the bed in a curtained alcove, a kitchen corner, Adrian's coat
    by the quay door, books, a window seat; the middle of the room stays open (Art Bible §11.4).

### 1A.4 How the identity fits existing decisions
`[ESTABLISHED]` (approved by the owner on 2026-11-01; nothing below changes a system):

- **"Action" comes first as the way the game is played, not as the largest share of play time.**
  - Every moment is played directly, in real time, through Adrian. There are no turn-based battles, and
    he never commands units from a map.
  - Combat stays **mandatory but not dominant**, at about **25–35% of play time** (§9, Q-44). The rest
    of that real-time play is exploration, investigation, sneaking and conversation.
- **Pillars and layers are different things.** The pillars (§2) are what the player *does*. The genre
  layers describe what kind of game those activities add up to. Fantasy and Romance are carried by the
  world, the characters and the story, not by mechanics of their own; the romance deliberately has no
  separate mode (§7A.1).
- **"A dangerous romance"** means danger *to the relationship and to Adrian's integrity*, through hard
  lines, rupture and no guaranteed happy ending (§7A.3). It does not put Seraphina's life at risk: her
  survival is guaranteed (§7A.4).
- **"What kind of ruler he will become"** is the central question already established in Narrative Bible
  §6. It does not settle the endings (Q-07): refusing to rule is also an answer to it.
- **Existing management systems stay as designed**: the HQ, the operations board, assignments and the
  family simulation. This identity governs **how they are presented and how much time they take**, not
  what they are.

### 1A.5 Presentation guidelines for political systems
These guidelines put §1A.2 into practice without adding mechanics. Two are `[ESTABLISHED]` (Q-51 and the
HQ target); the rest are `[PROPOSED]`.

- **Politics through Adrian's eyes.** Political state reaches the player as places, people, reports,
  briefings, rumours and dialogue. The HQ board is presented as an **in-world map table** covered in notes,
  intercepted letters and informants' reports, not as a spreadsheet.
- **No political numbers on screen** `[ESTABLISHED]` (Q-51). Family attributes and relations, like
  reputation, Civilian Harm, loyalty and relationship state (Q-17, Q-43, Q-48), are never shown as
  numbers. They reach the player as qualitative intelligence whose precision depends on how good
  Adrian's intelligence is (§12.4.8).
- **Short HQ phases** `[ESTABLISHED]`. Dusk and dawn at the HQ take a few minutes; most of each night is
  spent in Gravenholm under direct control.
  - **Target: about 15% or less of total play time** on HQ **planning and administrative report
    screens**.
  - It is a **soft production and usability target**, not a rigid gameplay restriction.
  - It is measured with the debug timer (TDD §11) and judged in playtesting.
  - **Not counted:** narrative conversations, character interactions, and optional exploration of the
    HQ.
  - **If it is exceeded**, look first for unnecessary interface complexity or repetitive management steps.
    Do not automatically remove meaningful content.
- **Important political outcomes are felt in the world.** Assigned operations still resolve as text at
  dawn, but the outcomes that matter also show up as a scene, a conversation, a mission or a visible
  change somewhere Adrian goes.
- **Rule of thumb for future features:** when something could be delivered either as a menu or
  management layer, or as something Adrian does in the world, prefer the world version unless it is
  unaffordable.

---

## 2. Core pillars

`[ESTABLISHED]` (revised 2026-11-01; supersedes the brief's original four pillars of Exploration,
Missions, Faction management and Politics):

1. **Exploration.** Discover Gravenholm, its people and its secrets.
2. **Recruitment.** Build and develop an independent fifth vampire faction: recruits, loyalty, the
   headquarters (§10, §11).
3. **Manipulation.** Weaken the four families through political manoeuvring, espionage, deception and
   their own internal conflicts (§12).
4. **Combat.** Fight when diplomacy, infiltration and manipulation are not enough, or when the player
   deliberately chooses violence (§9).

`[ESTABLISHED]` **Adrian dismantles the families through both political manipulation and aggressive
operations.** The player uses whichever methods best serve their objectives. No method is the
"correct" one, and every method has consequences.

The pillars are what the player **does**; the genre identity (§1A) is what kind of game those activities
add up to: an action-adventure first, with political intrigue as its differentiator.

`[PROPOSED]` **Missions are the vehicle, not a pillar.** Operations (§8.4, §12.3) are how the player acts
on the Recruitment, Manipulation and Combat pillars.

`[PROPOSED]` **Design test for any feature:** it must feed at least two pillars. Example: Enhanced Senses
is a combat ability (it shows enemy weak points) **and** an exploration and manipulation tool (it shows
clues and secrets to exploit). A feature that serves only one pillar has to justify its cost.

---

## 3. Story premise

Full canon: [Narrative Bible §4–6](NARRATIVE_BIBLE.md#4-adrian-vale-protagonist).

`[ESTABLISHED]` Investigative journalist Adrian Vale uncovers vampires holding humans captive in
Gravenholm. He is caught, mortally wounded and turned by an unknown vampire. His younger sister Clara,
whom he raised, searches for him, gets too close, and is abducted and killed by vampires. Adrian sets out
for revenge, learns that the four-family system simply replaces anyone he kills, and sets out instead to
destroy that system and build something different, without becoming what he hates.

---

## 4. Setting

`[ESTABLISHED]` **Gravenholm**, a fictional gothic European town secretly governed by four vampire
families.

- `[ESTABLISHED]` Era: **the 1890s** (gaslight, newspapers, photography, no phones). Q-05, decided
  2026-11-01.
- `[ESTABLISHED]` **Gravenholm is a fictional northern European port city** with period-inspired
  gothic architecture rather than strict historical reconstruction. Q-26, decided 2026-11-01.
- `[PROPOSED]` About five compact districts, each tied to a family. See
  [Narrative Bible §1](NARRATIVE_BIBLE.md#1-gravenholm).
- `[PROPOSED]` **The game is played at night.** Daytime passes at the headquarters while vampires sleep
  (§8). This fits the vampire premise, gives the art its night palette for free, and gives every outing
  a natural deadline (dawn).

### 4.1 The town vision (owner, M14 addendum 4, 2026-11-11)

The owner's direction:
- **Gravenholm is a larger, interconnected, lived-in town.** The vertical slice's Lowtown Docks and its warehouse
  are one district of it, never the whole map.
- **The feeling:** a lively northern European settlement where people live, work, socialise and gather. Warmth,
  beauty and ordinary human life sit beneath the gothic atmosphere.
- **The inspiration:** the sense of place of Stardew Valley's central town square, adapted to the 1890s gothic setting.
  Nothing is copied.
- **The families:** their influence works *inside* a functioning town; the town is not a vampire dungeon. This matches
  the emotional identity in §1A.

`[PROPOSED]` The shape that follows from it, for the main-story milestones (M15–M17):
- **The central square** is the heart of the town and a major future location: a market, cafés, shops, a fountain or
  well, people crossing and gathering, and lamplight. It is where districts meet and where news, rumour and the
  families' public faces show. On the map it is the Old Town's market square, promoted to the town centre.
- **Each district** keeps its identity and family (Narrative Bible §1) and gains ordinary life:
  - **Old Town:** the cathedral, the town council, the newspaper office, the market square, residential streets,
    cafés and taverns.
  - **The Heights:** the bank, the opera house, grand houses.
  - **Scholars' Hill:** the university, the observatory, the hospital, the asylum.
  - **The Garrison Quarter:** the barracks, the fort, the watch house.
  - **The Lowtown Docks:** the harbour, the industrial quay, warehouses, sailors' taverns.
- **Life:** townsfolk with routines and authored, state-aware lines (§8A; the M14 conversation memory), reacting only
  to what they could know (M14 reactivity, light by design). This is never a city simulation (§12.8 keeps the
  families light in the same way).
- **Scope:** M14 builds none of this. It shows the slice's own district convincingly, and the map and these documents
  carry the larger design. New districts and the square are planned with the main-story milestones, within the §16
  scope (4–5 small districts plus the HQ).

---

## 5. The four vampire families

`[ESTABLISHED]` Domains below; details and proposals are in
[Narrative Bible §3](NARRATIVE_BIBLE.md#3-the-four-families).

| Family | Domain | Gameplay role `[PROPOSED]` |
|---|---|---|
| **House Veyr** | Aristocracy, wealth, political influence | Social and political missions; blackmail; control of institutions (council, bank, newspaper) |
| **House Draven** | Military strength, enforcement, violence | The main combat threat; responds to the player with raids; most likely source of defectors |
| **House Morvane** | Occult knowledge, blood rituals, research | Unusual enemies and puzzles; source of ability upgrades and dark bargains |
| **House Sable** | Underground economy, crime, intelligence | Information trade; the family most willing to bargain; controls the captive supply chain |

`[ESTABLISHED]` The families compete and quarrel but all benefit from the system. The player never joins
one.

---

## 6. Adrian Vale (protagonist)

`[ESTABLISHED]` Age 27, former investigative journalist. Intelligent, observant, ambitious, determined,
occasionally sarcastic. Raised his sister Clara. Not a chosen one, not instantly powerful. Full profile
and proposed psychological arc: [Narrative Bible §4](NARRATIVE_BIBLE.md#4-adrian-vale-protagonist).

**Gameplay implications** `[PROPOSED]`:
- **He starts weak.** Early Adrian has one attack, a short dash (Blood Veil since M14, §9), and poor control of his hunger. Power
  comes from story progression and from his faction, not from grinding.
- **The journalist's toolkit is his edge.** Observation (finding clues), interviewing (dialogue checks
  informed by evidence) and exposing (using evidence as political leverage) are his distinctive verbs.
  Vampire power is the thing he gains; investigation is the thing he already has.
- **Fixed protagonist.** No character creator. Players choose what Adrian does and says within his
  established personality: dialogue options vary in tone (sincere, sarcastic, cold) but never break
  character. `[ESTABLISHED]` (B-1, 2026-11-01) Player-driven dialogue within this fixed character is
  a core requirement. `[PROPOSED]` The six approaches in §8A.2 replace this tone list.

---

## 7. Clara's narrative significance

`[ESTABLISHED]` Clara's death is the emotional foundation of the story. She must stay relevant
throughout, and her death must have lasting consequences.

`[PROPOSED]` How the design keeps her present (details and a trope warning are in
[Narrative Bible §5](NARRATIVE_BIBLE.md#5-clara-vale)):

| Mechanism | Pillar it touches |
|---|---|
| **Clara's casebook**: her investigation notes, found in pieces, form a recurring investigation thread. It shows she was trying to free captives. | Exploration, Manipulation (intel) |
| **People she knew**: NPCs and at least one recruit knew her; how Adrian treats them changes loyalty and dialogue. | Recruitment |
| **The killer dilemma**: the person responsible belongs to a family whose help Adrian may need: revenge (assassination) or the alliance. | Manipulation, Combat |
| **Her object**: an item of hers is displayed at the HQ and appears in the ending. | Recruitment (HQ) |

`[OPEN Q-02, Q-03, Q-04]` Timeline, killer and permanence of her death. Recommendation: her death is
permanent.

> **Superseded in part (2026-11-04, by Q-04):** Q-04 is decided. Clara's death is permanent (option A); a twist
> may complicate it, never reverse it. Q-02 and Q-03 stay open. Current: [§17 resolved
> questions](#resolved-questions), [Narrative Bible F-53](NARRATIVE_BIBLE.md#10-established-story-facts-canonical-list).

---

## 7A. The love interest and romance storyline

`[ESTABLISHED]` Adrian's love interest is **Seraphina** (working name, provisional): a female vampire
who escaped one of the four families decades ago and has survived since by staying neutral. The romance
is **central to Adrian's intended story**, and **the player decides how it turns out**. It is woven into
the main story and is **not a dating simulator**. Her character, the requirements (R-1 to R-10) and the
owner's decisions are in [Narrative Bible §5A](NARRATIVE_BIBLE.md#5a-seraphina-the-love-interest).

> **Design only.** Nothing below is implemented, and no romance mechanics are to be built until the
> milestone that schedules them (see the [Roadmap](ROADMAP.md)).

### 7A.1 How it fits the pillars `[PROPOSED]`
The romance has no separate mode. Every beat happens through an existing pillar:

| Pillar | Romance content |
|---|---|
| Exploration | She is met and seen around Gravenholm, living her own life; places she frequents change as the story moves |
| Recruitment | Whether she visits the HQ, and how recruits react to her. **She is never on the roster** (§7A.5) |
| Manipulation | Her history with the family she escaped (Q-38) and her neutral contacts with the others are an asset (access, knowledge) and a liability (old enemies). How Adrian treats that family, and how he manipulates people, affects her trust (§7A.6) |
| Combat | The shared operation and her personal quest are playable missions; how much violence Adrian uses in them matters to her |

### 7A.2 Relationship scenes and personal quest `[PROPOSED]`
Six dedicated scenes and one personal quest (R-9):

| Beat | When | What happens | Possible outcomes |
|---|---|---|---|
| **RS-1 Collision** | Start of Act II | She is quietly doing a job (a favour for a contact) at the place Adrian's operation hits. His noise threatens the neutrality that keeps her alive. She calls his ambitions naive | Rivals or a cautious truce |
| **RS-2 Terms** | Act II | An uneasy alliance with stated terms: what each wants from the other, and what she will not do | The terms become a trust test: does Adrian keep them? |
| **RS-3 Shared operation** (playable) + aftermath | Act II | A mission done together, then a quiet scene: the first honest conversation | An honesty choice: does Adrian tell her a hard truth? |
| **Personal quest** (playable) | Late Act II to early Act III | Her own unfinished business, probably with the family she escaped (Q-40). It includes a choice where what she wants and what the revolution needs conflict. It is her first real step away from pure survival | Large trust change either way. Shapes what she chooses to fight for |
| **RS-4 The turn** | Start of Act III | The relationship becomes romantic, as the intended story requires (Q-36). Earlier choices decide whether it starts warm or guarded | Romance begins |
| **RS-5 The challenge** | Act III | She confronts Adrian about a decision he made, chosen from his record (feeding, coercion, broken deals, the Clara killer dilemma, and possibly the Clara conversation if Q-32 adopts it) | Reconcile, strain, or separation |
| **RS-6 Eve of war** | Finale | A scene whose content depends entirely on the relationship's state, and on what she has chosen to fight for | Commitment, a conditional alliance, a goodbye, or her absence |

Plus **epilogue cards** for Seraphina, chosen by the final state. She survives in every one (§7A.4).

### 7A.3 Relationship states
`[PROPOSED]` The shape:

```
Strangers → Allies → Trusted → Romance → Committed
                                  │          │
             disagreement,        └────┬─────┘
             accidental harm           ▼
                                   Strained ◄─────────────────────────────┐
                                       │                                  │
          a hard-line violation        ▼   (from any romantic state)      │ acknowledgement
                                   Ruptured ──────────────────────────────┘ + meaningful amends
                                       │
          a repeated serious violation ▼   judged by severity, context and consequences
                                   Separated (permanent)
```

- **The romance always begins** `[ESTABLISHED]` (Q-36):
  - Seraphina's relationship with Adrian is a central part of the main story, and it develops into a
    romance during Act III (RS-4).
  - **She is not an optional companion.** Her central narrative role cannot be skipped.
  - The player shapes **how the relationship develops and how it ends**: warm or guarded, strained or
    steady, ruptured and repaired, or permanently separated.
  - **A happy romantic ending is not guaranteed.**
- **Disagreement causes tension, not automatic termination** `[ESTABLISHED]`. Methods Seraphina tolerates
  but dislikes, and arguments over decisions, move the relationship toward **Strained**. Repair happens
  at designed beats through a concrete act: keeping a promise, undoing a harm, being honest when it costs
  something.
- **Accidental civilian harm is distinct from deliberately targeting innocents** `[ESTABLISHED]`.
  Accidental harm strains the relationship in proportion to its severity and circumstances (§12.7), but
  it is never by itself a hard-line violation.

**Hard-line violations (Q-49)** `[ESTABLISHED]`
- Crossing one of her hard lines (§7A.6) causes a **serious rupture**. She may withdraw cooperation,
  refuse to take part in operations, temporarily leave Adrian's HQ, or otherwise distance herself.
- **Reconciliation is possible**, but it takes **meaningful acknowledgement and action**. A generic
  apology or a single dialogue choice is never enough.
- **Repeating the same serious violation can end the relationship permanently.**
- This is **not a rigid two-strike mechanic**. The severity, context and consequences of each violation
  decide what happens.

`[PROPOSED]` **How a rupture plays out:**
- **The response fits the violation.** Each violation is authored with a severity (serious or grave) and
  context. That decides which of her responses happen: refusing one operation, withdrawing her contacts,
  leaving the HQ for a time, or cutting contact until Adrian acts.
- **Reconciliation has three parts. All are required, and none of them is a menu choice on its own:**
  1. **Acknowledgement:** an authored scene in which Adrian owns what he did, without excuses. The
     player's dialogue matters, but it opens the door; it does not finish the repair.
  2. **Amends:** a concrete act that fits the violation and costs Adrian something. For example:
     - protecting or compensating the people he targeted
     - recovering a recruit he abandoned and giving them a real say in future plans
     - returning control of her contacts and giving her a veto over plans that involve them
  3. **Consistency:** no related violation until the next designed beat, where the reconciliation
     completes.
- A completed reconciliation returns the relationship to **Strained**, not straight back to Romance.
  Trust is rebuilt from there.
- **Repeats are judged, not counted.** Every violation is recorded with which line was crossed, its
  severity, its context (for example lives at stake, done openly or hidden from her, after she warned
  him, after an earlier reconciliation) and who was hurt. The scene that follows a repeat reads that
  record:
  - A grave repeat, one hidden from her, or one that follows a reconciliation **ends it permanently**.
  - A lesser repeat under real duress, admitted openly, can cause **another rupture instead**.
  - Authors set the outcome per violation; the game never counts strikes.

**Throughout:**
- **States change only at designed beats** and at key story decisions. Nothing to grind.
- What moves her trust:
  - decisions that match or violate her values (tagged the same way as recruit loyalty, §10.4)
  - honesty, including whether Adrian is caught lying
  - keeping the RS-2 terms
  - the personal quest's outcome
  - Civilian Harm (§12.7)
- **The romance never offsets ruthlessness.** High trust does not cancel the consequences of cruel
  decisions; cruel decisions lower her trust. Being in a relationship with her never makes a bad choice
  cheaper.
- **Nothing is shown as a number.** The player reads the relationship from dialogue, from whether she
  comes to the HQ, and from how she acts on missions.

### 7A.4 Role in the final act (R-10)
`[ESTABLISHED]`
- Her part in the war is **her decision**, based on her own choices and her relationship with Adrian.
- **She cannot die, including in the final war. Her survival is guaranteed.**
- Failed operations can cost her: **injury, lost contacts, withdrawal, or leaving Gravenholm**.
  Separation stays possible.

`[PROPOSED]`

| State going into the finale | What she chooses |
|---|---|
| Committed, and Adrian kept to her values | Joins the war council as an equal. Chooses a front to lead or a set piece to share with Adrian. Brings her contacts |
| Romance or Trusted, but strained | Fights on her own terms: picks her own front, and may refuse what Adrian asks of her |
| Ruptured: a hard line crossed and not yet reconciled | Keeps her distance: stays out of the war council and pursues what she has chosen to fight for on her own. She works against any plan that would repeat the violation (warning the people at risk, withholding her contacts) |
| Permanently separated | **Works against his worst plans**: warns the people he means to sacrifice, withdraws her contacts, and in the worst case confronts him (a confrontation, never a fight to the death) |

- She is never a stat bonus or an assignable unit. **Adrian can ask; she decides**, on screen.
- She is outside the war resolver's casualty results. A front she chose that fails costs her one of the
  outcomes above, never her life.

### 7A.5 Membership
`[ESTABLISHED]` **Seraphina is an independent ally, never a member or subordinate of Adrian's
faction.** She keeps her own agency, contacts, ambitions, and ability to disagree. In design terms she
does not appear in the roster, takes no assignments, and is not affected by faction rules such as
loyalty bands or HQ facilities.

`[ESTABLISHED]` **Seraphina is not Adrian's sire.** The sire is a separate character (Narrative Bible §11).

### 7A.6 Seraphina's boundaries and Adrian's methods
`[ESTABLISHED]` **Her hard lines:**
1. No turning humans without consent.
2. No deliberately targeting innocent humans.
3. No treating faction recruits as disposable resources.
4. No treating Seraphina as a political tool or a subordinate.

`[ESTABLISHED]` **What she tolerates:** deception, blackmail, assassinating dangerous enemies, and military
operations against hostile forces. She is a survivor of the underworld, not a pacifist.

`[ESTABLISHED]` Her boundaries are shown **through characterisation, dialogue and authored scenes**,
never a morality meter.

`[PROPOSED]` How the four lines show up in play. Each is a small set of tagged choices, so the game
never guesses at intent:

| Hard line | Triggered by (authored, tagged choices) | Not triggered by |
|---|---|---|
| 1. Turning without consent | **Never offered to the player**: turning requires informed consent (Q-10). The line is tested through others instead (see below) | Turning a recruit who made an informed choice |
| 2. Targeting innocents | Deliberately choosing an innocent as a target or as leverage (for example threatening a key figure's human family) | **Accidental** harm to bystanders during an operation. That raises Civilian Harm and strains the relationship in proportion to its severity, intent and circumstances, but it is not a hard-line crossing |
| 3. Recruits as disposable | Choices to abandon, sacrifice or use a recruit as bait (for example leaving them behind to escape, spending a double agent to save time) | Assigning recruits to war fronts or risky operations, which is normal command |
| 4. Seraphina as a tool | Using her contacts or her secrets without her consent; using her as bait; ordering rather than asking; bargaining with her as a chip | Asking for her help and accepting a refusal |

**Hard line 1 and Q-10** `[ESTABLISHED]`: turning requires informed consent (§10.5), so the player can
never cross this line directly. It remains one of Seraphina's core principles, and one of the clearest
differences between Adrian and the families. `[PROPOSED]` It is tested through other people instead:
- a recruit who turns someone against their will, and what Adrian does about it
- a dying candidate who cannot be properly informed in time
- a family's forced turnings that Adrian could stop or ignore

`[ESTABLISHED]` Her concerns are **who gets hurt, who gets exploited, and whether Adrian is becoming the
kind of ruler he set out to oppose**, not the method itself. `[PROPOSED]` How that plays out for each
reputation (§12.6):

| Reputation | Her view |
|---|---|
| **The Ghost** | Closest to her instincts. Later she warns him that staying hidden forever is what *she* did for decades, and it changed nothing |
| **The Diplomat** | Respects restraint and kept deals. Warns him that the families' deals end in betrayal |
| **The Architect** | Tolerated: she has lied and bargained to survive herself. It strains only when the scheme uses innocents, recruits or her. *"You've become what I ran from"* belongs to the moment Adrian treats people as pieces, not to blackmail as such |
| **The Butcher** | Tolerated against hostile forces. It strains as Civilian Harm rises, and crosses a line the moment innocents are chosen as targets |

---

## 8. Gameplay loops

### 8.1 Moment to moment
Walk, talk, look (Enhanced Senses), and occasionally fight. Reading a room, deciding who to speak to and
what to say should take up more playtime than combat.

### 8.2 The night cycle `[PROPOSED]`
The main loop. One "night" is one unit of progress.

```
  ┌──────────────── DUSK: at the HQ ─────────────────┐
  │ Review intel · talk to recruits · pick tonight's  │
  │ operation(s) · assign recruits to off-screen tasks│
  └─────────────────────────┬─────────────────────────┘
                            ▼
  ┌──────────────── NIGHT: in Gravenholm ────────────┐
  │ Adrian plays the chosen operation (investigate,  │
  │ infiltrate, fight, recruit…) and may explore,    │
  │ feed and find side content on the way.           │
  └─────────────────────────┬─────────────────────────┘
                            ▼
  ┌──────────────── DAWN: back at the HQ ────────────┐
  │ Off-screen task results · family reactions ·     │
  │ resources · story beats · autosave               │
  └──────────────────────────────────────────────────┘
```

- **Dawn is a soft deadline.** Being caught out near dawn forces a retreat (partial mission results),
  never a game over.
- `[ESTABLISHED]` (Q-18, decided by the owner on 2026-11-02) **No calendar.** The night progression and
  the dawn cycle stay as they are. There are no dates, weekdays, months or calendar simulation, and no
  calendar UI or calendar-dependent systems.
  `[PROPOSED]` Story chapters advance when key operations are complete. Pressure comes from
  **escalation** (§12), which reacts to the player's actions, not from a clock. A clock fights against a
  narrative game whose players want to see everything.

**As built (M9)** (greybox; TDD §8.3; M9 plan). Building the `[PROPOSED]` loop above doesn't make it
established; its numbers are tuned at the full-game review.
- **The opening night.** A new game starts at night, with no deadline (it had no dusk), where the game
  started before M9. It ends when Adrian sleeps at the HQ. The real opening is story content (M13, M15).
- **Dusk** at the HQ: plan at most one playable operation and one assignment on the board, build, save.
  Leaving the HQ begins the night.
- **Night:** about 480 seconds of play, counted only while Adrian is free to act (not while paused, in a
  conversation, a menu or a notice, a transition, or dead). The HUD shows the night left as a bar, never a
  time. At **first light** (90 seconds left) a warning says to get back to the HQ.
- **Dawn:** sleeping at the HQ's bed ends the night. If the night runs out first, **dawn forces a retreat**
  to the HQ: the night resolves with whatever was done, so progress gives a partial result. It is never
  damage, death or a game over (Q-09's sunlight rule, Q-21).
- At dawn the report shows each result in words, the money and Blood reserve changes, and notoriety's
  change in words; Adrian's Health is full again; the game autosaves at the HQ. Only the night number
  advances (Q-18).

**As built (M13)** (the vertical slice; TDD §8.3, §9 "The vertical slice (M13)"; M13 plan H1, H2):
- **The night is exactly 960 seconds (16 minutes) of counted play: the clock starts when Adrian leaves the HQ at dusk and counts
  only while it is not held (held while the game is paused, a dialogue, menu or inspect notice is open, a
  transition is running, or Adrian is dead; it is not held merely by being in the HQ at night). **First light
  comes when 120 seconds remain**, i.e. after 840 counted seconds (14 minutes), not 120 seconds in. At 0 the
  night ends: dawn in place at the HQ, otherwise the forced retreat (was 480 and 90 left). `[PROPOSED]` tuning for
  M14: a first run of the slice needs 10–15 minutes of free play. The forced retreat stays the fail-forward.
- **A new game** comes from the title screen (New Game, Continue, Quit) and begins **at dusk, night 1, at the
  HQ**, so the first night has planning and a clock. The opening night (no dusk, no clock) remains only for the
  demo and its tests. No prologue.
- When the first slice dawn report closes, an end-of-slice card offers "Continue playing" or "Return to title";
  the in-world end note on Adrian's desk says the same.

### 8.3 The faction loop
Operations earn **resources, intel and recruits** → resources build **facilities** and keep recruits
**fed** → recruits and facilities unlock **better operations** → loud success raises **notoriety**, and
the families **act on their own** at dawn (§12.4.5).

### 8.3a The manipulation loop
Running alongside the faction loop: gather intelligence → identify vulnerabilities → plan → execute →
observe consequences → exploit the opportunities that result. Full design in §12.1.

### 8.4 Mission types
`[ESTABLISHED]` Infiltration, investigation, surveillance, combat, sabotage, rescue, recruitment.

`[PROPOSED]` To keep scope sane, build **four mission verbs** and compose every mission type out of
them:

| Verb | What the player does | Systems needed |
|---|---|---|
| **Investigate** | Find and examine clues, question NPCs, connect evidence | Interactables, Enhanced Senses, evidence items, dialogue conditions |
| **Sneak** | Get through guarded spaces without raising an alarm | Guard patrols, simple sight cones, alert states |
| **Talk** | Persuade, deceive, bargain, recruit | Dialogue with conditions based on evidence, standing and loyalty |
| **Fight** | Combat encounters | Combat (§9) |

| Mission type | Composition |
|---|---|
| Investigation | Investigate + Talk |
| Surveillance | Sneak (follow or overhear) + Investigate |
| Infiltration | Sneak + Investigate or Talk |
| Sabotage | Sneak + a sabotage interaction; Fight if discovered |
| Rescue | Sneak or Fight + escort out |
| Combat | Fight |
| Recruitment | Talk (+ the recruit's personal mission) |

`[ESTABLISHED]` (2026-11-01) Adrian also has the political and aggressive operations listed in §12.0.
`[PROPOSED]` They reuse these verbs through **five mission templates** (§12.2). No operation gets its own
mechanics.

**How deep is stealth?** This was the biggest hidden scope item in the brief. `[ESTABLISHED]`
(Q-19, decided by the owner on 2026-11-02) **Light stealth**: guards on fixed patrols with a short visible
sight cone (plus line of sight), a three-step alert state (unaware → suspicious → alarmed), and an alarm
that turns the scene into a fight or an escape rather than a reload. No light/shadow visibility, no noise
system, no body hiding. The proposal had kept "social stealth" (disguise and dialogue) as a fallback if
light stealth proved too much; the owner chose light stealth, so the fallback is not planned.

> **Amended (2026-11-08, by the owner's M14 addendum 3,
> [OB-2026-11-08-m14-addendum-3-…](owner-briefs/OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na.md)
> §6):** guards now react to what they could reasonably perceive: a missing patrol partner, an unconscious or dead
> colleague, suspicious sounds. The alert states are four: unaware, suspicious, investigating, alerted. Light stealth,
> fixed patrols, the sight cone with line of sight and "an alarm is a fight or an escape" are unchanged. The addendum
> does not add light/shadow visibility or let Adrian hide bodies. The Q-19 text above is kept as the original
> decision. Current: [decision register Q-19](decisions/README.md#q-ids), §18 (2026-11-08 addendum 3 row).

**Light stealth as built (M8)** (greybox demo, non-canon; TDD §9 "Enemies and guards"):
- **The guard** walks fixed patrol points with a short visible sight cone (72 px, ±35°, along its walk).
- **It sees Adrian** only when he is inside the cone **and** nothing solid is between them. Pillars in the
  demo corridor give cover.
- **Alert states:** unaware (patrolling) → suspicious (it stops and looks where it saw him; suspicion
  builds over about a second, and it goes back to patrol about 3 seconds after losing him) → alarmed (full
  suspicion, being hit, a feeding it noticed, or Adrian seen very close). Each state shows a "?" or "!"
  above the head and a cone colour, never colour alone.
- **The alarm starts a fight:** the guard fights like the brawler and nearby enemies join. Leaving the
  location ends the encounter (the escape). There is no reload.
- **The stealth takedown:** an unaware guard can be fed on from behind. A menu or a conversation that
  interrupts it doesn't alert the guard.
- **Not built** (Q-19): light/shadow visibility, noise and body hiding.

`[ESTABLISHED]` (Q-21, decided by the owner on 2026-11-02) **Fail forward.** Main-story failures
generally produce authored consequences and new situations rather than dead ends. Not every operation
automatically succeeds. Where it is authored, failure may cost resources, opportunities, trust,
information or strategic advantage. Meaningful consequences and player agency are preserved. There is no
generic morality score and no hidden random failure system.
`[PROPOSED]` For example, failure raises notoriety or loses a recruit's trust, and the story moves on.
Only a few critical story missions require success.

**As built (M14): guidance and onboarding** (owner's R1–R5, R11–R13, 2026-11-07; M14 plan E2–E5, E7; TDD §9 "The
UX redesign (M14)"). `[PROPOSED]` design: the player should never have to guess what to do. Words only, never numbers.
- **The objective tracker:** one line at the top of the screen with the next thing to do. At dusk it points at the
  board ("Plan tonight's operation at the board in the HQ."), then at the planned operation and where it is; at night
  it shows the active quest's next step; with nothing left, "Return to the HQ and rest before first light." A new line
  fades in; it hides during dialogue and menus.
- **The journal** (J, Tab, gamepad Back) has five tabs: **Objectives** (the quest's purpose, its next step, tonight's
  operation and where it is, done and open steps), **Notes** (every document Adrian has read, in full, re-readable),
  **Pocket** (evidence and keys: what each is, why it matters, where it was found), **Abilities** (each ability, its
  key, its Blood cost and what it does, §9) and **Map** (§12.4.8). Items are still held or not (Q-20); a document is a
  third kind of item.
- **A pick-up toast:** "Picked up: <name>", why it matters, and where to find it again ("Journal › Pocket", or
  "› Notes" for a document). It never pauses or blocks.
- **Contextual hints:** short cards (19 in the slice) shown **once per save** when they first become useful: on
  walking into a marked place (ten zones: three in the HQ, three on the quay, four in the warehouse) or on an event
  (the first item, the first guard on screen, the first fight, a staggered enemy, an enemy behind which a takedown is
  possible, an enemy winding up, Blood too low for an ability, the first Grasp). Keys appear as the player's own key
  or button. A **"Hints" on/off setting** (per machine) turns them off. They never pause or block. The notebook in
  the HQ stays as a reference, no longer the only teacher.
- **Planning explained** (R2): the operations board says in plain words what planning does: it chooses tonight's
  operation, which becomes the night's objective in the journal and the tracker, and what Adrian does out there
  decides how it ends, at dawn.
- **Every prompt works** (R11, R12): an object the player can use always shows something; a document once read
  says "Read again" and opens in full; an emptied drawer stops offering "Search". A lint checks every interactable
  in the slice's story states.
- **No silent vanishing** (R10): a character the story moves leaves on screen (the Factor walks out by the back
  stair after a frame), or the change happens behind a fade with a line (his death and its aftermath).

> **Superseded in part (2026-11-08, by the owner's M14 addendum 3 §3 and §7 and the Blood decision; ADR-0020,
> ADR-0021):** the persistent **objective tracker** is gone (no persistent objective; a brief notice fades when an
> objective changes, and the full list is in the journal). The **five-tab journal** became a notebook journal with one
> document reader. The Abilities tab's **"Blood cost"** and the hints **"Blood too low for an ability"** and **"the
> first Grasp"** no longer apply: there is no Blood meter and Predatory Grasp was removed. "The tracker" in
> "Planning explained" now means the fading notice. The block above is kept as the M14 base record. Current: §18
> (2026-11-08 addendum 3 row); TDD §9 "The UX redesign (M14)" addendum 3; the [journal](systems/journal-and-documents.md) and
> [quests and objectives](systems/quests-and-objectives.md) system sheets.

---

**As built (M14 §4G): gameplay fun and engagement** (owner's fun brief, 2026-11-11,
[OB](owner-briefs/OB-2026-11-11-blood-sovereignty-gameplay-fun-and-engagement-implementation.md); M14 plan §4G;
REQ-FUN-01–13). **Implemented; QA and review pending; not accepted by the owner.** Every new value, line and
character is `[PROPOSED]`.

**Nights 2+ are free play** (Claude decided, delegated). The slice's story is one night; from night 2 the systems
below keep Lowtown alive through a small pool of authored content, with no new story beats and no new locations.

**Combat, feeding and abilities** (§9):
- **Hits read by what they did:** a flinch, an interrupting heavy hit, a stagger (a crimson ring and a longer
  stop) and a kill (streaks, the longest stop). Effects land on the struck side, and framed enemies recoil away
  from Adrian.
- **Enemy attacks:** a wind-up turns crimson in its last 0.15 s, the strike shows a slash, and the 0.6 s opening
  after it shows as a spent, leaning pose.
- **Two falls:** a killed enemy is thrown along the blow and lies still. A fed-on enemy sags where it stood, pale
  and breathing, which reads as incapacitated (an owner question in the issue register).
- **Veil and feeding:** a blow through Blood Veil's mist visibly parts it. A blow after the bite tears the feed
  off; a staggered fighter struggles in the grip.
- **Senses as investigation:** Enhanced Senses adds footprints, disturbances, suspicious objects, threats,
  environmental details and lead marks, each gated by conditions and nearness.
- **Unchanged:** timings, damage, the stagger rule and every ability's controls and cost.

**Dialogue:**
- A voice pass across the slice, with a profile per speaker (NB "As built (M14 §4G, F2): voice profiles").
- Memory of promises and earlier meetings, impatience on repeated undecided visits, and foreshadowing before the
  Factor's irreversible choices.
- Every branch, condition and consequence kept.

**Leads, night events and patrols:**
- **Leads:** rumours become leads, quests of kind `lead` shown apart from missions in the journal and on the map.
  Each has what Adrian heard, why it matters, where to look and the next step. They are worked through witnesses,
  places, objects and Senses, and close through existing political effects at dawn: confirm, disprove, expose a
  lie, or gain leverage.
  - The slice has three: the grey cart, the watchman's coin and the boat with no name.
  - A dawn rumour can start a lead (`RumourData.consequence`, applied once).
- **Night events:** one authored event on each of nights 2–4 (a cart without lamps, Sable's collector, the missing
  coal lad). Each is a real choice with a consequence, never random and never repeated.
- **Patrols** react by perception only. A guard that sees violence against a comrade hurries there.
  Disturbances make a district's patrols uneasy, then watchful, on the following nights. From night 2 Sable posts
  lookouts in place of downed quay guards.

**Organisation and the city:**
- **Informants:** a recruit can be posted to listen in a district. It is a standing assignment that reports in
  the recruit's own voice each dawn and keeps intelligence on that district's family reliable. The danger is shown
  before posting, and warned of a dawn before exposure. An exposed informant comes home unhurt and the post closes
  to them for a few nights.
- **Districts at dawn:** they change only at dawn, through authored changes the dawn report explains under "The
  town". A change never shows more than Adrian knows.
- **The safehouse:** the seamen's mission becomes Adrian's through Hanne. It shelters an informant and opens an
  operation.
- **Contacts:** they warm or cool with his choices. Sable's men visibly change behaviour after the Factor's death
  or a frame that was seen.
- **Three new board operations:** pay the quay's debts, count Sable's lighters, and lean on the bought watchman.

**The roster and the map:**
- **The roster:** dossiers with a portrait, who they are, what they're doing now, where they stand with Adrian and
  what has changed lately. Actions: Recruit, Turn, and Listen in a district. No numbers.
- **The map** adds leads (a "?" tag), Adrian's informants (an eye), safehouses (a lit-house badge) and dawn
  changes of holder, only as he knows them. Its legend doubles as filters.

**Excluded by the owner:** hidden routes and landmark secrets.

## 8A. Player-driven dialogue and branching quests

`[ESTABLISHED]` (owner requirement, 2026-11-01) **Player-driven dialogue with meaningful quest branching
and consequences is a core gameplay requirement**, not a minor dialogue enhancement.

> *"Design the quests around player agency from the beginning. Do not bolt choices onto linear quests as
> an afterthought."* (owner)

This section records the requirement and fits it to the existing design.
- Templates: [docs/templates/](templates/).
- Architecture: TDD §8.4.
- Schedule: the [Roadmap](ROADMAP.md).

The owner's words are `[ESTABLISHED]`; everything designed beyond them is `[PROPOSED]`.

**Implementation status (2026-11-02):** before M5 nothing here was implemented. M5 built the dialogue foundation in greybox: approaches carried
by responses and never shown, unavailable responses hidden, story flags, NPC attitudes and the choice
record, and reusable consequence bundles, with one non-canon demo conversation (TDD §8.1, §8.4). **M7
built quest branching and items** in greybox: quests with approaches that converge on one objective,
failure and authored recovery, recorded approaches and outcomes that later lines read, evidence and key
items (Q-20) that unlock responses, Enhanced Senses as an investigation mode, and a minimal journal, with
one non-canon demo quest (`docs/quests/`; TDD §8.2, §8.4). Recruit and loyalty effects (M10), political
consequences (M11) and the evidence cue in §8A.2 are not built yet. No design decision in this section
changed. `[SUPERSEDED 2026-11-11: point-in-time status of 2026-11-02]` Recruit and loyalty effects were built in M10
and political consequences in M11 (§18, the M10 and M11 rows; TDD §13). Current status per system: the system sheets
([index](systems/README.md)) and the milestone register in [docs/project/](project/MILESTONES.md).

### 8A.1 The requirement (B-1 to B-10)
`[ESTABLISHED]` The owner's requirement in condensed form. Cite it as B-1 to B-10.

| ID | Requirement |
|---|---|
| B-1 | **Agency within a fixed protagonist.** Players shape how Adrian expresses himself, approaches people, handles conflict, makes decisions and develops relationships. They never create his identity or rewrite his personality (§6). The result is different interpretations of Adrian, never a broken character |
| B-2 | **Meaningful responses.** Important conversations offer about 2–4 meaningful responses, natural and specific to the situation. No generic options that recur regardless of context |
| B-3 | **Six approaches to draw on**, never all required: Diplomatic, Intimidating, Deceptive, Investigative, Empathetic, Sarcastic or confrontational (§8A.2) |
| B-4 | **Special dialogue unlocks from what Adrian has learned and done:** discovered information, evidence, faction intelligence, relationships, recruit loyalty, previous decisions, reputation and established actions. **No complicated RPG stat system** just to unlock dialogue |
| B-5 | **Quests are designed around approaches.** Before anything else, every main-story quest establishes:<br>• its narrative purpose<br>• its primary objective<br>• the information and characters involved<br>• the obstacles<br>• the approaches available, and their consequences<br>• how its outcome affects later content |
| B-6 | **Three levels of branching:** dialogue variations, different quest approaches, and major narrative branches (§8A.3) |
| B-7 | **Branch and converge without erasing decisions.** Approaches converge on shared objectives, but the world state they leave stays different. There are never four separate storylines per quest |
| B-8 | **Consequences persist.** They reach:<br>• NPC relationships<br>• faction politics<br>• recruitment and loyalty<br>• reputation: the internal Ghost, Diplomat, Butcher and Architect, with **no visible morality meter**<br>• Seraphina, whose **established boundaries and independent agency stay intact**<br>• the final war<br><br>Not every minor choice affects the ending |
| B-9 | **A data-driven, testable architecture:** reusable dialogue and quest data, conditions and consequences, persistent world state, save and restore. Deterministic, and not overengineered. Narrative content stays separate from gameplay logic (TDD §8.4) |
| B-10 | **Main story first.** A complete 4–6 hour main story comes before any side quests or optional content. The aim:<br>• frequent small variations<br>• different approaches where practical<br>• occasional major branches<br>• a limited number of substantial consequences<br><br>Every system must justify its production cost |

`[ESTABLISHED]` **Templates.**
- Every main-story quest is designed in the **quest-design template** (17 fields) before it is built.
- Its important conversations are designed in the **dialogue-design template**.
- Both are in [docs/templates/](templates/). Their fields are the owner's; the guidance in them is
  `[PROPOSED]`.

### 8A.2 Adrian's voice and the six approaches
`[ESTABLISHED]` (B-3):

| Approach | What it covers |
|---|---|
| **Diplomatic** | Negotiation, persuasion, compromise |
| **Intimidating** | Threats, dominance, fear |
| **Deceptive** | Lies, manipulation, misinformation |
| **Investigative** | Questioning, observation, uncovering information |
| **Empathetic** | Understanding, compassion, trust |
| **Sarcastic or confrontational** | Challenging, provoking, showing Adrian's personality |

`[PROPOSED]` How to use them:

- **A palette, not a menu.** Each conversation offers the two to four approaches that fit the person and
  the moment. These replace the tone list proposed in §6 ("sincere, sarcastic, cold").
- **Every option is Adrian's voice** (Narrative Bible §4):
  - Investigative suits his habit of answering a question with an observation.
  - Sarcastic options follow "sarcasm is seasoning": they appear when he is afraid, grieving or
    provoked, and less often as the stakes rise.
  - Grand speeches are a warning sign in his voice, so options that sound like a ruler belong to the
    temptation stage (Act III).
- **No approach labels or colour coding.**
  - The line itself reads as its approach. The approach is metadata for writers and tests.
  - Nothing marks an option as good or bad (Q-17).
- **Unlocks are deterministic gates, never rolls** (B-4). An option is offered because Adrian has
  something:

  | Unlock source (B-4) | What the condition reads | Existing system |
  |---|---|---|
  | Discovered information | A story flag | `GameState` flags |
  | Evidence collected | An evidence item (**available since M7**: Q-20 decided; the `ITEM_HELD` condition, `has_item` in dialogue) | §8.4 Investigate; Q-20 |
  | Faction intelligence | Adrian's intelligence tier on a family | §12.4.8 |
  | Relationships | A named NPC's attitude (§8A.4). Seraphina's relationship state is **deferred until her M10 state design** (Q-53) | §7A.3 |
  | Recruit loyalty | A loyalty band or recruit state | §10.3, §10.4 |
  | Previous decisions, established actions | The choice record; a quest's approach or outcome | §12.7 tags; §8A.4 |
  | Reputation | A reputation level (unknown, whispered, known) | §12.6 |

  There are no persuasion stats, no skill checks and no dice.
- **Cues for unlocked options.** An option unlocked by evidence or information may show a small in-world
  cue (the evidence's name), so the player sees the investigation pay off. Options unlocked by
  reputation, loyalty or relationship state show no cue; the character's reaction carries it (Q-43).
- `[ESTABLISHED]` **Approaches have no automatic effects** (Q-54, owner, 2026-11-01): every effect is
  authored on the response or the outcome.

### 8A.3 Three levels of branching
`[ESTABLISHED]` (B-6):
- **Level 1, dialogue variations.**
  - Different dialogue and immediate reactions: persuasion leads to cooperation, intimidation to fear,
    deception to temporary trust.
  - The quest progresses in much the same way.
  - Later conversations may differ, without separate quest content.
- **Level 2, different quest approaches.**
  - Different ways to reach the same objective: sneak in, bribe a guard, negotiate access, get a key
    from an informant, or fight.
  - Each is **genuinely different gameplay**.
  - Not every quest needs every approach.
- **Level 3, major narrative branches.**
  - Reserved for important decisions.
  - They can change future missions, which characters are available, faction relationships, recruit
    loyalty, Seraphina's relationship, the political situation, the final war and the endings.
  - Their consequences are meaningful and understandable.

`[PROPOSED]` How each level is built from what already exists:

| Level | Built from | How often | What it costs |
|---|---|---|---|
| 1 | Dialogue conditions, plus consequences on NPC attitude, flags and choice tags | Most important conversations | Lines only |
| 2 | The four mission verbs (§8.4) and five templates (§12.2):<br>• sneak = Sneak<br>• bribe or negotiate = Talk (money effects are excluded for now, Q-53)<br>• a key from an informant = Investigate (item effects available since M7: Q-20 decided; `GIVE_ITEM`, `TAKE_ITEM`)<br>• fight = Fight<br><br>No approach gets its own mechanic | Two or three approaches in most critical-path quests | Some layout and encounter work per approach |
| 3 | Decisions **already in the design:**<br>• key-figure approaches (§12.5)<br>• publishing or leaking an exposure (§12.2)<br>• backing a dissident's coup (§12.4.6)<br>• the Clara killer dilemma (§7)<br>• the choice in Seraphina's personal quest (§7A.2) | One or two per act, plus the finale (§8A.7) | Outcome scenes and delayed consequences |

- **Level 3 consequences use existing systems:** standing, recruit states, war modifiers and Seraphina's
  record.
  - The player must be able to trace each one back to the choice (Narrative Bible §8, "Choices have
    visible results").
  - Important outcomes are felt in the world (§1A.5).
- **Level 2 uses light stealth** (Q-19, decided by the owner on 2026-11-02): sneaking approaches use the
  patrols, sight cones and alert states of §8.4, not disguise plus Talk.
- **§13's "mostly linear spine" still holds.** The order of critical-path quests is mostly linear. Each
  quest is built around approaches inside that order, and converges.

### 8A.4 Branch, converge, remember
`[ESTABLISHED]` (B-7): approaches converge on shared objectives, and convergence never erases the
decisions that led there.

`[PROPOSED]`
- **One convergence point per quest:** the objective every approach reaches (template field 15).
- **What survives convergence is state, not separate content.**
- **Always reachable.** Every main-story quest has at least one approach with no conditions, so no
  earlier state can soft-lock the main story.

The kinds of persistent state, using the owner's illustration (dockworker relationship, fear and
contact, warehouse access method, deception discovered, shipment evidence) in project naming:

| State | Example | Owner (TDD §8.4.2) |
|---|---|---|
| Story flags | `flag_…_dockworker_contact`, `flag_…_deception_discovered` | `GameState` |
| Evidence and key items (available since M7: Q-20 decided) | `item_…_shipment_record` | `GameState` |
| Each quest's approach and outcome | The quest's recorded approach (the "warehouse access method") | `Quests` |
| NPC attitude | **One qualitative attitude per named, important NPC:** hostile, fearful, suspicious, neutral, cooperative or trusting (Q-55, decided; no general population simulation; other NPCs use flags) | `GameState` |
| The choice record | Tags such as `broke_deal`, with the source and the night | `GameState`. Read by loyalty rules, Seraphina's beats and RS-5 ("chosen from his record") |
| Political effects | Standing, relations, attributes, reputation, Civilian Harm, war modifiers | `Factions`, at dawn |

- **Local state changes at once:** flags, attitudes, quest state, recruit state, choice tags and (since M7,
  Q-20 decided) items.
- **Political state changes only at dawn,** as part of the night's outcome (TDD §8.3, step 2). This keeps
  the guardrail that the world changes only at dawn and through mission outcomes (§12.8).
- **Lies can be discovered later,** through an authored, deterministic condition. There is no hidden roll.

### 8A.5 How consequences reach existing systems
`[PROPOSED]` (B-8). These are the existing systems' rules, referenced rather than repeated:

| System | What dialogue and quest consequences do | Rules that still apply |
|---|---|---|
| NPC relationships | Set the NPC's attitude; flags record roles (contact, witness, enemy) | Named, authored characters only, and no simulation (§12.8). Never shown as a number |
| Faction politics | Political effects from the closed `EffectData` list (§12.4), queued as the night's outcome: standing, relations, attributes, key figures, crises, war modifiers | Applied at dawn. Reported only through intelligence phrases (Q-51). No family eliminated (Q-46) |
| Recruitment | Recruit state changes (met, candidate, refused), under the existing recruitment rules, and recruitment conditions | Informed consent (Q-10, Q-53) is recorded **only by the recruitment flow after the candidate's explicit consent**. It is never a consequence bundle effect and never inferred from an approach; intimidation and deception can never establish it (§10.5) |
| Loyalty | Choice tags (§12.7), which each recruit judges by their own values (§10.4) | No gifting. Manipulation tags weigh as much as violence |
| Reputation | Reputation tags authored on consequential outcomes (§12.6) | Only outcomes others could learn about; **never from tone** (Q-54). Never shown as a meter (Q-43, Q-17) |
| Civilian Harm | Authored harm events with severity and intent (§12.7) | Accidental harm stays distinct from deliberate targeting. A threat alone is strain, not harm; using innocents as leverage is harm even without injury (Q-57, Q-58) |
| Seraphina | Choice tags, honesty, and violations recorded with their context (§7A.3; TDD §10) | §8A.6 |
| Final war and endings | War modifiers, standing, recruit states and Seraphina's state (§14) | Only Level 3 decisions and operations feed the finale |

### 8A.6 Seraphina: agency and boundaries in dialogue
`[ESTABLISHED]` (B-8; §7A.3–7A.6): her boundaries and independent agency stay intact.

`[PROPOSED]`
- **Dialogue moves her trust, respect, relationship and willingness to cooperate only through the
  existing model.**
  - Tags are read at designed beats, and states change only at those beats.
  - "Respect" is not a new value. Authored beats read the record: kept terms, honesty when it cost
    something, restraint.
- **Adrian can ask; she decides.**
  - No persuasion line, reputation or unlock makes her comply.
  - Options that order her, use her contacts without consent, or bargain with her are offered only as
    authored hard-line 4 choices, and how she responds is hers.
- **One dialogue choice never completes a reconciliation** (Q-49). An acknowledgement scene opens the
  door; amends and consistency are quest and record conditions.
- **Deception.**
  - She tolerates deception, but being caught lying *to her* moves her trust (§7A.3).
  - Adrian's deceptions of other people never invoke her name or her contacts.
- **She is never a quest reward.** No choice "unlocks" her. Whether she joins an operation is her
  decision.

### 8A.7 Scope
`[ESTABLISHED]` (B-10):
- The main story comes first.
- Side quests and optional content come only after the main story is complete and playable from start
  to finish.
- Don't inflate the main story with unnecessary branches.

`[PROPOSED]` Budget, checked at the M14 scope gate:
- **Level 1:** in most important conversations.
- **Level 2:** two or three approaches in most of the 12–15 critical-path missions (§16.1).
- **Level 3:** about 4–6 in the whole main story, counting those already designed (§8A.3).
- **Substantial delayed consequences:** a handful per act.
- **Play time is unaffected.** A player sees one approach, so branching costs writing and building time,
  not the 4–6 hour target.
- `[ESTABLISHED]` **Main story and side content** (Q-56):
  - **Main story:** core recruits' storylines, key-figure approaches, and the required operations that
    advance the central conflict, essential recruitment or the main narrative. The player chooses which
    required operation to pursue and how to approach it, and is never required to complete every
    available operation.
  - **Side content:** optional operations with extra rewards, discoveries or optional character content,
    side quests and side investigations. Built only after the main story plays from start to finish
    (Roadmap M18A). The optional-operation budget in §16.1 is unchanged.

### 8A.8 Documents that must follow these principles
`[PROPOSED]` A list only; none of these has been rewritten.

| Document and section | What it needs |
|---|---|
| Narrative Bible §4 (Adrian's voice) | Already compatible. It is the reference for keeping every response in character |
| Narrative Bible §8 (writing guidelines) | A pointer to the templates (added). Its line-length and "choices have visible results" rules apply to every dialogue note |
| GDD §6 (fixed protagonist) | Its tone list is replaced by the six approaches (§8A.2) |
| GDD §7A.2 (relationship scenes and Seraphina's personal quest) | Each scene needs a dialogue note; the personal quest needs a quest note. Both are checked against §8A.6 |
| GDD §7 and Narrative Bible §5 (Clara: the casebook thread, the killer dilemma) | The casebook thread is written as quests in the template. The killer dilemma is a Level 3 branch, once Q-03 is decided |
| GDD §10.2 (recruits' three-beat storylines) | Each personal mission and loyalty crisis needs a quest note. Recruitment conversations are checked for consent |
| GDD §12.5 (key figures and their approaches) | Each figure's approaches are written as Level 2 or 3 approaches in a quest note, starting with Sable's economic operator (Q-50) |
| GDD §13 (narrative structure) | The critical-path missions are listed per act, each with a quest note before its act starts |
| GDD §14 (final war set pieces) | The negotiation, infiltration and assault options are Level 2 approaches, written in the template |
| Roadmap M13 (the vertical slice's content) | The slice's night is designed in the quest template before building (Roadmap M13) |
| TDD §5.1, §8.1, §8.2 (data and dialogue) | Extended by TDD §8.4 with the Q-53 vocabulary |

No plan in `.claude/plans/` touches dialogue, quests or world state. The M3 plans cover only the art
test. `[SUPERSEDED 2026-11-11: true when written on 2026-11-01]` Plans for M5, M7, M13 and M14 now touch dialogue,
quests and world state (`.claude/plans/m5-dialogue-and-game-state.md`, `m7-quests-evidence-investigation.md`,
`m13-vertical-slice.md`, `m14-ux-redesign.md`).

### 8A.9 Tensions with existing decisions
`[PROPOSED]` Where the requirement stretches something already decided. Nothing has been resolved
silently. All are now decided.

- **Closed condition and effect lists** (§12.8; `CLAUDE.md`). The requirement needs conditions on items,
  attitudes, loyalty, quest outcomes and intelligence tier, and story effects such as attitudes, items
  and quest progress. Adding types needs the owner's approval: **Q-53, decided** (items deferred to Q-20, which
  was decided for M7 and confirmed by the owner on 2026-11-02; Seraphina conditions to M10; money and generic consent effects excluded).
- **"No individual humans are simulated"** (§12.8). Per-NPC attitudes are stored, authored state, not
  simulation, but they stretch the wording: **Q-55, decided** (named, important NPCs only).
- **Reputation "emerges from behaviour"** (§12.6), but the six approaches could easily become a hidden
  tone meter: **Q-54, decided** (no automatic effects).
- **Threatening an innocent** (B-3's Intimidating approach, against Q-47 and Q-48). Threatening is not
  harm, and hard line 2 is about targeting or leverage: **Q-57 and Q-58, decided**.
- **Optional operations inside the act milestones,** against the main-story-first rule (B-10): **Q-56, decided** (required operations are main story;
  optional operations are side content).
- **The dialogue addon** (TDD §8.1). Its expression language bypasses the closed lists unless it is
  restricted. TDD §8.4.4 revises the M5 spike criteria; the decision stays with that spike.
- **Seraphina's "respect"** (B-8), against the existing relationship model. No new value is added
  (§8A.6). This is a proposal within the existing design.

---

## 9. Combat direction

`[ESTABLISHED]` Combat is one of the four core pillars (2026-11-01): Adrian fights when diplomacy,
infiltration and manipulation are not enough, **or when the player deliberately chooses violence**. It
stays hybrid: present and satisfying, supporting the story and missions, and not overcomplicated.

`[ESTABLISHED]` **Combat is mandatory but not dominant** (Q-44, 2026-11-01):
- Every major act contains **at least one meaningful combat encounter**.
- Important objectives offer **alternative approaches** where practical.
- **Not every mission requires combat.**
- **The final war contains playable combat.**
- Target: about **25–35% of play time** in combat, to be checked in playtesting.
- **No extra combat mechanics.** Variety comes from **enemy behaviours, environments and encounter
  design**.

`[PROPOSED]` How to meet that:
- **"Major act"** means Acts I, II and III and the finale. The prologue (human Adrian) has no combat, or
  only an escape sequence, since he cannot fight yet.
- **The 25–35% applies to a typical, mixed playthrough.** A player who chooses aggression will spend
  more time in combat, and one who manipulates will spend less, but the mandatory encounters keep a
  floor.
- It is measured with a debug-build timer during playtests (TDD §11).
- **Encounter types** to vary situations without new mechanics: raids, ambushes, defending a position,
  confrontations with a key figure, escorts during abductions or rescues, timed escapes before dawn.

`[PROPOSED]` Moonlighter-style top-down action:

| Element | Proposal |
|---|---|
| Movement | 8-way movement, 4-direction sprites |
| Melee | A 3-hit combo on one button, with light hit-stop and knockback |
| Dash | Short dash with brief invulnerability; cooldown, not a stamina bar. **Replaced by Blood Veil in M14** (owner's R18; below) |
| Health | Health bar. No passive regeneration outside the HQ and feeding |
| Blood | A second meter that powers abilities. Filled by **feeding** |
| Abilities | At most **4 active abilities** in the whole game, unlocked by story, not by a skill tree. **Superseded for testing** by the owner's addendum of 2026-11-07: six abilities, all available in the slice (below). The final count and how Adrian gains them stay open |
| Feeding | Hold a button on a staggered or unaware target. Restores Blood and some Health. **Feeding on humans has moral consequences** (§12.7) |

> **Superseded in part (2026-11-08, by the owner's M14 addendum 3 and Blood decision; ADR-0020, ADR-0021):** the
> **Blood** row (Adrian has no Blood meter; blood stays a narrative, visual and audio concept), the **Feeding** row's
> hold and Blood yield (one press; feeding restores Health only) and the **"at most 4 active abilities"** budget
> (the slice has exactly three: Blood Veil, Enhanced Senses, Feeding, all free). The six-ability test set that first
> superseded the budget was itself superseded (ADR-0017). The final ability count for the full game, and how and
> when Adrian gains abilities, stay open (no Q-id yet; see the issue register). Feeding's moral consequences are
> unchanged. Current: the three-ability summary under "As built (M14)" below; [decision register](decisions/README.md).

Proposed ability set (each serves at least two pillars):

| Ability | Combat use | Non-combat use | Unlocked |
|---|---|---|---|
| **Enhanced Senses** | Shows enemy weak points and attack tells | Shows clues, hidden passages, eavesdropping targets | Act I (first night) |
| **Blood Bolt** | Ranged projectile, costs Blood | Breaks distant objects, triggers switches | Act I |
| ~~**Shadow Step**~~ | Short-range teleport through enemies | Passes barred gates and gaps during sneak sections | Act II. **Absorbed into Blood Veil in M14** (below); its non-combat uses move to Blood Veil |
| **Dominate** (working name) | Briefly turns or stuns a human enemy | Makes an NPC forget seeing Adrian; one-off dialogue option | Act II–III; using it on innocents has consequences |

> **Superseded in part (2026-11-08, by the owner's M14 addendum 3; ADR-0020):** **Blood Bolt** was removed from the
> playable ability system. The **Shadow Step** name was retired on 2026-11-07, when Blood Veil absorbed it (ADR-0018).
> Enhanced Senses stays (free, unlimited). **Dominate** is not addressed by any addendum: it stays `[PROPOSED]` and
> unbuilt. Current: "As built (M14)" below.

**Enemies** `[PROPOSED]`: about five archetypes (human guard, armed watchman, vampire enforcer, Morvane
creature, Sable cutthroat), plus **three or four bosses** at most. Every combat encounter is placed by
design, never randomly spawned.

Variety comes from **behaviour variants** built from the same components, not new mechanics. Each
family's fighters add one distinct behaviour:
- **Draven** hold a formation and push forward.
- **Sable** strike from hiding, then retreat.
- **Morvane's** creatures charge and keep coming until put down properly (the death rules, still
  proposed in Narrative Bible §2, decide how).
- **Veyr's** guards run to raise the watch.

**Environments** add the rest: narrow docks, rooftops, rain-slick streets, a burning warehouse, a
candlelit salon.

`[ESTABLISHED]` (Q-09, decided by the owner on 2026-11-02) Four vampire rules are canon: sunlight
(lethal over minutes, not seconds), feeding, turning and transition (Narrative Bible §2, F-48 to F-51).
How vampires die (damage types), ageing and folklore stay `[PROPOSED]` in Narrative Bible §2. M8 was built
without depending on any vampire rule: one kind of damage, human greybox enemies, no sunlight, and feeding
on humans as the established premise (owner, 2026-11-02).

**As built (M8)** (greybox; TDD §9 "Player", "Enemies and guards"; M8 plan). Building the `[PROPOSED]`
design above doesn't make it established: the numbers are exports, tuned at the owner's full-game review,
and "a playtester other than the developer finds the combat readable" is deferred to that review too.

| Element | As built |
|---|---|
| Melee | 3 hits on one button: 10, 10, 20 damage; the third is heavy (more knockback, interrupts a wind-up). A press during a swing is buffered; the chain resets after a short pause |
| Hit-stop | Light, only on hits Adrian lands: 0.05 s, 0.08 s on a heavy hit |
| Dash | About 36 px in 0.18 s, invulnerable throughout, through enemies but not walls; 0.5 s cooldown, no stamina. **Removed in M14** (Blood Veil) |
| Health | 100. Full again after resting at a save point, a load or a respawn (resting stands in for the HQ). Shown as a bar, never a number |
| Blood | A second meter, 0–100, starting full, shown as a bar. **Only feeding refills it.** Saved |
| Death | Adrian respawns at the last checkpoint after about a second. Story state, quests and Blood are kept; never a game over |

**Abilities built:** three of the at most four. **All are available from the start** until story unlocks
exist (M15); nothing in M8 unlocks them.
- **Enhanced Senses:** 1 Blood per second while on; it can't start at 0 Blood and turns off at 0. In
  combat, an enemy's wind-up and a staggered enemy get the crimson rim. Nothing required depends on it: the
  wind-up has its own visible tell.
- **Blood Bolt:** 20 Blood, 25 damage, a heavy hit; it stops at walls and on its first hit.
- **Shadow Step:** 25 Blood, an instant step of up to 48 px through enemies but never through walls,
  briefly invulnerable on arrival. **Brought into M8 by the owner's M8 brief** (it is an Act II ability in
  the set above). **Removed in M14:** absorbed into Blood Veil (below).
- **Not built:** Dominate; the non-combat uses (Blood Bolt on objects and switches, Shadow Step through
  barred gates and gaps), which need sneak and puzzle content (M13 onward).

**Feeding as built:** hold `feed` for 0.8 s beside a staggered or unaware target: +40 Blood, +25 Health, and
the target is defeated. A hit or letting go cancels it. **The moral side is authored per target:** each
target's content names the consequence that feeding on it records (§12.7). The demo enemies record a demo
flag only. **Q-59 decided (owner, 2026-11-04):** feeding on a hostile human records **no** moral choice tag; feeding on
innocents (`fed_on_innocent`) stays the moral concern.

> **Superseded in part (2026-11-08, by the owner's M14 addendum 3 and Blood decision; ADR-0020, ADR-0021):** the M8
> **Blood** meter (the table's Blood row, "Blood is kept" on death), Enhanced Senses' **1 Blood per second**, **Blood
> Bolt**, **Shadow Step** and feeding's **0.8 s hold** and **+40 Blood** are no longer in the game. The `Vitals`
> autoload and the `vitals` save section were removed (save version 7; TDD §13, 2026-11-08). Feeding now restores
> Health only. The other M8 rows (melee, hit-stop, Health, death) are not re-checked by this note; addendum 2 also
> changed the attack (a claw attack). These M8 notes are kept as the record. Current: "As built (M14)" below and the
> [combat system sheet](systems/combat.md).

**As built (M13): how feeding looks** (Q-37, mature but restrained; TDD §9 "Player"). A close embrace and a
brief blood flash, no gore: Adrian's figure draws in close to the target for the hold, and at the bite the
target flashes Crimson 5 for a tenth of a second. A cancel visibly breaks the embrace. A fed or defeated enemy
lies down with no blood pool. In the slice only Sable's hirelings can be fed on, and that records no tag (Q-59).

**Enemies as built:** one archetype, the **brawler** (a human greybox melee fighter, demo and non-canon,
no family), with a readable wind-up, a punish window after its strike, and a stagger at low Health that
makes it feedable; and one **guard** variant, the brawler with a patrol, a sight cone and alert states
(§8.4). Fights are placed by design, never spawned. No other archetypes, bosses or family behaviours yet.

**As built (M13):** the slice's enemies are the same two archetypes with art (`candidate`): two Sable quay
guards (guard) and two Sable hold keepers (brawler), human hirelings. The **wind-up has its own drawn pose**
(the weapon drawn back), beside the telegraph outline that was already there; staggered and defeated have theirs
too. The hold fight is on every path; the quay fight only if Adrian is seen or attacks.

**As built (M14): Adrian's six abilities** (owner's R18, R19 and ability addendum, 2026-11-07; M14 plan E1, E10,
E12, E13, §5; TDD §9 "The UX redesign (M14)"). **The owner approved the set as the intended direction, with all six
available from the start of the slice for testing.** That is not a canon decision that Adrian starts with them; how
and when he gains them stays open (M15–M17). One resource, Blood; the basic three-hit combo is unchanged. Every number
below is a `[PROPOSED]` balance value, tested against the slice's encounters by a bot with 0.2 s reactions, and
reviewed in real encounters.

**Superseded by the owner's addendum 3 and Blood decision (2026-11-08, plan §4C):** the slice has **three** abilities,
all free: **Blood Veil** (Shift; a 2.5 s cooldown; a mist transformation), **Enhanced Senses** (Q; no cost, cooldown or
limit; on until toggled off) and **Feeding** (F; one press, about 1.1 s; restores **Health**; hostiles only, once per
enemy). **Blood Bolt, Predatory Grasp and Blood Frenzy are removed**, and **Adrian has no Blood meter** (blood stays a
narrative, visual and audio concept). The HQ's Blood reserve (turning, the restock operation) is unchanged. The table
below is the earlier state, kept as the record.

| Ability | What it does (as built) | Cost and timing (`[PROPOSED]`) |
|---|---|---|
| **Feeding** | Press (since addendum 2; was a hold) beside a target that is **unaware** (a guard only from behind: the stealth takedown) or **weakened in the fight** (staggered by blows, or a light enemy left staggered by Grasp). Adrian is **vulnerable** throughout: he can be hit, and a hit cancels it. Restores Blood and Health by enemy type. Feeding on innocents keeps its consequences; on hostile humans, no moral tag (Q-59) | **No Blood cost.** One press commits to 0.6 s (press to control about 0.63 s; was a 0.8 s hold); grab, bite, crimson motes. Quay guard +35 Blood, +20 Health; hold keeper +45, +30 (the demo enemies keep +40, +25). Once per enemy |
| **Blood Veil** | Replaces the dash. Adrian dissolves into crimson-black mist, travels in the held direction (else his facing) through enemies and people but never walls, and reforms on free floor. Invulnerable as mist and a moment after. A press a moment early is kept, so it still veils | **No Blood cost** (addendum 2; was 15); 72 px over 0.22 s; invulnerable + 0.1 s after reforming; 2.5 s cooldown (was 1.6 s) from the reform (a ring at his feet fills, then pulses); 0.15 s input buffer |
| **Blood Bolt** | A ranged shard. Unchanged, except that **it interrupts**: a bolt that meets an enemy winding up or striking breaks the attack (the enemy flinches, the strike never lands). New projectile, impact and flinch | 20 Blood (unchanged since M8); 25 damage; 0.4 s cooldown |
| **Enhanced Senses** | The investigation mode, extended: **nearby enemies** are outlined through walls in their stance colour; **blood trails and drag marks** appear; **hidden entrances and mechanisms** are found and stay found; **important objects and characters** get a gold rim, evidence keeps the crimson one; **short lines** about an important character or object (13 in the slice), each gated so it never says what Adrian hasn't learned | **No cost, no drain, no time limit** (addendum 2; was 1 Blood per second): on until toggled off, or until its context ends (dialogue, a menu, a location change, death); enemies within 128 px |
| **Blood Frenzy** (new) | For a few seconds Adrian's swings are faster and harder, his Blood draining while it lasts; activation, active (a pulsing aura) and expiry are each shown. Press again to end it early; it also ends when Blood runs out, and on death, a door or a load | Needs 30 Blood to start and pays 30 over 6 s; swings 1.35× faster, damage 1.2× (a full combo still leaves a hold keeper staggered, not dead); 8 s cooldown from any end |
| **Predatory Grasp** (new) | Crimson-black tendrils reach the nearest enemy in front of Adrian with a clear line to it. **Light** enemies are pulled all the way and left staggered (open to feeding); **medium** ones half way, their wind-up broken; **heavy** ones resist (a flinch only). Never through walls. A hit on Adrian before the tendrils arrive wastes it | 15 Blood; 4 s cooldown; 96 px, 50° either side of the aim; light pulled to 12 px in front of him and staggered 1.2 s. Quay guards are light, hold keepers medium; nothing in the slice is heavy |

**Why Blood Veil absorbed Shadow Step** (the lead's consolidation under the owner's R18, recorded in the M14 plan
E1): the owner asked for Blood Veil instead of the dash. Shadow Step was already a short teleport through enemies with
arrival invulnerability and a cooldown, which is what Blood Veil describes; two such abilities would duplicate each
other. So one ability, on the old `dash` input, took both places. Shadow Step's planned non-combat uses (barred gates,
gaps; the table above) now belong to Blood Veil and are not built yet. M14 measured the old dash as 36 px in 0.18 s
with a 0.5 s cooldown and no cost: chainable about every 0.7 s. Blood Veil's Blood cost (the owner's addendum) and
longer cooldown stop that.

**No feeding loop** (the owner's addendum): a target can be fed on **once**, whatever happens to it afterwards; a fed or
defeated enemy is never a Grasp or feeding target again; Grasp costs Blood and has a cooldown; and an enemy that was
fed on or killed **stays down** when Adrian leaves the location and comes back (a story flag per enemy). Blood from a
fight is therefore bounded by the enemies in it. A checkpoint load puts enemies back as they were at that save (fail
forward).

**Input** (`[PROPOSED]`; keyboard right-hand cluster, gamepad; Xbox names). The player sees "Blood Veil" on the old
`dash` action.

| Action | Keyboard | Gamepad |
|---|---|---|
| Attack | K | X |
| Blood Veil | Shift or L | RT |
| Blood Bolt | I | RB |
| Predatory Grasp | O (Shadow Step's freed key) | LB (Shadow Step's freed button) |
| Blood Frenzy | U | R3 |
| Enhanced Senses | Q | Y |
| Feed (hold) | F | LT |
| Interact | E (also Space, Enter) | A |

**The ability bar** (R4; the owner: "I should not have to guess which key activates an ability"): a compact row at the
bottom left lists every ability with its icon, key or button (for the device last used), Blood cost, a cooldown sweep,
an active-effect timer, and a dimmed state when it can't be used. A refused press shakes its slot and names the reason
in one word ("Blood", "Cooldown", "Blocked", "No target", "Not now"), with a soft sound. Feed blinks when an opening
appears. The journal's Abilities page says what each does and how they combine (Grasp, then Feed; Feed restores the
Blood the others spend). Each ability is also taught by a hint the first time it is useful (§8 "As built (M14)"). The
bar shows each ability's Blood cost as a figure: a combat resource, not political or moral state (Q-51 is unaffected).

> **Superseded in part (2026-11-08, by the owner's M14 addendum 2, addendum 3 and Blood decision; ADR-0020,
> ADR-0021):** in "Why Blood Veil absorbed Shadow Step", **Blood Veil's Blood cost** (Veil is free; its 2.5 s cooldown
> alone stops chaining). In "No feeding loop", the **Grasp** clauses and "Blood from a fight" (Grasp is removed and
> there is no Blood meter; once-per-enemy feeding and "stays down" still hold). In the **Input** table, the **Blood
> Bolt**, **Predatory Grasp** and **Blood Frenzy** rows and **"Feed (hold)"** (feeding is one press). In "The ability
> bar", every **Blood cost**, the "Blood" refusal reason, "Grasp, then Feed" and "Feed restores the Blood the others
> spend". The bar now shows three abilities. Current: the three-ability summary above; TDD §9 "The UX redesign (M14)",
> addendum 3; the [Blood Veil](systems/blood-veil.md), [feeding](systems/blood-feeding.md),
> [input](systems/input-and-controllers.md) and [UI and HUD](systems/ui-and-hud.md) sheets.

**Enemies as built (M14): visual language** (R19; `[PROPOSED]`, art `candidate`). One **stance** per enemy drives
every cue, so a guard and a hold keeper say the same thing the same way:

| Stance | When | Colour (cone, ring, Senses outline) | Glyph | Posture |
|---|---|---|---|---|
| Calm | Patrolling or standing watch | Night 7 | none | patrol walk; look-around at a post |
| Suspicious | A guard glimpsed Adrian, or any enemy walking home after losing him | Candle 4 | "?" | leaning toward the noise |
| Alert | In the fight (chasing, winding up, striking, recovering, hurt, staggered) | Crimson 4 | "!" | combat stance, a quicker run; the wind-up keeps its own pose and outline |

- **Hold keepers now show their awareness:** a dotted ring on the floor at the reach within which they notice Adrian
  (96 px, line of sight needed), fading in as he approaches; it goes in the fight and returns as they walk home. What
  enemies notice is unchanged.
- **The takedown cue:** when holding Feed `[SUPERSEDED 2026-11-08: pressing Feed; feeding is one press since addendum
  2]` would take an unaware enemy (a guard from behind), that enemy gets a subtle
  crimson rim, a small crimson glint above its head (a shape, not colour alone) and the prompt with its key ("[F]
  Feed"). It names exactly the target the button would take. A staggered enemy gets no takedown cue; Feed's slot
  blinks instead.
- An interrupted or grasped enemy shows a flinch (its own frames).

> **Superseded in part (2026-11-08, by the owner's M14 addendum 3 §6):** guards gained an **investigating** state
> (unaware, suspicious, investigating, alerted) and react to bodies, missing partners and noises (Q-19 amendment,
> §8.4). "Grasped" no longer applies (Grasp removed). Current: §18 (2026-11-08 addendum 3 row); TDD §9 "The UX
> redesign (M14)", addendum 3; the [enemies and perception](systems/enemies-and-perception.md) sheet.

---

## 10. Recruitment system

`[ESTABLISHED]` Recruitment is a **central progression mechanic**. Recruits have personalities,
motivations, skills, loyalty and personal storylines. Turning someone into a vampire is a meaningful
decision. `[ESTABLISHED]` **Turning requires informed consent** (Q-10): recruitment means convincing
suitable people and letting them make an informed decision.

### 10.1 Recruit types `[PROPOSED]`
| Type | Who | Turning? | Notes |
|---|---|---|---|
| **Turned recruits** | Humans Adrian turns | Yes | The core of the faction. Strongest and most loyal-capable, and the most expensive (Blood, recovery nights, and the risk of a failed turning, §10.5) |
| **Defectors** | Vampires leaving a family | Already vampires | Bring skills and intel about their family. Risk: they might be spies, or be hunted |
| **Human allies** | Informants, doctors, fixers who stay human | No | Run the intel network. Choosing **not** to turn someone is a real option, not a lesser one |

`[ESTABLISHED]` (Q-60, decided by the owner on 2026-11-02) **Only defectors can betray** through the
recruitment system. Turned recruits and human allies never betray through it; they may refuse or leave.
The rules are in §10.3.

Seraphina, the love interest, is none of these. She is an independent ally and never on the roster (§7A.5).

### 10.2 The recruit roster `[PROPOSED]`
- **Six core recruits plus one or two optional**, each with a three-beat personal storyline (meet → a
  personal mission → a loyalty crisis). More than eight makes personal storylines unaffordable within a
  4–6 hour game.
- Each recruit has: a **role** (Fighter, Infiltrator, Scholar, Broker, Medic: one primary role each), one
  or two **values** that drive loyalty (for example "protects humans", "wants revenge on Draven",
  "pragmatist"), a **link to Clara** or to a family where it helps the story, and a **personal storyline**.
- Archetype ideas, deliberately unnamed until approved: a Draven soldier sickened by the fighting pits; a
  Morvane asylum patient who escaped; a street doctor who treated the disappeared; a Sable bookkeeper who
  knows the ledgers; a Veyr servant who has seen the salons; a priest or nun losing faith; someone who
  helped Clara.

### 10.3 Recruit states `[PROPOSED]`
```
Unknown → Met → Candidate → Recruited ──(turned?)──► Transitioning → Active
                    │            │                                    │
                    └─► Refused  └─► Lost (dead / left / betrayed) ◄──┘
```
- `[ESTABLISHED]` (Q-16, decided by the owner on 2026-11-02) **A recruit can die only in an explicitly
  story-flagged mission or the finale.** Ordinary gameplay, a failed turning and routine system
  simulation never kill a recruit.
- `[ESTABLISHED]` (Q-60, decided by the owner on 2026-11-02: option A, defectors only, with return rule
  (ii)) **Betrayal:**
  - Only defectors can enter the betrayed state through the general recruitment system.
  - Turned recruits and human allies cannot betray through this system. They may refuse assignments or
    leave under the loyalty rules (§10.4).
  - Betrayal is always triggered by authored conditions. Never random rolls or hidden probability (Q-21).
  - Low loyalty alone never causes betrayal. Authored conditions must explicitly establish eligibility and
    trigger it.
  - The player always gets meaningful warning signs first, for example a Wavering loyalty band, dialogue or
    authored intelligence.
  - Betrayal removes the recruit from the active roster and records the betrayed state.
  - Its consequences are authored. Political effects on the families go through the dawn processing
    (TDD §8.3) once it exists (M11).
  - A betrayed recruit may return only through an explicitly authored storyline. There is no generic rule
    for returning.
  - Betrayal never kills a recruit (Q-16 stands).
- A failed turning never leads to "dead" (§10.5). How the roster records a failed turning is M10 design.
- **As built (M10, greybox; TDD §10):** the states above, without "dead" (nothing sets it) and without
  leaving (not built). Dialogue can only meet a person, make them a candidate or record a refusal; joining
  happens only at the HQ's roster desk. Human allies and defectors stay Recruited; turned recruits go
  through Transitioning to Active. **Betrayal** follows the rules above: only a defector, only when its
  authored conditions all hold, and only after the player has seen it Wavering at an earlier dawn. The demo
  has one human recruit and no defector, so no betrayal is in the content.

### 10.4 Loyalty `[PROPOSED]`
- A value from 0 to 100, shown to the player in **bands** (Wavering, Steady, Devoted) rather than numbers.
- It changes when Adrian makes choices that match or violate the recruit's values, when he completes their
  personal mission, and when he treats people they care about well or badly.
- Effects: low loyalty can mean refusing an assignment or leaving. High loyalty unlocks the recruit's best
  ability and better outcomes in the final war.
- `[ESTABLISHED]` (Q-60) A defector can also betray, but only under the §10.3 rules: authored conditions,
  warning signs first, never random. Low loyalty alone never causes it.
- **No gifting.** Loyalty is earned only by decisions.
- **As built (M10, greybox; TDD §10):** loyalty changes only through choice tags, by an authored table of
  values and tags, for every recruit Adrian has met. The demo recruit values honesty and protecting humans:
  keeping a promised deal (`kept_word`) raises it, breaking one (`broke_deal`, a manipulation tag, §12.7)
  lowers it, and threatening an innocent (`threatened_innocent`) lowers it. The roster panel and the board show only
  the band word; dialogue can react to the band. The band also changes an assignment's result (§12.2). Refusing
  assignments, leaving, abilities and personal missions are not built. The numbers are proposals.

### 10.5 Turning `[PROPOSED]`
- `[ESTABLISHED]` (Q-09, decided by the owner on 2026-11-02) **Turning is not guaranteed to succeed.**
  The candidate is drained close to death and given vampire blood. If the turning fails, the candidate
  survives as a human; it fails permanently, so they cannot be turned again, and **a failed turning never
  causes death** (Q-16). Newly turned vampires need several nights to stabilise (Narrative Bible §2,
  F-50, F-51).
- Costs a large amount of Blood, takes the recruit out of action for several nights (Transitioning, the
  transition rule), and carries a small risk of a failed turning, shown to the player in advance, so it is
  never a hidden coin flip.
- **Informed consent** `[ESTABLISHED]` (Q-10, 2026-11-01):
  - Turning a human requires their **informed consent**.
  - Adrian cannot turn anyone against their will to grow his faction, and **the game offers no such
    option**.
  - This is the ideological line between him and the four families, who turn people by force.
- `[ESTABLISHED]` Recruitment means **convincing** suitable people and letting them make an informed
  decision. They understand what turning means (the hunger, the sunlight, the risk, the war they are
  joining) before they agree.
- `[PROPOSED]` Moral ambiguity lives in whether consent is truly informed and free, never in overriding
  it:
  - **Someone dying**, with too little time to understand what they are agreeing to. Declining to turn
    them is a legitimate and painful outcome.
  - **Someone desperate**, who would agree to anything. Adrian can still turn them, but recruits and
    Seraphina may question it.
  - **Someone who consents for reasons Adrian knows are wrong.**
- Consent obtained through blackmail or threats is not consent. The game never offers it. Intimidation,
  deception or generic dialogue consequences can never establish consent (Q-53).
- **As built (M10, greybox; TDD §10):**
  - Turning happens only through the recruitment screen at the HQ, at dusk, in a fixed order: Adrian tells
    the recruit what turning means (the established description, that a failed turning leaves them human
    and never turnable again, and their own risk), then asks, then, only after a yes, sees the cost and
    confirms.
  - Whether they agree is authored per recruit. A no records nothing and withdraws any earlier yes: every
    turning asks again.
  - The cost is part of the HQ's Blood reserve, paid whether or not it succeeds.
  - `[PROPOSED]` The result is authored, never rolled: a recruit's own conditions decide whether their
    turning fails, and the risk is shown before they are asked (a reading of Q-09 with Q-21).
  - A success means three nights of transition, then an active vampire. A failure leaves them a human ally,
    alive.
- **As built (M13): Ida Kessel** (`recruit_slice_ida`, `[PROPOSED]`; the slice's quest note): a human
  recruit, role broker, rating 3, values honesty and protects humans, start loyalty 50. **She cannot be
  turned** (`can_be_turned` false, plan H10, D11): once recruited at the roster desk the roster calls her "A
  human ally" and offers no Turn. Her conversation in the hold sets met, candidate or refused only; recruiting
  her goes through the roster desk's flow like any recruit, which offers it only while her attitude is
  cooperative or trusting.

---

## 11. Faction progression

`[ESTABLISHED]` Adrian starts with almost nothing. Progress shows in: HQ expansion, recruits, military
strength, intel network, political influence, resources, personal reputation and supernatural abilities.
Family hostility escalates as the faction grows.

`[PROPOSED]` Too many currencies make management muddy. Store few values, derive the rest:

| Brief's progression area | How it is represented | Stored or derived |
|---|---|---|
| Resources | **Money** and **Blood reserve** | Stored |
| Military strength | Sum of active recruits' Fighter ratings + facility bonuses | Derived |
| Intel network | **Informants** placed in districts (each gives intel each night) | Stored as a list |
| Political influence | **Standing** with each family (§12.4.3) | Stored per family |
| Personal reputation | **Notoriety**: how much the establishment has noticed Adrian; and **reputation**: *how* Adrian is known to operate (§12.6) | Stored |
| The families' strength | Five attributes per family and the relations between them (§12.4) | Stored |
| HQ expansion | Facilities built | Stored as a list |
| Recruits | Roster and states | Stored |
| Abilities | Unlocked by story progress | Stored as flags |

**As built (M9)** (TDD §7 `Headquarters`): money (a new game starts with 30), the **Blood reserve** (20 of
100) and **notoriety** (0 of 100), changed only by operation results at dawn and by building; never by
a conversation or a consequence (Q-53). Money and the reserve are resources and are shown as numbers.
**Notoriety is never shown as a number** (a lead decision applying §1A.5): the dawn report says in words
whether it rose or fell. The reserve is the faction's stored blood, one amount; it **does not refill
Adrian**, whose Blood only feeding refills. Its sources and the human and animal blood distinction (Q-09)
wait for the recruits it feeds (M10 onward). Design proposal.

> **Superseded in part:** "whose Blood only feeding refills" (2026-11-08, Blood decision, ADR-0021: Adrian has no
> Blood meter; the reserve is kept for turning and operations). "The reserve … shown as numbers" (2026-11-11: the
> owner's M14 addendum 4 §8 asked for the reserve to be explained and the economy simplified, with removal proposed
> if it serves no purpose; as built under M14 plan §4D, the reserve is shown only while something can use or change
> it). Its future is an open owner decision (issue register). Current: §18 (2026-11-08 and 2026-11-11 rows).

### 11.1 The headquarters `[PROPOSED]`
- One HQ location, acquired in Act I (for example an abandoned chapel, theatre or distillery; to be
  decided).
- **Four or five facilities**, each one a visible change to the HQ map **and** a mechanical effect:

  | Facility | Effect |
  |---|---|
  | Infirmary | Recruits recover faster; turning is safer |
  | Blood store | Larger Blood reserve; ethical supply options |
  | Map room | More operations visible at once; better intel |
  | Training yard | Raises Fighter ratings |
  | Safe rooms | Lets the faction hold more recruits and shelter rescued humans |

- No tile-by-tile base building. Facilities are fixed slots that change appearance when built, which keeps
  art and code scope predictable.

**As built (M9)** (greybox, non-canon): a one-room demo HQ with no building identity (still to be decided),
holding the operations board, a save point, the bed and one facility slot. **The Map room was chosen** as
the one buildable facility (cost 40 money, built at dusk only): every assignment goes one step better
("better intel"). Once built, the slot shows a greybox map table. "More operations visible at once" is not
built. The Map room was chosen over the Blood store because its effect can be tested now; the Blood
store's "ethical supply" needs the recruits and the reserve's sources, which are not decided.

### 11.2 Escalation `[PROPOSED]`
Notoriety rises with **attributed**, loud actions and falls slowly with quiet ones. Unattributed
operations do not raise it until a family works out who was responsible (§12.4.4). Notoriety and
standing unlock stronger family events at dawn (§12.4.5): warnings, then bribes or offers, then raids
on informants, then a direct attack on the HQ (a story mission), then war. This delivers the brief's
"conflict escalates as the faction grows" without a timer.

---

## 12. Manipulation and the family simulation

### 12.0 Established direction
`[ESTABLISHED]` (2026-11-01)
- Adrian weakens the four families through **both political manipulation and aggressive operations**.
  The player uses whichever methods best serve their objectives.
- **Political methods:** blackmail, disinformation, planting evidence, double agents, intelligence
  gathering, secret alliances, negotiations, recruiting defectors, exposing internal corruption.
- **Aggressive methods:** assassinations, sabotage, raids, kidnapping, ambushes, destruction of
  resources, direct military confrontation.
- These are **design possibilities, not a list of features to build one by one.** Existing mission
  mechanics are reused wherever possible (§12.2).
- The families **act independently**. They investigate threats, retaliate, negotiate alliances, suffer
  internal disputes, and react to Adrian's growing influence.
- Operations change the world state and create opportunities or consequences that appear in later
  missions.
- **No real-time or grand-strategy simulation.** The world changes only through authored events, mission
  outcomes and controlled world-state updates. The simulation is **deterministic where practical,
  testable, and lightweight**.
- **What the simulation represents, and nothing more:**
  - the four families
  - their heads and their key figures (lieutenants)
  - the relationships between families
  - a controlled set of authored political events

  It does **not** simulate individual vampires or humans in Gravenholm.
- Adrian's reputation **emerges from his behaviour**; it is never a class the player picks.
- Manipulation and violence both have **moral and interpersonal consequences**. The game asks whether
  Adrian is dismantling an oppressive system or becoming a more sophisticated version of its rulers.
- Brief items carried over: manipulate rival families, gather blackmail, establish alliances, recruit
  defectors, sabotage, exploit rivalries. The player never joins a family.

`[ESTABLISHED]` **Decisions on Q-41 to Q-48** (2026-11-01). Each is detailed in the subsection noted:

| Question | Decision | Detail |
|---|---|---|
| Q-41 Assassination | Disruption scales with rank. Families always replace their dead eventually, sometimes with weaker, more aggressive or more vulnerable replacements. Never a way to erase a family | §12.4.4 |
| Q-42 Kidnapping | Targets are enemy vampires, knowing human collaborators, and captives of rival families (as rescue). Ordinary innocents are never routine targets. The story acknowledges the parallel with Clara | §12.2 |
| Q-43 Reputation | Tracked internally; shown only in qualitative ways; several reputations can coexist | §12.6 |
| Q-44 Combat | Mandatory but not dominant: at least one meaningful encounter per major act, alternatives for important objectives, playable combat in the final war, about 25–35% of play time | §9 |
| Q-45 Key figures | Two per family, eight in total, with set archetypes; each has a distinct personality, a vulnerability and at least three approaches. Identities and names are open | §12.5 |
| Q-46 Family collapse | No family is eliminated before the finale. Families can suffer crises short of that, and all four stay central to the story | §12.4.6 |
| Q-47 Seraphina's lines | Four hard lines and a list of tolerated methods | §7A.6 |
| Q-48 Civilian Harm | One internal world-state variable that drives narrative consequences, with no dashboard | §12.7 |

Everything below is `[PROPOSED]` unless it is marked `[ESTABLISHED]`.

### 12.1 The manipulation loop
`[ESTABLISHED]` The progression:

```
Gather intelligence → Identify vulnerabilities → Develop a plan → Execute an operation
        ▲                                                                  │
        └──── Exploit the resulting opportunities ◄── Observe consequences ◄┘
```

`[ESTABLISHED]` Important objectives allow **several approaches where practical**. Not every objective
needs every approach.

How each step works in play, using systems that already exist:

| Step | In play | Built from |
|---|---|---|
| Gather intelligence | Investigation operations, informants, double agents, Enhanced Senses | Investigate verb (§8.4), assigned operations, the intel network (§11) |
| Identify vulnerabilities | Intel reveals a **key figure's** vulnerability (§12.5), a family's weak attribute, or a family in crisis. These appear on the HQ board as **opportunities** | Authored opportunity data unlocked by flags |
| Develop a plan | At dusk, choose an opportunity, an **approach**, and who goes. Requirements show up front (for example "needs leverage", "needs an informant in the Docks"). **Mission briefings** also carry reputation and Civilian Harm reactions | The operations board (§8.2) |
| Execute an operation | Play it, or assign recruits to it | Mission templates (§12.2) |
| Observe consequences | The **dawn report**: results, who the families blame, family reactions, rumours, intelligence reports | Dawn resolution (TDD §8.3) |
| Exploit opportunities | New opportunities created by the outcome: a succession to influence, a feud to deepen, a frightened lieutenant to recruit | Effects that unlock new opportunities |

### 12.2 Operations: political and aggressive
Every operation is built from one of **five reusable mission templates**, all made from the four mission
verbs in §8.4. Nothing new is needed per operation except authored content.

| Template | Verbs | Playable or assigned |
|---|---|---|
| **T1 Investigation** | Investigate + Talk | Playable |
| **T2 Infiltration**, with one objective: *steal, plant, eavesdrop, sabotage, eliminate, abduct* | Sneak (+ Fight if discovered) | Playable |
| **T3 Meeting**: *negotiate, blackmail, recruit, interrogate, deceive* | Talk | Playable (dialogue-led) |
| **T4 Assault**: *raid, ambush, confrontation* | Fight | Playable |
| **T5 Assignment** | (off-screen; resolver) | Recruits assigned at dusk, resolved at dawn |

"Abduct" reuses the escort mechanic from rescue missions, and "eliminate" reuses the sneak and fight
systems with a target. Each objective is one small authored interaction, not a system.

**As built (M9)** (TDD §5.1, §8.3): the five templates are a fixed list in the operation data, and every
operation uses one. The M9 demo (greybox, non-canon) uses **T1** (an investigation in the street: the M7
quest), **T2** (an infiltration with the *eliminate* objective: the corridor guard, taken down by feeding or
in combat) and **T5** (three assignments of rising difficulty). Playable operations are walked to; the
board names the place. Results come from authored conditions: success, partial success (some progress)
or failure. A one-off operation leaves the board only after a success (or once it has failed for good, as a
failed quest), so a partial result or a failure that changed nothing can be tried again (fail forward,
Q-21). **Assignments are deterministic:** the result follows from the assignee's rating, intel and loyalty
band against the difficulty, with no randomness, and the board shows the expected result in words
("Favourable", "Uncertain", "Poor") before the player commits. Until recruits exist (M10) the only
assignee is a stand-in, "your contacts".

| Operation | Kind | Template | Typical effect on the world | Reputation it feeds (§12.6) |
|---|---|---|---|---|
| Intelligence gathering | Political | T1, T5 | Reveals key figures, vulnerabilities, opportunities | Ghost |
| Blackmail | Political | T3 (needs leverage) | A key figure becomes Adrian's asset, or a family becomes **Coerced** | Architect |
| Disinformation | Political | T5 (needs an informant) or T3 | Worsens relations between two families; wastes a family's next action | Architect |
| Planting evidence | Political | T2 (plant) | Frames a family: worsens its relation with the victim; can lower its Stability | Architect |
| Double agents | Political | T3 to turn someone, then T5 to keep them in place | Steady intel on a family; one-time sabotage at a key moment; risk of discovery | Ghost / Architect |
| Secret alliances | Political | T3 | Standing becomes Courted or Allied, hidden from the other families unless discovered | Diplomat |
| Negotiations | Political | T3 | Ceasefires, trades, safe passage, territory | Diplomat |
| Recruiting defectors | Political | T3 + the recruit's personal mission | A recruit; the family loses Stability and its secrets | Diplomat |
| Exposing internal corruption | Political | T1, then publish or leak | **Publish** (journalist): Influence falls, notoriety rises. **Leak** inside the family: Stability falls | Architect (leak) |
| Assassination | Aggressive | T2 (eliminate) or T4 | Disruption by rank, then a replacement (§12.4.4) | Ghost if clean, Butcher if loud |
| Sabotage | Aggressive | T2 (sabotage) | Resources or Military fall; can raise Civilian Harm | Ghost if clean, Butcher if loud |
| Raids | Aggressive | T4 | Seize money or supplies; the target attribute falls; loud | Butcher |
| Kidnapping | Aggressive | T2 (abduct) or T4 + escort | A hostage: leverage in a negotiation, or intel under interrogation | Butcher (Architect if used purely as leverage) |
| Ambushes | Aggressive | T4 | Hits a convoy or a moving figure; Military falls | Butcher |
| Destruction of resources | Aggressive | T2 (sabotage) or T5 | Resources fall sharply; humans nearby can be harmed (Civilian Harm) | Butcher |
| Direct military confrontation | Aggressive | T4 (large) or a finale front | Military falls sharply; very loud; can push the families to unite | Butcher |

**Kidnapping (Q-42)** `[ESTABLISHED]`
- Targets are **enemy vampires**, **humans knowingly involved in the vampire establishment**, and
  **people held captive by rival families**. In that last case the objective is rescue, which is the
  same abduct-and-escort template used for good.
- **Ordinary innocent humans are never routine kidnapping targets.** No operation offers them as a
  target. Any exception is a rare, authored story choice, and it raises Civilian Harm and crosses
  Seraphina's hard line 2.
- **The narrative acknowledges the parallel with Clara.** `[PROPOSED]` The first time Adrian takes a
  captive, an authored scene makes him (and the player) face it: a recruit or Seraphina says it aloud,
  or the captive's fear echoes what Clara went through. Later kidnappings keep a smaller echo in their
  briefing or dawn text, never a lecture.

**No method is clean.** Every political operation also has an authored human cost somewhere, so
manipulation never becomes the free "good" option. For example:
- a framed family retaliates against humans in the district
- disinformation triggers a purge
- a blackmailed figure takes it out on the people beneath them

### 12.3 What it costs to build
- Five templates and about six Infiltration objectives make up the **entire** mission-mechanics budget for
  manipulation and aggression.
- Most new content is **data**: opportunities, approaches, outcomes, family events.
- Many political operations (disinformation, double agents, intelligence) are **assignments** resolved
  in text at dawn. That keeps the political layer large while the playable content stays affordable.

### 12.4 The family simulation

#### 12.4.1 Family attributes
Each family has **five attributes on a 0–5 scale**. Small whole numbers keep authored outcomes readable
("Draven Military −1") and stop the system from turning into a spreadsheet. `[ESTABLISHED]` (Q-51) The
values are **internal only**; the player learns about them through intelligence assessments (§12.4.8).

| Attribute | What it represents | What it does in play |
|---|---|---|
| **Military** | Fighters, enforcers, creatures | Strength of its front in the final war; the scale of its retaliation; how heavily its sites are guarded (authored mission variants) |
| **Influence** | Control of human institutions (council, watch, press, church) | Pressure on Adrian through humans (arrests, smears, propaganda); how much exposing it hurts; weight in negotiations between families |
| **Intelligence** | Spies and informants | How fast it discovers who hit it; resistance to disinformation; the chance of finding double agents |
| **Resources** | Money, property, blood supply | How fast it recovers losses and fills vacancies (§12.4.4) |
| **Stability** | Internal cohesion and loyalty to its head | Low Stability brings disputes, defectors, and the crises in §12.4.6 |

Starting profiles (to tune; they follow the Narrative Bible §3 characterisation):

| Family | Military | Influence | Intelligence | Resources | Stability |
|---|---|---|---|---|---|
| Veyr | 2 | 5 | 3 | 4 | 3 |
| Draven | 5 | 2 | 2 | 3 | 3 |
| Morvane | 3 | 3 | 3 | 3 | 2 |
| Sable | 3 | 2 | 5 | 4 | 2 |

#### 12.4.2 Relations between families
One state for each of the six family pairs:

```
Allied ─ Cooperative ─ Neutral ─ Distrustful ─ Hostile
```

`[ESTABLISHED]` (Q-51) Relations are internal too; the player learns them through intelligence (§12.4.8).

| Pair | Starting state | Why (Narrative Bible §3) |
|---|---|---|
| Veyr – Draven | Distrustful | Veyr's contempt for its muscle |
| Veyr – Morvane | Cooperative | A wary alliance |
| Veyr – Sable | Neutral | Dependent but distrustful |
| Draven – Morvane | Distrustful | Draven fears Morvane's experiments |
| Draven – Sable | Hostile | Open rivalry over the docks, held back by the truce |
| Morvane – Sable | Cooperative | Customer and supplier |

- Relations move one step at a time, through operation outcomes (framing, disinformation, negotiations)
  and family events.
- **In the final war, families reinforce only those they are Allied or Cooperative with.** Hostile
  pairs never fight side by side.
- **Core strategic tension:** violence against the families tends to **unite** them against a common
  threat, while manipulation tends to **divide** them. A loud campaign makes the finale harder.

#### 12.4.3 Standing toward Adrian
One state per family:

```
Unaware → Watchful → Hostile → At war
              │
              └→ Courted → Allied    (or Coerced, via blackmail)
```

- **Allied:** sends help in the final war, and survives in the ending.
- **Coerced:** stays out of the war because of blackmail. Cheaper than an alliance, but it may break at
  the worst moment.
- **At war:** fights Adrian in the finale.

#### 12.4.4 Attribution, assassination and replacement
**Who gets blamed.** Every operation outcome has an **exposure** value (alarms raised, witnesses,
evidence left behind) and an attribution: *Adrian*, *a framed family*, or *unknown*.
- Unknown attacks are investigated at a later dawn. The truth comes out when the victim's Intelligence and
  the exposure together reach a set threshold, so the more an attack left behind, the easier it is to trace
  (Q-61, decided by the owner on 2026-11-03).
- The rule is deterministic, so players can learn it and plan around it.

**As built (M11)** (greybox; TDD §10.1; M11 plan F7; `[PROPOSED]`). Attribution is one political effect
(`RECORD_ATTACK`: victim, attribution, framed family, exposure) in an outcome's or a response's consequence,
so operations and dialogue share it:
- *Adrian:* the victim's standing worsens one step at once.
- *A framed family:* the victim's relation with the framed family worsens one step at once, and the attack
  also waits to be investigated. The rule above names only unknown attacks; the build investigates framed
  ones too, so a frame can still come apart.
- *Unknown:* the attack waits.
- At a later dawn (never the dawn it was recorded) each waiting attack is checked once: victim
  Intelligence + exposure ≥ 6 (`Politics.TRACE_THRESHOLD`; the threshold confirmed by the owner, 2026-11-03) → the truth comes out (standing worsens
  one step, and a dawn-report line says so); otherwise it stays unsolved and is dropped. A framed relation
  stays worsened either way. With exposure 0–5, Intelligence 5 still misses a perfect operation (exposure 0),
  and Intelligence 0 never traces anything.
- "Worsens one step": unaware → watchful → hostile → at war; courted → watchful; allied → courted; coerced
  stays (only authored effects break blackmail).
- **Exposure** (Q-61, decided by the owner on 2026-11-03) is the alarms, witnesses and evidence an attack
  left, 0–5; more exposure is easier to trace. The demo content: the careful frame of Morvane has exposure 3
  (with Draven's Intelligence 2, 5: it stays hidden), the sloppy one 4 (6: traced); the clean ambush of the
  lieutenant 3 (Draven, 5: hidden); the strike at Morvane's head 3 (Morvane's Intelligence 3, but `fe_demo_morvane_contenders` fires on the
  strike's dawn and lowers it by 1 for 2 nights, so 2 + 3 = 5: it stays unsolved, as its "No one saw who did
  it" text says). Exposure is capped at 0–5 (`Politics.EXPOSURE_MAX`; the applier and the lint refuse more).

**Assassination and replacement (Q-41).** `[ESTABLISHED]`
- Killing **ordinary family members** causes temporary disruption to the organisation.
- Killing **key figures** (lieutenants) causes greater and longer-lasting disruption.
- Killing a **family head** can trigger a **succession crisis** and internal conflict.
- **Families eventually replace their dead**, as the established canon says (Narrative Bible F-05).
- Replacements may be **less competent, more aggressive, or politically vulnerable**.
- Assassination is **never** a permanent way to erase a family.

`[PROPOSED]` How the tiers work. Individuals below key-figure rank are **not simulated**: "ordinary
members" exist only as the authored effects of an operation.

| Target | Immediate effect | Recovery |
|---|---|---|
| Ordinary members (a patrol, a cell, a guard post) | The affected attribute −1 | Recovers in about 1–2 nights |
| A key figure | The attributes they support −1 or −2, Stability −1, and their family's events that depend on them are suspended | A replacement takes the post after a delay of about 3–5 nights, set per figure; shorter if Resources are high, longer if Stability is low |
| A family head | A **succession crisis**: Stability −2, the family suspends its normal events, and contenders appear as new opportunities | It resolves after a few nights into a new head (story-authored, Q-14) |

`[PROPOSED]` **Which kind of replacement arrives** is decided by the family's state when the post is
filled, never at random:

| Replacement | When | Effect |
|---|---|---|
| **Less competent** | The family's Resources are low | The post's attributes recover one point lower than before |
| **More aggressive** | The family is Hostile or At war with Adrian, or Adrian's Butcher reputation is known | Military recovers fully, but the family gains more retaliation events; diplomacy with it gets harder |
| **Politically vulnerable** | The family's Stability is low, or Adrian holds leverage on the likely successor | Comes with a ready-made vulnerability: a new opportunity for blackmail, recruitment or an internal coup |
| **Like for like** | None of the above | Back to the previous values |

So **the system always replaces its dead**, as the story says it does. What Adrian's preparation changes
is **who** the system replaces them with. Killing is fast; shaping the succession is how a killing turns
into lasting change.

**As built (M11)** (greybox; M11 plan F8; numbers `[PROPOSED]`, lead tuning, TDD §13):
- **Ordinary members:** an outcome lowers an attribute for a set number of dawns (`DISRUPT_ATTRIBUTE`), both
  authored per outcome; it then comes back in full.
- **A key figure killed:** the attributes it supports fall (1 or 2 each, set per figure), then Stability −1.
  The post is vacant for the figure's delay (the test figure: 3 nights), one night shorter at Resources 4 or
  more, one longer at Stability 1 or less. Suspending the family's events that depend on the figure is not
  automatic: an event reads the figure's state as a condition.
- **The replacement** is the first that applies when the post is filled: less competent (Resources 1 or
  less; the supports come back one point lower), more aggressive (standing hostile or at war, or the Butcher
  known), politically vulnerable (Stability 1 or less, **or the dead figure was compromised**: successors have
  no identity, so "leverage on the likely successor" is read as leverage Adrian held on the figure), like for
  like. The last three give the supports back in full. What each type then changes (more retaliation, a
  ready-made vulnerability) is authored content that reads the replacement type; M11 has none.
- **A head killed:** Stability −2 and a succession crisis. The family's normal events are suspended (events
  marked for a succession still fire), and after **3 dawns** a new head takes over. Heads have no identity in
  the simulation (Q-14): only present or in succession, and a generation count. Contenders as opportunities
  are not built.
- **Slow recovery:** every 3 dawns, a family that isn't paralysed and has Resources 2 or more regains 1 point
  of its lowest attribute that is below its starting value, never above it. It keeps an all-violent campaign
  from flattening the families for good.
- Attributes clamp to 0–5. No rule removes a family, its seat or its head slot (Q-46).

#### 12.4.5 The families act on their own: dawn events
At every dawn, after the player's operations resolve, each family may act. Behaviour comes from an
**authored event deck**, not from AI:

- Every **family event** is a small data record: conditions (on attributes, relations, standing,
  reputation, Civilian Harm, family crises, flags, night), effects (the same effect types operations
  use), an optional **new opportunity or mission** it spawns, a cooldown, and the text for the dawn
  report.
- Selection is **deterministic by priority** among events whose conditions hold, with ties broken by a
  fixed order, not a random number (decided by the owner on 2026-11-03; "As built (M11)" below). At most **one or two family events per dawn** in total, plus
  any story events, so players can follow what is happening.
- Event categories, matching the established list:

  | Category | Examples |
  |---|---|
  | **Investigate** | A family looks into an unattributed attack (§12.4.4) |
  | **Retaliate** | A raid on an informant, an arrest by the watch, an attack on a recruit's family, a raid on the HQ (story) |
  | **Negotiate** | Two families improve their relation; a family offers Adrian a deal (sometimes a trap) |
  | **Internal dispute** | A purge, a lieutenant who wants out (a defector opportunity), the crises in §12.4.6. Driven by low Stability |
  | **Recover or expand** | Fill a vacancy (§12.4.4); take territory from a weakened rival |
  | **React to Adrian** | Driven by notoriety, reputation (§12.6) and Civilian Harm (§12.7): hunt him, court him, unite against him, suspect each other, **spread propaganda about his victims** |

- **Each family acts in its own style** (detailed in Narrative Bible §3):
  - Veyr uses law, the press and bribery.
  - Draven uses raids and public intimidation.
  - Morvane uses occult surveillance and experiments on captured agents.
  - Sable uses informants, assassins, and buying Adrian's people.
- **Budget:** about 6–8 events per family plus about 6 shared ones, so roughly **30–40 events** in total.
  Most are a paragraph of dawn-report text plus effects. Only some spawn missions.

**As built (M11)** (greybox; M11 plan F6; `[PROPOSED]`). **No seeded random number.** Ties among eligible
events are broken by priority (high first), then the event that fired least recently (never fired first),
then id, **decided by the owner on 2026-11-03**. This **replaces the seeded tie-break proposed earlier**: the same state always gives the same dawn,
and there is nothing to reroll by reloading (Q-21, fail forward; the owner's rule of no hidden probability).
- At most two family events per dawn, at most one per family; shared events count only toward the total.
- An event fires again only after its cooldown (0: once only). A paralysed family's events don't fire;
  during a succession only events marked for it do.
- An event's effects apply at once. It may also apply a story consequence (flags only, no political parts),
  which is how an event can open an opportunity.
- M11 has **six test events, one per category** (greybox, non-canon), against the 30–40 planned.

**As built (M13)** (the slice; `[PROPOSED]`). Four Sable events, one per method, each once only and above
every demo event: Sable squeezes the quay's debts (blackmail), burns an empty Draven watch box (frame, unseen;
Draven's Military is disrupted for two nights), doubts the frame (frame, seen), or prices the Factor's killer
(eliminate). A fifth, a quiet grey morning on the quay, is the low-priority fallback for a slice dawn nothing
else marked. Every one marks the dawn, which ends the slice. In the slice the M11 demo events are switched off.

#### 12.4.6 Family crises: weakened, never eliminated (Q-46)
`[ESTABLISHED]`
- **No family can be completely eliminated before the finale.** All four stay relevant to the central
  story.
- Families **can** suffer:
  - leadership overthrow
  - internal civil war
  - loss of territory
  - military fragmentation
  - political isolation
  - temporary operational paralysis

`[PROPOSED]` Each crisis is a **condition** that an authored threshold event places on a family. Each has
a clear effect and a way out:

| Condition | Triggered by (examples) | Effect | Ends when |
|---|---|---|---|
| **Leadership overthrown** | A succession crisis that Adrian influenced; a successful internal coup | A new head with a new personality (authored); standing resets toward Watchful | Permanent (it is the new normal) |
| **Civil war** | Stability 0, with a rival contender present | Military split: half the strength is tied up; its war front is weaker; the losing side may approach Adrian | Resolved by an authored event, or by Adrian backing a side |
| **Lost territory** | A raid or rival takeover in its district | Lower Resources; another family gains presence there | Recaptured, or permanent |
| **Fragmented military** | Military 0–1 after heavy losses | It cannot field a full front; it asks its allies for help | It recovers through Resources |
| **Politically isolated** | No Cooperative or Allied relation left | Gets no reinforcement in the war; more desperate "react" events | A relation improves |
| **Paralysed** | Several heavy blows in a short time | No family events for a few nights: a window of opportunity | The set number of nights passes |

- **Attribute floors:** attributes can reach 0, but a family at 0 is in crisis, not gone. Every family
  keeps its seat, its head (or a contender) and its story beats until the finale.
- The finale's endings can still destroy families. That is the war's job, not the simulation's.

**As built (M11)** (greybox; M11 plan F8; thresholds `[PROPOSED]`). The rules place and lift five crises;
two come only from authored effects:
- **Succession:** exactly while a head is in succession (§12.4.4).
- **Civil war:** Stability 0 during a succession. Placed by this rule, it ends when the family's succession
  ends (decided by the owner on 2026-11-03). Placed by an authored effect, only an authored effect (or a
  duration one gave it) lifts it.
- **Fragmented military:** Military 1 or less; it lifts above that.
- **Politically isolated:** no Cooperative or Allied relation; it lifts when one exists. **House Draven
  starts isolated:** its starting relations in §12.4.2 are Distrustful, Hostile and Distrustful, and the build
  reads that table literally (decided by the owner on 2026-11-03: monitor Draven's balance in future
  development; don't change its starting position without evidence and a separate design decision).
- **Paralysed:** attribute losses totalling 4 or more within 2 nights (decided by the owner on 2026-11-03).
  It lasts 2 dawns, during which the family's own events don't fire.
- **Leadership overthrown** and **lost territory:** placed and lifted only by authored effects. Their effects
  in the table above (a new head, standing reset, lower Resources) are not automatic.
- Each crisis placed or lifted is a dawn-report line, shown only when Adrian's intelligence on that family is
  reliable or better (§12.4.8; decided by the owner on 2026-11-03).

#### 12.4.7 Escalation
Escalation (§11.2) runs through this system. Notoriety and standing unlock stronger family events
(warnings, then offers, then raids, then the HQ attack, then war) instead of a separate threshold track.

#### 12.4.8 What the player sees: intelligence assessments (Q-51)
`[ESTABLISHED]` (2026-11-01)
- **No numerical family attributes or relationship scores are ever shown to the player.**
- **No player-facing numerical strategy dashboard.**
- The simulation keeps its numerical values for military strength, political influence, intelligence
  network, resources, internal stability and the relations between families. They are used internally
  for the simulation, balancing, testing and the final-war calculation.
- The player receives **qualitative intelligence through Adrian's perspective**. For example:
  - *"Draven's garrison is severely weakened."*
  - *"Veyr still dominates the city council."*
  - *"Sable's leadership is on the verge of fracture."*
  - *"Morvane has several informants across Gravenholm."*
- **Precision depends on Adrian's intelligence:**
  - **limited** intelligence gives vague assessments
  - **reliable** intelligence gives more specific information
  - **excellent** intelligence can also reveal vulnerabilities, likely reactions and opportunities

`[PROPOSED]` **Intelligence quality per family**, worked out from things that already exist (no new
resource):

| Tier | How Adrian gets it | What he learns about that family |
|---|---|---|
| **Limited** | The default: street rumours only | Vague: *"Draven seems strong"*; some attributes are simply unknown; relations only as gossip |
| **Reliable** | At least one informant in the family's district, **or** an intelligence operation against the family within the last few nights | Specific wording for every attribute (§12.4.1), the state of each relation involving the family, and any crisis conditions |
| **Excellent** | A double agent inside the family, **or** reliable intelligence plus the Map room facility (§11.1) | Everything above, plus key figures' vulnerabilities as opportunities, the family's **likely next reactions** (read from the event categories its conditions currently allow, §12.4.5), and openings created by its crises |

`[PROPOSED]` **How the wording works:**
- Authors write a short phrase for each attribute at each level, in two versions: vague (limited) and
  specific (reliable and excellent). For example, Military:

  | Internal value | Reliable or excellent | Limited |
  |---|---|---|
  | 0 | *"Draven has almost no fighters left."* | *"Draven seems weakened."* |
  | 1 | *"Draven's garrison is severely weakened."* | *"Draven seems weakened."* |
  | 2 | *"Draven's forces are stretched thin."* | *"No clear word on Draven's strength."* |
  | 3 | *"Draven's garrison is holding steady."* | *"No clear word on Draven's strength."* |
  | 4 | *"Draven's forces are strong."* | *"Draven seems strong."* |
  | 5 | *"Draven's army is at full strength and spoiling for a fight."* | *"Draven seems strong."* |

- **Vague is never wrong.** Limited intelligence is imprecise, never misleading. Feeding Adrian false
  intelligence is not part of the design.
- Assessments arrive **in-world**: informants' notes on the HQ map table, lines in the dawn report,
  mission briefings, and what characters say. They are written in the voice of whoever is reporting.
- **Excellent intelligence explains *why*** (*"The enforcer rules by fear; his own soldiers would not mourn
  him"*), which is how it turns into opportunities in the manipulation loop (§12.1).
- Debug builds may show the raw numbers for testing (TDD §11). Release builds never do.

**As built (M11)** (greybox; M11 plan F10; `[PROPOSED]` except the established rules above):
- **Tiers** follow the table above. Reliable: an informant, or an intelligence operation against the family,
  for the 3 nights after the one it ran on. Excellent: a double agent, or reliable plus the Map
  room (§11.1). In M11's content only the intelligence operation (watching Draven) raises a tier; informants
  and double agents exist only as state an authored effect can set.
- **What each tier shows,** as authored phrases, never numbers:
  - limited: the vague phrase for each attribute, the standing, each relation, each crisis and the head's
    state, where one is written (an empty vague phrase means that fact is simply unknown);
  - reliable: the specific phrase for each of them;
  - excellent: also each present or compromised key figure's vulnerability, and the family's likely
    reactions (the categories of its events that could fire now).
- **The map table:** a greybox table of letters and reports at the HQ (verb "Study") opens the politics
  screen. For each family it shows the name, Adrian's intelligence in words ("Limited intelligence" and so
  on) and the phrases. It is not the Map room's table, which appears in its slot once built. The phrases are
  greybox and non-canon.
- **The dawn report,** after the operations: who was blamed and attacks that came to light, the families'
  events, then recovery and crisis lines (a filled post, a crisis placed or lifted, a new head), **those only
  when the tier on that family is reliable or better** (decided by the owner on 2026-11-03; vague is never
  wrong, and silence isn't misleading),
  then a Civilian Harm line and a rumour.

  > **Superseded in part (2026-11-08, by the owner's M14 addendum 3 §10):** the dawn report's **presentation
  > order** above (M11) gave way to a narrative dawn report with a hierarchy: night summary, important events,
  > operation outcome, attribution and consequences, family developments, rumours, recruit developments, next steps.
  > The addendum does not change the owner's 2026-11-03 rule that crisis and recovery lines need reliable
  > intelligence or better. Current: §18 (2026-11-08 addendum 3 row); TDD §9 "The UX redesign (M14)", addendum 3;
  > the [night cycle and dawn report](systems/night-cycle-and-dawn-report.md) sheet.
- Dialogue reads the tier (the demo recruit has one response shown only at reliable or better on Draven) and
  no other political state (Q-53).

**As built (M14): the map of Gravenholm** (owner's R20, 2026-11-07; M14 plan E8; TDD §9 "The UX redesign (M14)"; the
layout, districts, holders and descriptions are `[PROPOSED]`, art `candidate`). An illustrated pixel map of the whole
town (the five districts of Narrative Bible §1, the canals and the harbour), shown whole and never scrolled. It opens
from the HQ's chart table (verb "Study") and from the journal's Map tab. Choosing a district or place shows words,
never numbers or attributes:
- **Who holds a district, as Adrian knows it** (Q-51), read only from his intelligence tier on that family:
  **confirmed** (reliable or excellent intelligence, or he has seen it himself: the Lowtown Docks once he has been inside
  the Sable warehouse), **rumoured** (limited intelligence, and street rumour already names the family) or **unknown**
  (no family named). Each state has its own pattern, boundary and icon as well as a colour, and the legend names them.
  Once known, Old Town reads as contested ground where Veyr "has a hand in its institutions".
- **Which family holds which district is authored data**, following Narrative Bible §1's proposal: Old Town (Veyr,
  contested), the Heights (Veyr), the Lowtown Docks (Sable), the Garrison Quarter (Draven), Scholars' Hill (Morvane).
  At limited intelligence the Heights, the Docks and the Garrison Quarter start rumoured; Old Town and Scholars' Hill
  start unknown.
- **Places:** known buildings and landmarks (the cathedral, the market, the newspaper office, the council, the opera,
  the watch house, the barracks, the university, the observatory, the asylum), Adrian's home, and the slice's places.
  A game location appears once Adrian knows it and is marked visited after his first arrival there (a story flag set
  only in the slice). **Mission pins** mark where the active quest's next step or tonight's operation sends him.
- **Nothing Adrian hasn't learned is shown:** an unknown district gets no family colour or sigil; an unknown place is
  not drawn as a place. The family reports (the M11 politics screen) open from the HQ map.

### 12.5 Key figures and multiple approaches
`[ESTABLISHED]` **Two key figures per family, eight in total.** Each has a distinct personality, a
vulnerability, and **at least three possible approaches**. Their identities and names stay open until
character development (Q-50). They reuse the existing mission templates; no figure gets bespoke
mechanics.

| Family | Archetype `[ESTABLISHED]` | Supports `[PROPOSED]` | Vulnerability `[PROPOSED]` | Approaches `[PROPOSED]` |
|---|---|---|---|---|
| Veyr | **Political successor** | Stability, Influence | Impatient to inherit; can be pushed into moving against the head too early | Encourage a premature coup (T3 + leaks); blackmail; expose; assassinate (which triggers a succession contest) |
| Veyr | **Council strategist** | Influence | Their human proxies on the council can be exposed; vanity about being indispensable | Expose the proxies (T1 + publish); feed them false plans (disinformation); blackmail; assassinate |
| Draven | **Military commander** | Military, Influence | A code of honour and disgust at the fighting pits | Recruit as a defector (T3 + personal mission); blackmail; expose; assassinate; defeat in combat (T4) |
| Draven | **Ruthless enforcer** | Military, Stability (rules by fear) | Hated inside the family; reckless | Frame them so Draven purges its own (T2 plant); ambush (T4); turn their own soldiers (T3); defeat in combat |
| Morvane | **Occult researcher** | Military (creatures), Resources | Obsessed with research, and wants Adrian as a specimen, so can be baited; escaped test subjects are witnesses | Steal or destroy their research (T2); expose the experiments; trade knowledge (T3); assassinate |
| Morvane | **Intelligence master** | Intelligence | Paranoid: false information spreads fast through their own network | Feed them disinformation (T5); turn them into a double agent (T3); eliminate (T2); expose them to a rival family |
| Sable | **Economic operator** | Resources | Their ledgers (leverage); greed | Blackmail with the ledgers (T3); sabotage their warehouses (T2); negotiate a deal; assassinate |
| Sable | **Internal dissident** | Stability | Wants to overthrow the head, which makes them a natural ally who might betray Adrian | Secret alliance (T3); recruit as a defector; back their coup (triggers Sable civil war, §12.4.6); betray them to the head; assassinate |

- Approaches differ in **speed, noise, how long the effect lasts, moral cost and Civilian Harm**. Not
  every figure offers every method.
- Each figure has a personality that shows in how they respond. Writing a personality is part of
  character development (Q-50); the vulnerabilities above are starting points.
- `[ESTABLISHED]` **Only Sable's economic operator is fully developed before the vertical slice.** The
  other seven are developed in the narrative milestones where they first matter. The archetypes are
  enough for simulation planning; do not write detailed biographies for them in advance.
- **Budget:** 8 figures × at least 3 approaches gives about 24–30 authored approach outcomes. The
  vertical slice (Roadmap M13) builds one figure (Sable's economic operator) with three approaches to
  test the idea.

**As built (M11)** (greybox, non-canon; M11 plan F1). One **test key figure**, "the test lieutenant
(greybox)" of House Draven, supporting Military and Stability (1 each). It is not one of the eight figures
(Q-50), though its vulnerability text borrows the ruthless enforcer's. Its three approaches are T5
assignments:
- **blackmail** (political): the figure becomes compromised; Architect;
- **an ambush** (violent): the figure is killed. Done quietly, the attack is unattributed (Ghost); done
  loudly, it is blamed on Adrian (Butcher) and a passer-by is hurt (reckless harm, §12.7);
- **turning its soldiers** (other): Draven's Stability is disrupted and its relation with Sable improves;
  Diplomat.

None is offered while the post is vacant; once a replacement takes it, `fe_demo_draven_names_lieutenant` (House Draven names a new lieutenant) clears the flag, and all three approaches open again. The replacement reuses the original's vulnerability text. Three more greybox
assignments frame House Morvane for an attack on Draven, strike at Morvane's head (a succession), and watch
Draven (an intelligence operation, §12.4.8).

**As built (M13)** (the vertical slice; every part `[PROPOSED]`, Q-50 option A, reviewed by the owner at M14;
`docs/quests/quest_slice_factors_books.md`; TDD §10.1 "As built (M13)"). The first of the eight figures:
**the Factor of House Sable** (`kf_slice_factor`), Sable's economic operator, supporting Resources (2),
replaced after 4 nights. His vulnerability: "He cannot bring himself to burn a record, and he would sooner be
bought than ruined." **Three approaches**, chosen in one conversation in his office over his true ledger and
queued for dawn:
- **blackmail** (needs the ledger): he is compromised and Sable gains an informant; Architect;
- **frame** (needs the ledger, planted in Draven's watch box on the quay): an attack on Sable blamed on
  Draven; traced at the next dawn if the quay fight happened; Architect;
- **eliminate** (always open; off screen, shown by aftermath, Q-37): the post is vacant; quiet is Ghost and
  unattributed at first, loud is Butcher and blamed on Adrian.

The lint's three approach operations are the night's warehouse operation and two fail-forward assignments
(squeeze, removal), offered only when the captives are free and no method was used. **The M11 test lieutenant
stays in the content for the demo;** its approaches are hidden in the slice.

### 12.6 Adrian's reputation (Q-43)
`[ESTABLISHED]`
- Four reputations are tracked **internally**: **The Ghost, The Diplomat, The Butcher, The Architect.**
- They **emerge from behaviour** and are never selectable classes.
- They are **never shown as player-facing numbers or meters**.
- **Several can coexist.**
- They are communicated through **NPC dialogue, rumours, intelligence reports, mission briefings and rival
  reactions**.

`[PROPOSED]` **The model:**
- Each operation outcome adds to one or two internal values, based on *how* it went, not just its type. A
  silent assassination feeds the Ghost; a bloody one feeds the Butcher.
- Each reputation has **three qualitative levels**, reached by fixed thresholds: *unknown → whispered →
  known*.
- Because the thresholds are absolute, not relative, several reputations can be "known" at once. For
  example, Adrian can be both "the Ghost who leaves no trace" and "the Architect behind every feud".
- Content checks a level ("Butcher is at least whispered"), never a number. Contradictory reputations
  produce contradictory rumours, which is intended: Gravenholm does not agree about him.

**Where the player sees it** (no meters):

| Channel | Example |
|---|---|
| NPC dialogue | A barkeep lowers their voice; a key figure opens a negotiation by referring to what Adrian did to someone else |
| Rumours | One line in the dawn report: *"In the Docks they say no one sees him come or go."* |
| Intelligence reports | *"Sable has doubled its guards and is checking its own people for informants."* |
| Mission briefings | *"Witnesses are expected to flee on sight: the Butcher's name precedes you."* |
| Rival reactions | Family events chosen by reputation level (below) |

**Effects at "known":**

| Reputation | Fed by | Upside | Downside | How the families react |
|---|---|---|---|---|
| **The Ghost** | Unattributed operations, no alarms, witnesses left alive and unaware | Notoriety rises slowly; families investigate instead of striking back | Few people seek Adrian out, so fewer walk-in defectors; recruits who want justice to be seen grow restless | More Investigate events; Intelligence becomes their priority |
| **The Diplomat** | Negotiations, kept deals, sparing enemies, defectors | More negotiation and defection openings; some targets surrender | Seen as soft: Draven tests him; recruits who want revenge lose loyalty | More offers, some of them traps |
| **The Butcher** | Killings, raids, kidnapping, Civilian Harm | Some enemies flee or surrender; human collaborators abandon the families out of fear | **Families unite**; human allies and informants grow afraid; defectors become rare; rival propaganda finds an easy target | Retaliation and alliance events between families |
| **The Architect** | Blackmail, disinformation, framing, double agents | Families blame each other first, so attribution tilts away from Adrian | Once known, disinformation works less well; recruits wonder whether they are being manipulated too; **the clearest picture of "a more sophisticated version of its rulers"** | Purges and paranoia: more internal-dispute events, which hurt them and the humans under them |

**As built (M11)** (greybox; numbers `[PROPOSED]`):
- Each reputation is a whole number that only rises, from authored effects on outcomes (`ADD_REPUTATION`)
  and from Civilian Harm (§12.7). Whispered from 3, known from 6. The thresholds are absolute, so several can
  be known at once.
- **Rumours are the channel built:** at most one per dawn report, the highest-priority rumour whose
  conditions hold and that wasn't shown within its cooldown. M11 has one greybox rumour per reputation at
  whispered and at known, and one per Civilian Harm band.
- Family events can read the levels; the replacement type reads the Butcher (§12.4.4). The "Effects at
  known" table above is authored content, not built.
- **Dialogue can't read a reputation.** §8A.2 lists reputation as an unlock source, but Q-53 approved only the
  intelligence tier as a political condition for dialogue, and M11 built only that. A reputation condition
  for dialogue would be a new condition type (the owner's approval); until then a family event's
  consequence can set a flag that dialogue reads.

**As built (M13)** (the slice; `[PROPOSED]`). Each method raises one reputation to whispered (Architect for
blackmail and frame; Ghost or Butcher for eliminate, by how loud it was), and four rumours read it, each
needing its method's outcome: a new master behind the Factor (blackmail), someone handing Draven and Sable
the knives (frame), a door shut from the inside (quiet), a stranger walking through Sable's guards (loud).
They outrank every demo rumour, which is switched off in the slice.

### 12.7 Moral and interpersonal weight
- `[ESTABLISHED]` (Q-17) **No player-facing morality score, good/evil alignment meter, or morality
  dashboard.** A meter pushes players to optimise a number instead of making choices.
- `[ESTABLISHED]` The internal systems stay: reputation (§12.6), Civilian Harm (below), recruit loyalty
  (§10.4) and Seraphina's relationship state (§7A.3). Their consequences reach the player only through
  narrative feedback, dialogue, NPC behaviour, rumours and reports.
- Specific choices are recorded as tagged flags, and these react to them:
  - recruits (through their values, §10.4)
  - Seraphina (§7A.6)
  - other important characters, NPCs and the ending
- Tags cover both violence (feeding on innocents, killings, kidnapping) and manipulation (blackmailing
  the vulnerable, framing innocents, breaking deals).
- `[ESTABLISHED]` Both kinds of method have **moral and interpersonal consequences**. A recruit who values
  honesty can be lost by an Architect campaign that never spills a drop of blood.

**Civilian Harm (Q-48)** `[ESTABLISHED]`
- A **lightweight internal world-state variable**. It is **never shown** as a number or a dashboard; it
  exists to drive narrative consequences.
- It rises with:
  - deaths of innocent humans
  - civilian casualties during operations
  - harm caused by sabotage
  - deliberately using innocent humans as leverage, **even without physical injury** (Q-58): threatening
    an innocent's family to coerce or manipulate someone counts
- `[ESTABLISHED]` (Q-57, Q-58) **A threat alone is not Civilian Harm.** Threatening an innocent without
  using them as leverage and without harming them is relationship strain (the `threatened_innocent`
  tag). Actual harm is assessed separately by severity and intent.
- Its consequences come through:
  - investigations by humans
  - hostile witnesses
  - NPC dialogue
  - Seraphina's reactions
  - recruits' loyalty and confidence
  - attitudes in the human community
  - propaganda from rival families

`[PROPOSED]` **How it works:**
- A whole number that only rises. Harm done is not undone, though authored amends can change how
  individual characters feel.
- Content reads it in **qualitative bands**: *none → noticed → feared → infamous*.
- `[ESTABLISHED]` Consequences are **proportional to severity, intent and circumstances**, and
  **accidental harm stays distinct from deliberate targeting**.
- Each harm event is authored with a **severity** (minor, serious, grave) and an **intent**:

  | Intent | Meaning | Weight | Also |
  |---|---|---|---|
  | **Accidental** | Harm Adrian did not foresee and tried to avoid | Lowest | Strains Seraphina in proportion to severity; never a hard-line crossing |
  | **Reckless** | Foreseeable harm accepted to get the job done (for example setting fire to an occupied building) | Higher | Strains her more; recruits who protect humans lose confidence |
  | **Deliberate** | Innocents chosen as targets or as leverage (leverage counts even without injury, Q-58) | Highest | Crosses Seraphina's hard line 2 (§7A.6) and feeds the Butcher reputation strongly |

- The weight is severity (1–3) multiplied by intent (1–3). For example, accidental and minor is +1;
  reckless and serious is +4; deliberate and grave is +9.
- **Circumstances** adjust the weight, set per outcome by authors. Harm caused while rescuing captives
  or under attack weighs less. Harm hidden from allies, or repeated in the same district, weighs more.
- What each consequence channel does as the band rises:

  | Channel | Effect |
  |---|---|
  | Human investigations | The town watch, or a human investigator (a journalist like Adrian once was), starts asking questions; this becomes a family event or opportunity at higher bands |
  | Hostile witnesses | Missions in affected districts add witnesses who flee and report, raising exposure |
  | NPC dialogue | Townspeople's lines shift from rumour to fear to hatred |
  | Seraphina | Reacts to band changes and to every reckless or deliberate act. Accidental harm strains the relationship in proportion to its severity; only deliberate targeting crosses a hard line (§7A.6) |
  | Recruits | Recruits who value protecting humans lose loyalty and **confidence** (more likely to refuse risky assignments) |
  | Community attitude | Informants are harder to recruit, and human allies may withdraw, in districts where harm happened |
  | Rival propaganda | Influence-heavy families (Veyr especially) gain events that use Adrian's victims against him with humans and other families |

- Civilian Harm also adds to the Butcher reputation, weighted by intent, so a reputation for brutality
  grows from what bystanders suffer, not only from enemies killed.

**As built (M11)** (greybox; M11 plan F9; numbers `[PROPOSED]`):
- Weight = severity (1–3) × intent (1–3) + circumstance (−2 to +2), at least 1. The total only rises. A harm
  event is part of a consequence and applies at the next dawn, like the political effects.
- Bands: noticed from 2, feared from 6, infamous from 12. A rise is reported once at that dawn (one line,
  however many bands it jumped) and records the choice tag **`civilian_harm_rose`**. M10's loyalty rule
  table reads it, before the roster's dawn step (the demo row: `protects_humans` −10).
- **Deliberate harm, and using innocents as leverage** (with or without injury), records
  **`targeted_innocent`**: Seraphina's hard line 2 (§7A.6); the demo row is `protects_humans` −15. Leverage is
  always deliberate (Q-58). Accidental harm never records it. A threat alone is never a harm event; it stays
  `threatened_innocent` (Q-57).
- The Butcher gains 0 from accidental harm, 1 from reckless harm and 2 from deliberate harm.
- **No M11 operation targets innocents or uses them as leverage** (§12.2, Q-42; a test guards it). The only
  harm in the content is reckless: a passer-by hurt when the ambush turns loud. Deliberate harm exists only
  in tests and in a debug-menu preset.
- Seraphina's reactions wait for her state (M16). The other channels in the table above are authored content
  and are not built.

### 12.8 Scope guardrails
- **Represent only:** four families, their heads and key figures, their relationships, and authored
  events. **No individual vampires or humans are simulated.**
- **Experienced through Adrian** (§1A.2, §1A.5): political state reaches the player through places,
  people, reports, briefings and scenes, not spreadsheets. This is an action-adventure with political
  intrigue, not a strategy game.
- **Deterministic where practical:** same state and seed, same dawn. Testable in pure code (TDD §10.1).
  **As built (M11):** there is no seed; the same state gives the same dawn (§12.4.5).
- **No real-time simulation**: the world changes only at dawn and through mission outcomes.
- **Small numbers**: 0–5 attributes, five-step relations, qualitative bands for reputation and Civilian
  Harm.
- **Closed lists**: five templates, about six objectives, a fixed set of condition and effect types.
  New content is data, never new mechanics.
- **One or two family events per dawn**, about 30–40 in the whole game.
- **Eight key figures**, each with at least three approaches.
- **No territory map or troop movement**; territory changes only through authored events and crisis
  conditions.
- Before production, a **headless balance run** (TDD §11) plays many simulated nights to catch runaway
  values, and confirms that no family is eliminated before the finale.

---

## 13. Narrative structure

`[PROPOSED]` Five parts, mapped to Adrian's arc (Narrative Bible §4). Times are targets for a typical
first playthrough.

| Part | Content | Adrian's stage | Target time |
|---|---|---|---|
| **Prologue: The Story** | Human Adrian and Clara; his investigation; the captive salon; caught, wounded, turned | (Before the arc) | 15–20 min |
| **Act I: Hunger** | Waking as a vampire; first feeding; keeping away from Clara; her disappearance and death; first act of revenge; the lesson that the system replaces its dead; acquiring the HQ | Shock → grief and revenge → the lesson | 60–75 min |
| **Act II: Foundation** | First recruits; the manipulation loop opens (first key figures, first family events at dawn); first operation against each family; Clara's casebook thread; the sire question deepens | Responsibility | 90–120 min |
| **Act III: Escalation** | Families act harder on their own; a raid on the HQ; loyalty crises; the Clara killer dilemma; Adrian's reputation settles; alliances and betrayals locked in | Temptation | 60–90 min |
| **Finale: Sovereignty** | Preparation, the final war, endings | Choice | 30–45 min |

Total target: about 4.5–6 hours.

**Combat per act** (Q-44): Acts I, II and III and the finale each contain at least one meaningful
combat encounter. The finale includes playable combat (§14).

**Romance beats** (§7A.2): RS-1 to RS-3 in Act II, the personal quest across Acts II and III, RS-4 and
RS-5 in Act III, RS-6 in the finale. They fit within the act time targets above. They do not add to
them.

**Structure:** a mostly linear spine of critical story missions, with optional operations, recruits and
side investigations between them. No open-world quest sprawl. The critical spine includes the required
operations among which the player chooses; optional content is built after the main story (Q-56).

`[OPEN Q-07]` Endings. `[PROPOSED]` Three main endings plus epilogue cards:
1. **The establishment falls, and Adrian refuses the throne**: power is handed to something new
   (shape to be decided).
2. **The establishment falls, and Adrian rules**: he becomes a sovereign, and whether he is a monster is
   left to the player's record of choices.
3. **A compromise**: one or more families survive as allies; a fragile new order.
Plus a failure state in which the war is lost, which is a legitimate ending rather than a game over.
**Epilogue cards** (short illustrated text per recruit and per family, chosen by state) give a large
amount of visible variation for very little content cost.

---

## 14. Final war concept

`[ESTABLISHED]` The final war reflects decisions made throughout the game: **how weak the four families
have become, the alliances made, the characters recruited, and the consequences of earlier operations.**

`[PROPOSED]` **Not a real-time battle simulation.** That would be a new game genre with its own systems
and art. Instead:

1. **War council (HQ).** One enemy **front** per family that is At war with Adrian. Allied and Coerced
   families field no front. A family in **civil war** (§12.4.6) fields a split front, and the side Adrian
   backed may fight with him. A family with a **fragmented military** fields a weakened front, and a
   **politically isolated** family gets no reinforcements. The HQ defence is always a front.
   - Each front's strength comes from that family's **Military + Resources**, with **Stability**
     reducing it (at low Stability, part of the family sits the war out or deserts).
   - Fronts are **reinforced** by other hostile families that are Allied or Cooperative with them.
     Families that are Hostile to each other never reinforce each other.
   - The war council describes each front **qualitatively**, never with numbers (Q-51). How precise the
     description is depends on Adrian's intelligence on that family (§12.4.8): with a double agent
     inside, the assessment is exact and names the front's weak point. The resolver uses the internal
     values.
2. **War modifiers from earlier operations.** Earlier outcomes leave authored modifiers that the war
   reads directly. For example:
   - "Draven armoury sabotaged: Draven front −1"
   - "Morvane research stolen: no creatures on their front"
   - "Double agent in Sable: one sabotage during the war"
   - "Veyr heir held hostage: Veyr opens negotiations"

   Modifiers make each earlier choice visible at the moment it pays off.
3. **Assignments.** The player assigns recruits and allied families' forces to fronts. Each front resolves
   from:
   - the assigned recruits' role ratings × their loyalty band
   - allied support
   - modifiers
   - intel
4. **Playable set pieces.** Adrian personally plays two or three missions (for example breaking into a
   family seat and confronting a leader). His results modify the fronts. If the player has kept the
   options open, a set piece can be approached as negotiation, infiltration or assault. **At least one
   set piece is always playable combat** (Q-44).
5. **Resolution.** Each front succeeds or fails. Assigned recruits can die on failed fronts, and that is
   shown, not hidden. The combination of results, plus Adrian's reputation and Civilian Harm, picks the
   ending and the epilogue cards. Civilian Harm decides how Gravenholm's humans receive whatever order
   follows.
6. **Seraphina** decides her own part from the relationship and her own choices (§7A.4): beside Adrian,
   on her own terms, pursuing her own goal, or working against his worst plans. Her part is a story
   decision shown on screen, not a number in the resolver. **Her survival is guaranteed**; a failed
   front she chose costs her injury, contacts, withdrawal or departure, never her life.

Every input to the war comes from state the player built earlier, so earlier choices visibly matter. A
campaign of manipulation that left the families divided and unstable should face a fragmented enemy. A
campaign of open violence may face a united one.

---

## 15. Visual direction

`[ESTABLISHED]` Stylised gothic pixel art: dark navy and desaturated blue environments, deep crimson
accents, warm orange candlelight, atmospheric lighting, rain and fog, detailed interiors, distinctive
character portraits, readable top-down scenes. Beautiful and atmospheric, not muddy. Consistent pixel
resolution, sprite proportions, palette and animation. No mixing of incompatible asset packs. The art
budget is $0 (Q-22). Art comes from an AI-assisted pipeline (generated references converted into pixel
art and cleaned up by hand, each asset individually approved), from free commercially usable assets
where they fit, and from labelled placeholders. Presentation is done in-engine (Art Bible §10, §11).

All specifics (resolution, palette, sprite sizes, animation lists, licensing) are in the
[Art Bible](ART_BIBLE.md).

---

## 16. Scope and target playtime

`[ESTABLISHED]` About 4–6 hours for the main story. Windows PC. Single-player.

### 16.1 Proposed content budget `[PROPOSED]`
| Content | Budget |
|---|---|
| Districts | 4–5 small districts plus the HQ (the vertical slice uses 1 district) |
| Interior locations | About 15–20 |
| Named characters with portraits | About 30–35 (about 8 recruits, 4 family heads, 8 key figures, Seraphina, Clara, the sire, key NPCs) |
| Recruits | 6 core + 1–2 optional |
| Romance | Seraphina: 6 relationship scenes + 1 personal quest, about 35–45 minutes in total, within the acts' time targets; 6 portrait expressions |
| Abilities | 4 `[SUPERSEDED 2026-11-08 for the slice: three (Blood Veil, Enhanced Senses, Feeding), owner's M14 addendum 3, ADR-0020; the full game's count is open]` |
| Enemy archetypes | About 5, plus 3–4 bosses |
| Critical-path missions | About 12–15 |
| Optional operations | About 10–15 (many reuse locations); side content, built in M18A after the main story (Q-56) |
| Endings | 3 + failure, with epilogue cards |
| Mission templates | 5 (T1–T5) with about 6 Infiltration objectives; no per-operation mechanics |
| Key figures | 8 (2 per family, decided) plus the 4 heads; at least 3 approaches each |
| Combat share | About 25–35% of play time in a typical playthrough (decided target, to be checked in playtesting) |
| Family events | About 30–40, mostly dawn-report text plus effects |
| Reputation reactions | 4 reputations × a few lines for about 10 important characters |
| Branching (§8A.7) | Level 1 variations in most important conversations; 2–3 Level 2 approaches in most critical-path missions; about 4–6 Level 3 branches in the main story, including those already designed. No side quests before the main story is complete (B-10) |

### 16.2 Scope risks (honest assessment)
The brief combines exploration, seven mission types, combat with abilities, recruitment with personal
storylines, base management, four-family politics and a branching final war. Each is a full system. For
a small team that is **ambitious for a 4–6 hour game**, and it is the main threat to finishing. The
biggest risks, in order:

1. **Art volume.** The art direction cites Eastward, whose environments are extremely labour-intensive.
   With a $0 art budget and an AI-assisted pipeline (Q-22), art is the biggest risk. Generators do not
   produce consistent, production-ready sprite sheets, so every asset needs conversion and hand
   cleanup, and character consistency across views and frames is the likely failure point. Mitigation:
   test the riskiest step first (M3 experiment E1: one character in two views); a strict content
   budget; atmosphere carried by lighting, weather and effects (code); labelled placeholders that never
   block technical work; and a production-art decision before the M13 vertical slice.
2. **Stealth** (Q-19, decided on 2026-11-02: light stealth). Keep it to the §8.4 scope: no light/shadow
   visibility, no noise system, no body hiding.
3. **The family simulation** (§12.4). Interacting numbers can run away, or turn into a grand-strategy
   game. Mitigation: 0–5 scales, authored events only, at most two family events per dawn, and a
   headless balance run before production.
4. **Branching.** Recruits × family states × relationship state × endings grows combinatorially. The
   romance adds a state that several late scenes depend on. Mitigation: shared state
   checks, epilogue cards, and a finale resolved by formula rather than by bespoke scenes for every
   combination. The player-driven dialogue requirement (§8A) adds pressure here. Its mitigations:
   approaches converge on shared objectives and differ in state rather than in content, Level 3
   branches have a budget, and every main-story quest is planned in the quest template before it is
   built.
5. **Writing volume.** Recruit storylines, political dialogue, family events and reputation reactions
   are a lot of text. Mitigation: hold the
   recruit count at about 8 and keep lines short (Narrative Bible §8).
6. **Drifting into a management game.** The political layer could slowly pull play time into HQ menus
   and away from the action-adventure (§1A.2). Mitigation: no political numbers on screen (§12.4.8), the
   presentation guidelines in §1A.5, the soft target of about 15% or less of play time on HQ planning
   and report screens, and a dedicated question at the M14 scope gate.

**The vertical slice (Roadmap M13) is the checkpoint.** If one district with one recruit and one family
operation takes much longer than planned, cut scope then, not at the end.

---

## 17. Open questions

The master list of **unresolved** questions. Resolved questions are listed at the end of this section
with their decisions. Story questions are expanded in
[Narrative Bible §11](NARRATIVE_BIBLE.md#11-unresolved-story-mysteries). "Needed by" is the roadmap
milestone that is blocked without an answer.

The [decision register](decisions/README.md) (2026-11-11) indexes every Q-id with its status, provenance, date and
source, plus the significant decisions that have no Q-id (ADR-NNNN). This section stays the authority for the
question texts and decisions; the register routes to it.

### Story
| ID | Question | Proposal (not canon) | Needed by |
|---|---|---|---|
| Q-01 | Who turned Adrian, and why? | Settled: a separate character from Seraphina. Proposed: an older, morally complicated vampire who helped build the families' system (Narrative Bible §11). Identity, motives and history open | Act II writing (M16) |
| Q-02 | Timeline between Adrian's turning and Clara's death; does the player see her alive? | Playable human prologue; Adrian hides from her | Prologue writing (M13 if the slice includes it) `[SUPERSEDED 2026-11-04: the owner chose no prologue in the slice (OB-2026-11-04-all-five-decisions); now the prologue's writing milestone, M15 under the 2026-11-03 sequence]` |
| Q-03 | Who killed Clara; how does Adrian learn it? | Someone in a family Adrian needs | Act II writing |
| Q-06 | Why "former" journalist? | Fired for refusing to drop the story | Prologue |
| Q-07 | Endings | 3 + failure, epilogue cards | Act III writing |
| Q-08 | What do humans know? Are there human vampire hunters? | Secret, with rumours; no hunter faction (scope) | Act I writing |
| Q-11 | The player faction's name and symbol; fixed or player-named? | Fixed name, chosen in the story | Act II |
| Q-12 | Name of the families' truce | "The Compact" (working name) | Act I writing |
| Q-13 | Clara's age and occupation | – | Prologue |
| Q-14 | Family leaders | – | Act I writing |
| Q-30 | Her name | **Working name Seraphina**, provisional until the wider cast is settled | Act II writing (M16), if the cast is settled by then |
| Q-32 | Is Seraphina connected to Clara? | Open. Documented direction: Clara asked her for help and she refused out of fear. Settled constraint: she is not responsible for Clara's death | Act II writing (M16) |
| Q-50 | Who the eight key figures are: identities, names, personalities | Archetypes are decided (§12.5). **Sable's economic operator** (owner, 2026-11-04, option A): drafted by the lead in M13, every part `[PROPOSED]` (the slice's quest note), reviewed by the owner at M14; M13 is not blocked on it. The other seven are developed in their narrative milestones | Sable economic operator: vertical slice (M13). Others: Acts I–III (M15–M17) |
| Q-38 | Which family Seraphina escaped, her role there, and why and how she left | A variant: a former captive, turned as a novelty | Act II writing (M16) |
| Q-39 | Seraphina's sire, and how long she has been a vampire | – | Act II writing (M16) |
| Q-40 | What Seraphina's personal quest is about | Unfinished business with the family she escaped | Act II writing (M16) |

### Design
Q-18 and Q-21 were decided on 2026-11-02, and Q-61 on 2026-11-03 (resolved table below).

No design question is open. Q-62 below is moot since 2026-11-08 and stays here only as the record (2026-11-11
reconciliation; [decision register](decisions/README.md)).

| ID | Question | Why it matters | Needed by |
|---|---|---|---|
| Q-62 | `[SUPERSEDED 2026-11-08: moot, not open; kept in this table as the record. Register: Superseded (moot)]` **Moot since 2026-11-08** (Blood Frenzy removed by the owner's addendum 3; reopen only if it returns). The ability name **"Blood Frenzy"** (owner's ability addendum, 2026-11-07, §9) against the terminology guardrail that lists "Frenzy (as a mechanic)" among the *Vampire: The Masquerade* terms not to use as mechanic names (Narrative Bible §2). Keep the name as an owner exception, or rename the ability? | Raised by the M14 documentation pass, not decided by anyone. The ability is built and named "Blood Frenzy" in the game (`blood_frenzy` action, HUD, journal, hints) | Before release text is final (M18); sooner if the owner wants it settled at the M14 review |

### Production
| ID | Question | Why it matters | Needed by |
|---|---|---|---|
| Q-23 | Target release date and the final commercial-release decision | **Decided so far (2026-11-01):** solo developer; the art, tool and asset budget is $0; a commercial Steam release stays a possible goal, so all external assets need commercial-use licences. Still open: the release date and a firm commercial decision | Before M13 (scope gate M14 at the latest) `[SUPERSEDED 2026-11-11, stale: M13 is built and accepted; M14 is the hands-on evaluation and redesign milestone. A new "needed by" is an owner decision (issue register)]` |
| Q-52 | May AI-generated images be used in store pages and other player-facing marketing? | Until decided, the earlier rule stands: no. Valve's Content Survey covers content that ships with the game; store assets were not clearly addressed (checked 2026-11-01) | Before M18 |

### Resolved questions

All decided by the owner on 2026-11-01, except Q-09, Q-16 (deaths only), Q-18, Q-19, Q-21 and Q-60
(decided by the owner on 2026-11-02), Q-24, Q-25 and Q-61 (decided by the owner on 2026-11-03), Q-04, Q-37 and Q-59 (decided by the owner on 2026-11-04) and Q-20 (decided by the lead on 2026-11-02 under the owner's M7
delegation, and confirmed by the owner the same day). Q-16's betrayal half was split into Q-60 and decided
the same day. The decision is recorded in the section shown, which is authoritative.

| ID | Question | Decision |
|---|---|---|
| Q-05 | Era | **The 1890s** (§4; Narrative Bible §1) |
| Q-24 | Audio direction (music style, ambience, sound effects source) | **Restrained gothic chamber music** (strings, piano, organ, subtle low drones) and atmospheric sound: inviting streets (harbour, wind, distant bells, rain, gas lamps), warm interiors (fires, wooden creaks, clocks, room tone) `[SUPERSEDED in part 2026-11-07: no ticking clock in the HQ, owner's M14 brief item 6 (OB-2026-11-08-m14-owner-feedback-…); see §1A.3a]`, restrained unsettling textures only in supernatural places, clear and readable combat; with the owner's cozy-atmosphere direction the same day (§1A.3a). Sources: free CC0, CC-BY or OGA-BY audio with verified licences; no AI-generated audio without a separate decision. Decided by the owner on 2026-11-03 (§1A.3a; Art Bible §14) |
| Q-04 | Is Clara's death permanent? | **Yes, permanent** (option A). A twist may complicate her death (what she knew, who betrayed her), never reverse it. Decided by the owner on 2026-11-04 (Narrative Bible §5, F-53) |
| Q-37 | The game's overall content rating | **Mature but restrained** (option A; about PEGI 16 / ESRB M). No gratuitous gore: feeding is shown as a close embrace with a brief blood flash, kidnapping through its aftermath, with no cruelty on screen. Decided by the owner on 2026-11-04 |
| Q-59 | Which choice tag does feeding on a **hostile** human record? | **None** (option A): feeding on a hostile human records no moral choice tag; feeding on innocents (`fed_on_innocent`) stays the moral concern. A target's `feed_consequence` may still set story flags. Decided by the owner on 2026-11-04 |
| Q-25 | Voice acting? | **No dialogue voice acting.** Non-verbal vocalisations (breathing, grunts, pained gasps, combat effort) are allowed as sound effects; no AI-generated dialogue or voices. Decided by the owner on 2026-11-03 |
| Q-09 | Vampire rules | **Option B**, decided by the owner on 2026-11-02. Established: sunlight is lethal over minutes, not seconds, and vampires sleep through the day; vampires require human blood, and animal blood can sustain them but leaves them weak; turning drains a candidate close to death and gives them vampire blood, and is not guaranteed to succeed; newly turned vampires need several nights to stabilise. **A failed turning:** the candidate survives as a human, can never be turned again, and a failed turning never causes death. Informed consent stays mandatory (Q-10, Q-53). Death, ageing and folklore stay proposed (§9, §10.5; Narrative Bible §2, F-48 to F-51) |
| Q-16 | Can recruits die outside the finale? (deaths only) | Recruits may die only in explicitly story-flagged missions and the finale. Ordinary gameplay, a failed turning and routine system simulation never kill recruits; a failed turning follows Q-09. Decided by the owner on 2026-11-02. Betrayal was split into Q-60 and decided separately (§10.3) |
| Q-60 | Can recruits betray outside the finale? | **Option A, defectors only, with return rule (ii).** Only defectors can enter the betrayed state through the recruitment system; turned recruits and human allies may refuse or leave, never betray. Betrayal is triggered only by authored conditions, never by random rolls or hidden probability; low loyalty alone never causes it; the player always gets warning signs first (a Wavering band, dialogue or authored intelligence). It removes the recruit from the active roster and records the betrayed state; its consequences are authored, and political effects go through the dawn processing (M11). A betrayed recruit returns only through an explicitly authored storyline. Betrayal never kills (Q-16). Decided by the owner on 2026-11-02 (§10.3) |
| Q-18 | Overall calendar or time limit? | **No calendar.** The night progression and dawn cycle stay; no dates, weekdays, months or calendar simulation; no calendar UI or calendar-dependent systems. Decided by the owner on 2026-11-02 (§8.2) |
| Q-21 | Fail-forward missions? | **Yes.** Main-story failures generally produce authored consequences and new situations rather than dead ends. Not every operation automatically succeeds; where authored, failure may cost resources, opportunities, trust, information or strategic advantage. Meaningful consequences and player agency are preserved; no generic morality score and no hidden random failure system. Decided by the owner on 2026-11-02 (§8.4) |
| Q-61 | What does an operation's **exposure** measure (§12.4.4)? | **Option B.** Exposure keeps its name and meaning: the alarms raised, witnesses and evidence an attack left, 0–5. **More exposure is easier to trace:** a waiting attack is traced when the victim's Intelligence + exposure reaches a threshold (6, `[PROPOSED]` tuning; Intelligence 5 still misses a perfect operation, Intelligence 0 never traces). Decided by the owner on 2026-11-03 (§12.4.4) |
| Q-10 | Is turning consent-only? | Turning requires informed consent; Adrian can never turn anyone against their will; recruitment means convincing people to make an informed decision (§10.5) |
| Q-15 | Romance options? | The owner requires one meaningful love interest (§7A). Follow-ups were Q-28 to Q-35 |
| Q-17 | Visible morality meter? | No. There is no player-facing morality score, alignment meter or morality dashboard. Reputation, Civilian Harm, loyalty and relationship state stay internal, communicated through narrative feedback, dialogue, NPC behaviour, rumours and reports (§12.7) |
| Q-20 | Inventory scope | **Evidence and key items only**, each held or not: no quantities, loot, crafting, equipment, consumables or item use. Items are gained and lost **only through authored effects** (`GIVE_ITEM`, `TAKE_ITEM`), read by the `ITEM_HELD` condition (`has_item` in dialogue), and shown in the journal as words. **Money** stays part of the proposal, as a stored resource built with the HQ (M9); money effects stay excluded (Q-53). **Decided by the lead under the owner's M7 delegation and confirmed by the owner (2026-11-02)** (TDD §5.1, §13; M7 plan §2). **Amended (2026-11-07 and 2026-11-08):** the owner's M14 brief (items 12–13: re-readable documents, a simple pocket-items interface, [OB-2026-11-08-m14-owner-feedback-…](owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md)) and addendum 3 §3 (documents reopened from the journal) led M14 to hold read documents as a third item kind, `DOCUMENT` (§8 "As built (M14)"). The owner's words don't name an item kind; the `DOCUMENT` kind is the M14 implementation. Items are still held or not, with no quantities, loot, crafting, equipment or consumables. The text before this note is the original decision |
| Q-19 | Stealth depth | **Light stealth:** guards on fixed patrols with a short visible sight cone plus line of sight; a three-step alert state (unaware → suspicious → alarmed); an alarm turns the scene into a fight or an escape, not a reload. No light/shadow visibility, no noise system, no body hiding (§8.4). **Amended by owner instruction (2026-11-08, M14 addendum 3 §6, [OB-2026-11-08-m14-addendum-3-…](owner-briefs/OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na.md)):** guards react to missing partners, bodies and suspicious sounds, with four states (unaware, suspicious, investigating, alerted). The text before this note is the original decision; light stealth, no light/shadow visibility and no player body hiding are unchanged (§8.4) |
| Q-22 | Art source and AI-generated art policy | **$0, AI-assisted pipeline** (third revision on 2026-11-01; replaces the hybrid and free-assets-only plans). AI-generated artwork may become final game assets, but only through a conversion and cleanup workflow and after **individual review and approval**. Unapproved AI-assisted assets and placeholders are excluded from release builds. A provenance ledger is kept. No copyrighted characters, game sprites or other artists' work as generation references without permission. Each service's terms are reviewed. No claim of automatic copyright, and human modifications are recorded. Shipped AI content is disclosed to Steam as Pre-Generated. Free, commercially usable third-party assets remain allowed. Store-page and marketing use is open (Q-52). **Corrections the same day:** reference images come from ChatGPT's built-in image generation (no new services or subscriptions), and each asset records its actual production method (generative AI, AI-assisted, procedural, human-made), with uncertain Steam cases flagged for review (Art Bible §10, §11) |
| Q-26 | Regional flavour for names and architecture | **A fictional northern European port city**, with period-inspired gothic architecture rather than strict historical reconstruction (§4; Narrative Bible §1) |
| Q-27 | Controller support at launch? | **Yes; keyboard and gamepad from M4** (owner's M4 brief, 2026-11-01). Input goes through named actions only (TDD §9 "Player") |
| Q-28 | Who is the love interest? | An independent vampire survivor who escaped one of the families decades ago (Narrative Bible §5A) |
| Q-29 | Her gender | Female |
| Q-31 | Authored or optional romance? | Central to Adrian's intended story; the player decides how it turns out; strain, reconciliation and separation are all possible |
| Q-33 | Can Seraphina die? | No, including in the final war. Her survival is guaranteed; failures cost injury, contacts, withdrawal or departure |
| Q-34 | How intimacy is shown | Fade to black; emotionally mature, not explicit. The content rating moved to Q-37 |
| Q-35 | Faction member or independent ally? | Independent ally, never a member or subordinate |
| Q-36 | Does the romance always begin? | Yes. The relationship is central to the main story and develops into a romance during Act III. Seraphina cannot be skipped as an optional companion. The player shapes its development and outcome, and a happy ending is not guaranteed (§7A.3) |
| Q-41 | Assassination and F-05 | Disruption scales with rank; families always replace their dead, sometimes with weaker, more aggressive or vulnerable replacements; never erases a family (§12.4.4) |
| Q-42 | Kidnapping | Enemy vampires, knowing human collaborators, and rival families' captives (as rescue); never routine for innocents; the Clara parallel is acknowledged (§12.2) |
| Q-43 | Reputation presentation | Internal values, shown only qualitatively; several can coexist (§12.6) |
| Q-44 | Mandatory combat | Mandatory but not dominant; at least one encounter per major act; playable combat in the finale; about 25–35% of play time (§9) |
| Q-45 | Key figures | Two per family, eight in total, with set archetypes; identities open (Q-50) (§12.5) |
| Q-46 | Family collapse before the finale | Never eliminated; crises such as overthrow, civil war, lost territory, fragmentation, isolation and paralysis are possible (§12.4.6) |
| Q-47 | Seraphina's hard lines | Four hard lines and her tolerated methods (§7A.6) |
| Q-48 | Civilian Harm | One internal variable driving narrative consequences, no dashboard (§12.7) |
| Q-49 | Does crossing one of Seraphina's hard lines end the romance permanently? | A crossing causes a serious rupture; reconciliation needs meaningful acknowledgement and action; repeating the same serious violation can end it permanently; not a two-strike rule, since severity, context and consequences decide (§7A.3) |
| Q-54 | Do the six dialogue approaches have automatic effects? | **No.** The approach is metadata; effects are authored on responses and outcomes, and reputation comes only from outcomes others could learn about (§8A.2, §8A.5) |
| Q-55 | How is an NPC's relationship with Adrian stored? | **One qualitative attitude** (hostile, fearful, suspicious, neutral, cooperative, trusting), **only for named, important NPCs**. It changes only through authored consequences; no numbers, and **no general population simulation** (§8A.4, §12.8). Other NPCs use flags |
| Q-56 | Where does optional content go? | **Main story:** core recruits' storylines, key-figure approaches, and the **required operations** that advance the central conflict, essential recruitment or the main narrative. Players choose which required operation to pursue and how; they are not required to complete every available operation. **Side content:** optional operations giving extra rewards, discoveries or optional character content, plus side quests and side investigations. It is built only after the main story plays from start to finish (Roadmap M18A). The optional-operation budget stays as in §16.1 |
| Q-57 | Threatening an innocent without harming them | A **strain consequence** (the `threatened_innocent` choice tag), **not Civilian Harm**. Threatening their family crosses Seraphina's hard line 2 (deliberate targeting of innocents, §7A.6). Actual harm is evaluated separately under Civilian Harm (§12.7). Leverage is settled by Q-58 |
| Q-58 | Threats, leverage and Civilian Harm | Threatening an innocent **without** using them as leverage and **without** harm is relationship strain (Q-57), not Civilian Harm. Threatening an innocent's family to coerce or manipulate someone is **deliberate use of innocents as leverage**: it counts as Civilian Harm even without physical injury, and crosses Seraphina's hard line 2. Actual harm to innocents is assessed separately by severity and intent. Deliberately targeting innocents or using them as leverage crosses hard line 2 (§7A.6, §12.7) |
| Q-53 | Which condition and effect types does player-driven dialogue add to the closed lists? | **Approved:** conditions on a named NPC's attitude, recruit state or loyalty band, a quest's status, approach or outcome, a recorded choice tag, and a family intelligence tier; effects that set or clear a story flag, set a named NPC's attitude, record a choice tag, advance quest progress, and change recruit state (met, candidate, refused) under the existing recruitment rules. **Deferred:** item conditions and effects until Q-20 (Q-20 was resolved on 2026-11-02 and confirmed by the owner the same day, so they were built in M7); Seraphina relationship conditions until her M10 state design. **Excluded:** money effects for now; any generic informed-consent effect. Informed consent is recorded **only by the recruitment flow after explicit consent**; it is never inferred from an approach or a consequence bundle, and intimidation or deception can never establish it. Political effects keep the existing list and dawn processing (§8A.5; TDD §8.4.1) |
| Q-51 | Are family attributes and relations ever shown to the player as numbers? | No. No numerical family attributes or relationship scores, and no numerical strategy dashboard. Values stay internal for the simulation, balancing, testing and the final war. The player gets qualitative intelligence whose precision depends on Adrian's intelligence: limited is vague, reliable is specific, excellent reveals vulnerabilities, likely reactions and opportunities (§12.4.8) |

---

## 18. Decision log

| Date | Decision | Status |
|---|---|---|
| 2026-11-01 | GDD v0.1 drafted from the Milestone 1 brief | Draft, awaiting owner review |
| 2026-11-03 | **M12 built** (audio and sound design foundation): music by place with a dawn piece and combat music that fades in fast and is held 3 s after the fight, never two tracks at once; ambience per location; footsteps, interactions, combat, enemy wind-up and guard alert cues, vocalisations without dialogue voice (Q-25); night cues (leaving the HQ, first light, the forced retreat); menus and dialogue duck the music; audio settings in the pause menu. Every gameplay cue keeps its visual counterpart; captions wait for M18. No demo place is uncanny. Pointer under §1A.3a; details in Art Bible §14.7 and TDD §9 "Audio (M12)". No design rule changed; the files, mix and location profiles are `[PROPOSED]` and await the owner's ear at M14. Not accepted by the owner yet `[SUPERSEDED: M12 accepted by the owner on 2026-11-04, OB-2026-11-04-m12-handoff-reviewed-i-approve-m12-for-closure]` | Built; in verification |
| 2026-11-04 | **Owner decisions for M13:** Q-04 (Clara's death is permanent), Q-37 (mature but restrained: no gratuitous gore; feeding as a close embrace and a brief blood flash; kidnapping through its aftermath), Q-50 for Sable's economic operator (drafted `[PROPOSED]` by the lead, reviewed at M14), Q-59 (no moral tag for feeding on hostile humans), slice art by the approved M3 pixel-map method with every new asset `candidate` until M14; no prologue in the slice. These direct M13 and are not final approval of its creative choices (§17) | Decided |
| 2026-11-04 | **M13 built** (the vertical slice: one night in the Lowtown Docks, `quest_slice_factors_books`): a title screen with New Game at dusk, night 1, and Continue (§8.2); the night retuned to 960 s with first light at 120 s, `[PROPOSED]` for M14 (§8.2); feeding shown as a close embrace and a brief blood flash, and the enemies' drawn wind-up pose (§9); Ida, a human recruit who cannot be turned (§10.5); the Factor, Sable's economic operator, with three approaches (§12.5); the slice's Sable events and rumours (§12.4.5, §12.6); an end-of-slice card and end note. The M9–M11 demo content that would show (operations, the demo recruit's NPC, events, rumours) is switched off in the slice by a story flag. Lead decisions on the quest note's options are in the M13 plan (H10). Every new design, character and number is `[PROPOSED]`; the owner reviews them at M14. Not accepted by the owner yet `[SUPERSEDED: M13's implementation accepted by the owner on 2026-11-04, OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte; creative content, art and the Factor stay subject to M14 review]` | Built; in verification |
| 2026-11-07 | **Owner's M14 brief** after the first hands-on evaluation of the slice: twenty observations (R1–R20: clear objectives, planning explained, a useful journal, contextual controls, an understandable warehouse, no ticking clock, a visible fireplace, a soft typing sound with a setting, natural dialogue, no unexplained vanishing, working prompts, re-readable documents, a pocket of items, the "black mat", composed environments, a visible canal hatch, intentional architecture, Blood Veil instead of the dash, an enemy visual language, an illustrated interactive map) and fourteen acceptance criteria. **Data safety is mandatory:** never the real saves or settings, and every game run headless or hidden and silent. Art by the M3 method, `candidate` until approved; $0; no art downloads | Decided by the owner (direction); plan `.claude/plans/m14-ux-redesign.md` |
| 2026-11-07 | **Owner's ability addendum:** six abilities as the intended direction (Feeding, Blood Veil, Blood Bolt, Enhanced Senses, Blood Frenzy, Predatory Grasp), **all available from the start of the slice for testing**, not a canon decision about when Adrian gains them; one resource, Blood; the three-hit combo stays; starting costs Bolt 20, Veil 15, Frenzy 30 over its duration, Grasp 15, Senses its drain; no infinite feeding loop. **Supersedes §9's "at most 4 active abilities" for testing;** the final count stays open. The name "Blood Frenzy" meets the terminology guardrail (Q-62, open) | Decided by the owner (direction); costs `[PROPOSED]` balance values |
| 2026-11-07 | **Blood Veil absorbs Shadow Step** (lead, under the owner's R18): one ability on the old `dash` input replaces both the dash and Shadow Step, which duplicated what Blood Veil describes; Shadow Step's non-combat uses move to Blood Veil (§9) | Lead's consolidation under the owner's direction; recorded for the owner's M14 review |
| 2026-11-11 | **M14 §4G built** (the owner's fun brief): combat readability, two falls, Veil evade, feed reactions, six Senses clue kinds; a voice pass; three leads, three night events, witnessed-violence and wariness patrols, replacement lookouts; informants, dawn district changes, the mission safehouse, contacts, three operations; roster dossiers and map categories with filters (§8 "As built (M14 §4G)"). Nights 2+ as free play (Claude decided, delegated). All `[PROPOSED]`/`candidate`; **not accepted by the owner** | Built; in verification |
| 2026-11-07 | **M14 built** (the UX redesign of the slice; plan E1–E13): guidance and onboarding (tracker, five-tab journal, pick-up toast, once-per-save hints with a setting, the board's explanation, working prompts, on-screen exits; §8 "As built (M14)"); the six abilities, the ability bar, the enemies' stances, awareness ring and takedown cue, and the anti-farming rule (§9 "As built (M14)"); the map of Gravenholm (§12.4.8 "As built (M14)"); the HQ as a refuge (no ticking clock, a live fireplace, a typing sound; §1A.3a); the slice's dialogue rewritten for natural voices with every choice, condition and consequence kept. Every design, number, line and asset is `[PROPOSED]` or `candidate`. **Not accepted by the owner yet** | Built; in verification |
| 2026-11-08 | **Owner's M14 addendum 2:** a minimal HUD and a clear visual hierarchy; **Blood Veil, Enhanced Senses and Feeding cost no Blood** (Veil a short cooldown, Senses on indefinitely, Feeding limited by its animation, its targets and once per enemy); Bolt, Frenzy and Grasp keep their costs; feeding concise and satisfying; more feeding opportunities from story-explained hostiles only, townsfolk never feedable (consent and Civilian Harm rules unchanged); a cartographic map; a journal with a layout per tab; every interaction prompt honest; a claw attack; no clipped text. Supersedes §4A's Veil 15 and the Senses drain | Decided by the owner; values `[PROPOSED]`; plan §4B |
| 2026-11-08 | **Owner's M14 addendum 3 and Blood decision:** three abilities only (Blood Veil, Enhanced Senses, Feeding), all free; Blood Bolt, Predatory Grasp and Blood Frenzy removed; **no Blood meter for Adrian** (feeding restores Health; the HQ's Blood reserve kept for turning and operations; no replacement resource); the map shows where Adrian is; a notebook journal and one document reader; an operation board that separates information from choices; a motive scene before the warehouse plan; guards that notice bodies, missing partners and noises (unaware, suspicious, investigating, alerted); no persistent objective (fading notices only); notices timed to their length, deferred in fights, dismissable; choices that state intent, with a clarification beat before irreversible ones; a narrative dawn report. Supersedes addendum 2's six-ability set | Decided by the owner; values `[PROPOSED]`; plan §4C |
| 2026-11-11 | **Owner's M14 addendum 4:** characters stay physically present (they walk to exits; doors open; nobody vanishes when a talk ends); distinctive, exaggerated characters, following the broad Metal Gear Solid character-design philosophy without imitating anyone; conversation memory, with authored, state-aware lines (the first meeting, later talks, promises, impatience, busy people); light, grounded reactivity (witnessed violence, bodies, hearsay, routines); feeding audio; readable enemy stagger; the Factor's entrance scene; the Blood reserve shown only while something can use or change it (the owner decides its future); the larger town vision with a central square (§4.1). New design is `[PROPOSED]`; record in the M14 plan §4D | Built; in verification |
| 2026-11-11 | **Decision-status reconciliation** (knowledge-base framework, agent D1): every Q-id and the significant decisions without one are now in the [decision register](decisions/README.md) with status and provenance. Q-19 and Q-20 carry amendment notes (owner's M14 addendum 3 and M14 brief; originals kept); Q-62 is marked moot in place; Q-04 is no longer shown as open in §7; superseded design text in §8, §9, §11, §12.4.8 and §16.1 (the combat Blood meter, hold-to-feed, Blood Bolt, Predatory Grasp, Blood Frenzy, the 4-ability budget, the Shadow Step name, the M11 dawn-report order, the objective tracker) is marked where it sits; stale "Not accepted by the owner yet" notes below are tagged with the acceptances; the header uses the Authority/Status/Last reviewed form. No decision was made or changed | Recorded |
| 2026-11-03 | **Owner decisions on M11:** Q-61 option B (exposure is alarms, witnesses and evidence; Intelligence + exposure ≥ 6 traces an attack, §12.4.4). Approved: the family turn's fixed tie-break with no seeded random number (§12.4.5); notoriety stays in `Headquarters` (TDD §6.2); crisis and recovery lines only at reliable intelligence or better (§12.4.6, §12.4.8); Draven starts isolated, its balance to be monitored (§12.4.6); paralysis at losses of 4 within 2 nights; a rule-placed civil war ends with the succession. M11's new political effect and condition types and `INTEL_TIER_IN` await the owner's review | Decided by the owner |
| 2026-11-03 | **M11 complete and accepted by the owner.** The API is approved: the intelligence-tier dialogue condition, 14 political effect types and 11 political condition types (TDD §5.1); "attribute at most" and "night at least" were removed (a negated "at least" and authored story flags do the same). Q-61 confirmed: traced when victim Intelligence + exposure is at least 6, exposure 0–5 | §12.4, TDD §5.1, §13 |
| 2026-11-02 | **M11 built** (the family simulation and the manipulation loop, greybox): attribution, assassination tiers, replacements, succession and slow recovery (§12.4.4); deterministic dawn events, six test events (§12.4.5); crises (§12.4.6); intelligence tiers, the HQ map table and the dawn report's political lines (§12.4.8); one test key figure with three approaches (§12.5); reputation levels and rumours (§12.6); Civilian Harm, with two new choice tags (`civilian_harm_rose`, `targeted_innocent`) that reach recruit loyalty (§12.7). "As built (M11)" notes added to §12.4.4–§12.8. **The family-event tie-break has no seeded random number** (§12.4.5), replacing that proposal (Q-21). **For the owner to confirm:** what "exposure" means (§12.4.4). All M11 content is greybox and non-canon; the design stays `[PROPOSED]` except the established rules. Not accepted by the owner yet `[SUPERSEDED: M11 accepted by the owner on 2026-11-03, row above and OB-2026-11-03-m11-closure-handoff-reviewed-and-accepted-m11-is-formally-cl]` | Built; in verification; design proposed |
| 2026-11-02 | **M10 built** (recruitment and loyalty, greybox): recruit states (§10.3), loyalty bands from tagged choices, including a manipulation tag (§10.4), turning with informed consent asked every time, its Blood cost, transition nights and a failed-turning outcome that leaves the recruit human and alive (§10.5), the betrayal rule for defectors after a visible Wavering warning (Q-60), the HQ roster panel, and one demo human recruit (non-canon). "As built (M10)" notes added to §10.3–§10.5. **The design stays `[PROPOSED]`** except the established rules; the authored (never random) turning result is a lead proposal (Q-09 with Q-21). Seraphina's relationship state is designed in TDD §10, not built. Not accepted by the owner yet `[SUPERSEDED: M10 approved for closure by the owner, subject to two fixes, OB-2026-11-03-m10-handoff-reviewed-i-approve-m10-for-closure-subject-to-tw (received 2026-11-03 03:08 UTC; the Roadmap dates it 2026-11-02)]` | Built; design proposed |
| 2026-11-02 | **Q-60 decided** (owner): option A, defectors only, with return rule (ii). Only defectors can betray through the recruitment system, only through authored conditions with warning signs first, never randomly; low loyalty alone never causes it; betrayal removes the recruit and never kills; a betrayer returns only through an authored storyline. §10.1, §10.3, §10.4 and §17 updated; TDD §10 and §13, Narrative Bible F-52, Roadmap M10 and the decision dependencies updated | Decided |
| 2026-11-02 | **Q-09, Q-16 (deaths), Q-18 and Q-21 decided** (owner). Q-09: option B, four vampire rules established (sunlight, feeding, turning, transition); a failed turning leaves the candidate a human who can never be turned again and never causes death; death, ageing and folklore stay proposed. Q-16: recruits die only in story-flagged missions and the finale. Q-18: no calendar. Q-21: fail forward with authored consequences, no hidden random failure. **Q-60 opened:** Q-16's betrayal half, not decided. §8.2, §8.4, §9, §10.1, §10.3, §10.5 and §17 updated; Narrative Bible §2, F-48 to F-51; Roadmap M9, M10 and the decision dependencies updated | Decided; Q-60 decided later on 2026-11-02 (the Q-60 row above) |
| 2026-11-02 | **M9 built** (the night cycle and the HQ, greybox): the §8.2 loop (the opening night, dusk, a 480-second night with first light, dawn by sleeping or by a forced retreat, never a game over or damage), the HQ's money, Blood reserve and notoriety (§11; notoriety never shown as a number), the Map room (§11.1), and operations on the five templates with deterministic results (§12.2). "As built (M9)" notes added to §8.2, §11, §11.1 and §12.2. **The design stays `[PROPOSED]`;** its numbers are tuned at the full-game review. Accepted by the owner on 2026-11-02 | Built; design proposed |
| 2026-11-02 | **M8 built** (combat core and light stealth, greybox): the §9 combat proposal (3-hit combo, dash, Health, Blood, feeding), one enemy archetype and one guard variant, and light stealth (§8.4). "As built (M8)" notes added to §8.4 and §9. **The design stays `[PROPOSED]`;** its numbers are tuned at the full-game review. Not accepted by the owner yet `[SUPERSEDED: M8 accepted by the owner on 2026-11-02, OB-2026-11-02-m8-acceptance-decision]` | Built; design proposed |
| 2026-11-02 | **Shadow Step brought into M8 by the owner's M8 brief** (listed in §9 as an Act II ability). Built with Enhanced Senses and Blood Bolt; all three available from the start until story unlocks exist (M14). Dominate and every ability's non-combat use are not built | Scope decided by the owner |
| 2026-11-02 | **Feeding's moral side is authored per target** (M8): a target's consequence decides what feeding on it records (§12.7); the demo records a flag only. **Q-59 opened:** which tag feeding on a hostile human records is a story decision | Open |
| 2026-11-02 | **Enhanced Senses in combat** (M8): 1 Blood per second; an enemy's wind-up and stagger get the approved rim; the wind-up also has its own visible tell, so nothing depends on Senses | Built; design proposed |
| 2026-11-02 | **Q-09 stays open; no longer needed by M8** (owner): M8 is built without depending on any vampire rule (one kind of damage, human greybox enemies, no sunlight, feeding on humans as the established premise). Needed by M9 (sunlight and the dawn deadline) and M10 (turning). §9 and §17 updated; the Narrative Bible §2 defaults stay proposed; Roadmap M8, M9, M10 "Needs" and the decision dependencies updated | Open (schedule decided); decided later on 2026-11-02 (the Q-09, Q-16, Q-18, Q-21 row above) |
| 2026-11-02 | **Q-19 decided: light stealth** (owner), exactly the §8.4 proposal: fixed patrols, a short visible sight cone plus line of sight, three alert states, an alarm that becomes a fight or an escape rather than a reload; no light/shadow visibility, noise system or body hiding. §8.4 re-tagged as established; §8A.3 (Level 2) and §16.2 risk 2 updated; moved to the resolved table; Roadmap M8 "Needs" and the decision dependencies updated | Decided |
| 2026-11-02 | **Q-20 confirmed by the owner**, unchanged: evidence and key items only, held or not; no quantities, loot, crafting, equipment, consumables or item use; items change only through `GIVE_ITEM` and `TAKE_ITEM`; money stays deferred to M9 and money effects stay excluded (Q-53). Status updated in §17, the TDD, the Roadmap, the templates and the quest notes | Decided |
| 2026-11-02 | **Q-20 resolved** (inventory scope): evidence and key items only, each held or not; no quantities, loot, crafting, equipment, consumables or item use; gained and lost only through authored effects (`GIVE_ITEM`, `TAKE_ITEM`); money stays part of the proposal, built with the HQ (M9), and money effects stay excluded (Q-53). Consistent with every approved document (TDD §5.1, §7; §8.4; §12; Q-53). Moved to the resolved table; the "deferred until Q-20" statements in §8A, the TDD, the Roadmap and the templates now say items are available; Roadmap M7 "Needs" updated | **Decided by the lead under the owner's M7 delegation;** confirmed by the owner on 2026-11-02 (row above) |
| 2026-11-01 | **Q-27 decided:** controller support at launch, with keyboard and gamepad from M4 (owner's M4 brief). Moved to the resolved table; Roadmap M4 "Needs" updated | Decided |
| 2026-11-01 | **Q-53 and Q-58 decided; main-story operations defined (Q-56 extended); no separate exploration milestone** (owner, ChatGPT review): the approved dialogue vocabulary, with item conditions and effects deferred to Q-20, Seraphina conditions to M10, and money and generic consent effects excluded; consent only through the recruitment flow; leverage without harm counts as Civilian Harm, a threat alone does not; required operations are main story, optional operations stay side content with the §16.1 budget; M4 stays the world-foundation milestone and exploration content is built by the main-story milestones | Decided |
| 2026-11-01 | **Q-54 to Q-57 decided** (owner, ChatGPT review): approaches have no automatic effects; attitudes only for named, important NPCs; optional content deferred until the main story plays end to end; threatening an innocent without harm is strain, not Civilian Harm. **Q-53 stays open**; Q-58 opened | Decided |
| 2026-11-01 | **Owner requirement: player-driven dialogue and branching quests** are a core gameplay requirement. Added §8A: requirement B-1 to B-10; the six approaches; three levels of branching; branch and converge; quest and dialogue templates in `docs/templates/`. §6, §16.1 and §16.2 cross-referenced. The design beyond the owner's words (how consequences reach existing systems, Seraphina safeguards, budget) is proposed. Q-53 to Q-57 opened. Architecture in TDD §8.4; schedule in the Roadmap | Requirement established; design proposed |
| 2026-11-01 | Owner requirement: Adrian has one meaningful love interest. Added §7A (design only); Q-15 resolved; Q-28 to Q-35 opened | Requirement established; design proposed |
| 2026-11-01 | Owner decisions on Q-28, Q-29, Q-31, Q-33, Q-34, Q-35; Seraphina as working name (Q-30); §7A rewritten around Seraphina; reconciliation from separation added; Q-36 to Q-40 opened | Decisions established; the scene and state design is still proposed |
| 2026-11-01 | **Q-10 decided:** turning requires informed consent; the game never offers forced turning. **Q-49 decided:** a hard-line crossing causes a serious rupture; reconciliation needs acknowledgement and meaningful action; repeating the same serious violation can end it permanently; no strike counting. Q-43 and Q-48 interpretations confirmed (Seraphina judges harm, exploitation and the kind of ruler Adrian becomes; Civilian Harm proportional to severity, intent and circumstances). Q-50 stays open (Sable's economic operator developed first). §7A.3, §7A.4, §7A.6, §10, §10.5, §12.5, §12.7 updated; §17 split into open and resolved | Decided |
| 2026-11-01 | **Q-51 decided:** no numerical family attributes, relationship scores or strategy dashboard for the player; numbers stay internal; qualitative intelligence with precision set by Adrian's intelligence. **HQ screen-time target approved** as a soft target: about 15% or less of total play time on planning and administrative report screens, excluding conversations, character interactions and optional HQ exploration. §1A.4 re-tagged as established. Added §12.4.8; §1A.5, §12.4.1, §12.4.2, §14 and §16.2 updated | Decided |
| 2026-11-01 | **Genre and creative identity established** (§1A): a gothic dark-fantasy action-adventure RPG with a central romance; hierarchy Action, Adventure, Fantasy, Romance, Political intrigue; not primarily a strategy, grand-strategy or management game; politics experienced through Adrian. §1 genre line and one-sentence description replaced; §2, §12.8 and §16.2 cross-referenced. No systems changed. Q-51 opened (numbers on the politics board) | Identity established; presentation guidelines proposed |
| 2026-11-01 | **Q-17 decided:** no player-facing morality score, alignment meter or morality dashboard; internal systems stay and reach the player only through narrative feedback. **Q-36 decided:** the romance always begins, developing during Act III; Seraphina's central role cannot be skipped; the player shapes the relationship's development and outcome, with no guaranteed happy ending. §7A.2, §7A.3 and §12.7 updated; both moved to resolved | Decided |
| 2026-11-01 | Owner decisions on Q-41 to Q-48; Seraphina is not the sire and cannot die (guaranteed); sire direction requested. §7A.3–7A.6, §9, §12 and §14 updated; Q-49 and Q-50 opened | Decisions established; mechanics proposed |
| 2026-11-01 | Owner direction: Adrian uses both political manipulation and aggressive operations. Pillars revised to Exploration, Recruitment, Manipulation, Combat. §2 and §12 rewritten (family simulation, manipulation loop, operations, key figures, reputation); §14 updated; §7A.6 added; Q-41 to Q-48 opened; roadmap milestones from M11 renumbered | Direction established; mechanics proposed |
| 2026-11-01 | **Q-22 decided:** hybrid art pipeline (one cohesive commercial environment pack; commissioned main-character art starting with Adrian; Claude Code for technical presentation) and the AI-generated image policy (private brainstorming only). §15 and §16.2 updated; details in Art Bible §4.4, §10, §11 | Superseded the same day by the $0 revision (next row) |
| 2026-11-01 | **Q-22 revised: $0 art budget.** No paid packs, commissions or paid tools; free, commercially usable assets with per-asset licence checks (CC0 preferred); placeholders or greybox where nothing fits, without forcing the art direction. **Q-23 partly decided:** solo developer, $0 budget, commercial release kept possible. Q-26 proposal recorded (fictional northern European port city). §15, §16.2 and §17 updated | Decided (Q-26 proposed) |
| 2026-11-01 | **Q-22 revised again: AI-assisted art pipeline** at $0. AI-generated artwork may become final assets after individual review and approval; there are rules for provenance, references, service terms, copyright and Steam disclosure. §15, §16.2 and §17 updated. **Q-52 opened** (AI images in marketing). Q-05 and Q-26 stay proposed | Decided; workflow proposed |
| 2026-11-01 | Owner corrections to Q-22: ChatGPT's built-in image generation is the reference tool; production methods are classified per asset (generative AI, AI-assisted, procedural, human-made), with uncertain Steam cases flagged. **Q-04 removed from the M3 blockers** (narrative). Q-05 and Q-26 stay open until explicitly approved | Decided |
| 2026-11-01 | **Q-05 decided:** the 1890s. **Q-26 decided:** a fictional northern European port city with period-inspired gothic architecture. M3 planning approved: ChatGPT's built-in image generation for references, with the owner's "Improve the model for everyone" setting turned off; E1a before E1b; Q-04 is a pre-M12 narrative decision. D11, D12 and Q-52 stay open | Decided |
