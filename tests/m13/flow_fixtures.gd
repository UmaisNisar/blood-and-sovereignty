extends RefCounted
## Shared set-up for the M13 flow tests (agent E): test save and settings paths (never the player's saves or
## settings file), instant fades, a fixture NewGameData made in code (never content/story/new_game.tres), and
## clean-up. Every suite calls `begin` in before_test and `end` in after_test.

const SAVE_DIR := "user://test_saves/m13_flow"
const SETTINGS_PATH := "user://test_settings/m13_flow.cfg"
const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const CARD_SCENE := "res://ui/title/slice_end_card.tscn"
const HQ := &"loc_demo_hq"
const HQ_SPAWN := &"rest"
const STREET := &"loc_demo_street"
## Sets two flags: flag_demo_guard_taken_down and flag_demo_fed_on_enemy.
const OPENING := &"csq_demo_guard_taken_down"
const OPENING_FLAGS: Array[StringName] = [&"flag_demo_guard_taken_down", &"flag_demo_fed_on_enemy"]
const END_FLAG := &"flag_m13_flow_end"
const TIMEOUT_MS := 4000

var _saved_dir: String = ""
var _saved_settings: String = ""
var _saved_fades: Array[float] = []


func begin() -> void:
	_saved_dir = SaveManager.save_dir
	_saved_settings = Audio.settings_path
	SaveManager.save_dir = SAVE_DIR
	Audio.settings_path = SETTINGS_PATH
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_remove_saves()
	GameState.reset()
	SaveManager.clear_last_checkpoint()
	SliceEndCard.reset_session()


func end() -> void:
	SceneRouter.setup(null, null, null, null)
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	(Engine.get_main_loop() as SceneTree).paused = false
	GameState.reset()
	SaveManager.clear_last_checkpoint()
	SliceEndCard.reset_session()
	TitleScreen.pending_notice = ""
	_remove_saves()
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(SETTINGS_PATH)
	SaveManager.save_dir = _saved_dir
	Audio.settings_path = _saved_settings


## A NewGameData for tests: the HQ's rest spawn, the opening consequence, the test end flag and card text.
static func data(at_dusk: bool = false) -> NewGameData:
	var made := NewGameData.new()
	made.start_location = HQ
	made.start_spawn = HQ_SPAWN
	made.opening_consequence = OPENING
	made.start_night = 1 if at_dusk else 0
	made.start_at_dusk = at_dusk
	made.end_flag = END_FLAG
	made.end_title = "The end of the test night"
	made.end_lines = PackedStringArray(["A first line.", "A second line."])
	return made


## Files in the test save folder (never the player's).
static func save_files() -> PackedStringArray:
	return DirAccess.get_files_at(SAVE_DIR) if DirAccess.dir_exists_absolute(SAVE_DIR) else PackedStringArray()


static func _remove_saves() -> void:
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		dir.remove(file_name)
	DirAccess.remove_absolute(SAVE_DIR)
