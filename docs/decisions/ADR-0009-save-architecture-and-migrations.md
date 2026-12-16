# ADR-0009: Save architecture: one SaveManager, atomic writes, versioned migrations

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0009 |
| Date | 2026-11-02 (M6 D2, D4; first real migration M7 D5) |
| Status | Accepted |
| Provenance | Claude decided (delegated); M6 plan D4 is recorded as "routine and reversible" |
| Supersedes | The pre-M6 plan to "rename over the real file" (TDD §6.1, before M6) |
| Superseded by | – |
| Affected systems | Save and load, every manager with a save section, test architecture |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
M6 built saving. Saves must survive crashes and later format changes, and the owner's saves must never be lost
([ADR-0012](ADR-0012-personal-saves-protection.md)).

## Decision
- **Saves only through `SaveManager`** (`core/autoload/save_manager.gd`); each manager owns a section and validates
  it before anything is applied (a refusal is `ERR_INVALID_DATA`).
- **Atomic writes that never rename onto an existing file:** write `.tmp` and read it back; move a good current file
  to `.bak`; then move the `.tmp` into place.
- **Versioned envelope with an `n → n+1` migration chain** (`core/save/save_migrations.gd`). The mechanism was proven
  in M6 with a test-only step; **the first real migration came with the first real format change** (M7, version 2).
- Old formats are tested against **genuine saves** written by the previous build where available.
- Version history: 1 (M6), 2 (M7), 3 (M8), 4 (M9), 5 (M10), 6 (M11), **7 (M14, 2026-11-08: `vitals` dropped;
  [ADR-0021](ADR-0021-remove-combat-blood-meter.md))**.

## Rationale
- Atomic writes: "`DirAccess.rename` onto an existing file deletes the target first; if the move then fails, the
  target is gone" (a Godot 4.7.2 finding on Windows, pinned by an engine test).
- Migrations: "No older format exists; a fake one would be dead" code (TDD §13, M6 D4).

## Alternatives considered
Renaming over the real file (rejected on the finding above); writing a fake older format to exercise migrations
(rejected; a test-only step was used instead).

## Consequences and trade-offs
- Every format change bumps the version and adds a migration with a test; restart tests check the version.
- Genuine fixtures exist for versions 1 to 5; there is no genuine version-6 fixture (issue register).
- Known save limitations (abandoned load, no delete-save, fsync best-effort): issue register.

## Evidence
- [TDD §6](../TECHNICAL_DESIGN_DOCUMENT.md#6-save-and-load), §6.4; TDD §13 rows "M6 D2", "M6 D4", "M7 D5", 2026-11-08 "§4C"
- `.claude/plans/m6-save-load-and-debug.md`; `tests/m6/`, `tests/m7/fixtures/`, restart tests in `tests/m*/qa_restart/`
