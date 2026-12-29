# Blood & Sovereignty

A gothic, top-down narrative RPG for Windows about politics and vampires in an 1890s port town, built in Godot 4 with GDScript.

![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-typed-355570)
![Tests](https://img.shields.io/badge/tests-GdUnit4-6E9F18)
![Platform](https://img.shields.io/badge/platform-Windows-0078D6)

> **This is the original version, and it is no longer active.** Development moved to Unreal Engine 5. This repository shows the Godot code as it stood when work stopped: a playable vertical slice, not a finished game.

You play Adrian Vale, a vampire working against the four vampire families who secretly govern the town of Gravenholm. You can do it with words, evidence, stealth or claws, and the families respond to what they can work out about you.

**Spoiler warning:** the story documents in `docs/` and the notes in `CLAUDE.md` describe the whole plot.

## What was built

- **Movement, combat and stealth:** close-range claw combat, sight cones, noise, four enemy alert states, and bodies that can be found.
- **Vampire abilities:** Blood Veil (a short burst of mist that passes through enemies), Enhanced Senses and feeding.
- **Dialogue and quests:** conversations that remember earlier choices, and quests with several approaches and outcomes.
- **Investigation:** evidence to collect, a journal, carried items and a map.
- **Strategy layer:** a headquarters, recruits with loyalty, operations to send them on, and four families that act each night. A dawn report tells you what changed.
- **Support systems:** saving with version migrations, audio, and keyboard and controller input.

The playable slice covers the headquarters, the docks and a warehouse. Each system has its own page in [docs/systems](docs/systems/README.md).

## How it is built

The project uses Godot 4.7, the Forward+ renderer and a 640 x 360 viewport scaled by whole numbers to keep the pixels sharp. State lives in a small set of autoloads. Content such as quests, items and characters is data, kept apart from the code that runs it.

```mermaid
flowchart TD
  P[Actors and world<br/>player, enemies, town] --> S[Systems<br/>combat, quests, operations]
  D[Dialogue files] --> B[StoryBridge<br/>allowed calls only]
  B --> S
  C[Content resources] --> S
  S --> G[Autoloads<br/>game state]
  G --> N[Dawn simulation<br/>four families]
  N --> G
  G <--> V[Save manager<br/>validate, migrate, write]
  G --> U[UI: journal, map, dawn report]
```

### Decisions worth reading

**Saves that survive a crash and an update.** A save is written to a temporary file, read back and checked, and only then swapped in, with the previous one kept as a backup. This matters on Windows, where Godot's rename deletes the target first. Older saves are upgraded one version at a time, from v1 to v7, and tests run the migrations on save files made by earlier builds. Loading checks the whole file before it changes any game state. See [save_file.gd](core/save/save_file.gd), [save_migrations.gd](core/save/save_migrations.gd) and [save_manager.gd](core/autoload/save_manager.gd).

**Politics without dice.** The families' overnight decisions are deterministic: the same actions always lead to the same dawn. Whether an act is traced to you depends on how exposed it was and how good the victim's intelligence is. The player never sees those numbers, only what people say and do, so the outcome feels like politics but can still be tested exactly. See [politics_dawn.gd](systems/factions/politics_dawn.gd) and [attribution.gd](systems/factions/attribution.gd).

**Dialogue cannot reach into the game.** Conversation files can run code, which makes it easy for a line of text to break game state. Here they can only call a short list of functions on [story_bridge.gd](systems/dialogue/story_bridge.gd). A [lint test](tests/m5/dialogue_lint_test.gd) fails if a file calls anything else, and a filter enforces the same rule at run time.

**Pixel art as reviewable text.** Sprites and tiles are stored as text maps in `art_source/` and turned into PNGs by [render_pixel_map.gd](tools/art/render_pixel_map.gd), so art changes show up as readable diffs. [check_ledgers.gd](tools/art/check_ledgers.gd) checks assets against the licence records.

## Run it locally

Needs Windows and Godot 4.7.2 (standard build). No other downloads are required; the add-ons are in the repository. In PowerShell, set `GODOT_BIN` to the Godot console executable and `GODOT_EDITOR` to the editor executable, then:

```powershell
# Import assets once after cloning
& $env:GODOT_BIN --headless --path . --import

# Play
& $env:GODOT_BIN --path .

# Or open the editor
& $env:GODOT_EDITOR --path . -e
```

Main keyboard controls: Shift for Blood Veil, Q for Enhanced Senses, F to feed. A controller also works.

To build a Windows executable, install Godot's export templates and run `.\tools\build\export_windows.ps1`.

## Tests

```powershell
# Check that project scripts, scenes and resources load
& $env:GODOT_BIN --headless --path . -s res://tests/tools/validate_project.gd

# Run the test suite. Point APPDATA at an empty folder first if you have saves to protect.
.\addons\gdUnit4\runtest.cmd --headless -a res://tests --ignoreHeadlessMode
```

Tests are grouped by milestone in `tests/`. The save tests include restarts that use two separate Godot processes, so nothing can pass because it was still in memory. More in [test-architecture.md](docs/systems/test-architecture.md).

## Project layout

| Path | Contents |
|---|---|
| `core` | Autoloads, save system, shared types |
| `systems` | Combat, abilities, quests, factions, operations, audio, dialogue |
| `actors`, `world`, `ui` | Characters, places and screens |
| `content` | Quests, dialogue, items and other game data |
| `assets`, `art_source` | Finished assets, and the sources and licence proofs behind them |
| `tests`, `tools` | GdUnit4 tests; art, audio, build and QA scripts |
| `docs` | Design, architecture and per-system documentation |

## Credits and licences

Every file in `assets/` has an entry in [ASSET_LICENSES.md](assets/ASSET_LICENSES.md). Full credits are in [CREDITS.md](assets/CREDITS.md), and copies of the audio licence records are in `art_source/audio_licences/`.

**Art.** Sprites, tiles and portraits are original to this project. They were written as pixel maps with an AI assistant (Claude) and rendered by the scripts here; [PROVENANCE.md](assets/PROVENANCE.md) records how. Some sound effects are generated by scripts.

**Music.** By Kevin MacLeod ([incompetech.com](https://incompetech.com)), licensed under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/): "Reawakening", "Water Lily", "Gymnopedie No. 1", "Darkest Child", "Constancy Part One", "Resignation" and "Danse Macabre - Big Hit 1".

**Sound, CC BY.**
- "Small waves" (Torsten Nilsson), "Ship Soldek: ship's bell" and "Quarter-hour tower clock" (Museum of Municipal Engineering), from Work With Sounds, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- "Whistles" by dklon, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).

**Sound, CC0.** Kenney, rubberduck, artisticdude, HaelDB, bart, Ogrebane, PagDev, JaggedStone and Ylmir.

**Add-ons.** [Dialogue Manager](addons/dialogue_manager/LICENSE) by Nathan Hoad and contributors, and [GdUnit4](addons/gdUnit4/LICENSE) by Mike Schulze, both MIT.

**Development tooling.** The AI agent definitions in `.claude/agents` and the Godot reference notes are adapted from Claude Code Game Studios (MIT). See the [third-party notice](.claude/agents/THIRD_PARTY_NOTICE.md).

## Status and limitations

- Milestones 1 to 13 were built, ending in the playable slice. Milestone 14, a visual redesign and UX pass, was under way when work stopped.
- The main story after the slice was planned but not started in this version.
- Tested on Windows only. Some documents and tools contain paths from the original development machine.
- No further updates are planned here.
