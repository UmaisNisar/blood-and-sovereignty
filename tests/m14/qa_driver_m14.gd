extends "res://tests/m13/qa_driver_m13.gd"
## QA M14 (test harness, not game code): the M13 driver (title, HQ, quay, warehouse, conversations, doors, fights;
## M6–M12 underneath) plus what M14's acceptance needs to watch in the real game: the objective tracker, the hint
## card and the pick-up toast (every entry that really showed, with where and when), the journal's tabs, the map,
## the ability bar and the abilities' presses through their real input actions. Every wait is capped in real time.

const KEY_VEIL := KEY_L
const KEY_INTERACT := KEY_E

## [key, here, the card's lines] for every hint card entry that showed, in order.
var hints_shown: Array[Array] = []
## [key, here, the toast's lines] for every pick-up toast that showed.
var toasts_shown: Array[Array] = []
## Every `use_refused(reason)` of every ability since watch_refusals: [ability id, reason].
var refusals: Array[Array] = []
var _hint_card: GuidanceCard = null
var _toast: GuidanceCard = null


func _init(main_node: Node) -> void:
	super(main_node)


func dispose() -> void:
	_unwatch_cards()
	super.dispose()


# --- Lookups --------------------------------------------------------------------------------------------

func tracker() -> ObjectiveTracker:
	return main.get_node(^"UI/ObjectiveTracker") as ObjectiveTracker


func hint_card() -> GuidanceCard:
	return main.get_node(^"UI/HintCard") as GuidanceCard


func toast() -> GuidanceCard:
	return main.get_node(^"UI/PickupToast") as GuidanceCard


func guidance() -> GuidanceDirector:
	return main.get_node(^"GuidanceDirector") as GuidanceDirector


func ability_bar() -> AbilityBar:
	return main.get_node(^"UI/AbilityBar") as AbilityBar


func veil() -> BloodVeil:
	return player().get_node(^"BloodVeil") as BloodVeil


func feeding() -> FeedingAbility:
	return player().get_node(^"Feeding") as FeedingAbility


func takedown_cue() -> Node:
	return player().get_node_or_null(^"TakedownCue")


## What to do next now: the tracker's line (M14 addendum 3, G9: the tracker draws nothing over play; it keeps the
## line the director set, which a real change announced once on the notice card). Waits a frame for the director.
func tracker_now() -> String:
	await physics_frames(1)
	return tracker().get_line()


# --- Watching the cards ---------------------------------------------------------------------------------

## From now on, records every hint card and toast entry that shows (the cards' own `displayed`).
func watch_cards() -> void:
	_unwatch_cards()
	_hint_card = hint_card()
	_toast = toast()
	_hint_card.displayed.connect(_on_hint)
	_toast.displayed.connect(_on_toast)


func hint_keys() -> Array[StringName]:
	var keys: Array[StringName] = []
	for entry: Array in hints_shown:
		keys.append(entry[0] as StringName)
	return keys


## The hint card's waiting entries' keys (its private queue, read for the evidence only).
func queued_hints() -> Array[StringName]:
	var keys: Array[StringName] = []
	for entry: Dictionary in hint_card().get(&"_queue") as Array:
		keys.append(StringName(entry.get("key", &"")))
	return keys


func hint_count(key: StringName) -> int:
	return hint_keys().count(key)


## Lets the hint card and toast run through what they queued (each entry shows for its show_seconds).
func drain_cards(limit_ms: int = 30000) -> bool:
	var ok: bool = await wait_until(func() -> bool:
		# has_entry, not is_showing: the entry a card takes next is held for a frame before it shows (QA pass 3)
		return not hint_card().has_entry() and hint_card().get_queued_count() == 0 \
				and not toast().has_entry() and toast().get_queued_count() == 0, "the cards to empty", limit_ms)
	if not ok:  # QA pass 3: say what was still held, and where
		error += " (hint card '%s' showing %s waiting %s; toast '%s' showing %s waiting %s; at %s)" % [
				hint_card().get_current_key(), hint_card().is_showing(), queued_hints(), toast().get_current_key(),
				toast().is_showing(), toast().get_queued_keys(), here()]
	return ok


func _unwatch_cards() -> void:
	if is_instance_valid(_hint_card) and _hint_card.displayed.is_connected(_on_hint):
		_hint_card.displayed.disconnect(_on_hint)
	if is_instance_valid(_toast) and _toast.displayed.is_connected(_on_toast):
		_toast.displayed.disconnect(_on_toast)


func _on_hint(hint_key: StringName) -> void:
	await tree.process_frame
	hints_shown.append([hint_key, here(), hint_card().get_texts() if is_instance_valid(_hint_card) else []])


func _on_toast(item_key: StringName) -> void:
	await tree.process_frame
	toasts_shown.append([item_key, here(), toast().get_texts() if is_instance_valid(_toast) else []])


# --- The journal ----------------------------------------------------------------------------------------

## Opens the journal with its key (J) and moves to `tab` with the real left/right keys.
func journal_tab(tab: StringName) -> bool:
	if not journal().is_open():
		await press(KEY_JOURNAL)
		if not await wait_until(journal().is_open, "the journal to open", 2000):
			return false
	for i: int in Journal.TABS.size() + 1:
		if journal().get_tab() == tab:
			return true
		var want: int = Journal.TABS.find(tab)
		var now: int = Journal.TABS.find(journal().get_tab())
		await press(KEY_D if want > now else KEY_A)
	return journal().get_tab() == tab or fail("the journal is on %s, not %s" % [journal().get_tab(), tab])


## In the open journal's list: moves the cursor to `id` with the real up/down keys.
func journal_select(id: StringName) -> bool:
	for i: int in journal().get_listed().size() + 1:
		if journal().get_selected() == id:
			return true
		var listed := journal().get_listed()
		await press(KEY_S if listed.find(id) > listed.find(journal().get_selected()) else KEY_W)
	return journal().get_selected() == id or fail("%s is not listed: %s" % [id, journal().get_listed()])


func journal_close() -> bool:
	for i: int in 3:
		if not journal().is_open():
			return true
		await press(KEY_JOURNAL)
	return await wait_until(func() -> bool: return not journal().is_open(), "the journal to close", 2000)


# --- Abilities ------------------------------------------------------------------------------------------

func watch_refusals() -> void:
	refusals.clear()
	for node: Node in tree.get_nodes_in_group(AbilityStatus.GROUP):
		var status: AbilityStatus = node.call(&"get_status") as AbilityStatus
		var id: StringName = status.id if status != null else StringName(node.name)
		if node.has_signal(&"use_refused"):
			node.connect(&"use_refused", func(reason: StringName) -> void: refusals.append([id, reason]))


func refused(id: StringName, reason: StringName) -> bool:
	for entry: Array in refusals:
		if entry[0] == id and entry[1] == reason:
			return true
	return false


## The bar's status of ability `id` now.
func status_of(id: StringName) -> AbilityStatus:
	for node: Node in tree.get_nodes_in_group(AbilityStatus.GROUP):
		var status: AbilityStatus = node.call(&"get_status") as AbilityStatus
		if status != null and status.id == id:
			return status
	return null
