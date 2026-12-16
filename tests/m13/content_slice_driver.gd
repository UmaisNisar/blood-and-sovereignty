extends RefCounted
## Plays the vertical slice's content headless, with the real autoloads and the real content (M13, agent C):
## New Game through GameStart and content/story/new_game.tres, the board through NightCycle, conversations
## through DialogueSession (the real StoryBridge, as the dialogue box runs them), enemies and Inspectables
## through their consequences as the world nodes apply them (docs/quests/slice_world_hooks.md), and dawn
## through NightCycle.run_dawn. No scene and no Main: the autosave is stubbed and SaveManager points at
## user://test_saves/ (it never writes here; the stub makes sure). `restore()` puts everything back.

const QUEST := &"quest_slice_factors_books"
const HQ := "res://content/dialogue/slice_hq.dialogue"
const DOCKS := "res://content/dialogue/slice_docks.dialogue"
const WAREHOUSE := "res://content/dialogue/slice_warehouse.dialogue"
const WAREHOUSE_OP := &"op_slice_warehouse"
const SAVE_DIR := "user://test_saves/m13_content_slice"

## Every line and choice of the last conversation, "speaker: text" and "> response".
var transcript: Array[String] = []
## The first problem met while playing (a missing response, a conversation that never ended); empty when fine.
var error: String = ""
var _saved_autosave: Callable = Callable()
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


## Plans the slice's night operation at dusk and leaves the HQ (its start consequence starts the quest).
func plan_and_leave() -> bool:
	if NightCycle.plan(WAREHOUSE_OP) != OK:
		error = "could not plan %s at %s (board: %s)" % [WAREHOUSE_OP, NightCycle.get_phase(), board()]
		return false
	NightCycle.begin_night()
	return true


## The ids the board offers now.
func board() -> Array[StringName]:
	var ids: Array[StringName] = []
	for operation: OperationData in NightCycle.available_operations():
		ids.append(operation.id)
	return ids


## As a world node does: an enemy's feed/defeat consequence, an Inspectable's.
func apply(id: StringName, source: StringName = &"m13_content_test") -> void:
	if not GameState.apply_consequence(id, source):
		error = "unknown consequence %s" % id


## Plays `title` of `file` as `character` to the end. At each choice it takes the response starting with the next of
## `picks`; false (and `error`) if one is missing, a choice comes with no pick left, or picks are left over.
func play(file: String, title: String, character: StringName, picks: Array[String] = []) -> bool:
	transcript.clear()
	var queue := picks.duplicate()
	var session := DialogueSession.new()
	var step: DialogueStep = await session.start(load(file), title, character)
	var guard := 0
	while not step.is_end:
		guard += 1
		if guard > 200:
			error = "%s/%s never ended" % [file.get_file(), title]
			return false
		transcript.append("%s: %s" % [step.speaker_id, step.text])
		if step.responses.is_empty():
			step = await session.advance()
			continue
		var texts: Array[String] = []
		for response: DialogueResponseView in step.responses:
			texts.append(response.text)
		if queue.is_empty():
			error = "%s/%s: a choice %s with no pick left" % [file.get_file(), title, texts]
			return false
		var pick: String = queue.pop_front()
		var index := -1
		for i: int in texts.size():
			if texts[i].begins_with(pick):
				index = i
				break
		if index < 0:
			error = "%s/%s: no response starting '%s' in %s" % [file.get_file(), title, pick, texts]
			return false
		transcript.append("> %s" % texts[index])
		step = await session.choose(index)
	if not queue.is_empty():
		error = "%s/%s: picks left over %s" % [file.get_file(), title, queue]
		return false
	return true


# --- The slice's beats, as a player plays them ------------------------------------------------------------

## Beat 1: the contact's packet, then (M14 G7) Hanne's scene at the HQ, which the board needs before it offers the
## warehouse.
func read_packet() -> bool:
	return await play(HQ, "contact_packet", &"char_slice_contact", ["A man with two sets of books"]) \
			and await hear_hanne()


## M14 (G7): Hanne by the HQ stove, after the letter: the motive; clears flag_slice_briefing_pending.
func hear_hanne(pick: String = "I'm going tonight") -> bool:
	return await play(HQ, "hanne_hq", &"char_slice_hanne", [pick])


## Beats 3–4: the quay. `loud`: a quay guard dies in combat (the alarm); else they are passed or fed on (nothing).
## `slip`: the tally slip is picked up (an Inspectable).
func cross_quay(loud: bool, slip: bool = true) -> void:
	if slip:
		apply(&"csq_slice_tally_slip", &"loc_slice_docks/TallySlip")
	if loud:
		apply(&"csq_slice_quay_guard_fought", &"QuayGuardA")


## Beats 5–6: the keepers (fed on or defeated: the same consequence), then Bram at the grate.
func free_captives(threaten: bool = false) -> bool:
	apply(&"csq_slice_keeper_west_down", &"KeeperWest")
	apply(&"csq_slice_keeper_east_down", &"KeeperEast")
	# M14 (G11): the threat goes through Bram's clarification beat, and Adrian means it.
	var picks: Array[String] = ["Go out by the canal hatch"]
	if threaten:
		picks = ["Nobody hears about tonight", "It is."]
	return await play(WAREHOUSE, "hold", &"char_slice_bram", picks)


## Beat 6: Ida. `join`: asks her to join (then `promise`: gives his word, else the honest answer); else turns her away.
## `ask_ledger`: first asks where the true book is.
func talk_to_ida(join: bool, promise: bool = true, ask_ledger: bool = false) -> bool:
	var picks: Array[String] = []
	if ask_ledger:
		picks.append("The other book. The real one.")
	if join:
		picks.append("I keep a room where the lock")
		if not GameState.has_choice(&"threatened_innocent"):
			picks.append("You have my word." if promise else "I won't swear")
	else:
		picks.append_array(["You wrote them down as cargo", "Go, then."])  # M14 (G11): her beat, then he lets her go
	return await play(WAREHOUSE, "ida", &"char_slice_ida", picks)


## Beat 7: the pay desk: the ledger and Clara's page.
func open_pay_desk() -> bool:
	return await play(WAREHOUSE, "pay_desk", &"char_adrian", ["You found it first"])


## Beat 8: the Factor. `decision`: "blackmail", "deceive", "eliminate" or "leave".
func meet_factor(decision: String) -> bool:
	if decision == "leave":
		return await play(WAREHOUSE, "factor", &"char_slice_factor", ["Count your losses"])
	# M14 (G11): each irreversible decision goes through his clarification beat, and Adrian commits.
	var picks: Array = {"blackmail": ["Every buyer's name", "Those are my terms"],
			"deceive": ["Draven sent me", "That's the message"], "eliminate": ["No figure, Factor", "I know."]}[decision]
	var all: Array[String] = ["You can't afford me"]
	for pick: Variant in picks:
		all.append(String(pick))
	return await play(WAREHOUSE, "factor", &"char_slice_factor", all)


## Beat 9 (frame): the ledger under Draven's roster.
func plant_ledger() -> bool:
	return await play(DOCKS, "watch_box", &"char_adrian", ["Slip the ledger under"])


## The whole night to the decision: packet, plan, quay, keepers, Bram, Ida (joins, promised), the pay desk.
func night_to_the_factor(loud: bool) -> bool:
	return await read_packet() and plan_and_leave() and await _quay_and_hold(loud)


func _quay_and_hold(loud: bool) -> bool:
	cross_quay(loud)
	return await free_captives() and await talk_to_ida(true) and await open_pay_desk() and error.is_empty()


## Sleeps at the HQ (NightCycle.run_dawn, as the bed does).
func dawn() -> DawnReport:
	return NightCycle.run_dawn(false)


## Next dusk to night: leaves the HQ with nothing planned.
func next_night() -> void:
	NightCycle.begin_night()
