# ADR-0002: Pixel snapping and the whole-pixel camera

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0002 |
| Date | 2026-11-01 |
| Status | Accepted |
| Provenance | Owner approved (Claude measured and recommended; the owner approved with M2) |
| Supersedes | – |
| Superseded by | – |
| Affected systems | Camera, rendering, every sprite and light; art pipeline |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
A 640×360 pixel-art game shows shimmer and sliding unless positions land on whole pixels. The owner asked Claude to
measure camera jitter with snapping on and off and recommend a configuration, without manual steps by the owner.

## Decision
- **Snap 2D transforms to pixel: on.** Snap 2D vertices to pixel: off.
- **No `Camera2D` position smoothing.** The camera follows in whole pixels.
- **Custom smoothing rounds with `floor(v + 0.5)`**, not `round()`.
- Approved by the owner with M2, "while retaining the requirement for visual validation during M4 with actual game
  assets".

## Rationale
Measured in the M2 trial (TDD §2.2):
- without transform snapping, light bands and edges shimmer and sprites slide against the floor by up to about 1.7 px;
- vertex snapping changed nothing;
- built-in smoothing with snapping shook the player by 1 px up to 236 times in 3.5 s; the whole-pixel follow measured
  clean;
- `round()` rounds halves away from zero and disagreed with the renderer at negative .5 positions; `floor(v + 0.5)` is
  the renderer's rule.

## Alternatives considered
Snapping off; vertex snapping on; Camera2D built-in smoothing; `round()` (all measured and rejected, above).

## Consequences and trade-offs
- Every custom camera or motion code must round the same way.
- Recorded on one GPU (TDD §2.2).
- M4's visual validation with real assets was deferred to the full-game review by the owner's M4 acceptance
  ([ADR-0006](ADR-0006-acceptance-on-automated-evidence.md)). The "M4 must validate" lines in TDD §13 and CLAUDE.md are
  stale (issue register).
- The base resolution (640×360) and integer stretch are separate `[PROPOSED]` settings in TDD §2.

## Evidence
- [OB-2026-11-01-i-approve-forward-…](../owner-briefs/OB-2026-11-01-i-approve-forward-as-the-project-s-renderer-record-it-as-the.md) (the measurement request)
- [OB-2026-11-01-m2-is-officially-approved-and-complete](../owner-briefs/OB-2026-11-01-m2-is-officially-approved-and-complete.md) (the approved rules)
- [TDD §2.2](../TECHNICAL_DESIGN_DOCUMENT.md#22-camera-jitter-and-pixel-snapping-m2-2026-11-01); TDD §13 rows of 2026-11-01; `core/camera/`; `project.godot`
