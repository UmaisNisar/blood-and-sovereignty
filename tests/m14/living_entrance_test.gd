extends GdUnitTestSuite
## M14 addendum 4 (H7; agent L): the Factor's entrance. Walking into the office (the trigger's area) holds Adrian's
## input for a short beat, turns the Factor to him with his gesture, then opens the entrance title through his own
## hook; input returns. Once per story state: it only checks `flag_slice_factor_met`, which the title's first line
## sets (content, so a save keeps it and a load from before it doesn't); never when he is dead or gone, hidden, or the
## title is missing. Built on a small room with a stub title (tests/m14/fixtures/living_entrance_stub.dialogue), and
## checked once against the built warehouse's wiring.

const NPC_SCENE := "res://actors/npcs/npc.tscn"
const PLAYER_SCENE := "res://actors/player/player.tscn"
const STUB := "res://tests/m14/fixtures/living_entrance_stub.dialogue"
const WAREHOUSE := "res://world/locations/slice/warehouse.tscn"
const TITLE := "factor_entrance"
const MET := &"flag_slice_factor_met"
const DEAD := &"flag_slice_factor_dead"
const FACTOR := &"char_slice_factor"

var _talks: Array[Array] = []
var _root: Node2D = null


func before_test() -> void:
	GameState.reset()
	_talks.clear()
	EventBus.npc_talk_requested.connect(_on_talk)
	_root = Node2D.new()
	add_child(_root)


func after_test() -> void:
	EventBus.npc_talk_requested.disconnect(_on_talk)
	if is_instance_valid(_root):
		_root.free()
	GameState.reset()


func test_walking_in_plays_the_beat_then_opens_the_entrance() -> void:
	var made := _room()
	var trigger: NpcEntranceTrigger = made["trigger"]
	var factor: Npc = made["factor"]
	var player: Player = made["player"]
	player.place_at(Vector2(100, 200), Vector2i.UP)
	await _physics(3)
	assert_bool(trigger.is_playing()).is_false()
	player.place_at(Vector2(100, 100), Vector2i.UP)  # into the doorway
	assert_bool(await _until(trigger.is_playing)).override_failure_message("entering did not start it").is_true()
	assert_bool(player.is_input_enabled()).override_failure_message("Adrian kept control in the beat").is_false()
	# Turned to Adrian (he faced the room, down, before).
	assert_object(factor.start_facing).is_equal((player.global_position - factor.global_position).normalized())
	assert_bool(factor.is_acting()).is_true()  # his gesture (or its hop)
	assert_array(_talks).is_empty()
	assert_bool(await _until(func() -> bool: return not _talks.is_empty())).is_true()
	assert_array(_talks[0]).is_equal([FACTOR, load(STUB), TITLE])
	assert_bool(player.is_input_enabled()).override_failure_message("control did not come back").is_true()
	assert_bool(GameState.has_flag(MET)).override_failure_message("the trigger wrote state itself").is_false()


func test_it_plays_once_per_story_state() -> void:
	var made := _room()
	var trigger: NpcEntranceTrigger = made["trigger"]
	var player: Player = made["player"]
	assert_bool(trigger.try_fire(player)).is_true()
	assert_bool(trigger.try_fire(player)).override_failure_message("fired twice in one beat").is_false()
	assert_bool(await _until(func() -> bool: return not _talks.is_empty())).is_true()
	GameState.set_flag(MET)  # the title's first line, csq_slice_factor_met
	assert_str(trigger.refusal()).is_equal("already played")
	assert_bool(trigger.try_fire(player)).is_false()
	# A save from after it keeps the flag; a load from before it doesn't have it, so it plays there.
	var after: Dictionary = GameState.to_save_data()
	GameState.reset()
	assert_str(trigger.refusal()).is_empty()
	GameState.load_save_data(after)
	assert_str(trigger.refusal()).is_equal("already played")


func test_it_never_plays_when_he_is_gone_hidden_or_the_title_is_missing() -> void:
	var made := _room()
	var trigger: NpcEntranceTrigger = made["trigger"]
	var factor: Npc = made["factor"]
	assert_str(trigger.refusal()).is_empty()
	GameState.set_flag(DEAD)
	assert_str(trigger.refusal()).is_equal("conditions")
	GameState.clear_flag(DEAD)
	factor.visible = false
	assert_str(trigger.refusal()).is_equal("no one there")
	factor.visible = true
	trigger.title = "no_such_title"
	assert_str(trigger.refusal()).is_equal("no title")
	assert_bool(trigger.try_fire(made["player"] as Player)).is_false()
	assert_array(_talks).is_empty()


func test_the_built_warehouse_wires_it_to_the_factor_and_the_real_title() -> void:
	GameState.set_flag(&"flag_slice_active")
	var location := (load(WAREHOUSE) as PackedScene).instantiate() as Node2D
	_root.add_child(location)
	await _physics(2)
	var trigger := location.find_child("FactorEntrance", true, false) as NpcEntranceTrigger
	assert_object(trigger).override_failure_message("no FactorEntrance in the warehouse").is_not_null()
	if trigger == null:
		return
	assert_str(String(trigger.done_flag)).is_equal(String(MET))
	assert_str(trigger.title).is_equal(TITLE)
	assert_str(String((trigger.get_node(trigger.npc_path) as Npc).name)).is_equal("Factor")
	assert_str(trigger.refusal()).is_empty()
	GameState.set_flag(&"flag_slice_factor_deceived")
	assert_str(trigger.refusal()).is_not_empty()
	GameState.clear_flag(&"flag_slice_factor_deceived")
	GameState.set_flag(MET)
	assert_str(trigger.refusal()).is_equal("already played")


## Review (S2): a frame planted before Adrian ever walks in settles the night with the Factor; the entrance must not
## reopen his offer (it could overwrite the outcome).
func test_a_settled_outcome_keeps_the_built_entrance_shut() -> void:
	GameState.set_flag(&"flag_slice_active")
	var location := (load(WAREHOUSE) as PackedScene).instantiate() as Node2D
	_root.add_child(location)
	await _physics(2)
	var trigger := location.find_child("FactorEntrance", true, false) as NpcEntranceTrigger
	assert_str(trigger.refusal()).is_empty()
	GameState.apply_consequence(&"csq_slice_frame_planted", &"test")
	assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).override_failure_message("frame removed him") 			.is_false()
	assert_str(trigger.refusal()).is_equal("conditions")


func _room() -> Dictionary:
	var factor := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	var character := CharacterData.new()
	character.id = FACTOR
	factor.character = character
	factor.dialogue = Resource.new()
	factor.position = Vector2(60, 80)
	factor.start_facing = Vector2.DOWN
	_root.add_child(factor)
	var trigger := NpcEntranceTrigger.new()
	trigger.position = Vector2(100, 100)
	trigger.collision_layer = CombatLayers.TRIGGER
	trigger.collision_mask = CombatLayers.PLAYER
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(32, 24)
	shape.shape = box
	trigger.add_child(shape)
	trigger.dialogue = load(STUB)
	trigger.title = TITLE
	trigger.done_flag = MET
	var dead := ConditionData.new()
	dead.type = ConditionData.Type.FLAG_SET
	dead.subject = DEAD
	dead.negate = true
	var conditions: Array[ConditionData] = [dead]
	trigger.conditions = conditions
	trigger.beat_seconds = 0.15
	_root.add_child(trigger)
	trigger.npc_path = trigger.get_path_to(factor)
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	player.position = Vector2(100, 220)
	_root.add_child(player)
	return {"factor": factor, "trigger": trigger, "player": player}


func _on_talk(character_id: StringName, dialogue: Resource, start: String) -> void:
	_talks.append([character_id, dialogue, start])


func _physics(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(check: Callable, frames: int = 300) -> bool:
	for i: int in frames:
		if check.call():
			return true
		await get_tree().process_frame
	return bool(check.call())
