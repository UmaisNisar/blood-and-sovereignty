class_name AbilityBar
extends Control
## The ability bar (M14 plan E13, §4A; owner: "I should not have to guess which key activates an ability"): a
## compact row of fixed 24x35 slots (AbilityBarSlot; addendum 2, F1: icon, key, cooldown sweep, no panels;
## addendum 3, G2 and G3: Adrian's three free abilities, Veil, Senses and Feeding, and no cost anywhere) at the
## bottom left of the 640x360 view, one per node in the group `AbilityStatus.GROUP`, ordered by their `hud_order`
## (then name). At most MAX_SLOTS; the row's place never changes, so it stays clear of the interaction prompt
## (bottom centre, from x 256) and of the play area's middle.
## - **Reads only `get_status()`** (the AbilityStatus contract), every frame; the group is re-read every frame too
##   (a handful of nodes) and the slots are rebuilt only when it changed (a location load replaces the player).
## - **Keys for the last-used device** (InputGlyphs.device_for_event), so a gamepad shows its buttons.
## - **Refusals:** an ability's `use_refused(reason)` shakes its slot and shows the reason's word (
##   "Cooldown", "Blocked", "No target", "Not now") above it for `word_seconds`, in the Warning colour with a
##   shadow and no panel.
## - **Hidden** while a menu, a conversation or an inspect notice is up (EventBus, as the objective tracker), and
##   while there are no abilities.

const SLOT_STEP := 26
const MAX_SLOTS := 3
## The bar's own rect: three slots, 2 px apart.
const BAR_SIZE := Vector2i(MAX_SLOTS * SLOT_STEP - 2, AbilityBarSlot.SIZE.y)
const WORD_SIZE := Vector2i(64, 17)

## How long a refusal word stays up, in seconds of unpaused play.
@export var word_seconds: float = 1.0

var _abilities: Array[Node] = []
## Each ability's bound `use_refused` handler, to disconnect it again.
var _handlers: Array[Callable] = []
var _slots: Array[AbilityBarSlot] = []
var _device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD
var _blockers: Dictionary[StringName, bool] = {}
var _word_left: float = 0.0
var _warned_extra: bool = false

@onready var _word_panel: Control = $Word
@onready var _word: Label = $Word/Text


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PixelUi.style_role(_word, PixelUi.Role.WARNING)
	PixelUi.shade(_word)
	_word_panel.visible = false
	EventBus.menu_opened.connect(_block)
	EventBus.menu_closed.connect(_unblock)
	EventBus.dialogue_started.connect(_block.bind(&"dialogue").unbind(1))
	EventBus.dialogue_ended.connect(_unblock.bind(&"dialogue").unbind(1))
	EventBus.inspect_requested.connect(_block.bind(&"inspect").unbind(1))
	EventBus.inspect_closed.connect(_unblock.bind(&"inspect"))
	refresh()


func _input(event: InputEvent) -> void:
	_device = InputGlyphs.device_for_event(event, _device)


func _process(delta: float) -> void:
	advance(delta)
	refresh()


## Re-reads the group and every slot's status (from _process; tests call it directly).
func refresh() -> void:
	var found: Array[Node] = find_abilities()
	if found != _abilities:
		_rebuild(found)
	for i: int in _slots.size():
		var status: AbilityStatus = _abilities[i].call(&"get_status") as AbilityStatus
		if status != null:
			_slots[i].show_status(status, _device)
	visible = _blockers.is_empty() and not _slots.is_empty()


## Runs the refusal feedback by `delta` seconds.
func advance(delta: float) -> void:
	for slot: AbilityBarSlot in _slots:
		slot.advance(delta)
	if _word_left > 0.0:
		_word_left -= delta
		if _word_left <= 0.0:
			_word_panel.visible = false


## The ability nodes in the group, in bar order (hud_order, then name), at most MAX_SLOTS.
func find_abilities() -> Array[Node]:
	var found: Array[Node] = []
	if not is_inside_tree():
		return found
	for node: Node in get_tree().get_nodes_in_group(AbilityStatus.GROUP):
		if node.is_inside_tree() and node.has_method(&"get_status"):
			found.append(node)
	found.sort_custom(comes_before)
	if found.size() > MAX_SLOTS:
		if not _warned_extra:
			_warned_extra = true
			push_warning("AbilityBar: %d abilities; only the first %d fit the bar." % [found.size(), MAX_SLOTS])
		found.resize(MAX_SLOTS)
	return found


## Uses `device`'s keys and buttons from now on (as the last input would).
func set_device(device: InputGlyphs.Device) -> void:
	_device = device
	refresh()


func get_slots() -> Array[AbilityBarSlot]:
	return _slots


## The refusal word showing now, or "".
func get_word() -> String:
	return _word.text if _word_panel.visible else ""


func get_word_position() -> Vector2:
	return _word_panel.position


func is_shown() -> bool:
	return visible


func _rebuild(found: Array[Node]) -> void:
	for i: int in _abilities.size():
		var node: Node = _abilities[i]
		if is_instance_valid(node) and node.has_signal(&"use_refused") \
				and node.is_connected(&"use_refused", _handlers[i]):
			node.disconnect(&"use_refused", _handlers[i])
	_handlers.clear()
	for slot: AbilityBarSlot in _slots:
		slot.queue_free()
		remove_child(slot)
	_slots.clear()
	_abilities = found
	for i: int in _abilities.size():
		var slot := AbilityBarSlot.new()
		slot.name = "Slot%d" % i
		add_child(slot)
		move_child(slot, i)  # under the word panel
		slot.position = Vector2(i * SLOT_STEP, 0)
		_slots.append(slot)
		var handler: Callable = _on_refused.bind(_abilities[i])
		_handlers.append(handler)
		if _abilities[i].has_signal(&"use_refused"):
			_abilities[i].connect(&"use_refused", handler)


func _on_refused(reason: StringName, ability: Node) -> void:
	var index: int = _abilities.find(ability)
	if index < 0:
		return
	_slots[index].refuse()
	_word.text = AbilityBarSlot.refusal_word(reason)
	_word_panel.position = Vector2(clampi(index * SLOT_STEP + floori((AbilityBarSlot.SIZE.x - WORD_SIZE.x) / 2.0), 0,
			BAR_SIZE.x - WORD_SIZE.x), -WORD_SIZE.y - 2)
	_word_panel.visible = true
	_word_left = word_seconds


func _block(reason: StringName) -> void:
	_blockers[reason] = true
	visible = false


func _unblock(reason: StringName) -> void:
	_blockers.erase(reason)
	visible = _blockers.is_empty() and not _slots.is_empty()


## The bar's order: `hud_order`, then the node's name.
static func comes_before(a: Node, b: Node) -> bool:
	var order_a: int = _order(a)
	var order_b: int = _order(b)
	return order_a < order_b if order_a != order_b else String(a.name) < String(b.name)


static func _order(node: Node) -> int:
	var value: Variant = node.get(&"hud_order")
	return int(value) if value is int else 0
