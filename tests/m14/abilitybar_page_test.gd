extends GdUnitTestSuite
## The journal's Abilities page (M14 plan E13): every ability in bar order as a fixed card with its name, key or
## button for the device, Blood cost in words and what it does (`AbilityStatus.summary`), and how they combine
## (Grasp then Feed, Feed restoring Blood) only when those abilities exist. Fixed cards inside the 584×266 tab area.
## M14 §4B F7 (agent J): each card also says whether it can be used now; a free ability shows no cost (not "No
## Blood"); the cards stack full width and scroll inside the fixed page.

const PAGE_SCENE := "res://ui/hud/ability_page.tscn"
const Fakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")

var _layer: CanvasLayer
var _page: AbilityPage
var _abilities: Array[Fakes.FakeAbility] = []


func before() -> void:
	Fakes.install_actions()


func after() -> void:
	Fakes.remove_actions()


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_abilities = Fakes.six()
	for fake: Fakes.FakeAbility in _abilities:
		_layer.add_child(fake)
	_page = (load(PAGE_SCENE) as PackedScene).instantiate() as AbilityPage
	_layer.add_child(_page)


func after_test() -> void:
	_layer.free()


func test_each_ability_shows_name_key_cost_and_what_it_does_in_bar_order() -> void:
	_page.show_page(InputGlyphs.Device.KEYBOARD)
	var texts: PackedStringArray = _page.get_texts()
	var expected: Array[PackedStringArray] = [
		PackedStringArray(["Feed", "[F]", "Drink from a foe taken from behind or reeling.", "Ready"]),
		PackedStringArray(["Blood Veil", "[Shift]", "Dissolve into mist and reform a short way off.", "Ready"]),
		PackedStringArray(["Blood Bolt", "[I]", "Hurl a bolt of Blood; it breaks a wind-up.", "Ready"]),
		PackedStringArray(["Predatory Grasp", "[O]", "Tendrils pull a light enemy close.", "Ready"]),
		PackedStringArray(["Blood Frenzy", "[U]", "Faster, stronger blows for a few seconds.", "Ready"]),
		PackedStringArray(["Enhanced Senses", "[Q]", "See what others miss.", "Ready"]),
	]
	var flat: PackedStringArray = []
	for card: PackedStringArray in expected:
		flat.append_array(card)
	assert_array(Array(texts.slice(0, flat.size()))).is_equal(Array(flat))
	_page.show_page(InputGlyphs.Device.JOYPAD)
	texts = _page.get_texts()
	assert_bool(texts.has("(RT)")).is_true()
	assert_bool(texts.has("(LB)")).is_true()
	assert_bool(texts.has("[Shift]")).is_false()


func _free(id: StringName) -> void:
	for fake: Fakes.FakeAbility in _abilities:
		if is_instance_valid(fake) and fake.status.id == id:
			fake.free()


func test_fixed_cards_inside_the_tab_area_and_a_line_when_there_are_none() -> void:
	_page.show_page(InputGlyphs.Device.KEYBOARD)
	await get_tree().process_frame
	var rects: Array[Rect2] = _page.get_card_rects()
	assert_int(rects.size()).is_equal(6)
	for i: int in rects.size():
		# Entries on the notebook's two pages: within the page's width, never overlapping (addendum 3).
		assert_float(rects[i].position.x).is_greater_equal(0.0)
		assert_float(rects[i].end.x).is_less_equal(AbilityPage.SIZE.x)
		for j: int in range(i + 1, rects.size()):
			assert_bool(rects[i].intersects(rects[j])).is_false()
	assert_that(_page.size).is_equal(Vector2(AbilityPage.SIZE))
	# A2's icons, not glyphs, for the three abilities that remain (addendum 3, G2; the removed ones lost their art).
	for id: String in ["blood_veil", "enhanced_senses", "feed"]:
		var card: Node = _page.find_child("Card_" + id, true, false)
		assert_object((card.find_child("Icon", true, false) as TextureRect).texture).is_not_null()
		assert_object(card.find_child("Glyph", true, false)).is_null()
	for fake: Fakes.FakeAbility in _abilities:
		fake.free()
	_page.show_page(InputGlyphs.Device.KEYBOARD)
	assert_array(Array(_page.get_texts())).contains_exactly(["No abilities yet."])
	assert_that(_page.size).is_equal(Vector2(AbilityPage.SIZE))
