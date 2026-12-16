extends Node
## M14 §4G (F5): captures the city layer in the real game for review. Run only through tools/qa/hidden_run.py (hidden
## desktop, Dummy audio):
##   py tools/qa/hidden_run.py --timeout 240 -- --path . --scene res://tests/m14/fun_city_capture.tscn
## Isolated: saves under user://test_saves/m14_fun_city_capture (the dawn autosave is stubbed anyway), audio settings at
## user://test_settings/m14_fun_city_capture.cfg, both set before Main exists. Boots Main on the quay after the slice's
## night ended with the Factor's loud death, then: the dawn report (The town); the quay with Sable's watchers at the
## chandler's door; Hanne's favour prompt; Ida posted with the mission held and the next dawn (Your informants); the
## mission door's prompt. Saves a PNG of each to `out_dir` and prints CAPTURE_DONE.

const MAIN_SCENE := "res://core/main/main.tscn"
const World := preload("res://tests/m14/fixtures/fun_city_world.gd")
const CityLayer := preload("res://tools/world/layers/city_layer.gd")

@export var out_dir: String = "res://reports/m14/fun_city"

var _main: Node


func _ready() -> void:
	SaveManager.save_dir = "user://test_saves/m14_fun_city_capture"
	Audio.settings_path = "user://test_settings/m14_fun_city_capture.cfg"
	NightCycle.autosave_call = func(_l: StringName, _s: StringName) -> Error: return OK
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	GameState.reset()
	GameState.apply_consequence(&"csq_slice_new_game", &"capture")
	for id: StringName in World.BEFORE_THE_FACTOR:
		GameState.apply_consequence(id, &"capture")
	for id: Variant in World.METHODS["eliminate loud"]:
		GameState.apply_consequence(StringName(id), &"capture")
	GameState.set_flag(&"flag_visited_loc_slice_docks")
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set(&"start_location", &"loc_slice_docks")
	_main.set(&"start_spawn", &"from_hq")
	add_child(_main)
	await SceneRouter.transition_finished
	await _frames(20)
	NightCycle.run_dawn(false)
	await _frames(10)
	await _shot("1_dawn_the_town")
	_close_report()
	await _frames(20)
	await _shot("2_quay_sable_watchers")
	await _stand_at(CityLayer.HANNE_FAVOUR + Vector2(0, 6))
	await _shot("3_hanne_favour_prompt")
	GameState.apply_consequence(&"csq_city_contact_hanne_mission", &"capture")
	Roster.debug_set_state(World.IDA, RecruitState.RECRUITED)
	print("CAPTURE informant: %s" % error_string(Roster.assign_informant(World.IDA, World.LOWTOWN)))
	print("CAPTURE status: %s" % Roster.informant_status(World.IDA))
	NightCycle.begin_night()
	NightCycle.run_dawn(false)
	await _frames(10)
	await _shot("4_dawn_your_informants")
	_close_report()
	await _stand_at(CityLayer.MISSION_ROOM + Vector2(0, 6))
	await _shot("5_mission_door_prompt")
	print("CAPTURE note: %s" % Factions.district_note(World.LOWTOWN))
	print("CAPTURE safehouses: %s" % [Headquarters.safehouses()])
	print("CAPTURE_DONE")
	get_tree().quit(0)


func _close_report() -> void:
	var screen := _main.get_node_or_null(^"UI/DawnReport") as HqScreen
	if screen != null:
		screen.close()


func _stand_at(feet: Vector2) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null:
		player.global_position = feet
	await _frames(30)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(out_dir.path_join(name + ".png"))
	print("CAPTURE %s %s %dx%d" % [name, error_string(image.save_png(path)), image.get_width(), image.get_height()])
