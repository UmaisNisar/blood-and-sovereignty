extends GdUnitTestSuite
## M14 addendum 4 (H2, H3, H4, H7; agent N): the slice's people remember Adrian, react to what they saw or heard, and
## the Factor's entrance plays once and flows into his offer. Real content through the M13 content driver. A talk's end
## is recorded as an NpcHook records it (NpcTalkMemory.record_end), since the driver plays conversations directly.

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const DIALOGUES: Array[String] = [Driver.HQ, Driver.DOCKS, Driver.WAREHOUSE]
const FACES: Array[String] = ["neutral", "warm", "angry", "afraid", "sly", "grim", "startled"]
const FACTOR := &"char_slice_factor"

var _d: Driver = null


func before_test() -> void:
	NpcTalkMemory.forget_recent()
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	NpcTalkMemory.forget_recent()
	_d.restore()


## H7: the entrance plays once (its flag is saved), reacts to the night so far, and flows into the one offer.
func test_the_factor_s_entrance_plays_once_and_flows_into_his_offer() -> void:
	_ok(await _d.night_to_the_factor(true))
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", FACTOR))  # stops at his offer's choice
	var said := "\n".join(_d.transcript)
	assert_str(said).contains("I am carrying a seven")
	assert_str(said).contains("like one of Draven's dogs")
	assert_str(said).contains("And you have my book")
	assert_int(said.count("Name your figure")).is_equal(1)
	assert_bool(GameState.has_flag(&"flag_slice_factor_met")).is_true()
	NpcTalkMemory.record_end(FACTOR)
	NpcTalkMemory.forget_recent()
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", FACTOR))
	said = "\n".join(_d.transcript)
	assert_str(said).not_contains("carrying a seven")
	assert_str(said).contains("You again.")
	assert_int(said.count("Name your figure")).is_equal(1)


## Review (S2): an older save with the night already settled (blackmail) and no entrance flag never gets the offer again.
func test_the_entrance_title_answers_a_settled_night_without_the_offer() -> void:
	_ok(await _d.night_to_the_factor(false))
	GameState.apply_consequence(&"csq_slice_blackmail", &"test")
	GameState.clear_flag(&"flag_slice_factor_met")
	await _d.play(Driver.WAREHOUSE, "factor_entrance", FACTOR)
	var said := "
".join(_d.transcript)
	assert_str(said).not_contains("Name your figure")
	assert_str(said).not_contains("carrying a seven")


## The entrance on a quiet night: the gate never shouted.
func test_a_quiet_night_s_entrance() -> void:
	_ok(await _d.night_to_the_factor(false))
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", FACTOR))
	assert_str("\n".join(_d.transcript)).contains("not one shout from my gate")


## H3: coming straight back is noticed; the decision is still his offer's.
func test_coming_straight_back_to_the_factor_is_noticed() -> void:
	_ok(await _d.night_to_the_factor(false))
	_ok(await _d.meet_factor("leave"))
	NpcTalkMemory.record_end(FACTOR)
	_ok(not await _d.play(Driver.WAREHOUSE, "factor", FACTOR))
	assert_str(_d.transcript[0]).contains("Back so soon?")


## H3: Hanne introduces herself once; later she knows him; after the reunion (told once) she is short and warm.
func test_hanne_remembers_and_the_reunion_is_told_once() -> void:
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne", ["Keep your lamp lit tonight."]))
	assert_str("\n".join(_d.transcript)).contains("Hanne Toller.")
	NpcTalkMemory.record_end(&"char_slice_hanne")
	NpcTalkMemory.forget_recent()
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne", ["Keep your lamp lit tonight."]))
	assert_str(_d.transcript[0]).contains("You again.")
	_d.apply(&"csq_slice_captives_freed")
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne"))
	assert_str(_d.transcript[0]).starts_with("char_slice_bram: All six of us got home.")
	assert_bool(GameState.has_flag(&"flag_slice_reunion_seen")).is_true()
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne"))
	assert_str("\n".join(_d.transcript)).not_contains("All six of us got home")
	assert_str(_d.transcript[0]).contains("He's home.")
	_ok(await _d.play(Driver.DOCKS, "reunion", &"char_slice_bram"))
	assert_str(_d.transcript[0]).contains("counted us four times")


## H4: what they saw (agent L's witness flags) and what they heard (story flags), each grounded in what they could know.
func test_the_quay_reacts_to_what_it_saw_and_heard() -> void:
	_ok(await _d.play(Driver.DOCKS, "fishwife", &"char_slice_fishwife"))
	assert_str("\n".join(_d.transcript)).not_contains("upside down")
	_d.apply(&"csq_slice_quay_guard_fought")
	_ok(await _d.play(Driver.DOCKS, "fishwife", &"char_slice_fishwife"))
	assert_str("\n".join(_d.transcript)).contains("upside down")
	GameState.set_flag(&"flag_seen_fight_char_slice_lamplighter")
	_ok(await _d.play(Driver.DOCKS, "lamplighter", &"char_slice_lamplighter"))
	assert_str(_d.transcript[0]).contains("I saw that, at the gate.")
	GameState.set_flag(&"flag_seen_body_char_slice_fishwife")
	_ok(await _d.play(Driver.DOCKS, "fishwife", &"char_slice_fishwife"))
	assert_str(_d.transcript[0]).contains("lying in that yard")


## H3: the townsfolk introduce themselves, then acknowledge Adrian, and a pestered one ends the talk politely.
func test_the_lamplighter_remembers_and_ends_a_pestering() -> void:
	_ok(await _d.play(Driver.DOCKS, "lamplighter", &"char_slice_lamplighter"))
	assert_str("\n".join(_d.transcript)).contains("Matthias Pell")
	NpcTalkMemory.record_end(&"char_slice_lamplighter")
	_ok(await _d.play(Driver.DOCKS, "lamplighter", &"char_slice_lamplighter"))
	assert_str(_d.transcript[0]).contains("having words")
	NpcTalkMemory.forget_recent()
	_ok(await _d.play(Driver.DOCKS, "lamplighter", &"char_slice_lamplighter"))
	assert_str(_d.transcript[0]).contains("Back again?")
	NpcTalkMemory.record_end(&"char_slice_lamplighter")
	NpcTalkMemory.forget_recent()
	_ok(await _d.play(Driver.DOCKS, "lamplighter", &"char_slice_lamplighter"))
	assert_str(_d.transcript[0]).contains("Third time.")


## H3: the next night the quay tells the night's story as one person heard it (the rumour, by the outcome).
func test_the_next_night_the_fishwife_has_the_news() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("blackmail"))
	_d.dawn()
	_ok(await _d.play(Driver.DOCKS, "fishwife", &"char_slice_fishwife"))
	assert_str(_d.transcript[0]).contains("new master")


## H3: Ida's account of the night is given once; after it she is short with him.
func test_ida_s_account_at_dusk_is_given_once() -> void:
	_ok(await _d.night_to_the_factor(false) and await _d.meet_factor("eliminate"))
	_d.dawn()
	_ok(await _d.play(Driver.HQ, "ida_dusk", &"char_slice_ida", ["It's my sister's hand."]))
	assert_bool(GameState.has_flag(&"flag_slice_ida_dusk_heard")).is_true()
	_ok(await _d.play(Driver.HQ, "ida_dusk", &"char_slice_ida"))
	assert_int(_d.transcript.size()).is_equal(1)
	assert_str(_d.transcript[0]).contains("I don't ask twice")


## H2: every expression tag names one of the seven faces (CharacterData.expressions' names).
func test_every_face_tag_is_a_known_expression() -> void:
	var tag := RegEx.create_from_string("\\[#face=([a-z_]+)\\]")
	var problems := PackedStringArray()
	var count := 0
	for path: String in DIALOGUES:
		for found: RegExMatch in tag.search_all(FileAccess.get_file_as_string(path)):
			count += 1
			if not found.get_string(1) in FACES:
				problems.append("%s: %s" % [path.get_file(), found.get_string(1)])
	assert_int(count).is_greater(20)
	assert_array(Array(problems)).is_empty()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
