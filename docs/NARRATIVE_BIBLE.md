# Blood & Sovereignty: Narrative Bible

> **This document is the single source of truth for story canon.** Other documents summarise it and
> link here. If a summary elsewhere disagrees with this file, this file wins and the summary is fixed.

## 0. How to read this document

Every story statement carries one of three tags:

| Tag | Meaning | Who can change it |
|---|---|---|
| `[ESTABLISHED]` | Stated by the project owner. Canon. | Only the project owner. |
| `[PROPOSED]` | A suggestion written during design. **Not canon.** Use it to prototype, never to ship, until it is approved and re-tagged. | Anyone can suggest; the owner approves. |
| `[OPEN Q-xx]` | Unresolved. The number points to the master question list in [GAME_DESIGN_DOCUMENT.md §17](GAME_DESIGN_DOCUMENT.md#17-open-questions). | Owner decides; record the answer in §11 and the change log. |

When a proposal is approved, change its tag to `[ESTABLISHED]`, move it into §10 (Established facts) and
add a line to the change log (§12).

---

## 0A. Genre and creative identity

`[ESTABLISHED]` (owner, 2026-11-01) **Blood & Sovereignty is a gothic dark-fantasy action-adventure RPG
with a central romance narrative.**

> *A gothic action-adventure RPG where a newly turned vampire builds an independent faction, wages war
> against four ancient vampire families, and navigates a dangerous romance while deciding what kind of
> ruler he will become.*

The genre layers, in order, are **Action, Adventure, Fantasy, Romance** and **Political intrigue**. The
full definition is in [GDD §1A](GAME_DESIGN_DOCUMENT.md#1a-genre-and-creative-identity). It is not
primarily a strategy or management game: the political conflict is **lived through Adrian's
perspective**.

`[PROPOSED]` What each layer means for the writing:

| Layer | For writers |
|---|---|
| **Action** | The story moves through what Adrian *does*. Fights carry story stakes (who is protected, who is spared, what it costs) and are never filler. |
| **Adventure** | Lore is found in places and people (a ledger in a warehouse, a servant's rumour, a page of Clara's casebook), not delivered as exposition. Discovery is the reward. |
| **Fantasy** | Dark fantasy with its own rules (§2): beauty with menace. Gothic, not nihilistic; the Art Bible's "not excessively grim" applies to the writing too. |
| **Romance** | Central and unavoidable, developing romantically in Act III (§5A). It is "dangerous" because it can strain, rupture or end, and because it holds Adrian to account. It never endangers Seraphina's life, which is guaranteed. |
| **Political intrigue** | Every political move has a face: a key figure, a recruit, a victim, a rival. Write politics as **character drama**, never as a report about numbers. Adrian learns the families' strength as **intelligence in someone's voice** (an informant's note, a servant's gossip, his own journalist's shorthand), never as figures (Q-51). |

---

## 1. Gravenholm

### Established
- `[ESTABLISHED]` Gravenholm is a **fictional gothic European town**.
- `[ESTABLISHED]` It is **secretly governed by four ancient vampire families**.
- `[ESTABLISHED]` People go missing in Gravenholm, and the town has institutional corruption. Adrian was
  investigating both.
- `[ESTABLISHED]` Vampires hold humans captive and treat them as **entertainment and food**.
- `[ESTABLISHED]` **Era: the 1890s** (owner, 2026-11-01, Q-05). Why it fits:
  - Gas lamps and candles fit the "warm orange candlelight against navy night" art direction.
  - Newspapers were at the height of their power, which suits an investigative journalist.
  - Photography exists, so evidence can be a photograph, but there are no phones, so a disappearance
    really is a disappearance and investigation is legwork.
- `[ESTABLISHED]` **Gravenholm is a fictional northern European port city** with period-inspired
  gothic architecture rather than strict historical reconstruction (owner, 2026-11-01, Q-26). The docks
  and canals are part of it. Names and architecture lean northern European without copying one real
  city or period exactly.

### Open
- `[OPEN Q-08]` **What humans know.** Is vampirism a total secret, a rumour, or something the elite
  quietly know about?

### Proposed
- `[PROPOSED]` **Districts.** About five districts, kept small. Each district gives one family a home
  territory, so walking through town also shows who controls what:

  | District (working name) | Character | Family presence |
  |---|---|---|
  | Old Town | Cathedral square, market, newspaper office, the Vale family home | Contested; Veyr influence over institutions |
  | The Heights | Mansions, the town council, the bank, the opera house | House Veyr |
  | The Garrison Quarter | Town watch, barracks, fighting pits | House Draven |
  | The Scholars' Hill | University, observatory, asylum | House Morvane |
  | The Lowtown Docks | Canals, warehouses, taverns, slums where disappearances cluster | House Sable |

  Scope note: every district is a lot of art. The vertical slice should use **one** district (see
  [ROADMAP.md](ROADMAP.md)).

---

## 2. Vampire society

### Established
- `[ESTABLISHED]` Four families: **Veyr, Draven, Morvane, Sable** (§3).
- `[ESTABLISHED]` They exploit humans: they manipulate institutions, control criminal networks, run
  secret experiments, and treat humans as disposable resources.
- `[ESTABLISHED]` They are **not united**. They have competing ambitions, internal conflicts and old
  rivalries, but they **all benefit from the existing establishment**.
- `[ESTABLISHED]` The system **replaces those who die**. Killing individual vampires changes very
  little. This is the lesson that turns Adrian from revenge to revolution.
- `[ESTABLISHED]` **How this holds when Adrian kills** (Q-41, 2026-11-01):
  - Killing **ordinary family members** causes only temporary disruption to the organisation.
  - Killing **important lieutenants** causes greater and longer-lasting disruption.
  - Killing a **family head** can set off a **succession crisis** and internal conflict.
  - **Families eventually replace their dead.** Replacements may be **less competent, more aggressive
    or politically vulnerable**.
  - Assassination can never erase a family.
  - Mechanics: GDD §12.4.4.
- `[PROPOSED]` The story point: killing changes *who* holds a post, never *whether* the post exists.
  Adrian's lasting victories come from shaping who replaces the dead, not from the deaths.
- `[ESTABLISHED]` **Not every vampire is evil.** Some protect humans, oppose the establishment, or can
  become allies.

### Open
- `[OPEN Q-09]` **Vampire rules.** The table below holds proposed defaults so prototyping can start. None
  of it is canon.
- `[OPEN Q-12]` The name and form of the arrangement that binds the four families.

### Proposed: vampire rules (defaults for prototyping)

| Rule | Proposed default | Why |
|---|---|---|
| Sunlight | Lethal over minutes, not seconds. Vampires sleep through the day. | Gives every night a hard end ("be home by dawn") without instant-death gameplay. |
| Feeding | Vampires need human blood. Animal blood keeps them alive but weak. | Turns feeding into a moral choice rather than a chore (§8, themes). |
| Turning | Requires draining someone close to death and giving them vampire blood. Not everyone survives it. | Makes turning a recruit a real risk and a real decision. |
| Transition | A newly turned vampire needs several nights to stabilise. | Explains Adrian's absence after he is turned (see Q-02) and gives recruitment a cost. |
| Death | Vampires die to fire, sunlight, beheading and severe blood loss. | Clear and readable; avoids stake folklore debates. |
| Ageing | Vampires do not age. Older vampires are stronger, but only gradually. | Supports "ancient families" without a rigid power ladder. |
| Folklore (mirrors, invitations, garlic) | **Not true.** Humans believe some of it. | Fewer special-case rules; the false beliefs can be used for character moments. |

### Proposed: the establishment
- `[PROPOSED]` The four families keep a formal truce, working name **"the Compact"**. It is a treaty, not
  a government: it sets territory, feeding rights and who may turn new vampires. Turning a vampire
  without a family's sanction breaks the Compact, which is why Adrian's existence is itself a problem
  for them.
- `[PROPOSED]` Families replace losses by promoting from within and by turning chosen humans, so a death
  creates a vacancy, not a gap.

### Terminology guardrails
The game draws on *Vampire: The Masquerade* for tone (politics, factions, moral ambiguity), but we must not
use its distinctive vocabulary or mechanics. **Do not use** these as proper nouns, titles or mechanic
names:

> Kindred, Cainite, Embrace (as a formal term), the Masquerade (as a proper noun), Camarilla, Anarch,
> Sabbat, Prince, Primogen, Elysium, Ghoul, Generation (as a power rank), Diablerie, Blood Bond (as a
> mechanic), Humanity (as a stat), Frenzy (as a mechanic), the Beast (as a named concept), Caitiff,
> Thin-blood, and any clan name (Ventrue, Brujah, Tremere, Nosferatu, Toreador, Malkavian, Gangrel and
> others).

Plain English ("turn", "sire", "hunger", "family", "the truce") is fine. When in doubt, invent a
Gravenholm-specific term and record it in the glossary (§9).

---

## 3. The four families

Each entry separates the owner's brief from proposals. Family accent colours are in
[ART_BIBLE.md §3](ART_BIBLE.md#3-colour-palette).

### House Veyr: aristocracy, wealth, political influence
- `[ESTABLISHED]` Domain: aristocracy, wealth and political influence.
- `[PROPOSED]` **Seat:** an estate in the Heights. Members sit on the town council and the bank board,
  and own the newspaper Adrian worked for.
- `[PROPOSED]` **How they exploit humans:** through law, debt and reputation. They decide which
  disappearances get investigated. They host masked salons where captive humans are the entertainment
  (the scene Adrian uncovers).
- `[PROPOSED]` **What they want:** to stay legitimate and untouchable. They see the other families as
  useful but vulgar.
- `[PROPOSED]` **Internal conflict:** an old head of house against a younger heir who wants to modernise.
- `[PROPOSED]` **Leverage the player can find:** debts, forged property records, proof of the salons.
- `[PROPOSED]` **When threatened:** law, the press and money. Arrests by the watch, newspaper smears,
  bribes, and turning Adrian's human allies against him.
- `[ESTABLISHED]` **Key figures:** a political successor and a council strategist (identities open, Q-50).

### House Draven: military strength, enforcement, violence
- `[ESTABLISHED]` Domain: military strength, enforcement and violence.
- `[PROPOSED]` **Seat:** the barracks and the town watch. The watch captain is theirs.
- `[PROPOSED]` **How they exploit humans:** they enforce disappearances, run fighting pits, and arrest
  troublemakers who are never seen again.
- `[PROPOSED]` **What they want:** to be recognised as the real power, since they do the dirty work for
  the others.
- `[PROPOSED]` **Internal conflict:** soldiers with a code of honour against soldiers who enjoy cruelty.
  This is the most likely source of defectors.
- `[PROPOSED]` **Leverage:** atrocities the other families would rather not be tied to; resentment of Veyr.
- `[PROPOSED]` **When threatened:** force in the open. Raids, public intimidation, and making examples
  of anyone who helped.
- `[ESTABLISHED]` **Key figures:** a military commander and a ruthless enforcer (identities open, Q-50).

### House Morvane: occult knowledge, blood rituals, supernatural research
- `[ESTABLISHED]` Domain: occult knowledge, blood rituals and supernatural research.
- `[PROPOSED]` **Seat:** the university and the asylum on Scholars' Hill.
- `[PROPOSED]` **How they exploit humans:** experiments on asylum patients and on missing people.
- `[PROPOSED]` **What they want:** knowledge, including how turning works, and perhaps how to survive
  sunlight. They are the family most interested in Adrian as a specimen.
- `[PROPOSED]` **Internal conflict:** researchers who believe their work will save vampires against
  ones who simply enjoy the power it gives them.
- `[PROPOSED]` **Leverage:** stolen research; patients who escaped.
- `[PROPOSED]` **When threatened:** occult surveillance, creatures, and experiments on captured
  agents. They study a threat before they strike it.
- `[ESTABLISHED]` **Key figures:** an occult researcher and an intelligence master (identities open, Q-50).

### House Sable: underground economy, criminal networks, intelligence
- `[ESTABLISHED]` Domain: underground economy, criminal networks and intelligence.
- `[PROPOSED]` **Seat:** the Lowtown docks, with warehouses, smuggling and the informant trade.
- `[PROPOSED]` **How they exploit humans:** they traffic people. They supply the other families' captives,
  so they know everyone's secrets.
- `[PROPOSED]` **What they want:** profit and information. They are the most pragmatic family, and the
  most likely to bargain with the player.
- `[PROPOSED]` **Internal conflict:** lieutenants competing to succeed the head of house.
- `[PROPOSED]` **Leverage:** ledgers that record who bought whom.
- `[PROPOSED]` **When threatened:** informants, assassins, and buying Adrian's people. The first family
  to offer him a deal, and the first to sell him out.
- `[ESTABLISHED]` **Key figures:** an economic operator and an internal dissident (identities open, Q-50).
  The economic operator is developed first, for the vertical slice.

### Relationships between families
- `[ESTABLISHED]` Rivalries exist, and all four benefit from the system.
- `[PROPOSED]` A starting tension matrix that gameplay can shift (GDD §12.4.2 turns it into relation
  states):

  |  | Veyr | Draven | Morvane | Sable |
  |---|---|---|---|---|
  | **Veyr** | | Contempt (Veyr looks down on its muscle) | Wary alliance | Dependent but distrustful |
  | **Draven** | | | Fear (Morvane experiments on soldiers) | Open rivalry over the docks |
  | **Morvane** | | | | Customer and supplier |
  | **Sable** | | | | |

- `[OPEN Q-14]` Who leads each family. Leaders are major characters; do not name them until decided.
- `[ESTABLISHED]` **The families act independently.** They investigate threats, retaliate, negotiate
  alliances, have internal disputes, and react to Adrian's growing influence, whether or not he is
  watching. (Gameplay: GDD §12.4.5.)
- `[ESTABLISHED]` Each family has **two key figures** below its head: the lieutenants Adrian can recruit,
  blackmail, expose, kill or outmanoeuvre. Each has a distinct personality, a vulnerability and at least
  three ways to deal with them (GDD §12.5). Archetypes are listed under each family above.
- `[ESTABLISHED]` **No family is eliminated before the finale** (Q-46). Families can suffer leadership
  overthrow, internal civil war, loss of territory, military fragmentation, political isolation, and
  temporary paralysis. All four remain central to the story until the end.

---

## 4. Adrian Vale (protagonist)

### Established profile
- `[ESTABLISHED]` Age **27**. **Former investigative journalist.**
- `[ESTABLISHED]` Intelligent, observant, ambitious, determined, and occasionally sarcastic.
- `[ESTABLISHED]` Lives in Gravenholm with his younger sister **Clara**. He essentially raised her after
  their parents died.
- `[ESTABLISHED]` He was investigating disappearances and corruption, discovered vampires holding humans
  captive as entertainment and food, **was caught, mortally wounded, and turned by a mysterious
  individual**.
- `[ESTABLISHED]` After Clara's death his goal is revenge. He later realises that killing individual
  vampires does very little, because the system replaces them. His goal becomes **destroying the
  vampire establishment and building something different**.
- `[ESTABLISHED]` He is **not** a generic chosen one and is **not** instantly powerful.
- `[ESTABLISHED]` The central question: **can he build a better society without becoming the monster he
  hates?**

### Open
- `[OPEN Q-01]` Who turned him, and why.
- `[OPEN Q-06]` Why "former" journalist. Was he fired, or had he quit, before the story starts? Or does
  "former" just mean before he was turned?

### Proposed
- `[PROPOSED]` **Why "former":** his editor spiked his disappearances story (the paper is owned by Veyr
  interests) and fired him when he refused to drop it. He kept investigating freelance. This puts the
  corruption on screen from the first scene and gives him a personal reason to distrust institutions.
- `[PROPOSED]` **Psychological journey**, in six stages (mapped to acts in GDD §13):
  1. **Shock and hunger.** He wakes as something he despises, and his body wants what he hates.
  2. **Grief and revenge.** After Clara's death his violence is personal and targeted.
  3. **The lesson.** He kills someone responsible; the next night someone else holds the same post. The
     journalist in him comes back: follow the structure, not the faces.
  4. **Responsibility.** Recruits depend on him. He has to keep them alive and fed, and that forces
     compromises.
  5. **Temptation.** Power works. Blackmail works. Ruling Gravenholm himself starts to look reasonable.
     His ambition (an established trait) becomes the danger.
  6. **Choice.** The ending reflects what he has become (see Q-07).
- `[PROPOSED]` **Voice:**
  - Sarcasm is a defence. It shows up when he is afraid or grieving, not as filler jokes.
  - He asks questions and notices details. In dialogue he often answers a question with an
    observation.
  - He talks like a writer: precise, sometimes cutting, rarely grandiose. When he starts speechifying,
    something is going wrong with him, and other characters should notice.

---

## 5. Clara Vale

### Established
- `[ESTABLISHED]` Adrian's **younger sister**. He essentially raised her after their parents died.
- `[ESTABLISHED]` After Adrian disappears she **investigates his disappearance**, gets too close to the
  vampire underworld, and is **abducted and killed by vampires**.
- `[ESTABLISHED]` Her death is the **emotional foundation** of Adrian's hatred of the families.
- `[ESTABLISHED]` She must **stay emotionally relevant throughout the story**, and her death must have
  **lasting consequences**.

### Open
- `[OPEN Q-02]` **Timeline.** Adrian is turned, then Clara searches for him. Where is he during that
  time, and does the player play while she is alive?
- `[OPEN Q-03]` **Who killed her**, and whether, when and how Adrian finds out.
- `[OPEN Q-04]` **Is her death permanent?** (Strong recommendation below.)
- `[OPEN Q-13]` Her age and what she did for a living.

### Design risk: the "sister who dies to motivate the hero" trope
As briefed, Clara risks existing only to die and motivate Adrian, a well-worn and widely criticised
pattern. The brief's own requirement that she stay relevant is the fix, but it needs concrete design.
Proposals:

- `[PROPOSED]` **Her investigation got further than his.** She was searching for him, but she was also
  good at it. She found something Adrian never did. Her notes ("Clara's casebook") are a mid-game
  investigation thread: the player follows her trail and finds she was trying to free captives, not
  just find her brother. **Her cause becomes his cause.** This also explains why his goal grows beyond
  revenge, and it is her doing rather than a lecture.
- `[PROPOSED]` **She changed people.** Several NPCs and at least one recruit knew her. How Adrian treats
  them is partly a test of whether he honours her.
- `[PROPOSED]` **A physical motif.** One object of hers (for example her notebook, a scarf or a pocket
  watch) stays with Adrian and appears in the HQ, in the finale, and in the ending.
- `[PROPOSED]` **Timeline (answers Q-02):** a short playable prologue as human Adrian with Clara alive
  (establishing their relationship), then the investigation and his turning. After the turning he
  **stays away from her on purpose**, because he is afraid of what he might do to her while starving.
  She dies during that time. His guilt is not "I failed to save her" but "I hid from her, and she
  walked into danger looking for me." That is harder, more specific grief.
- `[PROPOSED]` **Q-03, who killed her:** do not settle it early. Make the answer a political dilemma:
  the person responsible belongs to a family whose alliance Adrian needs. Does he take revenge or take
  the alliance?
- **Recommendation on Q-04:** her death should be **permanent**. Bringing her back (for example as a
  vampire) would undo the "lasting consequences" requirement and the emotional core of the game. If
  the owner wants a twist involving Clara, it should complicate her death (what she knew, who betrayed
  her) rather than reverse it.

### Rules for writing Clara
- She is never used as a cheap shock (no gratuitous depiction of her death, no ghost jump-scares).
- Flashbacks are rare and earned, each one revealing something new about her, not repeating the loss.
- She had her own opinions, including disagreements with Adrian. She was not a saint.

---

## 5A. Seraphina (the love interest)

Identity decided 2026-11-01; the name is provisional. Gameplay structure is in
[GDD §7A](GAME_DESIGN_DOCUMENT.md#7a-the-love-interest-and-romance-storyline).

### Requirements (owner, 2026-11-01)
`[ESTABLISHED]` Adrian has **one meaningful love interest**. The romance is woven into the main story,
**not a separate dating simulator**, and must meet these requirements (cite them as R-1 to R-10):

| ID | Requirement |
|---|---|
| R-1 | A fully developed character with independent motivations, history, ambitions and relationships. |
| R-2 | The romance develops gradually through the main storyline, not immediately. |
| R-3 | It grows through shared experiences, dialogue, trust and consequential decisions. |
| R-4 | She has her own opinions and challenges Adrian when she disagrees with him. |
| R-5 | She has a meaningful connection to the vampire underworld and the central conflict. |
| R-6 | The romance has narrative consequences, including possible tension or separation. |
| R-7 | Not a damsel in distress; her existence does not revolve around Adrian. |
| R-8 | Meaningful but compact, sized for a 4–6 hour game. |
| R-9 | Several dedicated relationship scenes and at least one personal quest. |
| R-10 | Her role in the final act depends on the relationship and on story decisions. |

### Decisions (owner, 2026-11-01)

| Question | Decision |
|---|---|
| Q-28 Concept | `[ESTABLISHED]` **The independent vampire survivor** (described below). |
| Q-29 Gender | `[ESTABLISHED]` **Female.** |
| Q-30 Name | `[ESTABLISHED]` **Seraphina** is the working name. **Provisional** until the wider cast is settled. |
| Q-31 Romance | `[ESTABLISHED]` The romance is a **central part of Adrian's intended story**. The player decides **how it turns out** through important decisions. Strain, reconciliation and separation must all be real possibilities. |
| Q-32 Clara | **Still open.** One possible direction is documented below. `[ESTABLISHED]` constraint: **Seraphina is not responsible for Clara's death.** |
| Q-33 Death | `[ESTABLISHED]` **She cannot die, including in the final war. Her survival is guaranteed.** Failed operations can cost her injury, lost contacts, withdrawal or departure from Gravenholm. Separation stays possible. Whether she is present in the finale, and what she does there, depends on the relationship. |
| Q-34 Intimacy | `[ESTABLISHED]` **Fade to black.** The romance is emotionally mature, not explicit. (The game's overall content rating is still open: Q-37.) |
| Q-35 Membership | `[ESTABLISHED]` **An independent ally, never a member or subordinate of Adrian's faction.** She keeps her own agency, contacts and ambitions, and her ability to disagree with Adrian. Her part in the final war comes from her own decisions and her relationship with Adrian. |
| Q-36 Romance begins | `[ESTABLISHED]` **Yes.** Her relationship with Adrian is a central part of the main story and develops into a romance during Act III. **She is not an optional companion**, and her central role cannot be skipped. The player shapes how the relationship develops and ends: it can become strained, rupture, recover, or end permanently. A happy romantic ending is not guaranteed. |

Choosing the survivor rules out the other options considered (a reformer inside a family, and a human).
`[ESTABLISHED]` **Seraphina is not Adrian's sire.** The sire is a separate character (§11).

### Profile

**Established:**
- A female vampire who **escaped one of the four families decades ago**.
- She has survived since by **staying politically neutral, keeping her relationships few, and avoiding
  attention**.
- At first she believes Adrian's ambitions are **naive**, and that overthrowing the four families is
  unrealistic.
- **Her personal arc:** from merely surviving to **choosing, independently, something worth fighting
  for**. What she chooses is hers. It may include Adrian's cause, but it is never only "Adrian".

**Open: do not settle these in dialogue or content until decided:**
- `[OPEN Q-38]` **Which family she escaped, what she was to them, and why and how she left.** She could
  have been a member, a servant, or a captive.
  - `[PROPOSED]` Variant: she was one of the captives kept for entertainment, turned as a novelty, who
    escaped. If chosen, her history informs her but must not define her as a victim (R-7).
- `[OPEN Q-39]` **Who turned her, and how long she has been a vampire.** This also settles her apparent
  age, the era she comes from, and how she speaks.
- `[OPEN Q-40]` **What her personal quest is about.** It should come from Q-38. The proposal is
  unfinished business with the family she escaped.
- Smaller details to develop, all open:
  - How she feeds and earns a living while staying neutral.
  - Where she lives.
  - Her few relationships. R-1 needs at least two named ones, for example an old contact inside her
    former family and someone she quietly protects.
  - Her appearance and silhouette (Art Bible §5).

**Name note:** if "Seraphina" changes, her content id does not need to. Ids are never shown to players
(TDD §5.2).

### Seraphina and Clara are different roles `[ESTABLISHED]` (owner's writing direction)

| | Clara | Seraphina |
|---|---|---|
| Represents | Adrian's **human past**, his family, his grief | A **possible future** |
| The relationship | One Adrian **lost** | One Adrian must **build** |
| Her world | Human Gravenholm | The vampire underworld |
| What she asks of Adrian | To remember who he was | To decide who he will be |

- **Seraphina is not another version of Clara.** She is no one Adrian protects or raises, does not
  replace Clara, and shares none of her visual motifs.
- **The romance does not cure Adrian's grief.** He can love Seraphina and still grieve Clara.
- **The romance does not redeem Adrian's ruthless decisions.** Being loved by her is not absolution. If
  he grows ruthless, she is the first to say so, and the relationship pays for it.

### The relationship arc: "the counterweight"
`[ESTABLISHED]` The core is her move from survival to commitment. `[PROPOSED]` The shape:
- **Early:** Adrian is the idealist. She tells him revolution is naive and that survival means
  compromise. His noise also threatens the neutrality that has kept her alive.
- **Middle:** shared operations show her change might be possible. Hoping costs her: every step
  towards Adrian's cause spends the neutrality she has protected for decades. The romance has a price
  for her too.
- **Late:** the argument flips, depending on Adrian's choices:
  - If he has become ruthless, she is the one saying *"You've become what I ran from."*
  - If he has stayed principled, she challenges whether his refusal to compromise is costing lives.
- **What she ends up fighting for** is her own decision: the cause, a different version of it, the
  people she protects, or (if Adrian has lost her trust) a refusal to take part.

### Writing rules for Seraphina
- **An equal.** She has decades more experience of the underworld than Adrian, and it shows.
- **Never kidnapped as a plot device.** Clara's story already uses "a loved one taken by vampires". If
  Seraphina is in danger, it is because of her own plan, and she helps get herself out.
- **A life off-screen.** She keeps pursuing her goals when Adrian is not there. The world shows it
  through dawn reports, rumours, and what changes in the places she frequents.
- **Her caution has a basis.** Her neutrality kept her alive for decades. Write it as a real strategy,
  not cowardice, even when it is wrong.
- **Both sides have a point.** When she disagrees with Adrian, write it so a reasonable player could
  side with her.
- **Consent is explicit**: for intimacy and for any feeding between them.
- **Emotionally mature, not explicit.** Intimacy fades to black. Closeness is shown through trust,
  honesty and shared risk.
- **No dating-sim conventions:** no gifts, no visible affection meter, no date activities.

### Her boundaries (Q-47, Q-49)
`[ESTABLISHED]` **Hard lines:**
1. No turning humans without consent.
2. No deliberately targeting innocent humans.
3. No treating faction recruits as disposable resources.
4. No treating Seraphina as a political tool or a subordinate.

`[ESTABLISHED]` **What she tolerates:** deception, blackmail, assassinating dangerous enemies, and military
operations against hostile forces. She survived the underworld for decades by lying and bargaining
herself.

`[ESTABLISHED]` **What she judges:** who gets hurt, who gets exploited, and whether Adrian is becoming the
kind of ruler he set out to oppose. Each hard line is about people being treated as things: humans as
food or hostages, recruits as ammunition, her as a tool. That is how the family she escaped treated her,
and *"You've become what I ran from"* belongs to the moment Adrian does the same.

`[ESTABLISHED]` **Disagreement creates tension, not automatic termination.** Her boundaries come through in
characterisation, dialogue and authored scenes, never through a morality meter.

`[ESTABLISHED]` **Accidental harm is not deliberate targeting.** Accidental harm to bystanders strains the
relationship in proportion to its severity and circumstances; *deliberately* choosing innocents as
targets, or using them as leverage (for example threatening someone's family to coerce them), crosses
hard line 2, even when no one is physically hurt (Q-58). A threat that is neither leverage nor harm
strains the relationship but is not a crossing (Q-57).

`[ESTABLISHED]` **When a hard line is crossed (Q-49):**
- It causes a **serious rupture**. She may withdraw cooperation, refuse to take part in operations,
  temporarily leave Adrian's HQ, or otherwise distance herself.
- **Reconciliation is possible** but needs meaningful acknowledgement and action. A generic apology or a
  single dialogue choice is never enough.
- **Repeating the same serious violation can end the relationship permanently.**
- It is **not a two-strike rule**: the severity, context and consequences of each violation decide.

Gameplay detail: GDD §7A.3 and §7A.6.

**Hard line 1** can never be crossed by the player directly, because turning requires informed consent
(Q-10, §6). It stays one of her core principles, tested through other people's actions: a recruit who
turns someone unwilling, or a dying candidate who cannot be informed in time.

### Connection to Clara (Q-32, open)
- `[ESTABLISHED]` **Seraphina is not responsible for Clara's death.**
- `[PROPOSED]` **One possible direction, not canon:** during her search, Clara found Seraphina and asked
  for help. Seraphina refused because she feared the families. Later, Adrian and Seraphina have a
  complicated conversation about it. If this direction is adopted:
  - **Her refusal did not cause the death.** Clara was killed by the vampires who took her (Q-03).
    Seraphina did not betray her, report her or lead anyone to her. She only declined to help.
  - The reveal is the clearest example of what "survival first" costs, and it should be a turning point
    in Seraphina's own arc, not only a test for Adrian.
  - Adrian's response is an important decision for the relationship. It can strain it, but it is **not
    an automatic separation**.
  - Still open: when and how Adrian learns it, and whether Seraphina tells him herself or he finds out.

### Survival and the finale (Q-33)
- `[ESTABLISHED]` **Seraphina cannot die, including during the final war.** Her survival is guaranteed.
- `[ESTABLISHED]` Failed operations can cost her **injury, loss of contacts, withdrawal, or departure from
  Gravenholm**. Relationship separation stays possible.
- `[PROPOSED]` In the war resolver she is outside the casualty results entirely. Her outcome is not safe,
  but her life is.

---

## 6. The central conflict

- `[ESTABLISHED]` Adrian founds an **independent fifth faction** that threatens all four families. He
  **never joins** one of them.
- `[ESTABLISHED]` The conflict escalates as his faction grows, and ends in a **final war** shaped by the
  player's decisions.
- `[ESTABLISHED]` Alliances with families are possible (the brief lists "establish alliances"); joining
  is not.
- `[ESTABLISHED]` (2026-11-01) Adrian dismantles the families through **both political manipulation and
  aggressive operations**: blackmail, disinformation, framing, double agents, secret alliances and
  defectors, as well as assassination, sabotage, raids, kidnapping and open battle. The player chooses
  the methods. **Both kinds have moral and interpersonal consequences.**
- `[ESTABLISHED]` The central question this raises: **is Adrian dismantling an oppressive system, or
  becoming a more sophisticated version of its rulers?** The families rule through manipulation and
  force. Every method Adrian borrows from them brings the question closer.
- `[ESTABLISHED]` **Harm to innocent humans is tracked and has consequences** (Civilian Harm, Q-48).
  Investigations, hostile witnesses, community attitudes, rival propaganda, recruits and Seraphina all
  respond to it.
- `[ESTABLISHED]` **Adrian taking captives echoes what was done to Clara**, and the story acknowledges it
  (Q-42). He takes enemy vampires and knowing collaborators, and rescues the families' captives, but
  never treats innocents as routine targets.
- `[ESTABLISHED]` **Adrian turns people only with their informed consent** (Q-10). He convinces suitable
  people and lets them decide with full knowledge of what they are choosing. The families turn people by
  force; this is the clearest ideological line between them and him, and the game never lets him cross
  it.
- `[ESTABLISHED]` The final war reflects how weak the families have become, the alliances made, the
  characters recruited, and the consequences of earlier operations.
- `[PROPOSED]` The tension at the heart of it: **every alliance props up part of the system Adrian
  wants to destroy.** Players who ally heavily win more easily but leave more of the old order
  standing. Players who refuse every deal fight a harder war with cleaner hands.
- `[OPEN Q-07]` The endings: how many, and whether Adrian can end up ruling Gravenholm himself.

---

## 7. Narrative themes

1. **Revenge against justice.** Killing the guilty is not the same as stopping the harm.
2. **Systems outlive people.** Power structures replace their members; changing a system means changing
   its rules, money and incentives.
3. **Becoming the monster, or becoming the ruler.** Every tool Adrian uses (feeding, turning,
   blackmail, violence, deception) is one the families use. The question is whether intent and restraint
   make a difference, or whether he is simply becoming a more sophisticated version of the rulers he is
   replacing. The brutal path makes him a monster; the clever path may make him a better-disguised one.
4. **Consent and ownership of people.** The families treat humans as property and turn them by force.
   Adrian turns no one without informed consent (Q-10). That line is fixed, so the test of whether he is
   different moves to everything else: how he treats recruits, donors, captives and the people he
   persuades.
5. **Complicity.** Humans collaborate with the families for money and safety. Not every human is
   innocent, and not every vampire is guilty.
6. **Family, lost and built.** Adrian lost the one family he had. His faction becomes a new one, and he
   can fail it the way he feels he failed Clara.
7. **Past and future** (owner's direction; wording `[PROPOSED]`). Clara is Adrian's human past and the
   family he lost. Seraphina is a possible future: a relationship he has to build. Being loved by
   someone who disagrees with him is a check on his power, never absolution. The romance cures neither
   his grief nor his ruthlessness, and losing her is a measure of what he has become.
8. **No clean method** `[PROPOSED]`. Violence harms people in plain sight. Manipulation harms them out of
   sight: the framed family takes revenge on humans, the purge Adrian provoked kills servants, and the
   blackmailed lieutenant takes it out on the people beneath them. The game never offers a method without
   a victim; it only changes who the victims are and whether Adrian has to watch.

---

## 8. Character-writing guidelines

- **Everyone wants something specific.** Every named character has a concrete want, a fear and a line
  they will not cross. Write them down in the character's data file before writing dialogue.
- **Villains have reasons.** Family vampires should be able to justify themselves in a way a player
  could almost accept. Cruelty for its own sake is reserved for a few characters, and the story should
  treat it as a flaw even inside their own family.
- **Allies disagree.** Recruits argue with Adrian and with each other. Loyalty is earned by decisions,
  not by gifts.
- **Show, then tell.** Players discover corruption through evidence and scenes before characters
  explain it.
- **Choices have visible results.** If a choice matters, something in the world or in a later
  conversation must show it. Do not offer choices that change nothing without a reason.
- **Sarcasm is seasoning.** Adrian's humour gets less frequent as the stakes rise, and its return near
  the end means something.
- **Keep lines short.** This is a top-down game with dialogue boxes: aim for under about 140 characters
  per line and 2–3 lines per beat before giving the player a choice or a break.
- **Clara is present without being overused** (see §5 rules).
- **No VtM vocabulary** (see §2 guardrails).
- **Seraphina** has her own rules (§5A): an equal who disagrees, never a damsel, never a second Clara,
  never a cure for grief or an excuse for ruthlessness.
- **Characters notice methods.** Important characters respond to *how* Adrian works, not just to
  results. A recruit who values honesty can be lost to a bloodless campaign of lies. Write reactions to
  manipulation as seriously as reactions to violence.
- **Families have reasons to strike back.** A family event is a character beat, not a random event.
  Write it in that family's voice and style (§3, "When threatened").
- **The Clara echo.** When Adrian takes a captive, someone notices the parallel with what was done to
  Clara: a recruit, Seraphina, or Adrian himself. Do it plainly the first time, and leave only a smaller
  echo afterwards. Never lecture.
- **Civilian Harm has faces.** When harm to innocents rises, show it through specific people (a witness,
  a widow, a frightened informant) and through what rival families say about it, not through numbers.
- **Intelligence reads like intelligence.** Assessments of the families are short, voiced and specific to
  their source: a frightened informant hedges, a double agent is precise and cold. Vague intelligence is
  imprecise but never false. (GDD §12.4.8.)
- **Seraphina's boundaries are character, not rules.** She argues, withdraws and warns before anything
  breaks. A hard-line crossing is an authored scene, never a silent stat change.
- **Quests and dialogue are built around player agency** (owner requirement, 2026-11-01;
  [GDD §8A](GAME_DESIGN_DOCUMENT.md#8a-player-driven-dialogue-and-branching-quests)). Design every
  main-story quest in the quest-design template, and its important conversations in the dialogue
  template ([templates/](templates/)), before writing lines. Responses are different readings of Adrian
  (§4), never a different person.

---

## 9. Glossary (proposed working terms)

| Term | Meaning | Status |
|---|---|---|
| The Compact | The truce between the four families | `[PROPOSED]` |
| Sire | The vampire who turned someone | `[PROPOSED]` plain English |
| The hunger | A vampire's need for blood | `[PROPOSED]` plain English, not a mechanic name |
| Turning | Making a human into a vampire | `[PROPOSED]` plain English |
| Fifth faction | Adrian's group, until it is named (Q-11) | `[ESTABLISHED]` as a concept |

---

## 10. Established story facts (canonical list)

Cite these by number in reviews and design discussions.

| ID | Fact |
|---|---|
| F-01 | Gravenholm is a fictional gothic European town. |
| F-02 | Four ancient vampire families secretly govern it: Veyr (aristocracy, wealth, politics), Draven (military, enforcement, violence), Morvane (occult, blood rituals, research), Sable (underground economy, crime, intelligence). |
| F-03 | The families exploit humans through institutions, crime, experiments and captivity, and treat them as disposable. |
| F-04 | The families compete and have internal conflicts, but all benefit from the establishment. |
| F-05 | The system replaces vampires who die. |
| F-06 | Not every vampire is evil; some protect humans, oppose the establishment, or become allies. |
| F-07 | Adrian Vale, 27, former investigative journalist; intelligent, observant, ambitious, determined, occasionally sarcastic. |
| F-08 | Adrian raised his younger sister Clara after their parents died. They live in Gravenholm. |
| F-09 | Adrian discovered vampires holding humans captive as entertainment and food, was caught, mortally wounded, and turned by a mysterious individual. |
| F-10 | Clara investigated his disappearance, got too close to the vampire underworld, and was abducted and killed by vampires. |
| F-11 | Clara's death is the emotional foundation of Adrian's hatred; she stays relevant throughout; her death has lasting consequences. |
| F-12 | Adrian starts out seeking revenge, then aims to destroy the establishment and build something different. |
| F-13 | Adrian is not a chosen one and is not instantly powerful. |
| F-14 | Adrian founds an independent fifth faction and never joins any of the four families. |
| F-15 | The faction recruits people, including turning suitable humans; turning is a meaningful decision. |
| F-16 | The conflict escalates as the faction grows and ends in a final war shaped by the player's decisions. |
| F-17 | The identity of Adrian's sire is undecided. |
| F-18 | Adrian has one meaningful love interest. The romance is part of the main story, develops gradually, can involve tension or separation, and shapes her role in the final act (requirements R-1 to R-10, §5A). |
| F-19 | The love interest is **Seraphina** (working name, provisional): a female vampire who escaped one of the four families decades ago and has survived since by staying politically neutral, keeping her relationships few, and avoiding attention. |
| F-20 | Seraphina at first thinks Adrian's ambitions are naive and that overthrowing the families is unrealistic. Her arc is from survival to independently choosing something worth fighting for. |
| F-21 | Seraphina is an independent ally, never a member or subordinate of Adrian's faction. Her part in the final war comes from her own decisions and her relationship with Adrian. |
| F-22 | The romance is central to Adrian's intended story; the player decides how it turns out. Strain, reconciliation and separation are all possible. |
| F-23 | Seraphina cannot die, including in the final war; her survival is guaranteed. Failures can cost her injury, contacts, withdrawal or departure from Gravenholm, and separation stays possible. |
| F-24 | Seraphina is not responsible for Clara's death. |
| F-25 | Intimacy fades to black; the romance is emotionally mature, not explicit. |
| F-26 | Seraphina is not Clara's replacement or another version of her, and the romance neither cures Adrian's grief nor redeems his ruthless decisions. |
| F-27 | Adrian dismantles the families through both political manipulation and aggressive operations; the player chooses the methods. |
| F-28 | Manipulation and violence both have moral and interpersonal consequences. Seraphina and other important characters react to Adrian's methods. |
| F-29 | The four families act independently: they investigate threats, retaliate, negotiate alliances, have internal disputes, and react to Adrian's growing influence. |
| F-30 | The story explores whether Adrian is dismantling an oppressive system or becoming a more sophisticated version of its rulers. |
| F-31 | The final war reflects how weak the families have become, the alliances made, the characters recruited, and the consequences of earlier operations. |
| F-32 | Adrian's reputation emerges from how he behaves; it is never a class the player chooses. Several reputations can coexist, and they are shown only qualitatively. |
| F-33 | Seraphina is not Adrian's sire. The sire is a separate character whose identity, motives and history are unresolved. |
| F-34 | Assassination disrupts a family according to rank (ordinary members briefly, lieutenants for longer, a head through a succession crisis). Families always replace their dead, sometimes with less competent, more aggressive or politically vulnerable replacements. Assassination never erases a family. |
| F-35 | Kidnapping targets enemy vampires, knowing human collaborators, and captives of rival families (as rescue). Innocent humans are never routine targets. The story acknowledges the parallel with Clara. |
| F-36 | Each family has two key figures: Veyr, a political successor and a council strategist; Draven, a military commander and a ruthless enforcer; Morvane, an occult researcher and an intelligence master; Sable, an economic operator and an internal dissident. Their identities and names are undecided. |
| F-37 | No family is eliminated before the finale. Families can suffer overthrow, civil war, lost territory, military fragmentation, isolation and temporary paralysis, and all four stay central to the story. |
| F-38 | Seraphina's hard lines: no turning humans without consent; no deliberately targeting innocents; no treating recruits as disposable; no treating her as a political tool or subordinate. She tolerates deception, blackmail, assassinating dangerous enemies and military operations against hostile forces. She judges who gets hurt, who gets exploited, and whether Adrian is becoming the kind of ruler he opposed. Disagreement causes tension, not automatic termination. |
| F-39 | Harm to innocent humans (Civilian Harm) is tracked internally and drives narrative consequences, in proportion to severity, intent and circumstances. Accidental harm is always distinct from deliberately targeting innocents. |
| F-40 | Combat is mandatory but not dominant: every major act has at least one meaningful combat encounter, and the final war includes playable combat. |
| F-41 | Turning a human requires informed consent. Adrian cannot turn anyone against their will; recruitment means convincing suitable people and letting them make an informed decision. |
| F-42 | Crossing one of Seraphina's hard lines causes a serious rupture. Reconciliation is possible but needs meaningful acknowledgement and action, never just an apology. Repeating the same serious violation can end the relationship permanently. Severity, context and consequences decide; there is no strike count. |
| F-43 | There is no player-facing morality score, alignment meter or morality dashboard. Reputation, Civilian Harm, recruit loyalty and relationship state stay internal and reach the player through narrative feedback, dialogue, NPC behaviour, rumours and reports. |
| F-44 | Seraphina's relationship with Adrian always develops into a romance during Act III; she cannot be skipped as an optional companion. The player shapes its development and outcome, and a happy ending is not guaranteed. |
| F-45 | Blood & Sovereignty is a gothic dark-fantasy action-adventure RPG with a central romance narrative (layers: Action, Adventure, Fantasy, Romance, Political intrigue). Its political conflict is experienced through Adrian's perspective; it is not primarily a strategy or management game. |
| F-46 | The player never sees numerical family attributes or relationship scores. They learn the families' state through qualitative intelligence from Adrian's perspective, more precise the better his intelligence is. The numbers exist only inside the simulation. |
| F-47 | The game is set in the 1890s. Gravenholm is a fictional northern European port city with period-inspired gothic architecture, not a strict historical reconstruction (Q-05, Q-26) |

---

## 11. Unresolved story mysteries

These are the story-side open questions. The full list, including design and production questions, is in
[GAME_DESIGN_DOCUMENT.md §17](GAME_DESIGN_DOCUMENT.md#17-open-questions).

| ID | Question | Blocks |
|---|---|---|
| Q-01 | Who turned Adrian, and why? (A separate character from Seraphina; profile proposal below) | Act II–III writing |
| Q-02 | What happens between Adrian's turning and Clara's death; is she playable-alive? | Prologue writing |
| Q-03 | Who killed Clara; when and how does Adrian learn it? | Act II writing |
| Q-04 | Is Clara's death permanent? (Recommendation: yes.) | All story writing (needed before story content, M12 at the latest); not the M3 art test |
| Q-06 | Why "former" journalist? | Prologue |
| Q-07 | Endings | Finale |
| Q-08 | What humans know; do human hunters exist? | World-building, factions |
| Q-09 | Vampire rules | Combat, feeding, recruitment |
| Q-12 | Name and form of the families' arrangement | Dialogue |
| Q-13 | Clara's age and occupation | Prologue |
| Q-14 | Family leaders | Act I onward |
| Q-30 | Seraphina's final name (working name is provisional until the wider cast is settled) | Act II writing |
| Q-32 | Is Seraphina connected to Clara? (a direction is documented in §5A; she is not responsible for Clara's death) | Act II writing |
| Q-37 | The game's overall content rating | Vertical slice |
| Q-38 | Which family Seraphina escaped, her role there, and why and how she left | Act II writing |
| Q-39 | Seraphina's sire, and how long she has been a vampire | Act II writing |
| Q-40 | What Seraphina's personal quest is about | Act II writing |
| Q-50 | The eight key figures' identities, names and personalities (Sable's economic operator first) | Vertical slice for the economic operator; Acts I–III for the others |

Decided on 2026-11-01 and moved to §5A: Q-28, Q-29, Q-31, Q-33, Q-34 (intimacy only) and Q-35. Also
decided that day: Q-41 to Q-48 (see §2, §3, §5A, §6 and GDD §12.0), Q-10 (§6), Q-49 and Q-36 (§5A),
and Q-17 (F-43; GDD §12.7), Q-05 and Q-26 (§1, F-47).

### Adrian's sire (Q-01)
`[ESTABLISHED]` (2026-11-01)
- The vampire who turned Adrian is **a separate character from Seraphina**.
- Their identity, motives and history are **unresolved**.

`[PROPOSED]` **Profile direction** (requested by the owner; not canon):
- **An older vampire, morally complicated, with a long history involving all four families.**
  - **Working concept: one of the people who helped build the system.** Perhaps a negotiator of the
    truce between the families (the Compact, §2) generations ago, who later broke with it, or was
    pushed out of it.
  - They know how every family really works, because they helped design the arrangement Adrian is
    trying to tear down.
- **Morally complicated, not a mentor.**
  - They turned Adrian **without his consent**, which is the same violation the families commit.
  - Whatever their reason, the act is not clean. Adrian is entitled to hate them for it.
  - Some of their history involves the families' worst practices, and they did nothing about it, or
    profited from it, for a long time.
- **Why this fits the story.** They are a living answer to the central question (§6): a vampire who
  helped build a system of control, then turned against it, possibly too late, and possibly for selfish
  reasons. Adrian sees in them one version of what he could become, especially if his Architect
  reputation grows.
- **Keep them distinct from Seraphina:**
  - The sire **acts and manipulates**; Seraphina **hid and survived**.
  - The sire was **inside the system's design**; Seraphina **escaped one family**.
  - The sire wants something *from* Adrian; Seraphina wants something *for herself*.

Possible motives, all open:

| Motive | What it adds | Risk |
|---|---|---|
| **A weapon.** They turned Adrian to aim him at the families, the way they once aimed the families at each other | Adrian discovers he was used; the question of whether his war is even his own | Undermines Adrian's agency if it is revealed too early or too completely |
| **Atonement.** They regret what they built, saw in Adrian someone who exposed it, and saved him on impulse | A morally grey figure Adrian can forgive or condemn | Can drift into a redemptive mentor cliché; keep the non-consent central |
| **An experiment or a wager.** They want to prove, to themselves or a rival, that the system can be broken from outside | Ties into Morvane-style research, or an old rivalry with one family's head | Colder; needs a personal angle to land emotionally |

Open details to settle with Q-01:
- Whether the sire knew about Clara. If they did, the reveal hits much harder.
- When Adrian learns who they are (the proposal is late Act II or Act III).
- Their role in the final war: an ally, a rival claimant to Gravenholm, or absent.
- Whether they are connected to Seraphina's own sire (Q-39). The recommendation is no, or only
  deliberately; an accidental link would blur the two stories.

---

## 12. Change log

| Date | Change | By |
|---|---|---|
| 2026-11-01 | First version from the Milestone 1 brief. All non-brief content tagged `[PROPOSED]`. | Claude (draft for owner review) |
| 2026-11-01 | Q-57 and Q-58 decided: hard line 2 wording clarified in Seraphina's hard lines (threats, leverage, harm). | Owner decision, recorded by Claude |
| 2026-11-01 | Owner requirement (player-driven dialogue and branching quests) recorded in GDD §8A. §8 gains a pointer to the quest and dialogue templates. No story canon changed. | Owner requirement, recorded by Claude |
| 2026-11-01 | Added §5A: the love interest requirement (R-1 to R-10, F-18, F-19) as established; character, gender, name, Clara-link and death options as proposals; Q-28 to Q-35. | Claude (draft for owner review) |
| 2026-11-01 | Q-51 decided: no numerical family attributes or relationship scores for the player; qualitative intelligence through Adrian's perspective. §0A and §8 updated; F-46 added. | Owner decision, recorded by Claude |
| 2026-11-01 | Genre and creative identity established: added §0A (identity, one-sentence description, what each genre layer means for the writing) and F-45. | Owner decision, recorded by Claude |
| 2026-11-01 | Owner decisions on Q-17 (no player-facing morality meter; consequences only through narrative feedback) and Q-36 (the romance always begins during Act III; Seraphina cannot be skipped; no guaranteed happy ending). §5A decision table, §11 and F-43 and F-44 updated. | Owner decisions, recorded by Claude |
| 2026-11-01 | Owner decisions on Q-10 (informed consent required for turning) and Q-49 (hard-line rupture and reconciliation, no strike counting); Seraphina's concerns and the accidental/deliberate distinction confirmed; Q-50 kept open, with Sable's economic operator developed first. §3, §5A, §6, theme 4, F-38, F-39 updated; F-41 and F-42 added. | Owner decisions, recorded by Claude |
| 2026-11-01 | Owner decisions on Q-41 to Q-48: assassination tiers, kidnapping limits, key-figure archetypes, no family eliminated before the finale, Seraphina's hard lines, Civilian Harm. Seraphina is not the sire and cannot die. The sire proposal is rewritten as a separate, older, morally complicated vampire. F-33 to F-40 added; Q-49 and Q-50 opened. | Owner decisions, recorded by Claude |
| 2026-11-01 | Owner direction: both political manipulation and aggressive operations. Added to §6, themes 3 and 8, the families' "When threatened" styles, Seraphina's reactions to methods, F-27 to F-32, Q-41, Q-42 and Q-45 to Q-48. | Owner direction, recorded by Claude |
| 2026-11-01 | Owner decisions on Q-28 to Q-35: Seraphina (working name), female independent vampire survivor, independent ally, no scripted death, fade to black, not responsible for Clara's death; romance central, outcome decided by the player. Clara/Seraphina role contrast added. F-19 to F-26 added; Q-32 stays open; Q-36 to Q-40 opened. | Owner decisions, recorded by Claude |
| 2026-11-01 | Q-26 proposal added to §1: a fictional northern European port city (pending owner approval, with Q-05's 1890s proposal) | Claude, from owner direction |
| 2026-11-01 | Q-05 and Q-26 decided: the 1890s; a fictional northern European port city with period-inspired gothic architecture. Moved to Established in §1; added F-47; removed from §11 | Claude, from owner decision |
