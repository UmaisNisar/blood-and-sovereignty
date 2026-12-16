extends GdUnitTestSuite
## M14 world (plan E7; owner R11, R12): every interactable the slice offers produces a visible result, in every story
## state the slice passes through, or it isn't offered. For the HQ, the quay and the warehouse, entered in each state
## (built from the real New Game and the real consequences, with Enhanced Senses on so its clues count too), every
## Interactable the player could use now (enabled, shown) must have:
## - a verb;
## - an Inspectable: at least one non-empty line;
## - an NpcHook (objects and people): a character, a dialogue with that title, and a first step that is a line (the
##   conversation opens on something, never an empty box). Each hook is started from a fresh copy of the state;
## - a Door: a registered target location with that spawn;
## - a SavePoint: its spawn in its own location;
## - an HQ station: one of the known screens (board, roster, politics table, bed), or the facility slot with a
##   description to show once built.
## Anything else is an unknown kind with no known result. And no two offered interactables with different results
## share a point of use: the targeting rule breaks such a tie the same way every time, so one of them could never be
## used (M13: after the dawn the end note lay exactly where the packet still was; "Read" replayed the letter). Reach is the M4 lint's (tests/m4/qa_content_lint_test.gd:
## every interactable, hidden ones too, has free floor within reach). Then: documents say "Read again" once read, and
## a drawer that has given everything stops offering "Search". The last test breaks a location and expects each
## check to report it.
##
## M14 F8 (owner, 2026-11-08: "prompts that appear but do nothing"; a mandatory acceptance criterion), prompt <=> action
## <=> visible result, for every offered interactable (doors and the bed apart: they leave the place; their results are
## checked above and in the QA walk) in every state, with Enhanced Senses off and on:
## - **Action:** it is used (`interact`, as the Interactor does on the key) from a fresh copy of the state, and exactly
##   the result its kind promises is sent: an Inspectable its own lines, an NpcHook its own conversation, a SavePoint
##   the save menu, the board, the roster, the chart table and the facility slot their screens (or the slot's notice).
## - **Repeat:** then it is closed as a player would (the notice closed; the conversation played to its end, taking the
##   last response each time), and if it is still offered it must still say something (a verb) and do something
##   again (a conversation that opens on a line); if it isn't, its prompt has gone.
## - **No phantom prompt:** nothing usable is invisible (the Interactor would offer a prompt for something unseen).

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const LOCATIONS: Array[StringName] = [&"loc_demo_hq", &"loc_slice_docks", &"loc_slice_warehouse"]
## The slice's states, in story order: [name, consequences applied after New Game, flags set].
const STATES: Array[Array] = [
	["new game", [], []],
	["notebook and packet read", [&"csq_slice_notebook_read", &"csq_slice_intel_read"], []],
	["hatch found", [&"csq_slice_found_hatch"], []],
	["keepers down", [&"csq_slice_found_hatch", &"csq_slice_keeper_west_down", &"csq_slice_keeper_east_down"], []],
	["captives freed, Ida told", [&"csq_slice_found_hatch", &"csq_slice_keeper_west_down",
			&"csq_slice_keeper_east_down", &"csq_slice_captives_freed", &"csq_slice_ida_met", &"csq_slice_ida_told"], []],
	["ledger found", [&"csq_slice_found_hatch", &"csq_slice_keeper_west_down", &"csq_slice_keeper_east_down",
			&"csq_slice_captives_freed", &"csq_slice_ida_met", &"csq_slice_ida_told", &"csq_slice_ida_candidate",
			&"csq_slice_ledger_found"], []],
	["blackmail", [&"csq_slice_found_hatch", &"csq_slice_keeper_west_down", &"csq_slice_keeper_east_down",
			&"csq_slice_captives_freed", &"csq_slice_ida_candidate", &"csq_slice_ledger_found", &"csq_slice_blackmail"],
			[]],
	["frame lie", [&"csq_slice_found_hatch", &"csq_slice_keeper_west_down", &"csq_slice_keeper_east_down",
			&"csq_slice_captives_freed", &"csq_slice_ida_candidate", &"csq_slice_ledger_found",
			&"csq_slice_factor_deceived"], []],
	["eliminated", [&"csq_slice_found_hatch", &"csq_slice_keeper_west_down", &"csq_slice_keeper_east_down",
			&"csq_slice_captives_freed", &"csq_slice_ida_candidate", &"csq_slice_ledger_found", &"csq_slice_eliminate"],
			[]],
	["after the dawn", [&"csq_slice_found_hatch", &"csq_slice_keeper_west_down", &"csq_slice_keeper_east_down",
			&"csq_slice_captives_freed", &"csq_slice_ida_candidate", &"csq_slice_ledger_found", &"csq_slice_blackmail",
			&"csq_slice_dawn_marker"], [&"flag_slice_dawn_passed"]],
]
## HQ stations whose result is a screen of their own (covered by the M9-M11 suites).
const STATIONS: Array[String] = ["OperationsBoardStation", "RosterStation", "MapTable", "HqBed"]
## Points of use this close are one point to the targeting rule's eye.
const SHADOW_DISTANCE := 4.0

var _d: Driver = null


func before_test() -> void:
	_d = Driver.new()


func after_test() -> void:
	EventBus.senses_changed.emit(false)
	_d.restore()


func test_every_offered_interactable_has_a_visible_result_in_every_state() -> void:
	var problems := PackedStringArray()
	var checked: int = 0
	for state: Array in STATES:
		for id: StringName in LOCATIONS:
			_enter_state(state)
			var location := await _entered(id)
			var hooks: Array[Dictionary] = []
			problems.append_array(shadow_problems(offered(location), "%s, %s" % [state[0], id]))
			for node: Interactable in offered(location):
				checked += 1
				var label: String = "%s, %s: %s" % [state[0], id, location.get_path_to(node)]
				problems.append_array(result_problems(node, label))
				if node is NpcHook:
					hooks.append({"label": label, "hook": node as NpcHook})
			# Each conversation from a fresh copy of the state (a conversation may change it).
			var starts: Array[Array] = []
			for entry: Dictionary in hooks:
				var hook: NpcHook = entry["hook"]
				starts.append([entry["label"], hook.character_id, hook.dialogue, hook.dialogue_start])
			_leave(location)
			for start: Array in starts:
				_enter_state(state)
				problems.append_array(await conversation_problems(start[0], start[1], start[2], start[3]))
	print("WORLD_INTERACTION_LINT: %d offered interactables checked over %d states" % [checked, STATES.size()])
	assert_int(checked).is_greater(40)
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_every_offered_interactable_does_what_its_prompt_says_and_repeats_sensibly() -> void:
	var problems := PackedStringArray()
	var used: int = 0
	for state: Array in STATES:
		for id: StringName in LOCATIONS:
			var paths: Array[NodePath] = []
			for senses: bool in [false, true]:
				_enter_state(state)
				var location := await _entered(id, senses)
				problems.append_array(phantom_problems(location, "%s, %s, Senses %s" % [state[0], id, senses]))
				for node: Interactable in offered(location):
					var path := location.get_path_to(node)
					if not (node is Door or node is HqBed) and not path in paths:
						paths.append(path)
				_leave(location)
			for path: NodePath in paths:
				used += 1
				problems.append_array(await _use_twice(state, id, path))
	print("WORLD_INTERACTION_LINT: %d interactables used (and used again where still offered)" % used)
	assert_int(used).is_greater(40)
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_documents_say_read_again_once_read() -> void:
	_enter_state(STATES[0])
	var hq := await _entered(&"loc_demo_hq")
	var notebook := hq.get_node(^"Sorted/Notebook") as Inspectable
	var packet := hq.get_node(^"Sorted/ContactPacket") as NpcHook
	assert_str(notebook.verb).is_equal("Read")
	assert_str(packet.verb).is_equal("Read")
	notebook.interact(null)  # reading gives the notebook (a DOCUMENT): it's in the journal's Notes now
	EventBus.inspect_closed.emit()
	GameState.apply_consequence(&"csq_slice_intel_read", &"m14_world_test")
	await get_tree().process_frame
	assert_bool(GameState.has_item(&"item_slice_notebook")).is_true()
	assert_str(notebook.verb).is_equal("Read again")
	assert_str(packet.verb).is_equal("Read again")
	_leave(hq)


func test_the_drawer_stops_offering_a_search_once_it_is_empty() -> void:
	_enter_state(STATES[4])  # Ida told: the drawer is offered without Senses
	var warehouse := await _entered(&"loc_slice_warehouse")
	var told := warehouse.get_node(^"Sorted/DrawerTold") as Interactable
	assert_bool(told in offered(warehouse)).is_true()
	GameState.apply_consequence(&"csq_slice_ledger_found", &"m14_world_test")
	await get_tree().process_frame
	assert_bool(told in offered(warehouse)).is_false()
	EventBus.senses_changed.emit(true)
	await get_tree().process_frame
	assert_bool(warehouse.get_node(^"Sorted/PayDeskSenses/Drawer") in offered(warehouse)).is_false()
	_leave(warehouse)


func test_the_checks_report_broken_interactables() -> void:
	_enter_state(STATES[0])
	var docks := await _entered(&"loc_slice_docks")
	(docks.get_node(^"Sorted/InspectNotices") as Inspectable).lines = PackedStringArray([""])
	(docks.get_node(^"Sorted/WatchBoxHook") as NpcHook).dialogue_start = "no_such_title"
	(docks.get_node(^"Exits/DoorToHq") as Door).target_spawn = &"nowhere"
	var stray := Interactable.new()
	stray.name = "Stray"
	docks.get_node(^"Sorted").add_child(stray)
	var twin := Inspectable.new()
	twin.name = "Twin"
	twin.lines = PackedStringArray(["Another thing entirely."])
	twin.position = (docks.get_node(^"Sorted/InspectTavern") as Node2D).position
	docks.get_node(^"Sorted").add_child(twin)
	await get_tree().process_frame
	# F8: a usable interactable nobody can see, and a hook that sends nothing when used.
	var hidden := Node2D.new()
	hidden.name = "Hidden"
	hidden.visible = false
	docks.get_node(^"Sorted").add_child(hidden)
	var ghost := Inspectable.new()
	ghost.name = "Ghost"
	ghost.lines = PackedStringArray(["Nothing here."])
	hidden.add_child(ghost)
	var mute := docks.get_node(^"Sorted/Hanne/NpcHook") as NpcHook
	mute.character_id = &""
	await get_tree().process_frame
	var problems := shadow_problems(offered(docks), "broken")
	problems.append_array(phantom_problems(docks, "broken"))
	problems.append_array(action_problems("broken: Hanne", mute.verb, expected_result(mute), await _use(mute)))
	for node: Interactable in offered(docks):
		problems.append_array(result_problems(node, "broken: %s" % docks.get_path_to(node)))
	var watch := docks.get_node(^"Sorted/WatchBoxHook") as NpcHook
	var start := [watch.character_id, watch.dialogue]
	_leave(docks)
	problems.append_array(await conversation_problems("broken: watch box", start[0], start[1], "no_such_title"))
	problems.append_array(await conversation_problems("broken: empty", &"char_adrian",
			load("res://content/dialogue/slice_docks.dialogue"), ""))
	var text := "\n".join(problems)
	for expected: String in [
		"broken: Sorted/InspectNotices has an empty line",
		"broken: Exits/DoorToHq leads to a missing spawn loc_demo_hq/nowhere",
		"broken: Sorted/Stray is a kind with no known result",
		"broken: watch box: the dialogue has no title 'no_such_title'",
		"broken: InspectTavern and Twin share a point of use",
		"broken: Sorted/Hidden/Ghost is usable but not visible",
		"broken: Hanne: 'Talk' sent [], expected one talk",
	]:
		assert_str(text).contains(expected)


# --- Checks ---------------------------------------------------------------------------------------------

## The Interactables the player could use now: enabled, can be used, and shown.
static func offered(location: Location) -> Array[Interactable]:
	var found: Array[Interactable] = []
	for node: Node in location.find_children("*", "Interactable", true, false):
		var each := node as Interactable
		if each.enabled and each.can_interact() and each.is_visible_in_tree():
			found.append(each)
	return found


## Pairs of offered interactables within SHADOW_DISTANCE of each other that would do different things: the one the
## tie-break never picks can't be used.
static func shadow_problems(nodes: Array[Interactable], label: String) -> PackedStringArray:
	var problems := PackedStringArray()
	for i: int in nodes.size():
		for j: int in range(i + 1, nodes.size()):
			var a: Interactable = nodes[i]
			var b: Interactable = nodes[j]
			if a.global_position.distance_to(b.global_position) > SHADOW_DISTANCE or _same_result(a, b):
				continue
			problems.append("%s: %s and %s share a point of use (%s)" % [label, a.name, b.name, a.global_position])
	return problems


## Two NpcHooks opening the same conversation (the pay desk's two ways in) do the same thing.
static func _same_result(a: Interactable, b: Interactable) -> bool:
	if a is NpcHook and b is NpcHook:
		var x := a as NpcHook
		var y := b as NpcHook
		return x.dialogue == y.dialogue and x.dialogue_start == y.dialogue_start
	return false


## What using `node` shows, checked without using it.
static func result_problems(node: Interactable, label: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if node.verb.strip_edges().is_empty():
		problems.append("%s has no verb" % label)
	if node is Inspectable:
		var lines: PackedStringArray = (node as Inspectable).lines
		if lines.is_empty():
			problems.append("%s has no lines" % label)
		for line: String in lines:
			if line.strip_edges().is_empty():
				problems.append("%s has an empty line" % label)
				break
	elif node is NpcHook:
		var hook := node as NpcHook
		if hook.character_id == &"" or hook.dialogue == null:
			problems.append("%s has no character or no dialogue" % label)
	elif node is Door:
		var door := node as Door
		var registry := load(REGISTRY_PATH) as LocationRegistry
		if not registry.has_location(door.target_location):
			problems.append("%s leads to an unregistered location %s" % [label, door.target_location])
		else:
			var target := (load(registry.scene_path(door.target_location)) as PackedScene).instantiate() as Location
			if target.get_spawn(door.target_spawn) == null:
				problems.append("%s leads to a missing spawn %s/%s" % [label, door.target_location, door.target_spawn])
			target.free()
	elif node is SavePoint:
		var save := node as SavePoint
		var location := save.find_location()
		if location == null or location.get_spawn(save.spawn_id) == null:
			problems.append("%s saves at a missing spawn %s" % [label, save.spawn_id])
	elif node is FacilitySlot:
		var slot := node as FacilitySlot
		var facility: FacilityData = (load(FacilityRegistry.PATH) as FacilityRegistry).find(slot.facility_id)
		if facility == null or facility.description.strip_edges().is_empty():
			problems.append("%s has no facility description to show" % label)
	elif not node.get_script().get_global_name() in STATIONS:
		problems.append("%s is a kind with no known result" % label)
	return problems


## The conversation opens on a line (not an empty box) in the current state.
func conversation_problems(label: String, character_id: StringName, dialogue: Resource, title: String
		) -> PackedStringArray:
	var problems := PackedStringArray()
	var resource := dialogue as DialogueResource
	if resource == null:
		problems.append("%s: no dialogue" % label)
		return problems
	if not title.is_empty() and not resource.cues.has(title):
		problems.append("%s: the dialogue has no title '%s'" % [label, title])
		return problems
	var step: DialogueStep = await DialogueSession.new().start(resource, title, character_id)
	if step.is_end or step.text.strip_edges().is_empty():
		problems.append("%s: the conversation '%s' opens on nothing" % [label, title])
	return problems


## Interactables that could be used now (enabled, `can_interact`) but aren't seen: a prompt with nothing behind it.
static func phantom_problems(location: Location, label: String) -> PackedStringArray:
	var problems := PackedStringArray()
	for node: Node in location.find_children("*", "Interactable", true, false):
		var each := node as Interactable
		if each.enabled and each.can_interact() and not each.is_visible_in_tree():
			problems.append("%s: %s is usable but not visible" % [label, location.get_path_to(each)])
	return problems


## The result `node`'s kind promises: [kind, detail] (see _use); detail "*" means any.
static func expected_result(node: Interactable) -> Array:
	if node is Inspectable:
		return ["notice", "|".join((node as Inspectable).lines)]
	if node is NpcHook:
		var hook := node as NpcHook
		return ["talk", "%s %s %s" % [hook.character_id, hook.dialogue.resource_path, hook.dialogue_start]]
	if node is SavePoint:
		return ["save", ""]
	if node is FacilitySlot:
		return ["build", ""] if (node as FacilitySlot).can_build() else ["notice", "*"]
	if node is OperationsBoardStation:
		return ["board", ""]
	if node is RosterStation:
		return ["roster", ""]
	if node is MapTable:
		return ["map", ""]
	return ["?", ""]


## What using it sent (`got`, from _use) against what its kind promises (`want`, expected_result).
static func action_problems(label: String, verb: String, want: Array, got: Array[Array]) -> PackedStringArray:
	var problems := PackedStringArray()
	if got.size() != 1:
		problems.append("%s: '%s' sent %s, expected one %s" % [label, verb, got, want[0]])
	elif got[0][0] != want[0] or (want[1] != "*" and got[0][1] != want[1]):
		problems.append("%s: '%s' did %s, expected %s" % [label, verb, got[0], want])
	return problems


## Uses `path` in `id` from a fresh copy of `state`, checks the result is the one its kind promises, closes it as a
## player would, then, if it is still offered, uses it again and checks that it still does something.
func _use_twice(state: Array, id: StringName, path: NodePath) -> PackedStringArray:
	var problems := PackedStringArray()
	_enter_state(state)
	var location := await _entered(id, true)
	var node := location.get_node_or_null(path) as Interactable
	var label := "%s, %s: %s" % [state[0], id, path]
	if node == null or not node in offered(location):
		_leave(location)
		return problems  # offered only with Senses off (none today)
	var want: Array = expected_result(node)
	var verb := node.verb
	var got: Array[Array] = await _use(node)
	problems.append_array(action_problems(label, verb, want, got))
	if got.size() == 1:
		problems.append_array(await _close(got[0], label))
	await get_tree().process_frame
	if is_instance_valid(node) and node in offered(location):
		if node.verb.strip_edges().is_empty():
			problems.append("%s: offered again with no verb" % label)
		var again: Array[Array] = await _use(node)
		if again.is_empty():
			problems.append("%s: offered again as '%s' but does nothing" % [label, node.verb])
		elif again[0][0] == "talk":
			var parts := String(again[0][1]).split(" ")
			problems.append_array(await conversation_problems("%s (again)" % label, StringName(parts[0]),
					load(parts[1]), parts[2] if parts.size() > 2 else ""))
	_leave(location)
	return problems


## Uses `node` as the Interactor does and returns what was sent: [kind, detail] per result.
func _use(node: Interactable) -> Array[Array]:
	var got: Array[Array] = []
	var on_notice := func(lines: PackedStringArray) -> void: got.append(["notice", "|".join(lines)])
	var on_talk := func(character: StringName, dialogue: Resource, start: String) -> void:
		got.append(["talk", "%s %s %s" % [character, dialogue.resource_path if dialogue != null else "", start]])
	var on_save := func(_l: StringName, _s: StringName, _e: Error) -> void: got.append(["save", ""])
	var on_build := func(_f: StringName) -> void: got.append(["build", ""])
	var on_board := func() -> void: got.append(["board", ""])
	var on_roster := func() -> void: got.append(["roster", ""])
	var on_map := func() -> void: got.append(["map", ""])
	var pairs: Array[Array] = [[EventBus.inspect_requested, on_notice], [EventBus.npc_talk_requested, on_talk],
			[EventBus.save_point_used, on_save], [EventBus.facility_slot_used, on_build],
			[EventBus.operations_board_requested, on_board], [EventBus.roster_requested, on_roster],
			[EventBus.map_requested, on_map]]
	for pair: Array in pairs:
		(pair[0] as Signal).connect(pair[1])
	if node is SavePoint:
		(node as SavePoint).autosave_call = func(_l: StringName, _s: StringName) -> Error: return OK
	node.interact(null)
	await get_tree().process_frame
	for pair: Array in pairs:
		(pair[0] as Signal).disconnect(pair[1])
	return got


## Closes a result as a player would: the notice closed, the conversation played to its end (the last response at
## every choice, as the QA walk does). A problem if a conversation never ends.
func _close(result: Array, label: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if result[0] == "notice":
		EventBus.inspect_closed.emit()
	elif result[0] == "talk":
		var parts := String(result[1]).split(" ")
		var session := DialogueSession.new()
		var step: DialogueStep = await session.start(load(parts[1]), parts[2] if parts.size() > 2 else "",
				StringName(parts[0]))
		var guard: int = 0
		while not step.is_end:
			guard += 1
			if guard > 200:
				problems.append("%s: the conversation never ends" % label)
				break
			if step.responses.is_empty():
				step = await session.advance()
			else:
				step = await session.choose(step.responses.size() - 1)
	await get_tree().process_frame
	return problems


# --- Helpers --------------------------------------------------------------------------------------------

func _enter_state(state: Array) -> void:
	_d.restore()
	_d.install()
	for id: StringName in state[1]:
		_d.apply(id)
	for flag: StringName in state[2]:
		GameState.set_flag(flag)
	assert_str(_d.error).override_failure_message("state '%s': %s" % [state[0], _d.error]).is_empty()


func _entered(id: StringName, senses: bool = true) -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(id)
	var location := (load(path) as PackedScene).instantiate() as Location
	add_child(location)
	await get_tree().process_frame
	EventBus.senses_changed.emit(senses)
	await get_tree().process_frame
	await get_tree().process_frame
	return location


func _leave(location: Location) -> void:
	EventBus.senses_changed.emit(false)
	remove_child(location)
	location.free()
