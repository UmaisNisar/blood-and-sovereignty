extends GdUnitTestSuite
## M14 world, F8 (owner, 2026-11-08: prompts that appear but do nothing): the player's Interactor offers a prompt, and
## `interact` acts, only while Adrian is free to act (no input block, idle or walking) and only for something that can be
## seen. Mid-swing, mid-veil, while feeding or hurt the prompt is hidden and the key does nothing (M13: the prompt stayed
## up during a feed, and the key opened a conversation in the middle of it); once he is free again the prompt returns.
## An Interactable in a hidden subtree never gets a prompt. In a live scene with the real player (tests/m4's set-up).

const PLAYER_SCENE := "res://actors/player/player.tscn"
const FEET := Vector2(100, 100)
const BUSY: Array[Player.State] = [Player.State.ATTACK, Player.State.FEED, Player.State.HURT, Player.State.DASH,
		Player.State.ABILITY]

var _world: Node2D
var _player: Player
var _interactor: Interactor
var _prompt: String = ""
var _inspected: int = 0


func before_test() -> void:
	_prompt = ""
	_inspected = 0
	EventBus.interaction_prompt_changed.connect(_on_prompt)
	EventBus.inspect_requested.connect(_on_inspect)
	_world = auto_free(Node2D.new()) as Node2D
	get_tree().root.add_child(_world)
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_world.add_child(_player)
	_player.place_at(FEET, Vector2i.DOWN)
	_interactor = _player.get_node("Interactor") as Interactor


func after_test() -> void:
	_world.queue_free()
	EventBus.interaction_prompt_changed.disconnect(_on_prompt)
	EventBus.inspect_requested.disconnect(_on_inspect)


func test_no_prompt_and_no_action_while_adrian_is_busy() -> void:
	var desk := await _add_inspectable(_world)
	_interactor.refresh_target()
	assert_object(_interactor.target).is_same(desk)
	assert_str(_prompt).is_equal("Read")
	for state: Player.State in BUSY:
		_player.call(&"_set_state", Player.State.IDLE)
		_player.call(&"_set_state", state)
		_interactor.refresh_target()
		var label := Player.State.keys()[state] as String
		assert_str(_prompt).override_failure_message("the prompt shows during %s" % label).is_empty()
		assert_bool(_interactor.try_interact()).override_failure_message("interact acted during %s" % label) \
				.is_false()
		_player.call(&"_set_state", Player.State.IDLE)
		_interactor.refresh_target()
		assert_str(_prompt).override_failure_message("no prompt once free after %s" % label).is_equal("Read")
	assert_int(_inspected).is_equal(0)
	assert_bool(_interactor.try_interact()).is_true()
	assert_int(_inspected).is_equal(1)


func test_nothing_hidden_gets_a_prompt() -> void:
	var cover := Node2D.new()
	_world.add_child(cover)
	var desk := await _add_inspectable(cover)
	_interactor.refresh_target()
	assert_object(_interactor.target).is_same(desk)
	cover.visible = false
	_interactor.refresh_target()
	assert_object(_interactor.target).override_failure_message("a hidden interactable is the target").is_null()
	assert_str(_prompt).is_empty()
	assert_bool(_interactor.try_interact()).is_false()
	cover.visible = true
	_interactor.refresh_target()
	assert_str(_prompt).is_equal("Read")


func _add_inspectable(parent: Node) -> Inspectable:
	var made := Inspectable.new()
	made.verb = "Read"
	made.lines = PackedStringArray(["A page."])
	made.position = FEET + Vector2(0, 10)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	made.add_child(shape)
	parent.add_child(made)
	for i: int in 3:
		await get_tree().physics_frame
	return made


func _on_prompt(verb: String) -> void:
	_prompt = verb


func _on_inspect(_lines: PackedStringArray) -> void:
	_inspected += 1
