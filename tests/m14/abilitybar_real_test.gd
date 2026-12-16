extends GdUnitTestSuite
## The ability bar against the real player (M14 plan E13): every ability node on `player.tscn` that is in the group
## `player_ability` gets a slot through its real `get_status()`, and Blood Veil (agent B's, the first to implement the
## contract) shows its key and cooldown and no cost. Since addendum 3 (G2, G3) there are exactly three, Veil, Senses
## and Feeding, each with its own icon and key, and nothing on the bar is a cost.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const BAR_SCENE := "res://ui/hud/ability_bar.tscn"

var _world: World
var _layer: CanvasLayer
var _bar: AbilityBar
var _adrian: Player


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)
	_adrian = PLAYER_SCENE.instantiate()
	_world.add_child(_adrian)
	_adrian.place_at(Vector2(200, 200), Vector2i.RIGHT)
	# Enhanced Senses lives in Main, not on the player (main.tscn): the real bar sees it there.
	_world.add_child(EnhancedSenses.new())
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_bar = (load(BAR_SCENE) as PackedScene).instantiate() as AbilityBar
	_layer.add_child(_bar)
	_bar.set_process(false)
	await _world.frames(3)
	_bar.set_device(InputGlyphs.Device.KEYBOARD)


func after_test() -> void:
	_layer.free()
	if is_instance_valid(_world):
		_world.free()


func _veil_slot() -> AbilityBarSlot:
	return _slot(&"blood_veil")


func _slot(id: StringName) -> AbilityBarSlot:
	for slot: AbilityBarSlot in _bar.get_slots():
		if slot.get_status().id == id:
			return slot
	return null


func test_every_player_ability_in_the_group_has_a_slot_and_the_veil_shows_its_key_cost_and_cooldown() -> void:
	var grouped: int = 0
	for node: Node in get_tree().get_nodes_in_group(AbilityStatus.GROUP):
		grouped += 1 if _world.is_ancestor_of(node) else 0  # the player's abilities and Senses (Main's, here the world's)
	assert_int(_bar.get_slots().size()).is_equal(mini(grouped, AbilityBar.MAX_SLOTS))
	var slot := _veil_slot()
	assert_object(slot).is_not_null()
	assert_str(slot.get_key_text()).is_equal(AbilityBarSlot.key_text(&"dash", InputGlyphs.Device.KEYBOARD))
	assert_str(slot.get_key_text()).is_not_empty()
	var veil := _adrian.get_node(^"BloodVeil") as BloodVeil
	assert_bool(slot.is_dimmed()).is_false()
	assert_int(slot.get_cover_height()).is_equal(0)
	veil.press(true, Vector2.RIGHT)
	assert_bool(veil.is_travelling() or veil.try_start(Vector2.RIGHT)).is_true()
	_bar.refresh()
	assert_bool(slot.is_dimmed()).is_true()  # in mist: not again until it has reformed and recovered
	veil.cancel()  # stops the travel where it is (the player's state machine isn't driving it here); the cooldown starts
	_bar.refresh()
	assert_int(slot.get_cover_height()).is_equal(16)  # the cooldown runs from the reform
	assert_bool(slot.is_dimmed()).is_true()


func test_the_three_real_abilities_have_their_own_icons_and_keys_and_no_cost() -> void:
	var ids: Array[String] = []  # Strings: a StringName array doesn't sort alphabetically
	for slot: AbilityBarSlot in _bar.get_slots():
		ids.append(String(slot.get_status().id))
		var cell: Vector2i = slot.get_icon_cell()
		assert_bool(cell.x >= 0).override_failure_message(String(slot.get_status().id)).is_true()
		assert_object(slot.get_node_or_null(^"Content/Cost")).is_null()
	ids.sort()
	assert_array(ids).is_equal(["blood_veil", "enhanced_senses", "feed"])
	for pair: Array in [[&"blood_veil", &"dash"], [&"enhanced_senses", &"senses"], [&"feed", &"feed"]]:
		assert_str(_slot(pair[0]).get_key_text()).is_equal(AbilityBarSlot.key_text(pair[1], InputGlyphs.Device.KEYBOARD))


func test_the_page_lists_the_real_abilities_with_what_they_do_and_how_they_combine() -> void:
	var page := (load("res://ui/hud/ability_page.tscn") as PackedScene).instantiate() as AbilityPage
	_layer.add_child(page)
	page.show_page(InputGlyphs.Device.KEYBOARD)
	var statuses: Array[AbilityStatus] = page.read_statuses()
	assert_int(statuses.size()).is_equal(_bar.get_slots().size())
	var texts: PackedStringArray = page.get_texts()
	for status: AbilityStatus in statuses:
		assert_str(status.summary).override_failure_message(String(status.id)).is_not_empty()
		assert_bool(texts.has(status.display_name)).override_failure_message(String(status.id)).is_true()
		assert_bool(texts.has(status.summary)).override_failure_message(String(status.id)).is_true()
	var ids: Array[StringName] = []
	for status: AbilityStatus in statuses:
		ids.append(status.id)
	for text: String in texts:  # addendum 3 (G3): no Blood costs on the page
		assert_str(text).not_contains(" Blood a second")
