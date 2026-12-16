extends Node2D
## M14 §4G F1 (agent F1): demo placements of Enhanced Senses' investigation marks (world/components/senses_*.gd) in a
## test stage, with the real player scene, the real EnhancedSenses and the docks props, on the docks backdrop so the
## look is judged on real colours. **Demo only:** F4 places the real clues through its content layer. Not a test
## suite; touches no user data (test save and settings paths first; nothing here saves). Run it only hidden and silent:
##   python tools/qa/hidden_run.py --timeout 180 -- --path . --scene res://tests/m14/fun_senses_capture.tscn --
##       --out=<absolute dir>
## Writes <out>/senses_marks_<n>.png (640x360, 1x) and prints FUN_SENSES_CAPTURE <file> per image, then
## FUN_SENSES_CAPTURE_DONE and quits (exit 0; 1 on a failure). Shots: Senses off (nothing shows); on, before the
## lead is active (the lead mark hidden, a gated mark hidden); on with the lead active and the gate's flag held; and
## close up to the detail (its line).

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const BACKDROP: Texture2D = preload("res://assets/environment/slice_docks_tiles.png")
const PROPS: Texture2D = preload("res://assets/props/slice_docks_props.png")
const LEAD := &"quest_demo_broken_seal"
const GATE := &"flag_slice_found_hatch"

var _out: String = ""
var _failed: bool = false
var _senses: EnhancedSenses = null
var _marks: Array[SensesMark] = []


func _init() -> void:
	SaveManager.save_dir = "user://test_saves/m14_fun_senses_capture"
	Audio.settings_path = "user://test_settings/m14_fun_senses_capture.cfg"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		push_error("fun_senses_capture: --out=<dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	GameState.reset()
	Quests.reset()
	var camera := Camera2D.new()
	camera.position = Vector2(320, 180)
	add_child(camera)
	var backdrop := Sprite2D.new()
	backdrop.texture = BACKDROP
	backdrop.centered = false
	backdrop.position = Vector2(320, 180) - Vector2(BACKDROP.get_size()) * 0.5
	backdrop.z_index = -5
	add_child(backdrop)
	var adrian: Player = PLAYER_SCENE.instantiate()
	add_child(adrian)
	adrian.place_at(Vector2(320, 200), Vector2i.DOWN)
	_place()
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	add_child(_senses)
	await _frames(4)
	await _capture("1_off")
	_check(_marks.all(func(m: SensesMark) -> bool: return not m.is_shown()), "nothing shows with Senses off")
	_senses.set_active(true, true)
	await _frames(20)
	await _capture("2_on_lead_not_begun")
	Quests.book().start(LEAD, GameState.world_view())
	Quests.notify_changed()
	GameState.set_flag(GATE)
	await _frames(20)
	await _capture("3_on_lead_active_gate_open")
	_check(_marks.all(func(m: SensesMark) -> bool: return m.is_shown()), "every mark shows once allowed")
	adrian.place_at(Vector2(392, 168), Vector2i.UP)
	await _frames(20)
	await _capture("4_close_to_the_detail")
	print("FUN_SENSES_CAPTURE_DONE")
	GameState.reset()
	Quests.reset()
	get_tree().quit(1 if _failed else 0)


## One of each kind around Adrian, within its radius of where he stands.
func _place() -> void:
	var prints := SensesFootprints.new()
	prints.name = "Footprints"
	prints.position = Vector2(220, 230)
	prints.points = PackedVector2Array([Vector2(0, 0), Vector2(30, -6), Vector2(60, -4), Vector2(84, -20)])
	_add(prints, self)
	var scuff := SensesDisturbance.new()
	scuff.name = "Scuff"
	scuff.position = Vector2(286, 168)
	scuff.along = Vector2(1, 0.3)
	_add(scuff, self)
	var latch := _prop(Vector2(250, 176), 0)
	var forced := SensesDisturbance.new()
	forced.name = "ForcedLatch"
	forced.style = SensesDisturbance.Style.FORCED
	forced.position = Vector2(0, -14)
	_add(forced, latch)
	var dropped_item := _prop(Vector2(360, 236), 3)
	var dropped := SensesDisturbance.new()
	dropped.name = "Dropped"
	dropped.style = SensesDisturbance.Style.DROPPED
	_add(dropped, dropped_item)
	var crate := _prop(Vector2(420, 210), 1)
	var odd := SensesSuspicious.new()
	odd.name = "Suspicious"
	odd.glyph_lift = 50.0
	_add(odd, crate)
	var threat := SensesThreat.new()
	threat.name = "Threat"
	threat.position = Vector2(330, 252)
	threat.extent = Vector2(14, 6)
	var gate := ConditionData.new()
	gate.subject = GATE
	threat.conditions = [gate]
	_add(threat, self)
	var detail := SensesDetail.new()
	detail.name = "Detail"
	detail.position = Vector2(392, 150)
	detail.air = SensesDetail.Air.COLD
	detail.senses_line = "A cold draught from below."
	_add(detail, self)
	var barrel := _prop(Vector2(250, 250), 2)
	var lead := SensesLead.new()
	lead.name = "Lead"
	lead.lead_quest = LEAD
	lead.pip_lift = 52.0
	_add(lead, barrel)


func _add(mark: SensesMark, parent: Node) -> void:
	mark.radius = 160.0
	parent.add_child(mark)
	_marks.append(mark)


## A docks prop (a 32×48 cell of the atlas, bottom-centred on `at`).
func _prop(at: Vector2, cell: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = PROPS
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(cell * 32, 0), Vector2(32, 48))
	sprite.centered = false
	sprite.offset = Vector2(-16, -48)
	sprite.position = at
	add_child(sprite)
	return sprite


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("fun_senses_capture: failed: %s" % what)


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("senses_marks_%s.png" % shot)
	var error := get_viewport().get_texture().get_image().save_png(path)
	_check(error == OK, "saved %s" % path)
	print("FUN_SENSES_CAPTURE %s" % path)
