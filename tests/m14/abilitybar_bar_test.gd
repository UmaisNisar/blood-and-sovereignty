extends GdUnitTestSuite
## The ability bar (M14 plan E13, owner R4/§4A; addendum 3, G2 and G3: Adrian's three free abilities): one fixed slot
## per node in the group `player_ability`, in `hud_order`, at most three; the key or button for the last-used device
## (without brackets: the compact bar); **no cost anywhere**; a cooldown sweep (Veil); an "on" bar (Senses) or a
## timed one; dimmed when unavailable; a refused press shakes the slot and shows the reason's word; hidden in
## dialogue, menus and inspect notices; a fixed place that never covers the HUD, the interaction prompt or the
## hint card. Fake ability nodes stand in for agent A2's (AbilityStatus contract).

const BAR_SCENE := "res://ui/hud/ability_bar.tscn"
const Fakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")
const VIEW := Rect2(0, 0, 640, 360)

var _layer: CanvasLayer
var _bar: AbilityBar
var _abilities: Array[Fakes.FakeAbility] = []


func before() -> void:
	Fakes.install_actions()


func after() -> void:
	Fakes.remove_actions()


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_abilities = Fakes.three()
	for fake: Fakes.FakeAbility in _abilities:
		_layer.add_child(fake)
	_bar = (load(BAR_SCENE) as PackedScene).instantiate() as AbilityBar
	_layer.add_child(_bar)
	_bar.set_process(false)  # time and polling are driven by advance() and refresh() here
	_bar.refresh()


func after_test() -> void:
	_layer.free()


func _slot(id: StringName) -> AbilityBarSlot:
	for slot: AbilityBarSlot in _bar.get_slots():
		if slot.get_status().id == id:
			return slot
	return null


func _ability(id: StringName) -> Fakes.FakeAbility:
	for fake: Fakes.FakeAbility in _abilities:
		if fake.status.id == id:
			return fake
	return null


func _ids() -> PackedStringArray:
	var ids: PackedStringArray = []
	for slot: AbilityBarSlot in _bar.get_slots():
		ids.append(String(slot.get_status().id))
	return ids


func test_three_slots_in_hud_order_rebuilt_when_the_group_changes_and_never_more() -> void:
	assert_array(Array(_ids())).contains_exactly(["blood_veil", "enhanced_senses", "feed"])
	_ability(&"feed").hud_order = 0  # order is read when the group changes
	var senses: Fakes.FakeAbility = _ability(&"enhanced_senses")
	_layer.remove_child(senses)
	_abilities.erase(senses)
	senses.free()
	_bar.refresh()
	assert_array(Array(_ids())).contains_exactly(["feed", "blood_veil"])
	_layer.add_child(Fakes.ability(&"extra", "Extra Gift", &"test_ab_senses", 0, 99))
	_layer.add_child(Fakes.ability(&"late", "Later Gift", &"test_ab_senses", 0, 100))
	_bar.refresh()
	assert_int(AbilityBar.MAX_SLOTS).is_equal(3)
	assert_int(_bar.get_slots().size()).is_equal(AbilityBar.MAX_SLOTS)  # never wider than its fixed place
	assert_str(_ids()[AbilityBar.MAX_SLOTS - 1]).is_equal("extra")


func test_each_ability_shows_its_icon_from_the_sheet_and_an_unknown_one_a_placeholder_glyph() -> void:
	var columns: Dictionary[StringName, int] = {&"blood_veil": 0, &"enhanced_senses": 1, &"feed": 2}  # three only
	for id: StringName in columns:
		assert_that(_slot(id).get_icon_cell()).override_failure_message(String(id)).is_equal(Vector2i(columns[id], 0))
		assert_str(_slot(id).get_glyph_text()).is_equal("")
	_ability(&"feed").free()
	_layer.add_child(Fakes.ability(&"extra", "Extra Gift", &"test_ab_feed", 0, 0))
	_bar.refresh()
	assert_that(_slot(&"extra").get_icon_cell()).is_equal(Vector2i(-1, -1))
	assert_str(_slot(&"extra").get_glyph_text()).is_equal("Gi")


func test_keys_and_buttons_follow_the_last_used_device() -> void:
	assert_str(_slot(&"blood_veil").get_key_text()).is_equal("Shift")
	assert_str(_slot(&"enhanced_senses").get_key_text()).is_equal("Q")
	assert_str(_slot(&"feed").get_key_text()).is_equal("F")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	_bar._input(pad)
	_bar.refresh()
	assert_str(_slot(&"blood_veil").get_key_text()).is_equal("RT")
	assert_str(_slot(&"enhanced_senses").get_key_text()).is_equal("Y")
	assert_str(_slot(&"feed").get_key_text()).is_equal("LT")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	_bar._input(key)
	_bar.refresh()
	assert_str(_slot(&"blood_veil").get_key_text()).is_equal("Shift")


func test_no_cost_anywhere_and_the_cooldown_sweep() -> void:
	for slot: AbilityBarSlot in _bar.get_slots():
		var names: PackedStringArray = []
		for node: Node in slot.find_children("*", "", true, false):
			names.append(String(node.name))
		assert_bool(names.has("Cost") or names.has("CostTab")).override_failure_message(str(names)).is_false()
		for label: Node in slot.find_children("*", "Label", true, false):
			assert_bool(RegEx.create_from_string("[0-9]").search((label as Label).text) == null).is_true()
	var veil: Fakes.FakeAbility = _ability(&"blood_veil")
	veil.status.cooldown_total = 1.6
	for pair: Array in [[1.6, 16], [0.8, 8], [0.01, 1], [0.0, 0]]:
		veil.status.cooldown_left = pair[0]
		_bar.refresh()
		assert_int(_slot(&"blood_veil").get_cover_height()).override_failure_message(str(pair)).is_equal(pair[1])


func test_senses_on_shows_a_full_bar_and_a_timed_effect_a_shrinking_one() -> void:
	var senses: Fakes.FakeAbility = _ability(&"enhanced_senses")
	assert_int(_slot(&"enhanced_senses").get_active_width()).is_equal(-1)
	assert_that(_slot(&"enhanced_senses").get_border_color()).is_equal(AbilityBarSlot.REST_BORDER)
	senses.status.active = true
	_bar.refresh()
	assert_int(_slot(&"enhanced_senses").get_active_width()).is_equal(AbilityBarSlot.ACTIVE_RECT.size.x)
	assert_that(_slot(&"enhanced_senses").get_border_color()).is_equal(AbilityBarSlot.CRIMSON_4)
	senses.status.active = false
	_bar.refresh()
	assert_int(_slot(&"enhanced_senses").get_active_width()).is_equal(-1)
	var veil: Fakes.FakeAbility = _ability(&"blood_veil")  # the contract still allows a timed effect
	veil.status.active = true
	veil.status.active_left = 6.0
	_bar.refresh()
	assert_int(_slot(&"blood_veil").get_active_width()).is_equal(AbilityBarSlot.ACTIVE_RECT.size.x)
	veil.status.active_left = 3.0
	_bar.refresh()
	assert_int(_slot(&"blood_veil").get_active_width()).is_equal(AbilityBarSlot.ACTIVE_RECT.size.x / 2)
	veil.status.active_left = 0.05
	_bar.refresh()
	assert_int(_slot(&"blood_veil").get_active_width()).is_equal(1)


func test_unavailable_dims_and_a_refused_press_shakes_and_names_the_reason() -> void:
	var veil: Fakes.FakeAbility = _ability(&"blood_veil")
	assert_bool(_slot(&"blood_veil").is_dimmed()).is_false()
	veil.status.unavailable_reason = AbilityStatus.REASON_COOLDOWN
	_bar.refresh()
	assert_bool(_slot(&"blood_veil").is_dimmed()).is_true()
	assert_that(_slot(&"blood_veil").get_icon_cell()).is_equal(Vector2i(0, 1))  # the greyed cell
	assert_str(_slot(&"blood_veil").get_key_text()).is_equal("Shift")  # the key stays readable
	assert_str(_bar.get_word()).is_equal("")
	veil.use_refused.emit(AbilityStatus.REASON_COOLDOWN)
	assert_str(_bar.get_word()).is_equal("Cooldown")
	assert_bool(_slot(&"blood_veil").is_shaking()).is_true()
	assert_that(_slot(&"blood_veil").get_border_color()).is_equal(AbilityBarSlot.CRIMSON_5)
	assert_bool(_slot(&"feed").is_shaking()).is_false()
	_bar.advance(0.06)
	assert_int(_slot(&"blood_veil").get_content_offset()).is_not_equal(0)
	var slot_rect: Rect2 = _slot(&"blood_veil").get_global_rect()
	var word := Rect2(_bar.get_global_position() + _bar.get_word_position(), Vector2(AbilityBar.WORD_SIZE))
	assert_float(word.end.y).is_less_equal(slot_rect.position.y)  # above the slot, not over it
	assert_bool(VIEW.encloses(word)).is_true()
	_bar.advance(AbilityBarSlot.SHAKE_SECONDS)
	assert_bool(_slot(&"blood_veil").is_shaking()).is_false()
	assert_int(_slot(&"blood_veil").get_content_offset()).is_equal(0)
	assert_that(_slot(&"blood_veil").get_border_color()).is_equal(AbilityBarSlot.REST_BORDER)
	_bar.advance(_bar.word_seconds)
	assert_str(_bar.get_word()).is_equal("")
	var words: Dictionary[StringName, String] = {AbilityStatus.REASON_COOLDOWN: "Cooldown",
			AbilityStatus.REASON_BLOCKED: "Blocked", AbilityStatus.REASON_NO_TARGET: "No target",
			AbilityStatus.REASON_BUSY: "Not now", &"blood": "Not now", &"other": "Not now"}
	for reason: StringName in words:
		_ability(&"feed").use_refused.emit(reason)
		assert_str(_bar.get_word()).is_equal(words[reason])


func test_hidden_in_dialogue_menus_and_inspect_notices_and_without_abilities() -> void:
	assert_bool(_bar.is_shown()).is_true()
	for pair: Array in [[EventBus.dialogue_started, [&"char_test"], EventBus.dialogue_ended, [&"char_test"]],
			[EventBus.menu_opened, [&"journal"], EventBus.menu_closed, [&"journal"]],
			[EventBus.inspect_requested, [PackedStringArray(["A page."])], EventBus.inspect_closed, []]]:
		(pair[0] as Signal).emit.callv(pair[1])
		_bar.refresh()
		assert_bool(_bar.is_shown()).override_failure_message(str(pair[0])).is_false()
		(pair[2] as Signal).emit.callv(pair[3])
		_bar.refresh()
		assert_bool(_bar.is_shown()).is_true()
	for fake: Fakes.FakeAbility in _abilities:
		fake.free()
	_abilities.clear()
	_bar.refresh()
	assert_bool(_bar.is_shown()).is_false()


func test_a_fixed_place_that_never_moves_and_covers_no_other_hud() -> void:
	var before: Array[Rect2] = []
	for i: int in _bar.get_slots().size():
		var rect: Rect2 = _bar.get_slots()[i].get_global_rect()
		before.append(rect)
		assert_that(rect.size).is_equal(Vector2(AbilityBarSlot.SIZE))
		assert_float(rect.position.x).is_equal(8.0 + i * AbilityBar.SLOT_STEP)
		assert_bool(VIEW.encloses(rect)).is_true()
	var veil: Fakes.FakeAbility = _ability(&"blood_veil")
	veil.status.display_name = "A Much Longer Ability Name"
	veil.status.cooldown_total = 2.0
	veil.status.cooldown_left = 1.0
	veil.status.unavailable_reason = AbilityStatus.REASON_COOLDOWN
	_bar.refresh()
	for i: int in _bar.get_slots().size():
		assert_that(_bar.get_slots()[i].get_global_rect()).is_equal(before[i])
	var bar := _bar.get_global_rect()
	assert_that(bar.size).is_equal(Vector2(AbilityBar.BAR_SIZE))
	assert_float(bar.end.y).is_equal(354.0)
	var others: Dictionary[String, Rect2] = {"hud": Rect2(8, 8, Hud.BOX_SIZE.x, Hud.BOX_SIZE.y)}
	for scene: String in ["res://ui/prompt/interaction_prompt.tscn", "res://ui/notice/hint_card.tscn"]:
		var other := (load(scene) as PackedScene).instantiate() as Control
		_layer.add_child(other)
		others[scene] = other.get_global_rect()
	for key: String in others:
		assert_bool(bar.intersects(others[key])).override_failure_message(key).is_false()


func test_waiting_for_a_target_is_not_dimmed_and_a_feeding_opening_blinks_once() -> void:
	var feed: Fakes.FakeAbility = _ability(&"feed")
	feed.status.unavailable_reason = AbilityStatus.REASON_NO_TARGET
	_bar.refresh()
	_bar.advance(AbilityBarSlot.OPENING_SECONDS)
	assert_bool(_slot(&"feed").is_dimmed()).is_false()
	assert_that(_slot(&"feed").get_icon_cell().y).is_equal(0)
	assert_bool(_slot(&"feed").is_opening()).is_false()
	feed.status.unavailable_reason = AbilityStatus.REASON_NONE  # an open enemy in reach
	_bar.refresh()
	assert_bool(_slot(&"feed").is_opening()).is_true()
	assert_that(_slot(&"feed").get_border_color()).is_equal(AbilityBarSlot.CANDLE_4)
	assert_bool(_slot(&"blood_veil").is_opening()).is_false()  # only Feed's opening blinks
	_bar.advance(AbilityBarSlot.OPENING_STEP)
	assert_that(_slot(&"feed").get_border_color()).is_equal(AbilityBarSlot.BONE_3)
	_bar.advance(AbilityBarSlot.OPENING_SECONDS)
	_bar.refresh()
	assert_bool(_slot(&"feed").is_opening()).is_false()
	assert_that(_slot(&"feed").get_border_color()).is_equal(AbilityBarSlot.REST_BORDER)
	_bar.refresh()  # still available: no second blink
	assert_bool(_slot(&"feed").is_opening()).is_false()


func test_a_steady_state_writes_no_label_and_a_change_writes_only_its_own() -> void:
	_ability(&"feed").status.unavailable_reason = AbilityStatus.REASON_BUSY  # one dimmed slot too
	_bar.refresh()
	var before: Array[int] = []
	for slot: AbilityBarSlot in _bar.get_slots():
		before.append(slot.label_writes)
	for frame: int in 5:
		_bar.refresh()
	for i: int in _bar.get_slots().size():
		assert_int(_bar.get_slots()[i].label_writes).override_failure_message(str(i)).is_equal(before[i])
	_ability(&"blood_veil").status.display_name = "Blood Mist"  # the placeholder glyph's source; the icon stays
	_ability(&"feed").status.unavailable_reason = AbilityStatus.REASON_NONE
	_bar.refresh()
	assert_int(_slot(&"feed").label_writes - before[2]).is_equal(1)  # the key's colour only
	assert_int(_slot(&"enhanced_senses").label_writes).is_equal(before[1])
