extends GdUnitTestSuite
## SensesReveal (M7 plan D6): while Senses is off its parent is hidden and every Interactable in it disabled
## (collision layers untouched); while on, shown and enabled. With a PresenceCondition the parent is present
## only when both allow it, in any order of changes and whichever comes first in the tree, and an absent
## ancestor counts too. The player's Interactor can't target the clue while Senses is off.

const PLAYER_SCENE := "res://actors/player/player.tscn"
const FEET := Vector2(100, 100)
const FLAG := &"flag_test_reveal"
const MAX_FRAMES := 20

var _world: Node2D
var _added_interact: bool = false


func before() -> void:
	if not InputMap.has_action(&"interact"):
		InputMap.add_action(&"interact")
		_added_interact = true


func after() -> void:
	if _added_interact:
		InputMap.erase_action(&"interact")


func before_test() -> void:
	GameState.reset()
	_world = Node2D.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	_world.free()
	GameState.reset()


## An Inspectable clue with a sprite, a PresenceCondition on FLAG (before or after the reveal, or none) and a
## SensesReveal, at `position` in `parent`.
func _clue(presence: String = "", parent: Node = null, position: Vector2 = FEET + Vector2(0, 10)) -> Inspectable:
	var clue := Inspectable.new()
	clue.name = "Clue"
	clue.lines = PackedStringArray(["A smear of wax."])
	clue.position = position
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 4.0
	shape.shape = circle
	clue.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	var pixels := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	pixels.fill(Color("#B9AE98"))
	sprite.texture = ImageTexture.create_from_image(pixels)
	clue.add_child(sprite)
	if presence == "before":
		clue.add_child(_presence())
	var reveal := SensesReveal.new()
	reveal.name = "SensesReveal"
	clue.add_child(reveal)
	if presence == "after":
		clue.add_child(_presence())
	(parent if parent != null else _world).add_child(clue)
	return clue


func _presence() -> PresenceCondition:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = FLAG
	var presence := PresenceCondition.new()
	presence.conditions = [condition]
	return presence


func _assert_shown(clue: Interactable, shown: bool, step: String) -> void:
	assert_bool(clue.visible).override_failure_message("%s: visible should be %s" % [step, shown]).is_equal(shown)
	assert_bool(clue.enabled).override_failure_message("%s: enabled should be %s" % [step, shown]).is_equal(shown)
	assert_int(clue.collision_layer).override_failure_message("%s: layer changed" % step).is_equal(
			Interactable.INTERACT_LAYER_BIT)


func _senses(on: bool) -> void:
	EventBus.senses_changed.emit(on)


# --- Alone ----------------------------------------------------------------------------------------------

func test_it_is_hidden_and_disabled_while_senses_is_off_and_shown_and_enabled_while_on() -> void:
	var clue := _clue()
	await get_tree().process_frame
	_assert_shown(clue, false, "off")
	_senses(true)
	_assert_shown(clue, true, "on")
	assert_bool((clue.get_node(^"SensesReveal") as SensesReveal).is_revealed()).is_true()
	_senses(false)
	_assert_shown(clue, false, "off again")


func test_every_interactable_inside_the_parent_follows_it() -> void:
	var group := Node2D.new()
	var first := Inspectable.new()
	var second := Inspectable.new()
	group.add_child(first)
	first.add_child(second)
	group.add_child(SensesReveal.new())
	_world.add_child(group)
	await get_tree().process_frame
	assert_bool(group.visible or first.enabled or second.enabled).is_false()
	_senses(true)
	assert_bool(group.visible and first.enabled and second.enabled).is_true()


func test_a_clue_loaded_while_senses_is_on_starts_revealed() -> void:
	var senses := EnhancedSenses.new()
	senses.transition_check = func() -> bool: return false
	_world.add_child(senses)
	senses.set_active(true, true)
	var clue := _clue()
	await get_tree().process_frame
	_assert_shown(clue, true, "loaded during Senses")
	senses.set_active(false)
	_assert_shown(clue, false, "after Senses")


# --- With a PresenceCondition ----------------------------------------------------------------------------

func test_with_a_presence_condition_it_is_present_only_when_both_allow_it() -> void:
	var clue := _clue("before")
	await get_tree().process_frame
	_assert_shown(clue, false, "flag unset, Senses off")
	_senses(true)
	_assert_shown(clue, false, "flag unset, Senses on")
	GameState.set_flag(FLAG)
	_assert_shown(clue, true, "flag set, Senses on")
	GameState.clear_flag(FLAG)
	_assert_shown(clue, false, "flag cleared, Senses on")
	_senses(false)
	GameState.set_flag(FLAG)  # PresenceCondition restores what it saved (shown): SensesReveal must win
	_assert_shown(clue, false, "flag set, Senses off")
	await get_tree().process_frame
	_assert_shown(clue, false, "flag set, Senses off, a frame later")
	_senses(true)
	_assert_shown(clue, true, "flag set, Senses on again")


func test_the_rule_holds_whichever_comes_first_in_the_tree() -> void:
	var clue := _clue("after")
	await get_tree().process_frame
	_senses(true)
	GameState.set_flag(FLAG)
	await get_tree().process_frame
	_assert_shown(clue, true, "both allow")
	GameState.clear_flag(FLAG)
	_senses(false)
	GameState.set_flag(FLAG)
	await get_tree().process_frame
	_assert_shown(clue, false, "Senses off after a restore")
	_senses(true)
	GameState.clear_flag(FLAG)
	await get_tree().process_frame
	_assert_shown(clue, false, "absent")


func test_an_absent_ancestor_keeps_it_hidden_and_disabled() -> void:
	var room := Node2D.new()
	room.add_child(_presence())
	_world.add_child(room)
	var clue := _clue("", room)
	await get_tree().process_frame
	_senses(true)
	assert_bool(clue.enabled).is_false()
	assert_bool(clue.is_visible_in_tree()).is_false()
	GameState.set_flag(FLAG)
	await get_tree().process_frame
	assert_bool(clue.enabled).is_true()
	assert_bool(clue.is_visible_in_tree()).is_true()


# --- The player's Interactor -----------------------------------------------------------------------------

func test_the_interactor_cannot_target_it_while_senses_is_off() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_world.add_child(player)
	player.place_at(FEET, Vector2i.DOWN)
	var interactor := player.get_node(^"Interactor") as Interactor
	var clue := _clue()
	for i: int in 4:
		await get_tree().physics_frame
	assert_object(interactor.target).is_null()
	assert_bool(interactor.try_interact()).is_false()
	_senses(true)
	assert_bool(await _until(func() -> bool: return interactor.target == clue)).is_true()
	_senses(false)
	assert_bool(await _until(func() -> bool: return interactor.target == null)).is_true()
	assert_bool(interactor.try_interact()).is_false()


func _until(condition: Callable) -> bool:
	for i: int in MAX_FRAMES:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()
