extends GdUnitTestSuite
## The GuidanceDirector in the real main scene with the real content (M14 plan E2–E4): Main wires it to the tracker,
## the toast and the hint card; in the slice (`flag_slice_active`) the first arrival on the quay sets its visited
## flag, a real pick-up (the tally slip's consequence) shows the toast with the item's purpose and the first
## pick-up hint for its kind; in the demo (no slice flag) guidance changes no story state. Waits are bounded on a condition.
## Saves: user://test_saves/m14_guide (nothing here saves); Audio.settings_path stays empty (hints default on).

const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/m14_guide"
const DOCKS := &"loc_slice_docks"
const STREET := &"loc_demo_street"
const TIMEOUT_MS := 4000

var _main: Node
var _saved_fades: Array[float] = []
var _saved_dir: String = ""
var _saved_settings: String = ""


func before_test() -> void:
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_saved_settings = Audio.settings_path
	Audio.settings_path = ""
	GameState.reset()


func after_test() -> void:
	if is_instance_valid(_main):
		_main.free()
	_main = null
	SceneRouter.setup(null, null, null, null)
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	SaveManager.save_dir = _saved_dir
	Audio.settings_path = _saved_settings
	GameState.reset()


func _boot(location: StringName, spawn: StringName) -> GuidanceDirector:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set(&"start_location", location)
	_main.set(&"start_spawn", spawn)
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	return _main.get_node(^"GuidanceDirector") as GuidanceDirector


func test_main_wires_the_director_to_the_tracker_the_toast_and_the_hint_card() -> void:
	var director := await _boot(STREET, &"start")
	assert_object(director.tracker).is_same(_main.get_node(^"UI/ObjectiveTracker"))
	assert_object(director.toast).is_same(_main.get_node(^"UI/PickupToast"))
	assert_object(director.hint_card).is_same(_main.get_node(^"UI/HintCard"))


func test_in_the_slice_arrival_pick_up_toast_and_first_item_hint_work_with_the_real_content() -> void:
	GameState.set_flag(&"flag_slice_active")
	var director := await _boot(DOCKS, &"rest")
	assert_bool(GameState.has_flag(GuidanceDirector.visited_flag(DOCKS))).is_true()
	GameState.apply_consequence(&"csq_slice_tally_slip", &"test")
	var item := (load(ItemRegistry.PATH) as ItemRegistry).find(&"item_slice_tally_slip")
	assert_str(String(director.toast.get_current_key())).is_equal("item_slice_tally_slip")
	director.toast.advance(0.1)
	assert_array(Array(director.toast.get_texts())).contains(["Picked up: " + item.display_name])
	if not item.purpose.is_empty():
		assert_array(Array(director.toast.get_texts())).contains([item.purpose])
	# The first pick-up's hint: the registry's first hint for this kind of item's event whose conditions hold.
	var event := &"document_gained" if item.kind == ItemData.Kind.DOCUMENT else &"item_gained"
	var hints := (load(HintRegistry.PATH) as HintRegistry).for_event(event)
	assert_array(hints).is_not_empty()
	assert_str(String(director.hint_card.get_current_key())).is_equal(String(hints[0].id))
	director.hint_card.advance(0.0)  # M14 G10: one notice at a time, so it waits for the pick-up's
	assert_bool(director.hint_card.is_showing()).is_false()
	director.toast.advance(director.toast.show_seconds)
	director.hint_card.advance(0.0)
	assert_bool(director.hint_card.is_showing()).is_true()
	assert_bool(GameState.has_flag(hints[0].seen_flag())).is_true()
	assert_bool(get_tree().paused).is_false()


func test_in_the_demo_guidance_changes_no_story_state() -> void:
	var director := await _boot(STREET, &"start")
	var before: Dictionary = GameState.to_save_data()
	director.fire_event(&"item_gained")
	director.fire_event(&"guard_seen")
	SceneRouter.location_changed.emit(STREET)
	assert_dict(GameState.to_save_data()).is_equal(before)
	assert_bool(GameState.has_flag(GuidanceDirector.visited_flag(STREET))).is_false()
