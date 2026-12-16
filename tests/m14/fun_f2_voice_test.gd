extends GdUnitTestSuite
## M14 §4G (F2, the dialogue quality pass): guards on the voice rules the pass set, and the memory, impatience and
## foreshadowing lines it added. Real content through the M13 content driver (the real StoryBridge and consequences).
## A talk's end is recorded as an NpcHook records it (NpcTalkMemory.record_end), since the driver plays titles directly.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const Texts := preload("res://tools/world/slice_texts.gd")
const DIALOGUES: Array[String] = [Driver.HQ, Driver.DOCKS, Driver.WAREHOUSE]
const FACTOR := &"char_slice_factor"
const HANNE := &"char_slice_hanne"
## Contractions (a pronoun or "that/there/what/who/let" with 'll 're 've 'd 's 'm, or any n't). Possessives don't match.
const CONTRACTION := "(?i)\\b(i|you|he|she|it|we|they|that|there|what|who|let)'(ll|re|ve|d|s|m)\\b|n't\\b"
## Pauses and stock openers the owner's brief names as tells.
const PAUSES: Array[String] = ["—", "–", "...", "…"]

var _d: Driver = null


func before_test() -> void:
	NpcTalkMemory.forget_recent()
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	NpcTalkMemory.forget_recent()
	_d.restore()


## The Factor's verbal habit: never a contraction, in any file he speaks in.
func test_the_factor_never_uses_a_contraction() -> void:
	var contraction := RegEx.create_from_string(CONTRACTION)
	var problems := PackedStringArray()
	for path: String in DIALOGUES:
		for line: String in _spoken(path):
			if line.begins_with("char_slice_factor:") and contraction.search(line) != null:
				problems.append("%s: %s" % [path.get_file(), line])
	assert_array(Array(problems)).is_empty()


## No dash or ellipsis pauses and no "Something about" openers in any spoken line, response or inspect page.
func test_no_pause_punctuation_or_stock_openers() -> void:
	var texts: Array[String] = []
	for path: String in DIALOGUES:
		texts.append_array(_spoken(path))
	for pages: Array in [Texts.TAVERN_LINES, Texts.NOTICES_LINES, Texts.TALLY_SLIP_LINES, Texts.DRAG_MARKS_LINES,
			Texts.LEDGERS_LINES, Texts.AFTERMATH_LINES, Texts.HATCH_LINES]:
		for page: Variant in pages:
			texts.append(String(page))
	for note: Dictionary in Texts.SENSES_NOTES:
		texts.append(String(note["text"]))
	var problems := PackedStringArray()
	for text: String in texts:
		var said := text.substr(text.find(":") + 1) if text.begins_with("char_") else text.trim_prefix("- ")
		for pause: String in PAUSES:
			if said.contains(pause):
				problems.append("pause '%s': %s" % [pause, text])
		if said.strip_edges().to_lower().begins_with("something about"):
			problems.append("stock opener: " + text)
	assert_array(Array(problems)).is_empty()


## Identical cadence was a tell: no two different speakers say the same line, and no two places share a Senses note.
func test_no_two_speakers_share_a_line() -> void:
	var said_by: Dictionary[String, String] = {}
	var problems := PackedStringArray()
	for path: String in DIALOGUES:
		for line: String in _spoken(path):
			if not line.begins_with("char_"):
				continue
			var speaker := line.get_slice(":", 0)
			var text := _without_tags(line.substr(line.find(":") + 1))
			if said_by.has(text) and said_by[text] != speaker:
				problems.append("%s and %s both say: %s" % [said_by[text], speaker, text])
			said_by[text] = speaker
	var notes: Dictionary[String, String] = {}
	for note: Dictionary in Texts.SENSES_NOTES:
		var text := String(note["text"])
		var target := String(note["target"])
		if notes.has(text) and notes[text] != target:
			problems.append("Senses notes on %s and %s are the same: %s" % [notes[text], target, text])
		notes[text] = target
	assert_array(Array(problems)).is_empty()


## Foreshadowing: before blackmail is chosen the Factor says the quay will pay for it (the dawn's squeeze); before a
## killing after a loud gate he says his house won't look far (the loud outcome names Adrian). Quiet: no such line.
func test_the_factor_foreshadows_what_each_choice_will_cost() -> void:
	_ok(await _d.night_to_the_factor(true))
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", FACTOR, ["You can't afford me", "Every buyer's name"]))
	assert_str("\n".join(_d.transcript)).contains("The quay will feel this one before you do.")
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", FACTOR, ["You can't afford me", "No figure, Factor"]))
	assert_str("\n".join(_d.transcript)).contains("they will not have to look far")
	assert_str(String(Quests.outcome(&"quest_slice_factors_books"))).is_empty()  # foreshadowing records nothing


func test_a_quiet_night_s_killing_is_not_told_it_will_be_traced() -> void:
	_ok(await _d.night_to_the_factor(false))
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", FACTOR, ["You can't afford me", "No figure, Factor"]))
	assert_str("\n".join(_d.transcript)).contains("write a new one in my chair")
	assert_str("\n".join(_d.transcript)).not_contains("look far")


## Impatience: the second visit is acknowledged ("You again."), and from the third he is short with Adrian.
func test_the_factor_runs_out_of_patience() -> void:
	_ok(await _d.night_to_the_factor(false))
	for visit: int in 3:
		_ok(await _d.meet_factor("leave"))
		var first := _d.transcript[0]
		match visit:
			0: assert_str(first).contains("I am carrying a seven")
			1: assert_str(first).contains("You again.")
			2: assert_str(first).contains("you buy nothing")
		NpcTalkMemory.record_end(FACTOR)
		NpcTalkMemory.forget_recent()
	assert_str(String(Quests.outcome(&"quest_slice_factors_books"))).is_empty()


## Memory: Bram hears that Hanne is waiting, and Hanne remembers her doubt at Adrian's stove, once she was heard there.
func test_bram_and_hanne_remember_the_scene_at_the_stove() -> void:
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false)
	_ok(await _d.free_captives())
	var hold := "\n".join(_d.transcript)
	assert_str(hold).contains("char_adrian: Your sister's waiting at her lamp on the quay.")
	assert_str(hold).contains("char_slice_bram: Hanne.")
	assert_str(hold).contains("Six of us in here, and the clerk in the corner.")  # agrees with "All six of us got home"
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))  # the reunion
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))
	assert_str("\n".join(_d.transcript)).contains("At your stove I thought you'd write it up")


## As a save from before the stove scene existed (no pending gate, never heard): nobody refers to it.
func test_without_the_stove_scene_nobody_mentions_it() -> void:
	GameState.clear_flag(&"flag_slice_briefing_pending")
	_ok(_d.plan_and_leave())
	assert_bool(GameState.has_flag(&"flag_slice_heard_hanne")).is_false()
	_d.cross_quay(false)
	_ok(await _d.free_captives())
	assert_str("\n".join(_d.transcript)).not_contains("Your sister")
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))
	assert_str("\n".join(_d.transcript)).not_contains("At your stove")


## A threat at the grate costs Adrian Hanne's welcome (and she still says why she is grateful).
func test_a_threat_costs_adrian_hanne_s_welcome() -> void:
	_ok(await _d.read_packet() and _d.plan_and_leave())
	_d.cross_quay(false)
	_ok(await _d.free_captives(true))
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))  # the reunion
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))
	var said := "\n".join(_d.transcript)
	assert_str(said).contains("don't come to my lamp to be thanked")
	assert_str(said).not_contains("Supper")


## Promises remembered: on the books, Ida names a broken promise; a kept one is the entry in ink.
func test_ida_on_the_books_remembers_the_promise_either_way() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("deceive") and await _d.plant_ledger())
	assert_bool(GameState.has_choice(&"broke_deal")).is_true()
	_ok(await _d.play(Driver.HQ, "ida_on_the_books", &"char_slice_ida"))
	assert_str("\n".join(_d.transcript)).contains("I don't rub things out")
	assert_str("\n".join(_d.transcript)).not_contains("In ink")
	_d.restore()
	_d = Driver.new()
	_d.install()
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("blackmail"))
	_ok(await _d.play(Driver.HQ, "ida_on_the_books", &"char_slice_ida"))
	assert_str("\n".join(_d.transcript)).contains("In ink")
	assert_str("\n".join(_d.transcript)).not_contains("rub things out")


## Repeats don't restart: Hanne's hatch directions are given in full, then shortened on a later visit.
func test_hanne_s_hatch_directions_shorten_on_a_later_visit() -> void:
	_d.apply(&"csq_slice_found_hatch")
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))
	assert_int(_d.transcript.size()).is_equal(3)
	NpcTalkMemory.record_end(HANNE)
	NpcTalkMemory.record_end(HANNE)
	NpcTalkMemory.forget_recent()
	_ok(await _d.play(Driver.DOCKS, "hanne", HANNE))
	assert_int(_d.transcript.size()).is_equal(1)
	assert_str(_d.transcript[0]).contains("Past the crane.")


# --- Helpers ---------------------------------------------------------------------------------------------

## Every spoken line ("char_…: text") and response ("- text", tags stripped) of a dialogue file.
func _spoken(path: String) -> Array[String]:
	var lines: Array[String] = []
	for raw: String in FileAccess.get_file_as_string(path).split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("char_"):
			lines.append(line)
		elif line.begins_with("- "):
			lines.append("- " + _without_tags(line.substr(2)))
	return lines


func _without_tags(text: String) -> String:
	return RegEx.create_from_string("\\[[^\\]]*\\]").sub(text, "", true).strip_edges()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
