extends "res://tests/m12/qa_session_m12.gd"
## QA M13 (test harness, not game code): plays the game **from the title screen**, as a player starts it. Before
## the title exists it does what the M9–M12 sessions do around Main (the real registries, GameState.reset() with
## Factions, no last checkpoint, the suite's own save folder under user://test_saves/m13_qa/, never user://saves,
## its own settings file under user://test_settings/m13_qa/, never the player's file, 0 s fades), and resets the
## end card's session. Then the title is instanced under the suite (never the started scene, so it never names
## or reads the real settings file) with a `scene_switcher` that does what the real one does (the title goes, the
## configured Main comes in its place, here under the suite) and a `quit_handler` that only counts. The end card's
## `title_handler` likewise frees Main and opens a fresh title, as "Return to title" does in the game.
## The driver (tests/m13/qa_driver_m13.gd) exists from the first frame of the title, so the music sampler sees the
## title's track too. stop() undoes all of it (M12's stop, plus the title).

const Driver13 := preload("res://tests/m13/qa_driver_m13.gd")
const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const SAVE_ROOT := "user://test_saves/m13_qa/"
const SETTINGS_DIR := "user://test_settings/m13_qa/"

var title: TitleScreen = null
## Times the title's Quit was chosen, Mains handed over by the title, and returns to the title from the end card.
var quits: int = 0
var mains_started: int = 0
var returns_to_title: int = 0

var _parent: Node = null


## Prepares the session and opens the title. `save_dir` must be under SAVE_ROOT, `settings_file` a .cfg under
## SETTINGS_DIR. The save folder is emptied first unless `keep_saves` (the restart test's second process). Returns
## the driver (its `main` is null until a game starts).
func start_title(parent: Node, save_dir: String, settings_file: String, keep_saves: bool = false) -> Driver13:
	assert(save_dir.begins_with(SAVE_ROOT) and save_dir.length() > SAVE_ROOT.length())
	assert(settings_file.begins_with(SETTINGS_DIR) and settings_file.get_extension() == "cfg")
	_parent = parent
	_settings_file = settings_file
	var volumes: Dictionary = {}
	for bus: StringName in AudioIds.BUSES:
		volumes[bus] = Audio.get_volume(bus)
	_audio_saved = {"path": Audio.settings_path, "volumes": volumes, "muted": Audio.is_muted()}
	delete_settings_file()
	Audio.settings_path = settings_file
	Factions.reset()
	_dir = save_dir
	_saved = {"consequences": GameState.consequence_registry, "quests": Quests.registry,
			"quests_path": Quests.registry_path, "dir": SaveManager.save_dir, "registry": SceneRouter.registry,
			"fades": [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]}
	GameState.consequence_registry = null
	Quests.registry = null
	Quests.registry_path = QuestRegistry.PATH
	GameState.reset()
	Quests.reset()
	SaveManager.clear_last_checkpoint()
	if not keep_saves:
		Driver.delete_dir(_dir)
	SaveManager.save_dir = _dir
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	_set_fades(0.0, 0.0, 0.0)
	SliceEndCard.reset_session()
	d = Driver13.new(null)
	open_title()
	await (d as Driver13).frames(2)
	return d as Driver13


## A fresh title under the suite (as the game shows it at start, and after "Return to title").
func open_title() -> TitleScreen:
	title = (load(TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	title.scene_switcher = _on_switch
	title.quit_handler = func() -> void: quits += 1
	_parent.add_child(title)
	return title


## As if the game were quit and started again (in one process; the two-process version is qa_restart/): Main is
## freed, every manager goes back to a fresh process's state (GameStart.reset_to_fresh_start, Quests), the end
## card's session too, and a fresh title opens. The save folder stays.
func restart_to_title() -> TitleScreen:
	if is_instance_valid(main):
		main.free()
	main = null
	d.main = null
	SceneRouter.setup(null, null, null, null)
	GameStart.reset_to_fresh_start()
	Quests.reset()
	Factions.reset()
	await (d as Driver13).frames(2)
	return open_title()


## The configured Main's end card (null before a game starts).
func card() -> SliceEndCard:
	return main.get_node_or_null(^"SliceEndCard") as SliceEndCard if is_instance_valid(main) else null


func stop() -> void:
	if is_instance_valid(title):
		title.free()
	title = null
	await super()
	SliceEndCard.reset_session()
	if DirAccess.dir_exists_absolute(SETTINGS_DIR) and DirAccess.get_files_at(SETTINGS_DIR).is_empty():
		DirAccess.remove_absolute(SETTINGS_DIR)
	if DirAccess.dir_exists_absolute(SAVE_ROOT) and DirAccess.get_files_at(SAVE_ROOT).is_empty() \
			and DirAccess.get_directories_at(SAVE_ROOT).is_empty():
		DirAccess.remove_absolute(SAVE_ROOT)


## The title's switcher, as the game's: the title leaves, Main takes its place (here under the suite).
func _on_switch(new_main: Node) -> void:
	mains_started += 1
	var end_card := new_main.get_node_or_null(^"SliceEndCard") as SliceEndCard
	if end_card != null:
		end_card.title_handler = _on_return_to_title
	if is_instance_valid(title):
		title.queue_free()
	title = null
	main = new_main
	d.main = new_main
	_parent.add_child.call_deferred(new_main)


## "Return to title", as the game's: Main leaves, a fresh title comes.
func _on_return_to_title() -> void:
	returns_to_title += 1
	if is_instance_valid(main):
		main.queue_free()
	main = null
	d.main = null
	open_title.call_deferred()
