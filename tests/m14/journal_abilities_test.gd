extends GdUnitTestSuite
## The journal's Abilities tab (M14 §4B F7, F2; agent J): a card per ability with what it does, its key or button,
## its cost and cooldown and whether it can be used now. A free ability (`blood_cost` 0, no drain) shows no cost at
## all; a drain shows its rate. Up and down choose a card straight from the tab (no focus step) and scroll it into
## view; left and right still change tabs.

const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const PAGE_SCENE := "res://ui/hud/ability_page.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _abilities: Array[Fakes.FakeAbility] = []


func before() -> void:
	_keys.install()
	Fakes.install_actions()


func after() -> void:
	_keys.restore()
	Fakes.remove_actions()


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_abilities = Fakes.three()  # addendum 3 (G2): Blood Veil, Enhanced Senses and Feeding only
	for fake: Fakes.FakeAbility in _abilities:
		_layer.add_child(fake)


func after_test() -> void:
	_layer.free()
	get_tree().paused = false


func _fake(id: StringName) -> Fakes.FakeAbility:
	for fake: Fakes.FakeAbility in _abilities:
		if fake.status.id == id:
			return fake
	return null


## Addendum 3 (G3): no Blood meter, so no entry ever shows a cost, whatever its status still carries; each shows its
## cooldown when it has one and its state in words and role ink.
func test_entries_show_no_cost_only_cooldown_and_state() -> void:
	_fake(&"blood_veil").status.cooldown_total = 2.5
	_fake(&"enhanced_senses").status.active = true
	_fake(&"feed").status.cooldown_total = 4.0
	_fake(&"feed").status.unavailable_reason = AbilityStatus.REASON_COOLDOWN
	var page := (load(PAGE_SCENE) as PackedScene).instantiate() as AbilityPage
	_layer.add_child(page)
	page.show_page(InputGlyphs.Device.KEYBOARD)
	assert_array(_card_texts(page, &"blood_veil")).is_equal(["Blood Veil", "[Shift]",
			"Dissolve into mist and reform a short way off.", "Cooldown 2.5 s", "Ready"])
	assert_array(_card_texts(page, &"enhanced_senses")).is_equal(["Enhanced Senses", "[Q]", "See what others miss.",
			"Active"])
	assert_array(_card_texts(page, &"feed")).is_equal(["Feed", "[F]", "Drink from a foe taken from behind or reeling.",
			"Cooldown 4 s", "Recovering"])
	for text: String in page.get_texts():
		assert_str(text).not_contains(" Blood a second")
		assert_bool(text.ends_with(" Blood")).override_failure_message(text).is_false()
	var state := page.find_child("Card_enhanced_senses", true, false).find_child("State", true, false) as Label
	assert_that(state.get_theme_color(&"font_color")).is_equal(PaperInk.role_color(PixelUi.Role.VAMPIRIC))
	assert_object(page.find_child("Cost", true, false)).is_null()


func test_while_the_journal_holds_his_input_the_state_is_what_he_will_find_on_closing_it() -> void:
	for fake: Fakes.FakeAbility in _abilities:
		fake.status.unavailable_reason = AbilityStatus.REASON_BUSY  # what every ability reports under the journal
	_fake(&"feed").status.cooldown_left = 0.3
	var page := (load(PAGE_SCENE) as PackedScene).instantiate() as AbilityPage
	_layer.add_child(page)
	page.show_page(InputGlyphs.Device.KEYBOARD)
	var states: Array[String] = []
	for id: StringName in [&"blood_veil", &"enhanced_senses", &"feed"]:
		states.append(_card_texts(page, id)[-1])
	assert_array(states).is_equal(["Ready", "Ready", "Recovering"])
	for text: String in page.get_texts():
		assert_str(text).not_contains("Not now")


func test_up_and_down_choose_a_card_from_the_tab_and_left_right_still_change_tabs() -> void:
	var quests := FakeQuests.new()
	quests.registry = QuestRegistry.new()
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.quests = quests
	journal.item_registry = ItemRegistry.new()
	journal.transition_check = func() -> bool: return false
	_layer.add_child(journal)
	await _keys.press_later(Journal.ACTION)
	for i: int in 3:
		await _keys.press_later(&"move_right")
	assert_str(String(journal.get_tab())).is_equal("abilities")
	var page := journal.get_abilities_host().get_page() as AbilityPage
	assert_int(page.get_selected()).is_equal(0)
	assert_bool(_has_accent(page, 0)).is_true()
	for i: int in 8:
		await _keys.press_later(&"move_down")
	assert_int(page.get_selected()).is_equal(2)
	assert_bool(_has_accent(page, 2) and not _has_accent(page, 0)).is_true()
	assert_bool(journal.is_page_focused()).is_false()
	# The chosen card is scrolled into view inside the fixed page.
	await _keys.next_frame()
	var card := page.find_child("Card_feed", true, false) as Control  # the last entry, on the right page
	assert_bool(page.get_global_rect().grow(0.5).encloses(card.get_global_rect())).is_true()
	await _keys.press_later(&"interact")
	assert_bool(journal.is_page_focused()).is_false()
	await _keys.press_later(&"move_left")
	assert_str(String(journal.get_tab())).is_equal("pocket")
	journal.close()
	quests.free()


func _card_texts(page: AbilityPage, id: StringName) -> Array:
	return Array(AbilityPage.card_texts(page.find_child("Card_" + String(id), true, false)))


func _has_accent(page: AbilityPage, index: int) -> bool:
	var cards: Array[Node] = []
	for column: String in ["Scroll0", "Scroll1"]:  # the left page's entries, then the right's
		cards.append_array(page.get_node(NodePath(column)).find_children("Card_*", "PanelContainer", true, false))
	var style := (cards[index] as PanelContainer).get_theme_stylebox(&"panel") as StyleBoxFlat
	return style.border_color == AbilityPage.ACCENT
