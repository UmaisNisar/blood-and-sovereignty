class_name NewGameData
extends Resource
## How a new game begins and when the vertical slice ends (M13 plan H1, H2). Authored content:
## `content/story/new_game.tres` (`PATH`), filled by the content agent; read by the title screen's New Game and
## by the end-of-slice card. Never changed at runtime (TDD §5.4).
##
## CONTRACT (lead, M13 plan §4). New Game resets every manager's state as a fresh process has it (the opening
## night, night 0, no checkpoint), applies `opening_consequence` through GameState (so its flags, quest start
## and recruit states land as any consequence's do), and starts Main at `start_location` / `start_spawn`.
## The end-of-slice card appears when a dawn report closes while `end_flag` is set.

const PATH := "res://content/story/new_game.tres"

## Where Adrian stands when a new game begins (a registered location and one of its spawns).
@export var start_location: StringName = &""
@export var start_spawn: StringName = &""
## The night a new game begins on, and whether it begins at dusk (planning at the HQ, the night clock runs once
## Adrian leaves) rather than in the clockless opening night a fresh process has (M13 plan H2, decision D1).
@export var start_night: int = 0
@export var start_at_dusk: bool = false
## Applied once when a new game begins (`csq_…`, registered); "" for none.
@export var opening_consequence: StringName = &""
## When a dawn report closes with this story flag set, the end-of-slice card is shown; "" for never.
@export var end_flag: StringName = &""
## The end-of-slice card's heading and lines (player-facing; no digits in political text).
@export var end_title: String = ""
@export var end_lines: PackedStringArray = PackedStringArray()


static func load_default() -> NewGameData:
	if not ResourceLoader.exists(PATH):
		return null
	return load(PATH) as NewGameData
