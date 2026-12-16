# Art pipeline and licensing
Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
Last reviewed: 2026-11-11 (against the code and the ledgers).
Sources: [Art Bible §4](../ART_BIBLE.md#4-pixel-art-consistency-requirements),
[§10 licensing](../ART_BIBLE.md#10-asset-licensing-requirements), [§11 pipeline](../ART_BIBLE.md#11-asset-pipeline)
([§11.1](../ART_BIBLE.md#111-ai-assisted-conversion-workflow-proposed-proven-in-m3), [§11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art)),
[§12 checklist](../ART_BIBLE.md#12-asset-review-checklist); [M3 plan](../../.claude/plans/m3-art-direction.md) §1, §11 (D11, D12);
Q-22, Q-52 ([GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions)); ledgers
[ASSET_LICENSES.md](../../assets/ASSET_LICENSES.md), [PROVENANCE.md](../../assets/PROVENANCE.md);
owner briefs [AI-art policy](../owner-briefs/OB-2026-11-01-we-are-reconsidering-the-project-s-ai-art-policy.md),
[$0 art strategy](../owner-briefs/OB-2026-11-01-important-change-to-the-m3-art-production-strategy-i-do-not-.md).

## Purpose
Produce cohesive pixel art at $0 with an honest record of how every asset was made and under what licence, so that
nothing ships until the owner approves it.

## Player-facing behaviour (as implemented now)
The game's art: Adrian, NPCs and enemies (sprite sheets and portraits), environment tiles, props, VFX and UI art
(the map, the board surface). 640×360 canvas, master palette, integer scaling, no filtering.

## Rules and constraints
- **$0 budget** (Q-22): never buy, commission or sign up for anything; **no art downloads** (only audio may be
  downloaded, under the audio rules in [audio](audio.md)).
- **The M3 method, `ai-pixel-map`** (owner, D11, 2026-11-01): Claude writes a text pixel map choosing every pixel;
  `tools/art/render_pixel_map.gd` rasterises it deterministically. Code-drawn art is `procedural` only when no AI
  tool chose the pixels; otherwise `ai-pixel-map`.
- Reference images come only from ChatGPT image generation run by the owner; they are references, never assets
  without conversion and checks. No copyrighted characters, sprites or artists' work as references.
- **Every file under `assets/` needs an `ASSET_LICENSES.md` row before commit**; every project-made asset also a
  `PROVENANCE.md` entry with its **actual** method; unclear Steam classification is recorded as `uncertain: review`.
- **Statuses:** `candidate` (in the game, not approved), `release-approved` (owner approved individually; hashes
  recorded), `placeholder` (under `assets/placeholder/`, never presented as production art). Changing an approved
  asset needs a new approval.
- **Release builds ship only `release-approved` assets**; `check_ledgers --release` enforces it.
- No AI images in store pages or marketing until Q-52 is decided.

## Implementation
- Tools (`tools/art/`): `render_pixel_map.gd` / `art_pixel_map.gd` (maps → PNG), `convert_reference.gd` /
  `art_convert.gd` (reference image → palette-locked sprite), `check_asset.gd` / `art_check.gd` (size, grid,
  palette, alpha, baseline, frames), `check_ledgers.gd` / `art_ledger.gd`, `make_swatch.gd` / `art_palette.gd`
  (master palette from `art_source/palette/gravenholm.gpl`), `art_readability.gd`, `art_cli.gd`,
  `make_board_surface.gd` (M14 G6). Map art: `art_source/map/compose_gravenholm.py` (§4F; the old `draw_gravenholm.py` is archived).
- Sources in `art_source/` (ignored by Godot's importer); outputs in `assets/`.
- **Ledger counts today** (ASSET_LICENSES, 142 rows): 135 `candidate`, 6 `release-approved` (the six M3 files), 1
  `placeholder`; methods `ai-pixel-map` 114, `third-party` 23, `procedural` 5. PROVENANCE has per-milestone hash
  sections (M13, M14 map, environment, characters, population, identity) and generation records.

## Dependencies and interactions
- The import filter is nearest (`default_texture_filter=0`); pixel snapping on (TDD §2). Characters get frames
  through the `frames` export. Audio uses the same ledgers ([audio](audio.md)); credits are generated from them.

## Status
- Pipeline: Implemented M3 (outcome **Mixed**), Owner accepted 2026-11-01 ([M3 plan §11.6](../../.claude/plans/m3-art-direction.md)).
- Assets: only the six M3 files are owner approved. Every M13 and M14 asset is `candidate` (owner's M14 review).
- `check_ledgers` (without `--release`) is the per-change check; `--release` **fails by design** until the
  candidates are approved.

## Known limitations
- 135 candidate assets await individual approval (audit B K17); 5 rows `uncertain: review` (K18).
- M3 future work: mirrored baked lighting, thin Senses contrast, occluders, the placeholder font, the coat hem (K21).
- The Art Bible's licensing "Check before use" (D12) status is unclear (audit A §8).
- The 27 ledger rows for the removed Bolt, Frenzy and Grasp art were deleted with the files; PROVENANCE still mentions
  that art in one heading note (audit B #15).

## Tests
- `tests/art/` (7 suites: every checker rule and conversion step with a valid and an invalid case; the swatch guard).
- `tests/m13/visuals_*`, `tests/m14/identity_*`, `combat_enemy_visuals_test.gd` (frames present and well formed).
- The ledger check is part of milestone completion ([testing policy](../governance/TESTING_POLICY.md)).

## Planned or proposed
- The owner's asset review at M14 (approve, replace or rework each candidate). Release art for Acts I–III.

## History
- M3 (2026-11-01): the hybrid and free-asset plans were replaced by the $0 AI-assisted pipeline; D11 adopted
  `ai-pixel-map`. The disposable M3 art scene is `tests/art_scene/`.
