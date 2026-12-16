class_name DebugFactionsSection
extends Control
## The debug menu's Factions page (M11 plan F10; TDD §11). Debug builds only, like the menu: the only place the
## family simulation's raw numbers appear (Q-51; release screens read words only). Everything goes through the
## Factions debug API; the list scrolls inside the page's fixed area and every press writes a line to the menu's
## status label:
## - each family: its attributes **as numbers**, standing, head, tier and crises; −/+ per attribute
##   (`debug_set_attribute`), the next standing (`debug_set_standing`, cycling Politics.STANDINGS) and
##   removing the head (`apply_effects` with REMOVE_HEAD);
## - each pair of families: the relation, better or worse by one step (`debug_shift_relation`);
## - each reputation: its value and level, +1 (`debug_add_reputation`);
## - Civilian Harm: the total and band, and three harm presets (`debug_add_harm`);
## - each key figure in the content: its state, and removing it (`apply_effects` with REMOVE_FIGURE);
## - each family event in the content: forcing it at the next dawn (`debug_force_event`).

const REPUTATION_STEP := 1
## The harm presets: [button text, severity, intent].
const HARM_PRESETS: Array[Array] = [
	["Minor accidental", HarmEventData.Severity.MINOR, HarmEventData.Intent.ACCIDENTAL],
	["Serious reckless", HarmEventData.Severity.SERIOUS, HarmEventData.Intent.RECKLESS],
	["Grave deliberate", HarmEventData.Severity.GRAVE, HarmEventData.Intent.DELIBERATE],
]
const SHORT_NAMES: Dictionary[StringName, String] = {
	Politics.MILITARY: "Mil", Politics.INFLUENCE: "Inf", Politics.INTELLIGENCE: "Int", Politics.RESOURCES: "Res",
	Politics.STABILITY: "Stab",
}

## Injected by tests. Unset: the `Factions` autoload.
var factions: Node = null
## Where a line about the last press goes (the menu's status line); optional.
var status_label: Label = null

var _scroll: ScrollContainer
var _list: VBoxContainer
## Line key ("family_veyr", "pair/a|b", "reputation/ghost", "harm", "figure/kf_…", "queue") → its label.
var _lines: Dictionary[String, Label] = {}
var _buttons: Dictionary[String, Button] = {}
var _built: bool = false


func _ready() -> void:
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)


## Builds the rows on first use, then reads every value again.
func refresh() -> void:
	if _list == null:
		return
	if not _built:
		_build()
	var source := _factions()
	for key: String in _lines:
		_lines[key].text = line_text(key) if source != null else "No Factions"


## The raw line for `key` (see `_lines`). Debug only: numbers are allowed here.
func line_text(key: String) -> String:
	var source := _factions()
	var part: String = key.get_slice("/", 1)
	if key == "harm":
		return "Civilian Harm %d (%s)" % [int(source.call(&"civilian_harm")), source.call(&"civilian_harm_band")]
	if key == "queue":
		return "Queued for dawn: %d" % int(source.call(&"queued_count"))
	if key.begins_with("pair/"):
		var families := part.split("|")
		return "%s: %s" % [part, source.call(&"relation", StringName(families[0]), StringName(families[1]))]
	if key.begins_with("reputation/"):
		return "%s %d (%s)" % [part, int(source.call(&"reputation_value", StringName(part))),
				source.call(&"reputation_level", StringName(part))]
	if key.begins_with("figure/"):
		return "%s: %s" % [part, source.call(&"figure_state", StringName(part))]
	var family := StringName(key)
	var values := PackedStringArray()
	for attribute: StringName in Politics.ATTRIBUTES:
		values.append("%s %d" % [attribute, int(source.call(&"attribute", family, attribute))])
	var crises: Array = source.call(&"crises", family)
	return "%s (%s): %s; standing %s, head %s, tier %s, crises %s" % [family, source.call(&"family_name", family),
			", ".join(values), source.call(&"standing", family), source.call(&"head_state", family),
			source.call(&"intel_tier", family), "none" if crises.is_empty() else ", ".join(PackedStringArray(crises))]


func get_lines() -> PackedStringArray:
	var texts := PackedStringArray()
	for key: String in _lines:
		texts.append(_lines[key].text)
	return texts


## The button `key` ("family_veyr/military+", "family_veyr/standing", "family_veyr/head",
## "pair/a|b/better", "reputation/ghost", "harm/0".."harm/2", "figure/kf_…", "event/fe_…"), or null.
func get_button(key: String) -> Button:
	return _buttons.get(key) as Button


func add_attribute(family: StringName, attribute: StringName, step: int) -> void:
	var source := _factions()
	var value: int = int(source.call(&"attribute", family, attribute)) + step
	source.call(&"debug_set_attribute", family, attribute, value)
	_done("%s %s %d" % [family, attribute, int(source.call(&"attribute", family, attribute))])


func next_standing(family: StringName) -> void:
	var source := _factions()
	var all: Array[StringName] = Politics.STANDINGS
	var next: StringName = all[(all.find(StringName(source.call(&"standing", family))) + 1) % all.size()]
	source.call(&"debug_set_standing", family, next)
	_done("%s standing %s" % [family, source.call(&"standing", family)])


func shift_relation(a: StringName, b: StringName, steps: int) -> void:
	var source := _factions()
	source.call(&"debug_shift_relation", a, b, steps)
	_done("%s: %s" % [Politics.pair_key(a, b), source.call(&"relation", a, b)])


func add_reputation(reputation: StringName) -> void:
	var source := _factions()
	source.call(&"debug_add_reputation", reputation, REPUTATION_STEP)
	_done("%s %d" % [reputation, int(source.call(&"reputation_value", reputation))])


func add_harm(preset: int) -> void:
	var harm := HarmEventData.new()
	harm.severity = HARM_PRESETS[preset][1] as HarmEventData.Severity
	harm.intent = HARM_PRESETS[preset][2] as HarmEventData.Intent
	harm.note = "debug: %s" % HARM_PRESETS[preset][0]
	var source := _factions()
	source.call(&"debug_add_harm", harm)
	_done("Civilian Harm %d" % int(source.call(&"civilian_harm")))


func force_event(id: StringName) -> void:
	_factions().call(&"debug_force_event", id)
	_done("%s fires at the next dawn" % id)


func remove_figure(id: StringName) -> void:
	_apply(PoliticalEffectData.Type.REMOVE_FIGURE, &"", id, "%s removed" % id)


func remove_head(family: StringName) -> void:
	_apply(PoliticalEffectData.Type.REMOVE_HEAD, family, &"", "%s: head removed" % family)


func _apply(type: PoliticalEffectData.Type, family: StringName, subject: StringName, text: String) -> void:
	var effect := PoliticalEffectData.new()
	effect.type = type
	effect.family = family
	effect.subject = subject
	var effects: Array[PoliticalEffectData] = [effect]
	_factions().call(&"apply_effects", effects, &"debug_menu")
	_done(text)


func _build() -> void:
	_built = true
	for family: StringName in Politics.FAMILIES:
		_add_line(String(family))
		var row := _row()
		for attribute: StringName in Politics.ATTRIBUTES:
			for step: int in [-1, 1]:
				_button(row, "%s/%s%s" % [family, attribute, "+" if step > 0 else "-"],
						"%s %s" % [SHORT_NAMES[attribute], "+" if step > 0 else "-"], add_attribute.bind(family, attribute, step))
		_button(row, "%s/standing" % family, "Next standing", next_standing.bind(family))
		_button(row, "%s/head" % family, "Remove head", remove_head.bind(family))
	_add_gap()
	for i: int in Politics.FAMILIES.size():
		for j: int in range(i + 1, Politics.FAMILIES.size()):
			var a: StringName = Politics.FAMILIES[i]
			var b: StringName = Politics.FAMILIES[j]
			var key: String = "pair/%s" % Politics.pair_key(a, b)
			_add_line(key)
			var row := _row()
			_button(row, "%s/better" % key, "Better", shift_relation.bind(a, b, 1))
			_button(row, "%s/worse" % key, "Worse", shift_relation.bind(a, b, -1))
	_add_gap()
	var reputations := _row()
	for reputation: StringName in Politics.REPUTATIONS:
		_add_line("reputation/%s" % reputation)
		_button(reputations, "reputation/%s" % reputation, "%s +%d" % [reputation.capitalize(), REPUTATION_STEP],
				add_reputation.bind(reputation))
	_list.move_child(reputations, -1)
	_add_line("harm")
	var harm := _row()
	for i: int in HARM_PRESETS.size():
		_button(harm, "harm/%d" % i, HARM_PRESETS[i][0], add_harm.bind(i))
	_add_line("queue")
	_add_gap()
	_build_content()


## The key figures and events the content holds (Factions.content); a note when there is none.
func _build_content() -> void:
	var source := _factions()
	var content: PoliticsContent = source.get(&"content") as PoliticsContent if source != null else null
	if content == null:
		DebugLists.add_note(_list, "No politics content.")
		return
	for figure: KeyFigureData in content.figures:
		if figure != null:
			_add_line("figure/%s" % figure.id)
			_button(_row(), "figure/%s" % figure.id, "Remove %s" % figure.id, remove_figure.bind(figure.id))
	var events := _row()
	for event: FamilyEventData in content.events:
		if event != null:
			_button(events, "event/%s" % event.id, "Force %s" % event.id, force_event.bind(event.id))
	if events.get_child_count() == 0:
		DebugLists.add_note(_list, "No family events in the content.")


func _add_line(key: String) -> void:
	var line := Label.new()
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(size.x - JournalView.SCROLL_WIDTH - 4, 0)
	PixelUi.style_label(line, PixelUi.BONE_2)
	_list.add_child(line)
	_lines[key] = line


func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 2)
	_list.add_child(row)
	return row


func _add_gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	_list.add_child(gap)


func _button(row: HFlowContainer, key: String, text: String, on_pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	button.disabled = _factions() == null
	row.add_child(button)
	_buttons[key] = button


func _done(text: String) -> void:
	if status_label != null:
		status_label.text = text
	refresh()


func _factions() -> Node:
	return factions if is_instance_valid(factions) else get_node_or_null(^"/root/Factions")
