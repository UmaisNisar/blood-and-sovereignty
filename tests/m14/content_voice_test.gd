extends GdUnitTestSuite
## Cheap guards on the M14 writing pass (plan E3, E4, E6; agent C): the slice's spoken lines, inspect lines, hint cards,
## documents and objectives stay inside the box limits, never name Shadow Step (plan E1), never stack commas, name
## keys only through real input actions, and every objective's first sentence is a usable next step for the HUD
## tracker. Also the R10 content fix: the Factor's decision always has a way out that leaves him at his desk, and the
## eliminate aftermath title exists for agent W to play after the fade.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const Texts := preload("res://tools/world/slice_texts.gd")
const DIALOGUES: Array[String] = [Driver.HQ, Driver.DOCKS, Driver.WAREHOUSE]
const QUEST_PATH := "res://content/quests/quest_slice_factors_books.tres"
const HINTS_PATH := "res://content/hints/hint_registry.tres"
const FLAGS_PATH := "res://content/story/flag_registry.tres"
## Readable papers (the journal's Notes) and the things Adrian carries (the Pocket: R13).
const DOCUMENTS: Array[String] = ["res://content/items/item_slice_contact_note.tres",
		"res://content/items/item_slice_notebook.tres", "res://content/items/item_slice_casebook_page.tres",
		"res://content/items/item_slice_ledger_entry.tres"]
const CARRIED: Array[String] = ["res://content/items/item_slice_tally_slip.tres",
		"res://content/items/item_slice_ledger.tres"]
const MAX_LINE := 140
const MAX_RESPONSE := 80
## The HUD tracker shows one line: an objective's first sentence.
const MAX_STEP := 80
## A hint card: at most two short lines.
const MAX_HINT_LINES := 2
const MAX_HINT_LINE := 90
const ACTION_TOKEN := "\\{([a-z_]+)\\}"
## Adrian's three powers (plan 4C, G2: Blood Veil, Enhanced Senses and feeding), by their input tokens.
const ABILITY_TOKENS: Array[String] = ["{feed}", "{dash}", "{senses}"]
## The removed powers (G2) and the removed Blood meter (G3): no player-facing slice text teaches them.
const REMOVED_TOKENS: Array[String] = ["{blood_bolt}", "{blood_frenzy}", "{predatory_grasp}"]
const REMOVED_WORDS: Array[String] = ["blood bolt", "blood frenzy", "predatory grasp", "frenzy", "grasp", "win back blood",
		"blood comes back", "costs blood", "not enough blood", "your blood burns"]

var _d: Driver = null


func after_test() -> void:
	if _d != null:
		_d.restore()
		_d = null


func test_spoken_lines_fit_the_box_and_keep_the_voice_rules() -> void:
	var problems := PackedStringArray()
	for path: String in DIALOGUES:
		var number := 0
		for raw: String in FileAccess.get_file_as_string(path).split("\n"):
			number += 1
			var line := raw.strip_edges()
			var where := "%s:%d" % [path.get_file(), number]
			if line.begins_with("- "):
				var response := _response_text(line)
				if response.length() > MAX_RESPONSE:
					problems.append("%s response is %d characters" % [where, response.length()])
				problems.append_array(_voice_problems(where, response))
			elif line.begins_with("char_"):
				if line.length() >= MAX_LINE:
					problems.append("%s line is %d characters" % [where, line.length()])
				problems.append_array(_voice_problems(where, line.substr(line.find(":") + 1)))
	assert_array(Array(problems)).is_empty()


func test_inspect_lines_and_end_card_follow_the_same_rules() -> void:
	var problems := PackedStringArray()
	var pages: Dictionary[String, Array] = {"notebook": Texts.NOTEBOOK_LINES, "end note": Texts.END_NOTE_LINES,
		"tavern": Texts.TAVERN_LINES, "notices": Texts.NOTICES_LINES, "tally slip": Texts.TALLY_SLIP_LINES,
		"drag marks": Texts.DRAG_MARKS_LINES, "ledgers": Texts.LEDGERS_LINES, "aftermath": Texts.AFTERMATH_LINES,
		"hatch": Texts.HATCH_LINES}
	var data := NewGameData.load_default()
	pages["end card"] = [data.end_title] + Array(data.end_lines)
	for name: String in pages:
		for page: String in pages[name]:
			if page.length() >= MAX_LINE:
				problems.append("%s page is %d characters" % [name, page.length()])
			problems.append_array(_voice_problems(name, page))
			problems.append_array(_token_problems(name, page))
	assert_array(Array(problems)).is_empty()


## The notebook teaches the dash as Blood Veil (plan E1).
func test_the_notebook_names_blood_veil_on_the_dash_key() -> void:
	var text := "\n".join(Texts.NOTEBOOK_LINES)
	assert_str(text).contains("{dash} for Blood Veil")
	assert_str(text).not_contains("shadow_step")


## The notebook and the hints teach Adrian's three powers (G2); the item keeps the same pages as the desk.
func test_every_power_is_in_the_notebook_and_has_its_own_hint() -> void:
	var notebook := "\n".join(Texts.NOTEBOOK_LINES)
	var item := load("res://content/items/item_slice_notebook.tres") as ItemData
	assert_str(item.body).is_equal("\n\n".join(Texts.NOTEBOOK_LINES))
	var hints := ""
	for hint: HintData in (load(HINTS_PATH) as HintRegistry).hints:
		hints += hint.text + "\n"
	for power: String in ABILITY_TOKENS:
		assert_str(notebook).override_failure_message("the notebook never names " + power).contains(power)
		assert_str(hints).override_failure_message("no hint teaches " + power).contains(power)


## Plan 4A: every power is open in the slice for testing; the end card says so, so it reads as no canon decision.
func test_the_end_card_says_the_powers_were_opened_for_testing() -> void:
	var data := NewGameData.load_default()
	assert_str(" ".join(data.end_lines)).contains("for testing")


func test_hint_cards_are_short_and_registered() -> void:
	var registry := load(HINTS_PATH) as HintRegistry
	assert_object(registry).is_not_null()
	assert_int(registry.hints.size()).is_between(12, 21)  # 21 after G2/G3 removed three (24 before)
	var flags := (load(FLAGS_PATH) as IdRegistry).ids
	var problems := PackedStringArray()
	for hint: HintData in registry.hints:
		var lines := hint.text.strip_edges().split("\n")
		if hint.text.strip_edges().is_empty() or lines.size() > MAX_HINT_LINES:
			problems.append("%s has %d lines" % [hint.id, lines.size()])
		for line: String in lines:
			if line.length() > MAX_HINT_LINE:
				problems.append("%s line is %d characters" % [hint.id, line.length()])
		problems.append_array(_voice_problems(String(hint.id), hint.text))
		problems.append_array(_token_problems(String(hint.id), hint.text))
		if not hint.seen_flag() in flags:
			problems.append("%s: %s is not registered" % [hint.id, hint.seen_flag()])
	assert_array(Array(problems)).is_empty()


func test_every_location_has_a_registered_visited_flag() -> void:
	var flags := (load(FLAGS_PATH) as IdRegistry).ids
	var missing: Array[StringName] = []
	for id: StringName in _location_ids():
		var visited := StringName("flag_visited_" + String(id))
		if not visited in flags:
			missing.append(visited)
	assert_array(_location_ids()).is_not_empty()
	assert_array(missing).is_empty()


func test_slice_documents_say_what_they_are_for_and_hold_their_text() -> void:
	var problems := PackedStringArray()
	for path: String in CARRIED:
		var carried := load(path) as ItemData
		if carried == null or carried.kind == ItemData.Kind.DOCUMENT:
			problems.append("%s must be carried (EVIDENCE or KEY) so the Pocket shows it" % path)
		elif carried.purpose.strip_edges().is_empty() or carried.found_at.strip_edges().is_empty():
			problems.append("%s has no purpose or no found_at" % carried.id)
		else:
			for text: String in [carried.display_name, carried.description, carried.purpose, carried.found_at]:
				problems.append_array(_voice_problems(String(carried.id), text))
	for path: String in DOCUMENTS:
		var item := load(path) as ItemData
		if item == null:
			problems.append("%s does not load" % path)
			continue
		if item.kind != ItemData.Kind.DOCUMENT:
			problems.append("%s is not a DOCUMENT" % item.id)
		if item.purpose.strip_edges().is_empty() or item.body.strip_edges().is_empty():
			problems.append("%s has no purpose or no body" % item.id)
		for text: String in [item.display_name, item.description, item.purpose]:
			problems.append_array(_voice_problems(String(item.id), text))
		for paragraph: String in item.body.split("\n"):
			problems.append_array(_voice_problems(String(item.id), paragraph))
		problems.append_array(_token_problems(String(item.id), item.body))
	assert_array(Array(problems)).is_empty()


## The tracker shows an objective's first sentence (GuidanceSteps.first_sentence): it must be a short, whole step.
func test_every_objective_starts_with_a_short_next_step() -> void:
	var quest := load(QUEST_PATH) as QuestData
	assert_object(quest).is_not_null()
	var problems := PackedStringArray()
	for objective: ObjectiveData in quest.objectives:
		var step := GuidanceSteps.first_sentence(objective.description)
		if step.is_empty() or not step.ends_with(".") or step.length() > MAX_STEP:
			problems.append("%s: '%s'" % [objective.id, step])
		problems.append_array(_voice_problems(String(objective.id), objective.description))
	problems.append_array(_voice_problems("summary", quest.summary))
	assert_array(Array(problems)).is_empty()


## R10: talking to the Factor without the ledger never forces a killing; walking away leaves him at his desk.
func test_the_factor_s_decision_has_a_way_out() -> void:
	_d = Driver.new()
	_d.install()
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false, false)
	_ok(await _d.free_captives())
	_ok(await _d.play(Driver.WAREHOUSE, "factor", &"char_slice_factor", ["You can't afford me", "Not tonight."]))
	# M14 §4G (F2): the Factor never uses a contraction ("I shall", not "I'll").
	assert_array(_d.transcript).contains(["char_slice_factor: As you like. I shall be here. I always am."])
	assert_bool(GameState.has_flag(&"flag_slice_factor_dead")).is_false()
	assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).is_false()
	assert_str(String(Quests.outcome(&"quest_slice_factors_books"))).is_empty()


## The eliminate aftermath (played by agent W after the fade) says the next step.
func test_the_aftermath_title_names_the_way_home() -> void:
	_d = Driver.new()
	_d.install()
	_ok(await _d.play(Driver.WAREHOUSE, "factor_aftermath", &"char_adrian"))
	assert_int(_d.transcript.size()).is_equal(2)
	assert_str(_d.transcript[1]).contains("First light")


## G2/G3: no hint, notebook page, document or inspect line teaches a removed power, a Blood cost or a Blood meter.
func test_no_slice_text_teaches_a_removed_power_or_the_blood_meter() -> void:
	var texts: Dictionary[String, String] = {"notebook": "
".join(Texts.NOTEBOOK_LINES)}
	for hint: HintData in (load(HINTS_PATH) as HintRegistry).hints:
		texts[String(hint.id)] = hint.text
	for path: String in DOCUMENTS + CARRIED:
		var item := load(path) as ItemData
		texts[String(item.id)] = " ".join([item.description, item.purpose, item.body])
	var problems := PackedStringArray()
	for name: String in texts:
		var text := texts[name].to_lower()
		for token: String in REMOVED_TOKENS + REMOVED_WORDS:
			if text.contains(token):
				problems.append("%s mentions %s" % [name, token])
	assert_array(Array(problems)).is_empty()


# --- Helpers ---------------------------------------------------------------------------------------------

## The text of a response line, without its [if … /] and [#…] tags.
func _response_text(line: String) -> String:
	var text := line.substr(2)
	var tags := RegEx.create_from_string("\\[[^\\]]*\\]")
	return tags.sub(text, "", true).strip_edges()


## The voice rules a line breaks: Shadow Step named, an empty comma, three or more commas in one line.
func _voice_problems(where: String, text: String) -> PackedStringArray:
	var found := PackedStringArray()
	if text.to_lower().contains("shadow step") or text.contains("shadow_step"):
		found.append("%s names Shadow Step: %s" % [where, text])
	if text.contains(", ,") or text.contains(",,"):
		found.append("%s has an empty comma: %s" % [where, text])
	if text.count(",") >= 3:
		found.append("%s has %d commas: %s" % [where, text.count(","), text])
	return found


## Every {token} names an input action of the project.
func _token_problems(where: String, text: String) -> PackedStringArray:
	var found := PackedStringArray()
	for token: RegExMatch in RegEx.create_from_string(ACTION_TOKEN).search_all(text):
		if not ProjectSettings.has_setting("input/" + token.get_string(1)):
			found.append("%s: {%s} is not an input action" % [where, token.get_string(1)])
	return found


func _location_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	var text := FileAccess.get_file_as_string("res://content/locations/location_registry.tres")
	for found: RegExMatch in RegEx.create_from_string("&\"(loc_[a-z_]+)\"").search_all(text):
		var id := StringName(found.get_string(1))
		if not id in ids:
			ids.append(id)
	return ids


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "").is_true()


## Plan 4A/E12: the Senses notes fit SensesNote's limit, carry no digit, and every gate names a real condition type and a
## registered id, so agent W can place them as they are.
func test_senses_notes_are_short_and_their_gates_are_real() -> void:
	var flags := (load(FLAGS_PATH) as IdRegistry).ids
	var items := load(ItemRegistry.PATH) as ItemRegistry
	var problems := PackedStringArray()
	assert_int(Texts.SENSES_NOTES.size()).is_between(6, 15)  # 15 since agent W's second Factor note
	for note: Dictionary in Texts.SENSES_NOTES:
		var text := String(note["text"])
		var where := "%s/%s" % [note["location"], note["target"]]
		if text.is_empty() or text.length() > SensesNote.MAX_CHARACTERS or RegEx.create_from_string("[0-9]").search(text):
			problems.append("%s: '%s'" % [where, text])
		problems.append_array(_voice_problems(where, text))
		for gate: Array in note["conditions"]:
			var type := String(gate[0])
			var subject := StringName(gate[1])
			if not ConditionData.Type.has(type):
				problems.append("%s: no condition type %s" % [where, type])
			elif type == "FLAG_SET" and not subject in flags:
				problems.append("%s: flag %s is not registered" % [where, subject])
			elif type == "ITEM_HELD" and items.find(subject) == null:
				problems.append("%s: item %s is not registered" % [where, subject])
	assert_array(Array(problems)).is_empty()
