class_name GuidanceCard
extends Panel
## A small card that tells the player something without stopping play (M14 plan E3, E4; addendum 2, F1; addendum
## 3, G9, G10): the notice card (`pickup_toast.tscn`, top right: pick-ups, a new objective, first light) and the
## hint card (`hint_card.tscn`, left, under the HUD). A borderless, slightly see-through Night 2 card
## (PixelUi.card_style), its text styled by role: the title Story, the body Body, the footer Secondary and small.
## The GuidanceDirector (and the objective tracker) push entries; it never takes play input and never pauses.
##
## - **Reading time (G10):** each entry stays up for `reading_seconds(characters)`: `reading_base_seconds` plus one
##   second per `reading_chars_per_second` characters of its text, at least `min_seconds`, at most `max_seconds`,
##   fades included. Time counts only while it is on screen.
## - **One notice over play at a time (G10):** every card is in the group GROUP, and a card shows its entry only
##   while no other card is showing one, so the hint card and the notice card never stack.
## - **Deferred in a fight and in dialogue (G10):** while `combat_check` says a fight is on (an enemy engaged or
##   alarmed), an ordinary entry waits off screen, its time standing still; it comes back when the fight ends.
##   While a menu, a conversation or an inspect notice is up, every card is hidden.
## - **Urgent entries:** a *critical* one (first light) and a *moment* one (a fight hint with a `max_age`) are never
##   deferred for a fight, and an ordinary entry on screen steps aside for them (it resumes later, its time kept).
##   A moment entry not shown within its `max_age` seconds of being pushed is dropped: its moment is over.
## - **Dismiss (G10):** `DISMISS_ACTION` fades the entry on screen out at once, unless it is critical. Its key shows,
##   small, in the card's top right corner.
## - **A short queue of what is still relevant (QA B2):** at most `max_waiting` entries wait (a push past it drops
##   the oldest waiting; -1 no limit); an entry that waited `max_wait_seconds` without showing is dropped (-1:
##   never); waiting counts only while nothing is on screen and no inspect notice is up (time behind another notice
##   is not staleness). `gate(key) -> bool`, when set, is asked just before an entry shows, and a false drops it;
##   `drop_context_except(context)` drops every entry pushed for another context (the director's: the location).
##   Each drop sends `dropped(key)`.
## - **Fits its text, never clips it:** the labels wrap and the card takes the height its lines need, growing down
##   from its fixed top-left corner; it never changes while one shows.
## - `{action}` tokens in the text show the key or button for the last-used device (InputGlyphs). `displayed(key)`
##   is sent once per entry, when it first shows (the director records a hint as seen then).

signal displayed(key: StringName)
## An entry left without showing (queue full, waited too long, its gate said no, another context, its moment over).
signal dropped(key: StringName)
## The player dismissed the entry on screen.
signal dismissed(key: StringName)

const GROUP := &"notice_card"
const DISMISS_ACTION := &"dismiss_notice"
## The right-hand strip kept free for the dismiss key, in pixels.
const KEY_WIDTH := 16

@export var reading_base_seconds: float = 2.0
@export var reading_chars_per_second: float = 15.0
@export var min_seconds: float = 4.0
@export var max_seconds: float = 12.0
@export var fade_seconds: float = 0.25
## Entries allowed to wait behind the current one; -1 for no limit.
@export var max_waiting: int = -1
## Seconds an entry may wait before it is stale and dropped; -1 for never.
@export var max_wait_seconds: float = -1.0
## Space around the text, in pixels.
@export var padding: Vector2i = Vector2i(6, 3)

## `func(key: StringName) -> bool`: may this entry still show? Unset: always.
var gate: Callable = Callable()
## `func() -> bool`: is a fight on? Unset: never.
var combat_check: Callable = Callable()
## How long the entry on the card stays up (its reading time), or 0 when there is none.
var show_seconds: float:
	get:
		return float(_current.get("duration", 0.0))

## Entries waiting, oldest first: {key, title, body, footer, context, critical, max_age, age, waited, elapsed,
## announced, duration}.
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
## True while this card's entry is on screen (the channel is taken).
var _displaying: bool = false
var _blockers: Dictionary[StringName, bool] = {}
var _device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD
var _key: Label

@onready var _title: Label = get_node_or_null(^"Title") as Label
@onready var _body: Label = $Body
@onready var _footer: Label = get_node_or_null(^"Footer") as Label


func _ready() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", PixelUi.card_style())
	if _title != null:
		PixelUi.style_role(_title, PixelUi.Role.STORY)
	PixelUi.style_role(_body, PixelUi.Role.BODY)
	if _footer != null:
		PixelUi.style_role(_footer, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	_key = Label.new()
	_key.name = "DismissKey"
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	PixelUi.style_role(_key, PixelUi.Role.OPTIONAL, PixelUi.FONT_SMALL)
	add_child(_key)
	for label: Label in [_title, _body, _footer]:
		if label != null:
			label.add_theme_constant_override(&"line_spacing", JournalView.LINE_SPACING)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.clip_text = false
			label.max_lines_visible = -1
			label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	EventBus.menu_opened.connect(_block)
	EventBus.menu_closed.connect(_unblock)
	EventBus.dialogue_started.connect(_block.bind(&"dialogue").unbind(1))
	EventBus.dialogue_ended.connect(_unblock.bind(&"dialogue").unbind(1))
	# M14 review: an inspect notice (a long read) holds the card too, and its time doesn't count as waiting.
	EventBus.inspect_requested.connect(_block.bind(&"inspect").unbind(1))
	EventBus.inspect_closed.connect(_unblock.bind(&"inspect"))
	visible = false


func _input(event: InputEvent) -> void:
	var device: InputGlyphs.Device = InputGlyphs.device_for_event(event, _device)
	if device != _device:
		_device = device
		if not _current.is_empty():
			_fill()


func _unhandled_input(event: InputEvent) -> void:
	if not is_showing() or not InputMap.has_action(DISMISS_ACTION):
		return
	if event.is_echo() or not event.is_action_pressed(DISMISS_ACTION):
		return
	if dismiss():
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	advance(delta)


## Queues an entry. `title` and `footer` are ignored by a card without those labels. `context` (the director's
## location) lets `drop_context_except` drop it later; empty never drops. `critical`: never deferred for a fight,
## never dismissed. `max_age` > 0: a moment entry, never deferred for a fight, dropped once it is that old unshown.
func push(key: StringName, title: String, body: String, footer: String = "", context: StringName = &"",
		critical: bool = false, max_age: float = -1.0) -> void:
	_queue.append({"key": key, "title": title, "body": body, "footer": footer, "context": context,
			"critical": critical, "max_age": max_age, "age": 0.0, "waited": 0.0, "elapsed": 0.0, "announced": false,
			"duration": 0.0})
	if max_waiting >= 0:
		while _queue.size() > max_waiting and not _current.is_empty():
			_drop(_queue.pop_front())
	if _current.is_empty():
		_next()


## Moves the card on by `delta` seconds of play (from _process; tests call it directly).
func advance(delta: float) -> void:
	_age(delta)
	if _current.is_empty():
		return
	if not is_urgent(_current) and _first_urgent() >= 0:
		_queue.insert(0, _current)  # steps aside, keeping its time
		_current = {}
		_next()
	if not _may_display():
		_displaying = false
		visible = false
		return
	if not bool(_current["announced"]):
		if _is_stale(_current) or not _allowed(_current):
			_drop(_current)
			_next()
			return
		_current["announced"] = true
		displayed.emit(StringName(_current["key"]))
	_displaying = true
	visible = true
	var elapsed: float = float(_current["elapsed"]) + delta
	_current["elapsed"] = elapsed
	var duration: float = float(_current["duration"])
	if elapsed >= duration:
		_next()
		return
	var fade: float = maxf(fade_seconds, 0.001)
	modulate.a = clampf(minf(elapsed / fade, (duration - elapsed) / fade), 0.0, 1.0)


## Fades the entry on screen out now (G10). Returns false (and does nothing) when none shows or it is critical.
func dismiss() -> bool:
	if not is_showing() or bool(_current["critical"]):
		return false
	var duration: float = float(_current["duration"])
	_current["elapsed"] = maxf(float(_current["elapsed"]), duration - maxf(fade_seconds, 0.0))
	dismissed.emit(StringName(_current["key"]))
	return true


## Drops the entry `key`, waiting or on the card. Sends `dropped` only for one that never showed.
func drop(key: StringName) -> void:
	for entry: Dictionary in _queue.duplicate():
		if StringName(entry["key"]) == key:
			_queue.erase(entry)
			_drop(entry)
	if not _current.is_empty() and StringName(_current["key"]) == key:
		if not bool(_current["announced"]):
			_drop(_current)
		_next()


## Drops every entry pushed for a context other than `context` (an empty context is never dropped), the one on
## the card included: a hint about the HQ's board has no place in the warehouse.
func drop_context_except(context: StringName) -> void:
	for entry: Dictionary in _queue.duplicate():
		if _other_context(entry, context):
			_queue.erase(entry)
			_drop(entry)
	if not _current.is_empty() and _other_context(_current, context):
		if not bool(_current["announced"]):
			_drop(_current)
		_next()


## True while this card's entry is on screen.
func is_showing() -> bool:
	return _displaying and visible and not _current.is_empty()


## True while this card has an entry, shown or held back (by a fight, a menu or another notice).
func has_entry() -> bool:
	return not _current.is_empty()


## The entry on the card now (its key), or &"" when none.
func get_current_key() -> StringName:
	return StringName(_current.get("key", &""))


func get_queued_count() -> int:
	return _queue.size()


## The waiting entries' keys, oldest first.
func get_queued_keys() -> Array[StringName]:
	var keys: Array[StringName] = []
	for entry: Dictionary in _queue:
		keys.append(StringName(entry["key"]))
	return keys


## The card's lines now, top to bottom (tests): the title, body and footer, not the dismiss key.
func get_texts() -> PackedStringArray:
	var found := PackedStringArray()
	for label: Label in [_title, _body, _footer]:
		if label != null and label.visible and not label.text.is_empty():
			found.append(label.text)
	return found


## The dismiss key shown in the corner ("X", "RB"), or "" for a critical entry or none.
func get_dismiss_key() -> String:
	return _key.text if _key.visible else ""


## Drops every entry and hides (a new game or a load). Sends no `dropped`: the caller forgets them on purpose.
func clear() -> void:
	_queue.clear()
	_current = {}
	_displaying = false
	visible = false
	for label: Label in [_title, _body, _footer, _key]:
		if label != null:
			label.text = ""


## Whether this card wants the screen for an urgent entry now (another card's ordinary one steps aside).
func wants_screen_urgently() -> bool:
	return not _current.is_empty() and is_urgent(_current) and _blockers.is_empty() and not _displaying


## Seconds an entry with `characters` characters of text stays up.
func reading_seconds(characters: int) -> float:
	var speed: float = maxf(reading_chars_per_second, 0.001)
	return clampf(reading_base_seconds + characters / speed, min_seconds, maxf(max_seconds, min_seconds))


static func is_urgent(entry: Dictionary) -> bool:
	return bool(entry.get("critical", false)) or float(entry.get("max_age", -1.0)) > 0.0


func _may_display() -> bool:
	if not _blockers.is_empty():
		return false
	var urgent: bool = is_urgent(_current)
	if not urgent and combat_check.is_valid() and bool(combat_check.call()):
		return false
	for node: Node in get_tree().get_nodes_in_group(GROUP) if is_inside_tree() else []:
		var other := node as GuidanceCard
		if other == null or other == self:
			continue
		if other._displaying and other.visible or (not urgent and other.wants_screen_urgently()):
			return false
	return true


func _first_urgent() -> int:
	for i: int in _queue.size():
		if is_urgent(_queue[i]):
			return i
	return -1


func _next() -> void:
	_displaying = false
	if _queue.is_empty():
		clear()
		return
	var index: int = maxi(_first_urgent(), 0)
	_current = _queue[index]
	_queue.remove_at(index)
	if not bool(_current["announced"]):
		modulate.a = 0.0
	_fill()
	visible = false


func _fill() -> void:
	var characters: int = 0
	for pair: Array in [[_title, "title"], [_body, "body"], [_footer, "footer"]]:
		var label := pair[0] as Label
		if label != null:
			label.text = InputGlyphs.fill_action_tokens(String(_current[pair[1]]), _device)
			characters += label.text.length()
	if float(_current["duration"]) <= 0.0:
		_current["duration"] = reading_seconds(characters)
	var key_text: String = InputGlyphs.binding_text(DISMISS_ACTION, _device) \
			if InputMap.has_action(DISMISS_ACTION) and not bool(_current["critical"]) else ""
	_key.text = key_text.substr(1, key_text.length() - 2) if key_text.length() >= 2 else key_text
	_fit()


## Stacks the non-empty labels from the top and sizes the card to them (width fixed), the dismiss key in the
## top right corner beside them.
func _fit() -> void:
	var y: float = padding.y
	var width: float = size.x - 2.0 * padding.x - KEY_WIDTH
	for label: Label in [_title, _body, _footer]:
		if label == null:
			continue
		label.visible = not label.text.is_empty()
		if not label.visible:
			continue
		label.position = Vector2(padding.x, y)
		label.size = Vector2(width, 0.0)
		var height: float = label.get_minimum_size().y
		label.size = Vector2(width, height)
		y += height
	size = Vector2(size.x, y + padding.y)
	_key.visible = not _key.text.is_empty()
	_key.position = Vector2(size.x - padding.x - KEY_WIDTH, padding.y)
	_key.size = Vector2(KEY_WIDTH, minf(_key.get_minimum_size().y, size.y - padding.y))


func _age(delta: float) -> void:
	var stand_still: bool = _blockers.has(&"inspect") or _channel_busy()
	var entries: Array[Dictionary] = _queue.duplicate()
	if not _current.is_empty() and not bool(_current["announced"]):
		entries.append(_current)
	for entry: Dictionary in entries:
		entry["age"] = float(entry["age"]) + delta
		if not stand_still:
			entry["waited"] = float(entry["waited"]) + delta
	for entry: Dictionary in _queue.duplicate():
		if _is_stale(entry):
			_queue.erase(entry)
			_drop(entry)


## True while any card's entry is on screen.
func _channel_busy() -> bool:
	if _displaying and visible:
		return true
	for node: Node in get_tree().get_nodes_in_group(GROUP) if is_inside_tree() else []:
		var other := node as GuidanceCard
		if other != null and other != self and other._displaying and other.visible:
			return true
	return false


func _is_stale(entry: Dictionary) -> bool:
	var max_age: float = float(entry["max_age"])
	if max_age > 0.0 and float(entry["age"]) > max_age:
		return true
	return max_wait_seconds >= 0.0 and float(entry["waited"]) > max_wait_seconds


func _allowed(entry: Dictionary) -> bool:
	return not gate.is_valid() or bool(gate.call(StringName(entry["key"])))


static func _other_context(entry: Dictionary, context: StringName) -> bool:
	var own := StringName(entry["context"])
	return not own.is_empty() and own != context


func _drop(entry: Dictionary) -> void:
	dropped.emit(StringName(entry["key"]))


func _block(reason: StringName) -> void:
	_blockers[reason] = true
	_displaying = false
	visible = false


func _unblock(reason: StringName) -> void:
	_blockers.erase(reason)
