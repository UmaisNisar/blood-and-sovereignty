extends GdUnitTestSuite
## M14 addendum 3, G6 (agent UI2): the operations board as a physical planning surface. Information (title,
## resources, the explanation, section headings, the dossier) is written straight on the board and never framed;
## the only selectable things are the choices: paper cards, the "Who goes" tag and the crimson seal. A card shows
## selected, chosen and unavailable states; the seal is unavailable until something is planned and closes the board
## with the plan kept; the dossier tells what is planned, why, what Adrian knows, the risks and what the choice
## changes (the briefing convention, OperationsBoardDossier). At night nothing is selectable. Keyboard and gamepad
## drive it, and nothing clips. Fake NightCycle and Headquarters.

const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")
const BRIEFED := &"op_t_warehouse"
const BRIEFING := "Sable's warehouse at the east end of the quay.\nWhy: Ida says the people taken from the quay are" \
		+ " held there tonight.\nKnown: Two guards on the gate; a grate at the back.\nRisk: If the alarm goes up, the" \
		+ " captives may be moved.\nChanges: Freeing them may turn the quay against Sable."

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _cycle: Fakes.FakeNightCycle
var _hq: Fakes.FakeHeadquarters
var _board: OperationsBoard


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_cycle = Fakes.FakeNightCycle.new()
	var operations := Fakes.demo_operations()
	operations.insert(0, Fakes.operation(BRIEFED, "The Sable warehouse", OperationData.Template.INFILTRATION,
			&"loc_t_street", BRIEFING))
	_cycle.offered = operations
	_cycle.operation_registry.operations = operations
	_hq = Fakes.FakeHeadquarters.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_cycle, _hq]:
		_layer.add_child(node)
	_board = (load("res://ui/hq/operations_board.tscn") as PackedScene).instantiate() as OperationsBoard
	_board.night_cycle = _cycle
	_board.headquarters = _hq
	_board.location_registry = Fakes.locations()
	_layer.add_child(_board)


func after_test() -> void:
	_layer.free()
	get_tree().paused = false


## Whether `node` is (or is inside) one of the board's choices.
func _in_choice(node: Node, choices: Array[Control]) -> bool:
	for choice: Control in choices:
		if node == choice or choice.is_ancestor_of(node):
			return true
	return false


func test_only_choices_are_framed_and_selectable_and_information_is_plain_writing() -> void:
	_board.open()
	await get_tree().process_frame
	var choices := _board.get_choice_controls()
	assert_int(choices.size()).is_equal(6 + 1)  # six cards and the seal
	for choice: Control in choices:
		assert_bool(choice is OperationCard or choice is OperationsBoardSeal).override_failure_message(str(choice)) \
				.is_true()
	var box := _board.get_node(^"Box") as Panel
	for panel: Node in box.find_children("*", "Panel", true, false):
		assert_bool(_in_choice(panel, choices)).override_failure_message("a frame that is no choice: %s" % panel.name) \
				.is_true()
	var information: Array[String] = []
	for label: Node in box.find_children("*", "Label", true, false):
		if not _in_choice(label, choices) and not (label as Label).text.is_empty():
			information.append((label as Label).text)
	for text: String in ["Operations board", "Your approach tonight", "Work for your contacts",
			"Why Adrian goes", "What Adrian knows", "Risks", "What this changes"]:
		assert_bool(text in information).override_failure_message(text).is_true()
	assert_bool(">" in information).override_failure_message("a cursor outside a choice").is_false()


func test_the_dossier_says_what_why_what_is_known_the_risks_and_what_the_choice_changes_in_order() -> void:
	_board.open()
	var dossier := _board.get_dossier()
	var expected: Array[String] = ["The Sable warehouse", "Infiltration, The street",
			"Sable's warehouse at the east end of the quay.", "Why Adrian goes",
			"Ida says the people taken from the quay are held there tonight.", "What Adrian knows",
			"Two guards on the gate; a grate at the back.", "Risks", "If the alarm goes up, the captives may be moved.",
			"What this changes", "Freeing them may turn the quay against Sable.", OperationsBoardDossier.PLAYABLE_CHANGES]
	assert_array(Array(dossier)).is_equal(expected)
	await _keys.press_later(&"move_down")  # a plain briefing still says what planning changes
	assert_array(Array(_board.get_dossier())).contains(["Find out who broke the seal on the letter.",
			"What this changes", OperationsBoardDossier.PLAYABLE_CHANGES])
	_board.select_note(&"op_t_rumour")
	assert_array(Array(_board.get_dossier())).contains([OperationsBoardDossier.ASSIGNMENT_CHANGES])
	for text: String in _board.get_texts():
		if text.to_lower().contains("notoriety"):
			fail(text)


func test_a_card_shows_selected_chosen_and_unavailable_states_not_by_colour_alone() -> void:
	_board.open()
	var card := _board.get_note(BRIEFED)
	var other := _board.get_note(&"op_t_seal")
	assert_bool(card.is_selected()).is_true()
	assert_int(card.get_edge_width()).is_equal(2)
	assert_int(other.get_edge_width()).is_equal(1)
	assert_str((card.get_node(^"Cursor") as Label).text).is_equal(">")
	assert_str((other.get_node(^"Cursor") as Label).text).is_empty()
	await _keys.press_later(&"interact")
	card = _board.get_note(BRIEFED)  # the board redraws its cards on a change
	other = _board.get_note(&"op_t_seal")
	assert_bool(card.is_chosen()).is_true()
	assert_str(card.get_mark()).is_equal("Planned")
	assert_object((card.get_node(^"Pin") as TextureRect).texture).is_same(OperationCard.pin_texture(true))
	assert_object((other.get_node(^"Pin") as TextureRect).texture).is_same(OperationCard.pin_texture(false))
	_cycle.offered = _cycle.offered.filter(func(o: OperationData) -> bool: return o.id != &"op_t_guard")
	_board.select_note(&"op_t_guard")
	_board.choose()  # NightCycle refuses it now
	var refused := _board.get_note(&"op_t_guard")
	assert_bool(refused.is_unavailable()).is_true()
	assert_str(refused.get_mark()).is_equal("Not tonight")
	assert_bool((refused.get_node(^"Pin") as Control).visible).is_false()
	assert_str(_board.get_message()).is_equal("That can't be planned now.")


func test_the_seal_is_unavailable_until_a_plan_exists_then_closes_the_board_with_the_plan_kept() -> void:
	_board.open()
	for _i: int in 10:
		await _keys.press_later(&"move_down")
	assert_bool(_board.is_confirm_selected()).is_true()
	assert_bool(_board.get_seal().is_selected()).is_true()
	assert_bool(_board.get_seal().is_available()).is_false()
	assert_str(_board.get_hint()).is_equal("[E] Seal the plan  [Esc] Back")
	await _keys.press_later(&"interact")
	assert_bool(_board.is_open()).is_true()
	assert_str(_board.get_message()).is_equal("Choose an approach first, or go back.")
	assert_array(Array(_board.get_dossier())).contains(["Nothing is planned yet."])
	_board.select_note(BRIEFED)
	await _keys.press_later(&"interact")
	for _i: int in 10:  # the gamepad's d-pad reaches it too
		await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_DOWN, true))
		_keys.send(Keys.button(JOY_BUTTON_DPAD_DOWN, false))
	assert_bool(_board.is_confirm_selected()).is_true()
	assert_bool(_board.get_seal().is_available()).is_true()
	assert_array(Array(_board.get_dossier())).contains(["The Sable warehouse", OperationsBoardDossier.CONFIRM_TEXT])
	await _keys.send_later(Keys.button(JOY_BUTTON_A, true))
	_keys.send(Keys.button(JOY_BUTTON_A, false))
	assert_bool(_board.is_open()).is_false()
	assert_str(_cycle.planned).is_equal(String(BRIEFED))


func test_at_night_nothing_is_selectable_and_the_dossier_shows_the_plan() -> void:
	_cycle.planned = BRIEFED
	_cycle.assigned = &"op_t_vault"
	_cycle.offered = []
	_cycle.start_night()
	_board.open()
	assert_array(_board.get_choice_controls()).is_empty()
	for id: StringName in _board.get_note_ids():
		assert_bool(_board.get_note(id).is_selected()).is_false()
	assert_bool(_board.get_seal().visible).is_false()
	assert_array(Array(_board.get_dossier())).contains(["The Sable warehouse", "Watch the vault",
			OperationsBoardDossier.ASSIGNMENT_CHANGES])


func test_nothing_clips_with_long_content_at_dusk_and_at_night() -> void:
	var long := "A very long operation title that keeps on going past the card"
	_cycle.offered[0].title = long
	_cycle.offered[0].briefing = BRIEFING + "\nKnown: " + "More and more that Adrian has heard about it. ".repeat(12)
	_board.open()
	await get_tree().process_frame
	assert_array(Array(UiOverflow.problems(_board))).override_failure_message(
			"\n".join(UiOverflow.problems(_board))).is_empty()
	_board.close()
	_cycle.planned = BRIEFED
	_cycle.start_night()
	_board.open()
	await get_tree().process_frame
	assert_array(Array(UiOverflow.problems(_board))).is_empty()
