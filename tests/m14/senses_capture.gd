extends Node
## Captures Enhanced Senses' M14 additions in the real game (agent B3). Not a test suite. Run it only hidden and
## silent through tools/qa/hidden_run.py:
##   python tools/qa/hidden_run.py --timeout 180 -- --path . --scene res://tests/m14/senses_capture.tscn
## Isolated: saves under user://test_saves/m14_senses_capture, settings at user://test_settings/m14_senses_capture.cfg,
## both set before Main exists. Boots Main on the quay with the slice flag, puts Adrian west of the gate yard's
## fence (the guards patrol behind it), and adds placeholder pieces near him the way the world builder would
## place them: a blood trail (SensesTrail), a KEY rim on the hoist, a contextual line on the tally slip
## (SensesNote, placeholder text). Saves `off`, `on` and `on_alert` (a guard brought within its notice) PNGs
## to `out_dir`, prints SENSES_CAPTURE <name> ... and SENSES_CAPTURE_DONE.

const MAIN_SCENE := "res://core/main/main.tscn"
const ADRIAN := Vector2(688, 214)

@export var out_dir: String = "res://reports/m14/senses"

var _main: Node


func _ready() -> void:
	SaveManager.save_dir = "user://test_saves/m14_senses_capture"
	Audio.settings_path = "user://test_settings/m14_senses_capture.cfg"
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set(&"start_location", &"loc_slice_docks")
	_main.set(&"start_spawn", &"rest")
	add_child(_main)
	await SceneRouter.transition_finished
	var player := get_tree().get_first_node_in_group(&"player") as Player
	player.place_at(ADRIAN, Vector2i.RIGHT)
	var location := SceneRouter.current_location()
	_add_placeholders(location)
	await _frames(30)
	await _shot("1_off")
	var senses := EnhancedSenses.find(get_tree())
	senses.set_active(true, true)
	await _frames(20)
	await _shot("2_on")
	var guards := get_tree().get_nodes_in_group(&"enemies")
	print("SENSES_CAPTURE enemies_outlined=%d of %d" % [senses.get_figures().enemy_silhouettes().size(), guards.size()])
	player.place_at(ADRIAN + Vector2(64, 0), Vector2i.RIGHT)  # into the yard, in a guard's way
	await _frames(45)
	await _shot("3_on_in_yard")
	print("SENSES_CAPTURE_DONE")
	get_tree().quit(0)


## What the world builder would place (agent W): positions picked to sit in this view.
func _add_placeholders(location: Node) -> void:
	var trail := SensesTrail.new()
	trail.name = "PlaceholderTrail"
	trail.position = Vector2(560, 268)
	trail.points = PackedVector2Array([Vector2(0, 0), Vector2(40, -6), Vector2(90, -4), Vector2(118, -30)])
	trail.spacing = 5.0
	location.add_child(trail)
	var drag := SensesTrail.new()
	drag.name = "PlaceholderDrag"
	drag.position = Vector2(820, 300)
	drag.style = SensesTrail.Style.DRAG
	drag.points = PackedVector2Array([Vector2(0, 0), Vector2(120, 0)])
	drag.spacing = 3.0
	location.add_child(drag)
	var hoist := location.find_child("Hoist", true, false)
	if hoist != null:
		var key := SensesHighlight.new()
		key.kind = SensesRim.Kind.KEY
		hoist.add_child(key)
	var slip := location.find_child("TallySlip", true, false)
	if slip != null:
		var note := SensesNote.new()
		note.senses_note = "Ink still wet."  # placeholder: agent C writes the lines
		note.radius = 160.0
		note.offset = Vector2(0, -16)
		slip.add_child(note)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(out_dir.path_join(name + ".png"))
	print("SENSES_CAPTURE %s %s %dx%d" % [name, error_string(image.save_png(path)), image.get_width(), image.get_height()])
