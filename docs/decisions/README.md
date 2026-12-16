# Decision register

Authority: index of decisions. It routes to the authorities and never outranks them: the question texts and decisions
of Q-01 to Q-62 live in [GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions), story canon in the
[Narrative Bible](../NARRATIVE_BIBLE.md), and the owner's own words in [owner briefs](../owner-briefs/README.md). If
this register disagrees with its source, the source wins and the register gets fixed. Status: current.
Last reviewed: 2026-11-11.

Every Q-id and every significant decision without one (ADR-NNNN) has one row here. New decisions follow
[TEMPLATE.md](TEMPLATE.md) and [GOVERNANCE.md](../governance/GOVERNANCE.md).

## How to read it

**Status** (fixed vocabulary, [AUTHORITY.md](../governance/AUTHORITY.md)):
- **Accepted:** decided and in force.
- **Open:** a Q-id with no decision yet; its proposal, if any, is `[PROPOSED]` and not canon. "Open (partly decided)"
  means one part is decided and the rest is open; the Notes column says which.
- **Proposed:** an ADR not yet decided.
- **Superseded:** replaced; the row links its replacement. The original text stays where it was written.
- **Rejected**, **Deferred:** none so far.

An amendment that keeps a decision in force is shown in "Amends / superseded by", and the status stays Accepted.

**Provenance** (how the decision was made):
- **Owner instructed:** the owner's own words state the decision.
- **Owner approved:** the owner approved, or chose, an option or proposal that Claude prepared (or that a ChatGPT
  review prepared and the owner relayed).
- **Claude proposed:** written by Claude; no owner decision recorded.
- **Claude decided (delegated):** decided by Claude within delegated authority ([ADR-0003](ADR-0003-collaboration-and-autonomy-workflow.md)
  or an explicit delegation), and recorded.

Where two apply they are given in order, for example "Claude decided (delegated); Owner approved".

**Dates** are the dates the project documents record. An owner-brief id carries the **UTC** date of receipt, so a
brief received early in the UTC day can carry the next day's date. For example
[OB-2026-11-02-chatgpt-has-reviewed-…](../owner-briefs/OB-2026-11-02-chatgpt-has-reviewed-the-dialogue-and-branching-documentatio.md),
received at 03:23 UTC, records decisions the GDD dates 2026-11-01. Where no date is recorded the cell says "not
stated".

**Sources.** "GDD §17" means the row for that id in the [resolved](../GAME_DESIGN_DOCUMENT.md#resolved-questions),
[story](../GAME_DESIGN_DOCUMENT.md#story), [design](../GAME_DESIGN_DOCUMENT.md#design) or
[production](../GAME_DESIGN_DOCUMENT.md#production) table. Owner briefs are cited as `OB-<date>-<slug>`, shortened
with "…"; the full ids are in the [owner-brief index](../owner-briefs/README.md). Where the owner's brief for a decision
is not in the archive (it came through another channel), the row says so and cites the project record instead.

## Citing ids (collisions)

Ids are never renumbered. Several plan-local series reuse the same letters, so **always cite a plan-local id with
its home**:

| Id as written | Means, depending on the home | Cite as |
|---|---|---|
| R-1 to R-10 | the owner's romance requirements (NB §5A) | "NB R-3" or "romance R-3" |
| R1 to R20 | the owner's M14 observations (M14 plan; GDD §18) | "M14 R3" |
| D1 to D14 | M4, M5 and M6 plan decisions (three separate series) | "M5 plan D2" |
| D1 to D11 | the slice quest note's lead decisions | "slice note D11" |
| D3, D8, D9, D11 to D14 | M3 plan decisions (D11 = the `ai-pixel-map` method) | "M3 plan D11" |
| E1, E1a, E1b, E2 | M3 art experiments | "M3 E1a" |
| E1 to E13 | M10 plan decisions; separately, M14 plan items | "M10 plan E5", "M14 plan E1" |
| F-01 to F-53 | Narrative Bible established facts | "NB F-52" (always with the hyphen) |
| F1 to F10 | M11 plan decisions; separately, M14 plan §4B items (F6 exists in both) | "M11 plan F6", "M14 §4B F6" |
| G1 to G7 / G1 to G12 | M12 plan decisions / M14 plan §4C items | "M12 plan G1", "M14 §4C G3" |
| H1 to H10 | M13 plan decisions / M14 plan §4D items | "M13 plan H10", "M14 §4D H2" |
| T1 to T5 | GDD mission templates; "M3-T1" is an M3 art step | "template T5", "M3-T1" |
| B-1 to B-10, RS-1 to RS-6 | dialogue requirements; romance scenes (GDD) | unique; "B-4" is enough |
| Agent letters (A, C, H, N, W …) | build agents inside a plan, not decisions | "M14 agent H" |

Global ids never collide: Q-01 to Q-62, ADR-NNNN, REQ-&lt;AREA&gt;-NN, ISS-NNN and OB-&lt;date&gt;-&lt;slug&gt;.

## Counts (2026-11-11)

| Status | Q-ids | Ids |
|---|---|---|
| Accepted | 43 | Q-04, 05, 09, 10, 15–22, 24–29, 31, 33–37, 41–49, 51, 53–61 |
| Open (partly decided) | 2 | Q-23, Q-50 |
| Open | 16 | Q-01–03, 06–08, 11–14, 30, 32, 38–40, 52 |
| Superseded (moot) | 1 | Q-62 |
| **Total** | **62** | |

Three accepted Q-ids carry amendments: Q-19 and Q-24 by owner instruction, and Q-20 by an M14 implementation of owner instructions. Q-22 had two
revisions superseded the same day. ADRs: 23, of which 22 Accepted and 1 Superseded.

## Q-ids

| Id | Title | Status | Provenance | Date | Source | Amends / superseded by | Notes |
|---|---|---|---|---|---|---|---|
| Q-01 | Who turned Adrian, and why? | Open | Claude proposed (profile); constraint Owner instructed | constraint 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story); NB §11; OB-2026-11-01-we-have-reviewed-…-q-41-thr | – | Settled constraint: the sire is not Seraphina (NB F-33). "Needed by" differs between GDD and NB (issue register) |
| Q-02 | Timeline from turning to Clara's death; is she seen alive? | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | No prologue in the slice (owner, 2026-11-04, OB-2026-11-04-all-five-decisions); the GDD's "needed by M13" is tagged stale |
| Q-03 | Who killed Clara; how Adrian learns it | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-04 | Is Clara's death permanent? | Accepted | Owner approved (option A) | 2026-11-04 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-04-all-five-decisions](../owner-briefs/OB-2026-11-04-all-five-decisions.md) | – | NB F-53. Removed from the M3 blockers on 2026-11-01. GDD §7's `[OPEN … Q-04]` marked superseded on 2026-11-11 |
| Q-05 | Era | Accepted | Owner approved | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-the-following-remaining-m3-…](../owner-briefs/OB-2026-11-01-the-following-remaining-m3-decisions-are-approved.md); [OB-2026-11-01-we-have-now-approved-…](../owner-briefs/OB-2026-11-01-we-have-now-approved-the-final-m3-planning-decisions.md) | – | The 1890s. NB F-47 |
| Q-06 | Why "former" journalist? | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-07 | Endings | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-08 | What humans know; human hunters? | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-09 | Vampire rules | Accepted | Owner approved (option B) | 2026-11-02 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-q-09-q-16-q-18-q-21-…](../owner-briefs/OB-2026-11-02-q-09-q-16-q-18-q-21-decisions-m9-authorization.md); decision brief `.claude/plans/q09-vampire-rules-decision-brief.md` | – | Four rules canon (NB F-48 to F-51) with the failed-turning outcome; death, ageing and folklore stay proposed. The same day's "keep Q-09 open" ([OB-2026-11-02-m8-acceptance-decision](../owner-briefs/OB-2026-11-02-m8-acceptance-decision.md)) was overtaken by the decision |
| Q-10 | Is turning consent-only? | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-the-latest-documentation-update-…](../owner-briefs/OB-2026-11-01-the-latest-documentation-update-looks-good-i-want-to-resolve.md) | – | NB F-41. Enforced by [ADR-0010](ADR-0010-consent-only-through-recruitment-flow.md) |
| Q-11 | Player faction's name and symbol | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | Added to NB §11 on 2026-11-11 (it was missing) |
| Q-12 | Name of the families' truce | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | Working name "the Compact" |
| Q-13 | Clara's age and occupation | Open | – (no proposal) | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-14 | Family leaders | Open | – (no proposal) | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-15 | Romance options | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-one-additional-core-narrative-…](../owner-briefs/OB-2026-11-01-one-additional-core-narrative-requirement-adrian-must-have-a.md) | – | One meaningful love interest; requirements NB R-1 to R-10. Follow-ups Q-28 to Q-36 |
| Q-16 | Can recruits die outside the finale? (deaths half) | Accepted | Owner approved | 2026-11-02 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-q-09-q-16-q-18-q-21-…](../owner-briefs/OB-2026-11-02-q-09-q-16-q-18-q-21-decisions-m9-authorization.md) | Betrayal half split into Q-60 | Only story-flagged missions and the finale. No NB F-row; pointer added to NB §10 on 2026-11-11 |
| Q-17 | Visible morality meter? | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-confirm-and-resolve-the-following](../owner-briefs/OB-2026-11-01-confirm-and-resolve-the-following.md) | – | No. NB F-43 |
| Q-18 | Calendar or time limit? | Accepted | Owner approved | 2026-11-02 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-q-09-q-16-q-18-q-21-…](../owner-briefs/OB-2026-11-02-q-09-q-16-q-18-q-21-decisions-m9-authorization.md) | – | No calendar; night count only |
| Q-19 | Stealth depth | Accepted | Owner approved (the §8.4 proposal) | 2026-11-02 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions), GDD §8.4, GDD §18 (2026-11-02). The owner's brief for this decision is not in the archive | **Amended 2026-11-08 by owner instruction:** [M14 addendum 3 §6](../owner-briefs/OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na.md): guards notice missing partners, bodies and suspicious sounds; four states (unaware, suspicious, investigating, alerted) | Original kept in GDD §8.4 and §17 with amendment notes (2026-11-11). Light stealth, no light/shadow visibility and no player body hiding are unchanged |
| Q-20 | Inventory scope | Accepted | Claude decided (delegated); Owner approved (confirmed) | 2026-11-02 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); delegation [OB-2026-11-02-m6-acceptance-…](../owner-briefs/OB-2026-11-02-m6-acceptance-and-m7-handoff-quest-system.md); confirmation [OB-2026-11-02-m7-acceptance-…](../owner-briefs/OB-2026-11-02-m7-acceptance-and-m8-handoff-combat-system.md) | **Amended 2026-11-07/08:** the owner's M14 brief items 12–13 ([OB-2026-11-08-m14-owner-feedback-…](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md)) and addendum 3 §3 asked for re-readable documents and a pocket; M14 holds read documents as a third item kind, `DOCUMENT` | The owner's words don't name the item kind; `DOCUMENT` is the M14 implementation. Still no quantities, loot, crafting, equipment or consumables. Amendment notes in GDD §17 (2026-11-11) |
| Q-21 | Fail-forward missions? | Accepted | Owner approved | 2026-11-02 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-q-09-q-16-q-18-q-21-…](../owner-briefs/OB-2026-11-02-q-09-q-16-q-18-q-21-decisions-m9-authorization.md) | – | Authored consequences; no hidden random failure. Basis of [ADR-0014](ADR-0014-politics-at-dawn-deterministic.md) |
| Q-22 | Art source and AI-art policy | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions), GDD §18 (three rows); [OB-2026-11-01-d3-is-now-decided-…](../owner-briefs/OB-2026-11-01-d3-is-now-decided-update-the-m3-plan-and-related-documentati.md); [OB-2026-11-01-important-change-…](../owner-briefs/OB-2026-11-01-important-change-to-the-m3-art-production-strategy-i-do-not-.md); [OB-2026-11-01-we-are-reconsidering-…](../owner-briefs/OB-2026-11-01-we-are-reconsidering-the-project-s-ai-art-policy.md); [OB-2026-11-01-review-the-latest-m3-…](../owner-briefs/OB-2026-11-01-review-the-latest-m3-documentation-changes-before-m3-starts-.md) | Revision 1 (hybrid pipeline) and revision 2 ($0, free assets only) **Superseded the same day** by revision 3 ($0 AI-assisted pipeline) | Per-asset approval, provenance ledger, Steam disclosure. Method: [ADR-0007](ADR-0007-ai-pixel-map-art-method.md). Marketing use: Q-52 |
| Q-23 | Release date and commercial decision | Open (partly decided) | Owner instructed (decided part) | 2026-11-01 (part) | [GDD §17](../GAME_DESIGN_DOCUMENT.md#production); [OB-2026-11-01-important-change-…](../owner-briefs/OB-2026-11-01-important-change-to-the-m3-art-production-strategy-i-do-not-.md) | – | Decided: solo, $0, commercial Steam release kept possible. Open: the date and a firm decision. Its "needed by" (before M13) is stale |
| Q-24 | Audio direction | Accepted | Owner approved | 2026-11-03 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-04-owner-decisions-q-24-q-25-…](../owner-briefs/OB-2026-11-04-owner-decisions-q-24-q-25-and-m12-authorization.md) (01:32 UTC) | **Amended 2026-11-07:** no ticking clock in the HQ (owner's M14 brief item 6); the cozy direction (GDD §1A.3a) narrows "clocks" | Restrained gothic chamber music; CC0, CC-BY, OGA-BY sources; no AI audio without a separate decision |
| Q-25 | Voice acting? | Accepted | Owner approved | 2026-11-03 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-04-owner-decisions-q-24-q-25-…](../owner-briefs/OB-2026-11-04-owner-decisions-q-24-q-25-and-m12-authorization.md) | – | No dialogue voice; vocalisations as sound effects; no AI voices |
| Q-26 | Regional flavour | Accepted | Owner approved | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); same briefs as Q-05 | – | Fictional northern European port city. NB F-47 |
| Q-27 | Controller support at launch? | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-begin-m4-…](../owner-briefs/OB-2026-11-02-begin-m4-player-movement-and-world-foundation.md) (03:33 UTC) | – | Keyboard and gamepad from M4; named actions only |
| Q-28 | Who is the love interest? | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-i-ve-reviewed-the-romance-…](../owner-briefs/OB-2026-11-01-i-ve-reviewed-the-romance-design-and-want-to-settle-several-.md) | – | Independent vampire survivor (NB §5A) |
| Q-29 | Her gender | Accepted | Owner instructed | 2026-11-01 | as Q-28 | – | Female |
| Q-30 | Her name | Open | Owner instructed (working name) | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story); as Q-28 | – | "Seraphina" is the working name, provisional until the wider cast is settled |
| Q-31 | Authored or optional romance? | Accepted | Owner instructed | 2026-11-01 | as Q-28 | – | Central; the player decides the outcome. NB F-22 |
| Q-32 | Is Seraphina connected to Clara? | Open | Owner instructed (constraint and direction) | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story); as Q-28 | – | Settled: she is not responsible for Clara's death (NB F-24) |
| Q-33 | Can Seraphina die? | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); as Q-28; [OB-2026-11-01-we-have-reviewed-…-q-41-thr](../owner-briefs/OB-2026-11-01-we-have-reviewed-the-outstanding-creative-questions-q-41-thr.md) | – | No; survival guaranteed (the second brief strengthened "survival is the default"). NB F-23 |
| Q-34 | How intimacy is shown | Accepted | Owner instructed | 2026-11-01 | as Q-28 | Content rating split out to Q-37 | Fade to black. NB F-25. NB's "rating still open" marked superseded on 2026-11-11 |
| Q-35 | Faction member or independent ally? | Accepted | Owner instructed | 2026-11-01 | as Q-28 | – | Independent ally. NB F-21 |
| Q-36 | Does the romance always begin? | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-confirm-and-resolve-the-following](../owner-briefs/OB-2026-11-01-confirm-and-resolve-the-following.md) | – | Yes, during Act III; not skippable. NB F-44 |
| Q-37 | Content rating | Accepted | Owner approved (option A) | 2026-11-04 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-04-all-five-decisions](../owner-briefs/OB-2026-11-04-all-five-decisions.md) | – | Mature but restrained. No NB F-row; pointer added to NB §10 on 2026-11-11 |
| Q-38 | Which family Seraphina escaped | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-39 | Seraphina's sire and age | Open | – (no proposal) | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-40 | Seraphina's personal quest | Open | Claude proposed | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story) | – | – |
| Q-41 | Assassination and F-05 | Accepted | Owner approved (with refinement) | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-we-have-reviewed-…-q-41-thr](../owner-briefs/OB-2026-11-01-we-have-reviewed-the-outstanding-creative-questions-q-41-thr.md) | – | NB F-34 |
| Q-42 | Kidnapping | Accepted | Owner approved (with restrictions) | 2026-11-01 | as Q-41 | – | NB F-35 |
| Q-43 | Reputation presentation | Accepted | Owner instructed | 2026-11-01 | as Q-41; interpretation confirmed in [OB-2026-11-01-the-latest-documentation-update-…](../owner-briefs/OB-2026-11-01-the-latest-documentation-update-looks-good-i-want-to-resolve.md) | – | Internal, qualitative. NB F-32 |
| Q-44 | Mandatory combat | Accepted | Owner instructed | 2026-11-01 | as Q-41 | – | About 25–35% of play. NB F-40 |
| Q-45 | Key figures | Accepted | Owner approved | 2026-11-01 | as Q-41 | – | Two per family; archetypes set; identities in Q-50. NB F-36 |
| Q-46 | Family collapse before the finale | Accepted | Owner instructed | 2026-11-01 | as Q-41 | – | NB F-37 |
| Q-47 | Seraphina's hard lines | Accepted | Owner instructed | 2026-11-01 | as Q-41 | – | NB F-38 |
| Q-48 | Civilian Harm | Accepted | Owner approved | 2026-11-01 | as Q-41; interpretation confirmed as Q-43 | – | NB F-39 |
| Q-49 | Hard-line crossing | Accepted | Owner instructed (revised the proposal) | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-the-latest-documentation-update-…](../owner-briefs/OB-2026-11-01-the-latest-documentation-update-looks-good-i-want-to-resolve.md) | – | NB F-42 |
| Q-50 | The eight key figures | Open (partly decided) | Owner approved (option A for Sable's operator) | 2026-11-04 (part) | [GDD §17](../GAME_DESIGN_DOCUMENT.md#story); [OB-2026-11-04-all-five-decisions](../owner-briefs/OB-2026-11-04-all-five-decisions.md); kept open in [OB-2026-11-01-the-latest-documentation-update-…](../owner-briefs/OB-2026-11-01-the-latest-documentation-update-looks-good-i-want-to-resolve.md) | – | Archetypes decided (Q-45). The Factor is drafted `[PROPOSED]` for the owner's M14 review; seven open |
| Q-51 | Family numbers on screen? | Accepted | Owner instructed | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-01-the-genre-and-creative-identity-update-…](../owner-briefs/OB-2026-11-01-the-genre-and-creative-identity-update-looks-good-i-approve-.md) | – | Never; qualitative intelligence by tier. NB F-46 |
| Q-52 | AI images in marketing | Open | – (no proposal) | – | [GDD §17](../GAME_DESIGN_DOCUMENT.md#production); kept open in [OB-2026-11-01-we-have-now-approved-…](../owner-briefs/OB-2026-11-01-we-have-now-approved-the-final-m3-planning-decisions.md) | – | Until decided: no |
| Q-53 | Dialogue condition and effect vocabulary | Accepted | Owner approved (with modifications; relayed ChatGPT review) | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-chatgpt-has-completed-the-dialogue-…](../owner-briefs/OB-2026-11-02-chatgpt-has-completed-the-dialogue-documentation-pre-commit-.md) (03:27 UTC) | – | Item parts deferred to Q-20 (built in M7); Seraphina conditions deferred to her state design; money and generic consent effects excluded; consent only through the recruitment flow ([ADR-0010](ADR-0010-consent-only-through-recruitment-flow.md)) |
| Q-54 | Do approaches have automatic effects? | Accepted | Owner approved (relayed ChatGPT review) | 2026-11-01 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-chatgpt-has-reviewed-…](../owner-briefs/OB-2026-11-02-chatgpt-has-reviewed-the-dialogue-and-branching-documentatio.md) (03:23 UTC) | – | No |
| Q-55 | NPC relationship storage | Accepted | Owner approved (with limitation; relayed ChatGPT review) | 2026-11-01 | as Q-54 | – | One qualitative attitude, named important NPCs only |
| Q-56 | Where optional content goes | Accepted | Owner approved (relayed ChatGPT review) | 2026-11-01 | as Q-54; main-story operations added in the Q-53 brief | – | Required operations are main story; side content after the main story (M18A) |
| Q-57 | Threatening an innocent | Accepted | Owner approved (with clarification; relayed ChatGPT review) | 2026-11-01 | as Q-54 | – | Strain, not Civilian Harm; leverage is Q-58 |
| Q-58 | Threats, leverage and Civilian Harm | Accepted | Owner instructed (relayed ChatGPT review) | 2026-11-01 | as Q-53 | – | Leverage via innocents is Civilian Harm without injury; crosses hard line 2 |
| Q-59 | Tag for feeding on a hostile human | Accepted | Owner approved (option A) | 2026-11-04 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-04-all-five-decisions](../owner-briefs/OB-2026-11-04-all-five-decisions.md) | – | None; `fed_on_innocent` stays. Kept open on 2026-11-02 ([OB-2026-11-02-m8-acceptance-decision](../owner-briefs/OB-2026-11-02-m8-acceptance-decision.md)). No NB F-row; pointer added to NB §10 |
| Q-60 | Recruit betrayal | Accepted | Owner approved (option A, return rule ii) | 2026-11-02 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-02-q-60-owner-decision-…](../owner-briefs/OB-2026-11-02-q-60-owner-decision-recruit-betrayal.md); decision brief `.claude/plans/q60-recruit-betrayal-decision-brief.md` | Splits from Q-16 | Defectors only. NB F-52 |
| Q-61 | What exposure measures | Accepted | Owner approved (option B) | 2026-11-03 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); [OB-2026-11-03-m11-consolidated-owner-decisions](../owner-briefs/OB-2026-11-03-m11-consolidated-owner-decisions.md) | – | Intelligence + exposure ≥ 6 traces (threshold `[PROPOSED]`); exposure 0–5 |
| Q-62 | "Blood Frenzy" against the terminology guardrail | Superseded (moot) | Claude proposed (raised by the M14 documentation pass; never decided) | moot since 2026-11-08 | [GDD §17](../GAME_DESIGN_DOCUMENT.md#design); NB §2 | Mooted by the owner's removal of Blood Frenzy ([ADR-0020](ADR-0020-three-abilities-all-free.md)) | Reopen only if the ability returns. Marked moot in place in GDD §17 and NB §2 (2026-11-11) |

## ADRs

| Id | Title | Status | Provenance | Date | Source | Amends / superseded by | Notes |
|---|---|---|---|---|---|---|---|
| [ADR-0001](ADR-0001-engine-language-renderer-test-framework.md) | Godot 4.7.2, GDScript, Forward+ and GdUnit4 | Accepted | Owner instructed (engine, language); Owner approved (version, renderer, test framework) | 2026-11-01 | OB-2026-11-01-project-blood-sovereignty; OB-2026-11-01-i-approve-forward-…; OB-2026-11-01-m2-is-officially-approved-…; TDD §2, §13 | – | – |
| [ADR-0002](ADR-0002-pixel-snapping-and-whole-pixel-camera.md) | Pixel snapping and the whole-pixel camera | Accepted | Owner approved | 2026-11-01 | OB-2026-11-01-m2-is-officially-approved-…; TDD §2.2, §13 | M4's visual validation deferred by [ADR-0006](ADR-0006-acceptance-on-automated-evidence.md) | – |
| [ADR-0003](ADR-0003-collaboration-and-autonomy-workflow.md) | Collaboration and autonomy workflow | Accepted | Owner instructed | 2026-11-01 | OB-2026-11-01-i-want-to-reduce-the-frequency-…; OB-2026-11-02-effective-immediately-… | Process detail extended by ADR-0011, ADR-0019, ADR-0022 | No commit without authorization |
| [ADR-0004](ADR-0004-lightweight-family-simulation.md) | The family simulation stays lightweight | Accepted | Owner instructed | 2026-11-01 | OB-2026-11-01-we-have-reviewed-…-q-41-thr ("Scope constraint"); GDD §12.8 | – | – |
| [ADR-0005](ADR-0005-components-over-managers.md) | Components, not combat or NPC manager autoloads | Accepted | Claude proposed; Claude decided (delegated) | 2026-11-01 (proposed); 2026-11-02 (built) | TDD §13 | – | No owner approval recorded |
| [ADR-0006](ADR-0006-acceptance-on-automated-evidence.md) | Milestones accepted on automated evidence; hands-on checks deferred | Accepted | Owner instructed | 2026-11-01 | OB-2026-11-02-m4-acceptance-decision (04:55 UTC) | Amended by the owner's hands-on M14 evaluation (ADR-0013) | – |
| [ADR-0007](ADR-0007-ai-pixel-map-art-method.md) | AI-authored pixel maps as the art method; release builds take only release-approved assets | Accepted | Owner approved | 2026-11-01 | OB-2026-11-02-chatgpt-has-completed-the-consolidated-m3-review; OB-2026-11-02-chatgpt-has-approved-the-m3-closure-…; AB §10–§11; TDD §13 | Supersedes the first M3 plan D11 wording ("placeholders only") | Refines Q-22 |
| [ADR-0008](ADR-0008-dialogue-manager-behind-story-bridge.md) | Dialogue Manager v4.1.0 behind the StoryBridge | Accepted | Claude decided (delegated) | 2026-11-02 | TDD §8.1, §13 | – | – |
| [ADR-0009](ADR-0009-save-architecture-and-migrations.md) | Save architecture: one SaveManager, atomic writes, versioned migrations | Accepted | Claude decided (delegated) | 2026-11-02 | TDD §6, §13 | – | Version 7 since 2026-11-08 (ADR-0021) |
| [ADR-0010](ADR-0010-consent-only-through-recruitment-flow.md) | Informed consent only through RecruitmentFlow | Accepted | Owner instructed (rule); Claude decided (delegated) (mechanism) | 2026-11-01 (rule); 2026-11-02 (mechanism) | Q-10, Q-53; TDD §13 (M10 E5) | – | – |
| [ADR-0011](ADR-0011-risk-based-testing.md) | Risk-based testing | Accepted | Owner instructed | 2026-11-02 | OB-2026-11-02-immediate-testing-efficiency-directive-… | Reaffirmed by ADR-0019 | – |
| [ADR-0012](ADR-0012-personal-saves-protection.md) | The owner's personal saves are off limits | Accepted | Owner instructed | 2026-11-02 | OB-2026-11-02-m9-acceptance-autosave-preservation-… | Extended by ADR-0016 | – |
| [ADR-0013](ADR-0013-milestone-resequencing.md) | Milestone resequencing (M12 to M18A) | Accepted | Owner instructed | 2026-11-03 | OB-2026-11-03-one-important-roadmap-clarification-…; OB-2026-11-03-m11-consolidated-owner-decisions | Supersedes the earlier M12–M19 order | – |
| [ADR-0014](ADR-0014-politics-at-dawn-deterministic.md) | Political change only at dawn, with no randomness | Accepted | Owner instructed (dawn application, determinism); Owner approved (tie-break) | 2026-11-02 (M11 authorization); 2026-11-03 (tie-break) | Q-21, Q-60; OB-2026-11-03-authorization-m11-…; OB-2026-11-03-m11-consolidated-owner-decisions; TDD §13 | Supersedes the seeded tie-break proposal | – |
| [ADR-0015](ADR-0015-closed-political-vocabulary.md) | Closed political vocabulary; new types need the owner | Accepted | Owner approved | 2026-11-03 | OB-2026-11-03-final-m11-api-approval-…; GDD §18 | – | 14 effect types, 11 condition types, `INTEL_TIER_IN` |
| [ADR-0016](ADR-0016-hidden-and-silent-qa-runs.md) | Every game run headless, or hidden and silent | Accepted | Owner instructed (rule); Claude decided (delegated) (tool) | 2026-11-07 | OB-2026-11-08-m14-owner-feedback-… (01:58 UTC); TDD §13 | Extends ADR-0012 | – |
| [ADR-0017](ADR-0017-six-ability-test-set.md) | Six abilities for testing (the owner's ability addendum) | Superseded | Owner instructed | 2026-11-07 | OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set (02:33 UTC) | Superseded by ADR-0020 (and, for costs, by addendum 2) | Kept as the record |
| [ADR-0018](ADR-0018-blood-veil-absorbs-dash-and-shadow-step.md) | Blood Veil replaces the dash and absorbs Shadow Step | Accepted | Owner instructed (Veil replaces the dash); Claude decided (delegated) (Shadow Step absorbed) | 2026-11-07 | OB-2026-11-08-m14-owner-feedback-… item 18; GDD §9, §18; M14 plan E1 | – | Owner's later briefs name Blood Veil on Shift; no explicit owner approval of the Shadow Step absorption is recorded |
| [ADR-0019](ADR-0019-agent-efficiency-policy.md) | Agent and token efficiency | Accepted | Owner instructed | 2026-11-08 | OB-2026-11-08-m14-process-improvement-… | – | – |
| [ADR-0020](ADR-0020-three-abilities-all-free.md) | Three abilities, all free | Accepted | Owner instructed | 2026-11-08 | OB-2026-11-08-m14-addendum-2-…; OB-2026-11-08-m14-addendum-3-…; OB-2026-11-08-m14-design-decision-… | Supersedes ADR-0017; moots Q-62 | For the slice; the full game's count is open |
| [ADR-0021](ADR-0021-remove-combat-blood-meter.md) | Remove Adrian's combat Blood meter | Accepted | Owner instructed (removal); Claude decided (delegated) (save version 7) | 2026-11-08 | OB-2026-11-08-m14-design-decision-…; TDD §13 (2026-11-08) | Supersedes M8 plan D6–D9 (`Vitals`, Blood costs, save version 3's `vitals`) | Save version 7 |
| [ADR-0022](ADR-0022-knowledge-base-and-governance.md) | Knowledge base and governance framework | Accepted | Owner instructed (requirement); Claude decided (delegated) (structure) | 2026-11-11 | OB-2026-11-11-blood-sovereignty-project-knowledge-base-… | – | Implementation in progress (2026-11-11) |
| [ADR-0023](ADR-0023-continuous-knowledge-base-maintenance.md) | Continuous knowledge-base maintenance | Accepted | Owner instructed | 2026-11-11 | OB-2026-11-11-mandatory-addendum-continuous-… | – | Permanent requirement |

## Other decision records

These hold many smaller decisions and are not copied here:
- GDD §18 decision log; NB §12 and AB §13 change logs; TDD §13 decision log.
- Milestone plans in `.claude/plans/` (plan-local ids; cite them with their home, above).
- Milestone acceptances: the milestone register, [docs/project/MILESTONES.md](../project/MILESTONES.md).
- Open owner decisions with no Q-id yet: the issue register, [docs/project/ISSUES.md](../project/ISSUES.md).
