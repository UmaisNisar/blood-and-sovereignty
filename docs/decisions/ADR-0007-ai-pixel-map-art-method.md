# ADR-0007: AI-authored pixel maps as the art method; release builds take only release-approved assets

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0007 |
| Date | 2026-11-01 (the project's date for M3's closure; the briefs were received 2026-11-02 03:05 and 03:11 UTC) |
| Status | Accepted |
| Provenance | Owner approved (relayed ChatGPT review of M3) |
| Supersedes | The first wording of M3 plan D11 (2026-11-01): "Claude-created pixel artwork may be used as temporary placeholders only … must not ship as final artwork without explicit review and reclassification" |
| Superseded by | – |
| Affected systems | Art pipeline and licensing, export, every visual asset |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
Q-22 set a $0, AI-assisted pipeline with per-asset approval. M3 found that converting generated reference images did
not survive at 32 px (E1a). Claude instead wrote text pixel maps that a deterministic tool renders.

## Decision
- Art is authored as **text pixel maps** (`art_source/**/*.txt`) and rendered by `tools/art/render_pixel_map.gd`.
  Colours are palette names, so off-palette pixels cannot exist.
- The method is classified **`ai-pixel-map`**: "AI-authored pixel maps / deterministically rasterized"; not
  human-authored, not procedural; disclosed to Steam as Pre-Generated if shipped (AB §10).
- Each asset is `candidate` until the owner approves it; **release builds include only `release-approved` assets**
  (a ledger check, and the export filter).
- The owner kept this method for M13 ("Use the approved M3 pixel-map method") and M14.

## Rationale
"Converting generated references did not survive 32 px (E1a); no external tool is needed" (TDD §13). Every pixel is
diffable.

## Alternatives considered
Converting generated reference images to pixel art (the M3 E1a/E1b route); commissioned or paid art and free packs
(Q-22's superseded revisions).

## Consequences and trade-offs
- Art volume is bounded by writing and reviewing pixel maps.
- Approval is per asset, so `candidate` assets accumulate until owner review; `check_ledgers --release` fails by
  design while any shipped asset is `candidate` (issue register).
- Store-page use of AI images is a separate open question (Q-52).

## Evidence
- [OB-2026-11-01-the-following-remaining-m3-decisions-are-approved](../owner-briefs/OB-2026-11-01-the-following-remaining-m3-decisions-are-approved.md) (first D11 wording)
- [OB-2026-11-02-chatgpt-has-completed-the-consolidated-m3-review](../owner-briefs/OB-2026-11-02-chatgpt-has-completed-the-consolidated-m3-review.md) (D11 classification)
- [OB-2026-11-02-chatgpt-has-approved-the-m3-closure-…](../owner-briefs/OB-2026-11-02-chatgpt-has-approved-the-m3-closure-and-authorizes-the-m3-co.md)
- [OB-2026-11-04-all-five-decisions](../owner-briefs/OB-2026-11-04-all-five-decisions.md) (slice art, item 5)
- [AB §10](../ART_BIBLE.md#10-asset-licensing-requirements), [§11](../ART_BIBLE.md#11-asset-pipeline); TDD §13 (2026-11-01: "M3 art is authored as text pixel maps"; "Release builds include only `release-approved` assets"); `.claude/plans/m3-art-direction.md` §11.6
