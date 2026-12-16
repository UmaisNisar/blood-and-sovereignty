# ADR-0001: Godot 4.7.2, GDScript, Forward+ and GdUnit4

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0001 |
| Date | 2026-11-01 |
| Status | Accepted |
| Provenance | Owner instructed (Godot 4, GDScript, the 4.7.2 target, the standard build); Owner approved (Forward+, GdUnit4 6.2.2, approved with M2) |
| Supersedes | – |
| Superseded by | – |
| Affected systems | Every system; export; test architecture |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The owner's first brief set the technology. M2 installed the engine, ran a technical trial comparing the two
desktop renderers, and chose a test framework.

## Decision
- **Engine:** Godot **4.7.2-stable**, the standard build (not .NET).
- **Language:** GDScript only.
- **Renderer:** Forward+ (Vulkan on Windows). The owner: "I approve Forward+ as the project's renderer."
- **Tests:** GdUnit4 6.2.2, vendored in `addons/gdUnit4/` (editor plugin not enabled).

## Rationale
- The brief requires Godot 4 and GDScript; 4.7.2 was the latest stable release (TDD §13).
- The standard build: "Use the .NET-free standard build because we are using GDScript" (M2 brief).
- Forward+: the M2 trial found identical visuals and ample performance in both renderers, and better diagnostics in
  Forward+ (TDD §2, §2.1).
- GdUnit4: assertions, test discovery, a headless runner and reports that would otherwise be hand-built; verified on
  4.7.2 in M2 (TDD §13).

## Alternatives considered
- The Compatibility renderer, compared in the M2 trial (TDD §2.1).
- GUT 9.7.1 as the test framework (TDD §13).
- Engine and language alternatives: not recorded (the owner set them).

## Consequences and trade-offs
- Engine upgrades are a deliberate decision: the agent notes in `docs/engine-reference/godot/` describe 4.7, and the
  installed engine and the validator win where they disagree.
- No C#; any native extension would be a new dependency needing the owner (ADR-0003, escalation list).
- Forward+ needs Vulkan-capable hardware on Windows.

## Evidence
- [OB-2026-11-01-project-blood-sovereignty](../owner-briefs/OB-2026-11-01-project-blood-sovereignty.md) (technology list)
- [OB-2026-11-01-we-are-moving-to-milestone-m2-…](../owner-briefs/OB-2026-11-01-we-are-moving-to-milestone-m2-godot-installation-and-technic.md) (4.7.2, standard build)
- [OB-2026-11-01-i-approve-forward-…](../owner-briefs/OB-2026-11-01-i-approve-forward-as-the-project-s-renderer-record-it-as-the.md)
- [OB-2026-11-01-m2-is-officially-approved-and-complete](../owner-briefs/OB-2026-11-01-m2-is-officially-approved-and-complete.md)
- [TDD §2, §2.1](../TECHNICAL_DESIGN_DOCUMENT.md#2-engine-and-project-settings); TDD §13 rows of 2026-11-01; `project.godot`
