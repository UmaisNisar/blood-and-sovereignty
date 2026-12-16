extends RefCounted
## QA M8 (test harness, not game code): what every M8 QA suite does around a test, as the M7 suites do it
## inline. Points GameState, Quests and SceneRouter at the real registries, resets the game state (and with
## it, until M14, Vitals' Blood), forgets SaveManager's last checkpoint, points SaveManager.save_dir at the suite's own
## folder under user://test_saves/ (never user://saves) and deletes it before and after, sets the fades to
## 0 s, then starts core/main/main.tscn under `parent` with a QA M8 driver. stop() undoes all of it.

const Driver := preload("res://tests/m8/qa_driver_m8.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"

var main: Node = null
var d: Driver = null

var _dir: String = ""
var _saved: Dictionary = {}


## Starts the real main scene with saves in `save_dir`. Returns the driver once the first location settled
## (check `d.error`).
func start(parent: Node, save_dir: String) -> Driver:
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
	Driver.delete_dir(_dir)
	SaveManager.save_dir = _dir
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	_set_fades(0.0, 0.0, 0.0)
	main = (load(MAIN_SCENE) as PackedScene).instantiate()
	parent.add_child(main)
	d = Driver.new(main)
	await d.wait_settled()
	return d


func stop() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if d != null:
		d.dispose()
		await d.physics_frames(2)
		d = null
	tree.paused = false
	Engine.time_scale = 1.0
	if main != null:
		main.free()
		main = null
	SceneRouter.setup(null, null, null, null)
	var fades: Array = _saved.get("fades", [0.0, 0.0, 0.0])
	_set_fades(fades[0], fades[1], fades[2])
	SceneRouter.registry = _saved.get("registry") as LocationRegistry
	Driver.delete_dir(_dir)
	SaveManager.save_dir = String(_saved.get("dir", SaveManager.save_dir))
	SaveManager.clear_last_checkpoint()
	GameState.reset()
	Quests.reset()
	GameState.consequence_registry = _saved.get("consequences") as ConsequenceRegistry
	Quests.registry = _saved.get("quests") as QuestRegistry
	Quests.registry_path = String(_saved.get("quests_path", QuestRegistry.PATH))


func _set_fades(out_seconds: float, in_seconds: float, first_seconds: float) -> void:
	SceneRouter.fade_out_seconds = out_seconds
	SceneRouter.fade_in_seconds = in_seconds
	SceneRouter.first_fade_in_seconds = first_seconds
