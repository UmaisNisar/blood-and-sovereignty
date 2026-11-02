# Asset Licence Ledger

Every file under `assets/` gets a row here **before** it is committed: third-party, owner-made,
AI-assisted and placeholder assets alike. For third-party assets, verify the licence on the asset's own
page; never assume it from the platform. The art budget is $0, so only free licences that allow
commercial use and modification apply (Art Bible §10). Assets made for the project also need an entry
in [PROVENANCE.md](PROVENANCE.md).

- **Method:** `third-party`, or for assets made for the project, their actual production method:
  `generative-ai`, `ai-assisted`, `ai-referenced`, `ai-pixel-map`, `procedural` or `human-made` (defined in
  PROVENANCE.md).
- **Check:** `tools/art/check_ledgers.gd` fails when a file under `assets/` has no row, a row is stale or
  invalid, or a project-made asset has no provenance entry. `--release` also fails on any file under `assets/`
  (except `assets/placeholder/`) and any asset that game content references that is not `release-approved`.
- **Status:** `placeholder`, `candidate` or `release-approved`. **Only `release-approved` assets may
  appear in a release build.** Every asset made for the project needs the owner's individual approval
  before it becomes `release-approved`.
Rules are in [docs/ART_BIBLE.md §10](../docs/ART_BIBLE.md#10-asset-licensing-requirements).

| Path (file or folder) | Method | Source (URL or tool) | Author | Licence or terms | Verified (date, archived proof) | Attribution text required | Modifications | Status | Added (date) |
|---|---|---|---|---|---|---|---|---|---|
| `assets/characters/adrian/adrian_idle.png` | ai-pixel-map | Hand-specified pixel map `art_source/characters/adrian/adrian_idle.txt`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool), from the owner's approved design | Project-made; see PROVENANCE.md | 2026-11-01, n/a (own work) | None | Built from the owner-approved E1a front and side frames; back view, idle frames and vampire skin added in M3 Phase 5 | release-approved | 2026-11-01 |
| `assets/characters/adrian/adrian_walk.png` | ai-pixel-map | `art_source/characters/adrian/adrian_walk.txt`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool), from the owner's approved design | Project-made; see PROVENANCE.md | 2026-11-01, n/a (own work) | None | 6-frame walk in three drawn directions (left = mirrored right) | release-approved | 2026-11-01 |
| `assets/portraits/portrait_adrian.png` | ai-pixel-map | `art_source/portraits/portrait_adrian.txt`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool), from the owner's approved design | Project-made; see PROVENANCE.md | 2026-11-01, n/a (own work) | None | 64x64 neutral bust | release-approved | 2026-11-01 |
| `assets/environment/street_tiles.png` | ai-pixel-map | `art_source/environment/street_tiles.txt`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool) | Project-made; see PROVENANCE.md | 2026-11-01, n/a (own work) | None | 17 exterior 16x16 tiles | release-approved | 2026-11-01 |
| `assets/environment/interior_tiles.png` | ai-pixel-map | `art_source/environment/interior_tiles.txt`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool) | Project-made; see PROVENANCE.md | 2026-11-01, n/a (own work) | None | 11 interior 16x16 tiles | release-approved | 2026-11-01 |
| `assets/props/props.png` | ai-pixel-map | `art_source/environment/props.txt`, rendered by `tools/art/render_pixel_map.gd` | Claude (AI tool) | Project-made; see PROVENANCE.md | 2026-11-01, n/a (own work) | None | 13 props and clues in 32x48 cells | release-approved | 2026-11-01 |
