extends GdUnitTestSuite
## M14 world, QA B3 (plan §4B F8): the hold's captives and Ida never vanish when their conversation closes. Freed while
## Bram's conversation is open, every captive stays where it stands until the box closes; then they walk out through
## the pen door one at a time (Bram last) to the canal hatch and fade there. Ida does the same after hers. Arriving with
## them already gone shows nobody. Leaving the location in the middle of the walk ends it quietly: no engine error
## ("Resumed function ... after await, but class instance is gone": StoryExit used to await the SceneTree's frame and
## the EventBus, and a freed location resumed it). The walks are timed at Engine.time_scale 4.

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const WAREHOUSE := &"loc_slice_warehouse"
const HATCH := Vector2(520, 334)
## The order they leave in (build_slice_warehouse.gd CAPTIVE_ORDER), as node names.
const ORDER: Array[String] = ["CaptiveSeamstress", "CaptiveOlderMan", "CaptiveDockhandB", "CaptiveDockhandA",
		"CaptiveSailor", "Bram"]
const TIME_SCALE := 4.0
const LIMIT_MS := 8000


class ErrorLog extends Logger:
	var messages: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, message: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		messages.append("%s %s" % [message, rationale])
		_lock.unlock()

	func resumed_on_freed() -> PackedStringArray:
		var found := PackedStringArray()
		_lock.lock()
		for each: String in messages:
			if each.contains("instance is gone"):
				found.append(each)
		_lock.unlock()
		return found


var _log: ErrorLog = null


func before_test() -> void:
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")
	GameState.set_flag(&"flag_slice_keeper_west_down")
	GameState.set_flag(&"flag_slice_keeper_east_down")
	Engine.time_scale = TIME_SCALE
	_log = ErrorLog.new()
	OS.add_logger(_log)


func after_test() -> void:
	Engine.time_scale = 1.0
	OS.remove_logger(_log)
	GameState.reset()


func test_the_captives_wait_for_the_box_then_walk_out_one_at_a_time_to_the_hatch() -> void:
	var warehouse := await _entered()
	var captives := warehouse.get_node(^"Sorted/Captives")
	var start: Dictionary[String, Vector2] = {}
	for name: String in ORDER:
		start[name] = (captives.get_node(name) as Node2D).position
	EventBus.dialogue_started.emit(&"char_slice_bram")
	GameState.set_flag(&"flag_slice_captives_freed")
	await _frames(20)
	for name: String in ORDER:
		var figure := captives.get_node(name) as Node2D
		assert_bool(figure.visible).override_failure_message("%s vanished while the box was open" % name).is_true()
		assert_vector(figure.position).override_failure_message("%s moved while the box was open" % name) \
				.is_equal(start[name])
	EventBus.dialogue_ended.emit(&"char_slice_bram")
	var first_move: Dictionary[String, int] = {}
	var last_seen: Dictionary[String, Vector2] = {}
	var frame: int = 0
	var limit: int = Time.get_ticks_msec() + LIMIT_MS
	while Time.get_ticks_msec() < limit and ORDER.any(func(n: String) -> bool: return _visible(captives, n)):
		await get_tree().process_frame
		frame += 1
		for name: String in ORDER:
			var figure := captives.get_node(name) as Node2D
			if figure.visible:
				last_seen[name] = figure.position
				if not first_move.has(name) and figure.position != start[name]:
					first_move[name] = frame
	for name: String in ORDER:
		assert_bool(_visible(captives, name)).override_failure_message("%s never left" % name).is_false()
		assert_bool(first_move.has(name)).override_failure_message("%s vanished without walking" % name).is_true()
		assert_float(last_seen.get(name, Vector2.ZERO).distance_to(HATCH)).override_failure_message(
				"%s faded at %s, not at the hatch" % [name, last_seen.get(name)]).is_less(4.0)
	for i: int in range(1, ORDER.size()):
		assert_int(first_move.get(ORDER[i], -1)).override_failure_message("%s set off before %s: %s" % [ORDER[i],
				ORDER[i - 1], first_move]).is_greater(first_move.get(ORDER[i - 1], 1 << 30))
	_leave(warehouse)


func test_ida_walks_out_after_her_conversation_and_is_gone_on_a_later_visit() -> void:
	GameState.set_flag(&"flag_slice_captives_freed")
	var warehouse := await _entered()
	var ida := warehouse.get_node(^"Sorted/Ida") as Npc
	var at := ida.position
	assert_bool(ida.get_hook().can_interact()).is_true()
	EventBus.dialogue_started.emit(&"char_slice_ida")
	GameState.set_flag(&"flag_slice_ida_left")
	await _frames(10)
	assert_bool(ida.visible and ida.position == at).override_failure_message("Ida left mid-conversation").is_true()
	EventBus.dialogue_ended.emit(&"char_slice_ida")
	await _frames(2)
	assert_bool(ida.get_hook().can_interact()).override_failure_message("Ida still offers Talk as she leaves") \
			.is_false()
	var moved: bool = false
	var limit: int = Time.get_ticks_msec() + LIMIT_MS
	while Time.get_ticks_msec() < limit and ida.visible:
		await get_tree().process_frame
		moved = moved or ida.position != at
	assert_bool(moved).override_failure_message("Ida vanished without walking").is_true()
	assert_bool(ida.visible).override_failure_message("Ida never left").is_false()
	_leave(warehouse)
	var again := await _entered()
	assert_bool((again.get_node(^"Sorted/Ida") as Node2D).visible).override_failure_message("Ida back on a later visit") \
			.is_false()
	_leave(again)


func test_arriving_after_they_left_shows_nobody_at_once() -> void:
	GameState.set_flag(&"flag_slice_captives_freed")
	GameState.set_flag(&"flag_slice_ida_left")
	var warehouse := await _entered()
	for name: String in ORDER:
		assert_bool(_visible(warehouse.get_node(^"Sorted/Captives"), name)).override_failure_message(
				"%s shown on arrival" % name).is_false()
	assert_bool((warehouse.get_node(^"Sorted/Ida") as Node2D).visible).is_false()
	_leave(warehouse)


func test_leaving_in_the_middle_of_the_walk_ends_it_quietly() -> void:
	var warehouse := await _entered()
	GameState.set_flag(&"flag_slice_captives_freed")
	await _frames(30)
	var bram := warehouse.get_node(^"Sorted/Captives/Bram") as Node2D
	var exit := bram.get_node(^"LeavesByHatch") as StoryExit
	assert_bool(exit.is_playing()).override_failure_message("the walk had not started").is_true()
	_leave(warehouse)  # freed mid-walk, as a location swap does
	await _frames(30)
	var errors := _log.resumed_on_freed()
	assert_array(Array(errors)).override_failure_message("\n".join(errors)).is_empty()


# --- Helpers --------------------------------------------------------------------------------------------

static func _visible(captives: Node, name: String) -> bool:
	return (captives.get_node(name) as CanvasItem).visible


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _entered() -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(WAREHOUSE)
	var location := (load(path) as PackedScene).instantiate() as Location
	add_child(location)
	await _frames(2)
	return location


func _leave(location: Location) -> void:
	remove_child(location)
	location.free()
