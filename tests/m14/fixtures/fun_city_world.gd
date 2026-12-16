extends RefCounted
## M14 §4G (F5) tests: a slice game with the real autoloads and content, moved straight to a state by its own
## consequences (the conversations themselves are F2's and the M13 driver's to test), with the dawn autosave stubbed and
## saves in a test folder. install() in before_test(), restore() in after_test().

const SAVE_DIR := "user://test_saves/fun_city"
const IDA := &"recruit_slice_ida"
const LOWTOWN := &"dist_lowtown"
const SABLE := Politics.SABLE
const QUEST := &"quest_slice_factors_books"
## The slice up to the Factor: briefed, captives free (sneak), Ida a candidate, the ledger found.
const BEFORE_THE_FACTOR: Array[StringName] = [&"csq_slice_intel_read", &"csq_slice_briefed", &"csq_slice_captives_freed",
		&"csq_slice_record_sneak", &"csq_slice_ida_met", &"csq_slice_ida_candidate", &"csq_slice_ledger_found"]
## Each method's bundles, as the conversations apply them.
const METHODS: Dictionary[String, Array] = {
	"blackmail": [&"csq_slice_blackmail", &"csq_slice_promise_kept"],
	"frame clean": [&"csq_slice_factor_deceived", &"csq_slice_frame_planted", &"csq_slice_frame_clean",
			&"csq_slice_promise_broken"],
	"frame seen": [&"csq_slice_quay_guard_fought", &"csq_slice_factor_deceived", &"csq_slice_frame_planted",
			&"csq_slice_frame_seen", &"csq_slice_promise_broken"],
	"eliminate quiet": [&"csq_slice_eliminate", &"csq_slice_eliminate_quiet", &"csq_slice_promise_kept"],
	"eliminate loud": [&"csq_slice_eliminate", &"csq_slice_eliminate_loud", &"csq_slice_promise_kept"],
	"partial": [],
}

var _saved_autosave: Callable
var _saved_dir: String = ""


func install() -> void:
	_saved_autosave = NightCycle.autosave_call
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	NightCycle.autosave_call = func(_location: StringName, _spawn: StringName) -> Error: return OK
	GameStart.begin_new_game(NewGameData.load_default())


func restore() -> void:
	GameState.reset()
	NightCycle.autosave_call = _saved_autosave
	SaveManager.save_dir = _saved_dir


func apply(ids: Array) -> void:
	for id: Variant in ids:
		assert(GameState.apply_consequence(StringName(id), &"fun_city"), "no consequence %s" % id)


## The slice's night, up to and including `method`, then its dawn (the end of night 0). Returns that dawn's report.
func slice_night(method: String) -> DawnReport:
	apply(BEFORE_THE_FACTOR)
	apply(METHODS[method])
	GameState.set_flag(&"flag_visited_loc_slice_docks")
	return night()


## Ida recruited (the roster desk's flow is M10's to test), at dusk.
func recruit_ida() -> void:
	Roster.debug_set_state(IDA, RecruitState.RECRUITED)


## From dusk: out for the night, then its dawn.
func night() -> DawnReport:
	NightCycle.begin_night()
	return NightCycle.run_dawn(false)
