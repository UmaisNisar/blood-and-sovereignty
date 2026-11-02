# Blood & Sovereignty: Game Design Document

**Working title.** Version 0.1, 2026-11-01. Status: draft for owner review.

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
- **He starts weak.** Early Adrian has one attack, a short dash, and poor control of his hunger. Power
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
- `[OPEN Q-18]` Is there an overall calendar (a fixed number of nights)? `[PROPOSED]` **No.** Story
  chapters advance when key operations are complete. Pressure comes from **escalation** (§12), which
  reacts to the player's actions, not from a clock. A clock fights against a narrative game whose
  players want to see everything.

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

`[OPEN Q-19]` **How deep is stealth?** This is the biggest hidden scope item in the brief. `[PROPOSED]`
**Light stealth**: guards on fixed patrols with a short visible sight cone, a three-step alert state
(unaware → suspicious → alarmed), and an alarm that turns the scene into a fight or an escape rather than
a reload. No light/shadow visibility, no noise system, no body hiding. If this is still too much, sneak
missions can become "social stealth" (disguise and dialogue).

`[OPEN Q-21]` Can missions be failed and the story continue? `[PROPOSED]` **Yes, for most operations
(fail forward)**: failure costs resources, raises notoriety, or loses a recruit's trust, and the story
moves on. Only a few critical story missions require success.

---

## 8A. Player-driven dialogue and branching quests

`[ESTABLISHED]` (owner requirement, 2026-11-01) **Player-driven dialogue with meaningful quest branching
and consequences is a core gameplay requirement**, not a minor dialogue enhancement.

> *"Design the quests around player agency from the beginning. Do not bolt choices onto linear quests as
> an afterthought."* (owner)

This section records the requirement and fits it to the existing design.
- Templates: [docs/templates/](templates/).
- Architecture: TDD §8.4.
- Schedule: the [Roadmap](ROADMAP.md).

Nothing here is implemented. The owner's words are `[ESTABLISHED]`; everything designed beyond them is
`[PROPOSED]`.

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
  | Evidence collected | An evidence item (**deferred until Q-20**; until then, a story flag records the discovery) | §8.4 Investigate; Q-20 |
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
| 2 | The four mission verbs (§8.4) and five templates (§12.2):<br>• sneak = Sneak<br>• bribe or negotiate = Talk (money effects are excluded for now, Q-53)<br>• a key from an informant = Investigate (item effects wait for Q-20)<br>• fight = Fight<br><br>No approach gets its own mechanic | Two or three approaches in most critical-path quests | Some layout and encounter work per approach |
| 3 | Decisions **already in the design:**<br>• key-figure approaches (§12.5)<br>• publishing or leaking an exposure (§12.2)<br>• backing a dissident's coup (§12.4.6)<br>• the Clara killer dilemma (§7)<br>• the choice in Seraphina's personal quest (§7A.2) | One or two per act, plus the finale (§8A.7) | Outcome scenes and delayed consequences |

- **Level 3 consequences use existing systems:** standing, recruit states, war modifiers and Seraphina's
  record.
  - The player must be able to trace each one back to the choice (Narrative Bible §8, "Choices have
    visible results").
  - Important outcomes are felt in the world (§1A.5).
- **Level 2 depends on Q-19.** If stealth becomes social stealth, sneaking approaches become disguise
  plus Talk.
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
| Evidence and key items (deferred until Q-20) | `item_…_shipment_record` | `GameState` |
| Each quest's approach and outcome | The quest's recorded approach (the "warehouse access method") | `Quests` |
| NPC attitude | **One qualitative attitude per named, important NPC:** hostile, fearful, suspicious, neutral, cooperative or trusting (Q-55, decided; no general population simulation; other NPCs use flags) | `GameState` |
| The choice record | Tags such as `broke_deal`, with the source and the night | `GameState`. Read by loyalty rules, Seraphina's beats and RS-5 ("chosen from his record") |
| Political effects | Standing, relations, attributes, reputation, Civilian Harm, war modifiers | `Factions`, at dawn |

- **Local state changes at once:** flags, attitudes, quest state, recruit state and choice tags (items once
  Q-20 is decided).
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

`[PROPOSED]` Budget, checked at the M13 scope gate:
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
    (Roadmap M17A). The optional-operation budget in §16.1 is unchanged.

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
| Roadmap M12 (the vertical slice's content) | The slice's night is designed in the quest template before building (Roadmap M12) |
| TDD §5.1, §8.1, §8.2 (data and dialogue) | Extended by TDD §8.4 with the Q-53 vocabulary |

No plan in `.claude/plans/` touches dialogue, quests or world state. The M3 plans cover only the art
test.

### 8A.9 Tensions with existing decisions
`[PROPOSED]` Where the requirement stretches something already decided. Nothing has been resolved
silently. All are now decided.

- **Closed condition and effect lists** (§12.8; `CLAUDE.md`). The requirement needs conditions on items,
  attitudes, loyalty, quest outcomes and intelligence tier, and story effects such as attitudes, items
  and quest progress. Adding types needs the owner's approval: **Q-53, decided** (items deferred to Q-20,
  Seraphina conditions to M10; money and generic consent effects excluded).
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
| Dash | Short dash with brief invulnerability; cooldown, not a stamina bar |
| Health | Health bar. No passive regeneration outside the HQ and feeding |
| Blood | A second meter that powers abilities. Filled by **feeding** |
| Abilities | At most **4 active abilities** in the whole game, unlocked by story, not by a skill tree |
| Feeding | Hold a button on a staggered or unaware target. Restores Blood and some Health. **Feeding on humans has moral consequences** (§12.7) |

Proposed ability set (each serves at least two pillars):

| Ability | Combat use | Non-combat use | Unlocked |
|---|---|---|---|
| **Enhanced Senses** | Shows enemy weak points and attack tells | Shows clues, hidden passages, eavesdropping targets | Act I (first night) |
| **Blood Bolt** | Ranged projectile, costs Blood | Breaks distant objects, triggers switches | Act I |
| **Shadow Step** | Short-range teleport through enemies | Passes barred gates and gaps during sneak sections | Act II |
| **Dominate** (working name) | Briefly turns or stuns a human enemy | Makes an NPC forget seeing Adrian; one-off dialogue option | Act II–III; using it on innocents has consequences |

**Enemies** `[PROPOSED]`: about five archetypes (human guard, armed watchman, vampire enforcer, Morvane
creature, Sable cutthroat), plus **three or four bosses** at most. Every combat encounter is placed by
design, never randomly spawned.

Variety comes from **behaviour variants** built from the same components, not new mechanics. Each
family's fighters add one distinct behaviour:
- **Draven** hold a formation and push forward.
- **Sable** strike from hiding, then retreat.
- **Morvane's** creatures charge and keep coming until put down properly (Q-09 decides how).
- **Veyr's** guards run to raise the watch.

**Environments** add the rest: narrow docks, rooftops, rain-slick streets, a burning warehouse, a
candlelit salon.

`[OPEN Q-09]` Vampire rules (sunlight, damage types) affect combat. Defaults are in the Narrative Bible.

---

## 10. Recruitment system

`[ESTABLISHED]` Recruitment is a **central progression mechanic**. Recruits have personalities,
motivations, skills, loyalty and personal storylines. Turning someone into a vampire is a meaningful
decision. `[ESTABLISHED]` **Turning requires informed consent** (Q-10): recruitment means convincing
suitable people and letting them make an informed decision.

### 10.1 Recruit types `[PROPOSED]`
| Type | Who | Turning? | Notes |
|---|---|---|---|
| **Turned recruits** | Humans Adrian turns | Yes | The core of the faction. Strongest and most loyal-capable, and the most expensive (Blood, recovery nights, risk) |
| **Defectors** | Vampires leaving a family | Already vampires | Bring skills and intel about their family. Risk: they might be spies, or be hunted |
| **Human allies** | Informants, doctors, fixers who stay human | No | Run the intel network. Choosing **not** to turn someone is a real option, not a lesser one |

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

### 10.4 Loyalty `[PROPOSED]`
- A value from 0 to 100, shown to the player in **bands** (Wavering, Steady, Devoted) rather than numbers.
- It changes when Adrian makes choices that match or violate the recruit's values, when he completes their
  personal mission, and when he treats people they care about well or badly.
- Effects: low loyalty can mean refusing an assignment, leaving, or (for defectors) betrayal. High loyalty
  unlocks the recruit's best ability and better outcomes in the final war.
- **No gifting.** Loyalty is earned only by decisions.

### 10.5 Turning `[PROPOSED]`
- Costs a large amount of Blood, takes the recruit out of action for several nights (Transitioning), and
  carries a small risk shown to the player in advance, so it is never a hidden coin flip.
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
- Consent obtained through blackmail or threats is not consent. The game never offers it.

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
- Unknown attacks are investigated at a later dawn. If the victim's Intelligence is at least the exposure
  value, the truth comes out.
- The rule is deterministic, so players can learn it and plan around it.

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

#### 12.4.5 The families act on their own: dawn events
At every dawn, after the player's operations resolve, each family may act. Behaviour comes from an
**authored event deck**, not from AI:

- Every **family event** is a small data record: conditions (on attributes, relations, standing,
  reputation, Civilian Harm, family crises, flags, night), effects (the same effect types operations
  use), an optional **new opportunity or mission** it spawns, a cooldown, and the text for the dawn
  report.
- Selection is **deterministic by priority** among events whose conditions hold, with ties broken by a
  seeded random number stored in the save. At most **one or two family events per dawn** in total, plus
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
  vertical slice (Roadmap M12) builds one figure (Sable's economic operator) with three approaches to
  test the idea.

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

### 12.8 Scope guardrails
- **Represent only:** four families, their heads and key figures, their relationships, and authored
  events. **No individual vampires or humans are simulated.**
- **Experienced through Adrian** (§1A.2, §1A.5): political state reaches the player through places,
  people, reports, briefings and scenes, not spreadsheets. This is an action-adventure with political
  intrigue, not a strategy game.
- **Deterministic where practical:** same state and seed, same dawn. Testable in pure code (TDD §10.1).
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
| Abilities | 4 |
| Enemy archetypes | About 5, plus 3–4 bosses |
| Critical-path missions | About 12–15 |
| Optional operations | About 10–15 (many reuse locations); side content, built in M17A after the main story (Q-56) |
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
   block technical work; and a production-art decision before the M12 vertical slice.
2. **Stealth** (Q-19). Keep it light or replace it with social stealth.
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
   and report screens, and a dedicated question at the M13 scope gate.

**The vertical slice (Roadmap M12) is the checkpoint.** If one district with one recruit and one family
operation takes much longer than planned, cut scope then, not at the end.

---

## 17. Open questions

The master list of **unresolved** questions. Resolved questions are listed at the end of this section
with their decisions. Story questions are expanded in
[Narrative Bible §11](NARRATIVE_BIBLE.md#11-unresolved-story-mysteries). "Needed by" is the roadmap
milestone that is blocked without an answer.

### Story
| ID | Question | Proposal (not canon) | Needed by |
|---|---|---|---|
| Q-01 | Who turned Adrian, and why? | Settled: a separate character from Seraphina. Proposed: an older, morally complicated vampire who helped build the families' system (Narrative Bible §11). Identity, motives and history open | Act II writing (M15) |
| Q-02 | Timeline between Adrian's turning and Clara's death; does the player see her alive? | Playable human prologue; Adrian hides from her | Prologue writing (M12 if the slice includes it) |
| Q-03 | Who killed Clara; how does Adrian learn it? | Someone in a family Adrian needs | Act II writing |
| Q-04 | Is Clara's death permanent? | **Yes**, strongly recommended | Before story content is written (M12 at the latest). A narrative decision; **not an M3 blocker** |
| Q-06 | Why "former" journalist? | Fired for refusing to drop the story | Prologue |
| Q-07 | Endings | 3 + failure, epilogue cards | Act III writing |
| Q-08 | What do humans know? Are there human vampire hunters? | Secret, with rumours; no hunter faction (scope) | Act I writing |
| Q-09 | Vampire rules | Defaults in Narrative Bible §2 | Combat (M8) |
| Q-11 | The player faction's name and symbol; fixed or player-named? | Fixed name, chosen in the story | Act II |
| Q-12 | Name of the families' truce | "The Compact" (working name) | Act I writing |
| Q-13 | Clara's age and occupation | – | Prologue |
| Q-14 | Family leaders | – | Act I writing |
| Q-16 | Can recruits die or betray outside the finale? | Betrayal only by defectors; deaths only in story-flagged missions and the finale | Recruitment (M10) |
| Q-30 | Her name | **Working name Seraphina**, provisional until the wider cast is settled | Act II writing (M15), if the cast is settled by then |
| Q-32 | Is Seraphina connected to Clara? | Open. Documented direction: Clara asked her for help and she refused out of fear. Settled constraint: she is not responsible for Clara's death | Act II writing (M15) |
| Q-37 | The game's overall content rating (violence, feeding, kidnapping, themes) | To be decided. It affects how feeding, violence and kidnapping are shown | Vertical slice (M12) |
| Q-50 | Who the eight key figures are: identities, names, personalities | Archetypes are decided (§12.5). Sable's economic operator is developed first; the others are developed in their narrative milestones | Sable economic operator: vertical slice (M12). Others: Acts I–III (M14–M16) |
| Q-38 | Which family Seraphina escaped, her role there, and why and how she left | A variant: a former captive, turned as a novelty | Act II writing (M15) |
| Q-39 | Seraphina's sire, and how long she has been a vampire | – | Act II writing (M15) |
| Q-40 | What Seraphina's personal quest is about | Unfinished business with the family she escaped | Act II writing (M15) |

### Design
| ID | Question | Proposal | Needed by |
|---|---|---|---|
| Q-18 | Overall calendar or time limit? | No; escalation instead | M9 |
| Q-19 | Stealth depth | Light stealth | M8 |
| Q-20 | Inventory scope | Evidence and key items + money only; no loot or crafting | M7 |
| Q-21 | Fail-forward missions? | Yes, for most operations | M9 |
| Q-27 | Controller support at launch? | Yes; input actions designed for it from the start | M4 |

### Production
| ID | Question | Why it matters | Needed by |
|---|---|---|---|
| Q-23 | Target release date and the final commercial-release decision | **Decided so far (2026-11-01):** solo developer; the art, tool and asset budget is $0; a commercial Steam release stays a possible goal, so all external assets need commercial-use licences. Still open: the release date and a firm commercial decision | Before M12 (scope gate M13 at the latest) |
| Q-24 | Audio direction (music style, ambience, sound effects source) | Not covered by the brief | Before M12 |
| Q-25 | Voice acting? | Assumed none | Before M12 |
| Q-52 | May AI-generated images be used in store pages and other player-facing marketing? | Until decided, the earlier rule stands: no. Valve's Content Survey covers content that ships with the game; store assets were not clearly addressed (checked 2026-11-01) | Before M19 |

### Resolved questions

All decided by the owner on 2026-11-01. The decision is recorded in the section shown, which is authoritative.

| ID | Question | Decision |
|---|---|---|
| Q-05 | Era | **The 1890s** (§4; Narrative Bible §1) |
| Q-10 | Is turning consent-only? | Turning requires informed consent; Adrian can never turn anyone against their will; recruitment means convincing people to make an informed decision (§10.5) |
| Q-15 | Romance options? | The owner requires one meaningful love interest (§7A). Follow-ups were Q-28 to Q-35 |
| Q-17 | Visible morality meter? | No. There is no player-facing morality score, alignment meter or morality dashboard. Reputation, Civilian Harm, loyalty and relationship state stay internal, communicated through narrative feedback, dialogue, NPC behaviour, rumours and reports (§12.7) |
| Q-22 | Art source and AI-generated art policy | **$0, AI-assisted pipeline** (third revision on 2026-11-01; replaces the hybrid and free-assets-only plans). AI-generated artwork may become final game assets, but only through a conversion and cleanup workflow and after **individual review and approval**. Unapproved AI-assisted assets and placeholders are excluded from release builds. A provenance ledger is kept. No copyrighted characters, game sprites or other artists' work as generation references without permission. Each service's terms are reviewed. No claim of automatic copyright, and human modifications are recorded. Shipped AI content is disclosed to Steam as Pre-Generated. Free, commercially usable third-party assets remain allowed. Store-page and marketing use is open (Q-52). **Corrections the same day:** reference images come from ChatGPT's built-in image generation (no new services or subscriptions), and each asset records its actual production method (generative AI, AI-assisted, procedural, human-made), with uncertain Steam cases flagged for review (Art Bible §10, §11) |
| Q-26 | Regional flavour for names and architecture | **A fictional northern European port city**, with period-inspired gothic architecture rather than strict historical reconstruction (§4; Narrative Bible §1) |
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
| Q-56 | Where does optional content go? | **Main story:** core recruits' storylines, key-figure approaches, and the **required operations** that advance the central conflict, essential recruitment or the main narrative. Players choose which required operation to pursue and how; they are not required to complete every available operation. **Side content:** optional operations giving extra rewards, discoveries or optional character content, plus side quests and side investigations. It is built only after the main story plays from start to finish (Roadmap M17A). The optional-operation budget stays as in §16.1 |
| Q-57 | Threatening an innocent without harming them | A **strain consequence** (the `threatened_innocent` choice tag), **not Civilian Harm**. Threatening their family crosses Seraphina's hard line 2 (deliberate targeting of innocents, §7A.6). Actual harm is evaluated separately under Civilian Harm (§12.7). Leverage is settled by Q-58 |
| Q-58 | Threats, leverage and Civilian Harm | Threatening an innocent **without** using them as leverage and **without** harm is relationship strain (Q-57), not Civilian Harm. Threatening an innocent's family to coerce or manipulate someone is **deliberate use of innocents as leverage**: it counts as Civilian Harm even without physical injury, and crosses Seraphina's hard line 2. Actual harm to innocents is assessed separately by severity and intent. Deliberately targeting innocents or using them as leverage crosses hard line 2 (§7A.6, §12.7) |
| Q-53 | Which condition and effect types does player-driven dialogue add to the closed lists? | **Approved:** conditions on a named NPC's attitude, recruit state or loyalty band, a quest's status, approach or outcome, a recorded choice tag, and a family intelligence tier; effects that set or clear a story flag, set a named NPC's attitude, record a choice tag, advance quest progress, and change recruit state (met, candidate, refused) under the existing recruitment rules. **Deferred:** item conditions and effects until Q-20; Seraphina relationship conditions until her M10 state design. **Excluded:** money effects for now; any generic informed-consent effect. Informed consent is recorded **only by the recruitment flow after explicit consent**; it is never inferred from an approach or a consequence bundle, and intimidation or deception can never establish it. Political effects keep the existing list and dawn processing (§8A.5; TDD §8.4.1) |
| Q-51 | Are family attributes and relations ever shown to the player as numbers? | No. No numerical family attributes or relationship scores, and no numerical strategy dashboard. Values stay internal for the simulation, balancing, testing and the final war. The player gets qualitative intelligence whose precision depends on Adrian's intelligence: limited is vague, reliable is specific, excellent reveals vulnerabilities, likely reactions and opportunities (§12.4.8) |

---

## 18. Decision log

| Date | Decision | Status |
|---|---|---|
| 2026-11-01 | GDD v0.1 drafted from the Milestone 1 brief | Draft, awaiting owner review |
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
