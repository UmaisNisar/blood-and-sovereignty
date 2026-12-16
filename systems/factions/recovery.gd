class_name Recovery
extends RefCounted
## Pure: dawn step 5's recovery (GDD §12.4.4; TDD §10.1; M11 plan F8). Never at random.
##
## Countdowns count only dawns after the one they began at: run() takes `before`, the state as this dawn
## began, and ticks only what was already there (a disruption, vacancy or succession started tonight waits for
## the next dawn). At 0:
## - a disruption gives back what it took (clamped);
## - a vacant post is filled: replacement_type() from the family's state now, the first that applies of less
##   competent (supports come back one lower), more aggressive, politically vulnerable, like for like (the
##   last three give the supports back in full);
## - a succession ends: a new head, generation + 1, the SUCCESSION crisis lifted.
## Then the slow recovery (Politics.RECOVERY_*): every RECOVERY_EVERY_NIGHTS dawns, a family not paralysed with
## Resources ≥ RECOVERY_RESOURCES_FROM regains 1 point of its lowest attribute below its starting value (ties:
## Politics.ATTRIBUTES order). What a disruption or a vacancy will give back already counts, so recovery never
## lifts a family above its start.

const FILLED_POST := "{family} has filled the post of {title}."


## A vacancy's length: the figure's delay, one shorter at Resources ≥ QUICK_REFILL_RESOURCES_FROM, one longer at
## Stability ≤ SLOW_REFILL_STABILITY_UP_TO; at least 1.
static func vacancy_delay(state: PoliticsState, figure: KeyFigureData) -> int:
	var delay := figure.replacement_delay_nights
	if state.attribute(figure.family, Politics.RESOURCES) >= Politics.QUICK_REFILL_RESOURCES_FROM:
		delay -= 1
	if state.attribute(figure.family, Politics.STABILITY) <= Politics.SLOW_REFILL_STABILITY_UP_TO:
		delay += 1
	return maxi(1, delay)


## Which replacement takes `figure`'s post now (Politics.REPLACEMENTS order: the first that applies).
static func replacement_type(state: PoliticsState, figure: KeyFigureData) -> StringName:
	var family := figure.family
	if state.attribute(family, Politics.RESOURCES) <= Politics.LOW_RESOURCES_UP_TO:
		return Politics.LESS_COMPETENT
	if state.standing(family) in [Politics.STANDING_HOSTILE, Politics.AT_WAR] \
			or ReputationRules.level(state, Politics.BUTCHER) == Politics.KNOWN:
		return Politics.MORE_AGGRESSIVE
	var entry: Dictionary = state.figures.get(figure.id, {})
	if state.attribute(family, Politics.STABILITY) <= Politics.LOW_STABILITY_UP_TO \
			or bool(entry.get(PoliticsState.KEY_WAS_COMPROMISED, false)):
		return Politics.POLITICALLY_VULNERABLE
	return Politics.LIKE_FOR_LIKE


## Ends `family`'s succession now: a new head (generation + 1), the crisis lifted. No succession: nothing.
static func end_succession(state: PoliticsState, family: StringName) -> void:
	if state.head_state(family) != Politics.HEAD_SUCCESSION:
		return
	var head: Dictionary = state.family(family)[PoliticsState.KEY_HEAD]
	head[PoliticsState.KEY_STATE] = Politics.HEAD_PRESENT
	head[PoliticsState.KEY_NIGHTS_LEFT] = 0
	head[PoliticsState.KEY_GENERATION] = int(head.get(PoliticsState.KEY_GENERATION, 1)) + 1
	state.crises_of(family).erase(Politics.SUCCESSION)


## `shown` (family → bool), when given, decides whether a line about that family reaches `report`.
static func run(state: PoliticsState, content: PoliticsContent, night: int, before: PoliticsState,
		report: PoliticsReport = null, shown: Callable = Callable()) -> void:
	for family: StringName in Politics.FAMILIES:
		_return_disruptions(state, before, family)
	for figure: KeyFigureData in content.figures:
		if figure != null and state.figures.has(figure.id):
			_tick_vacancy(state, content, figure, before, report, shown)
	for family: StringName in Politics.FAMILIES:
		_tick_succession(state, before, family)
		_slow_recovery(state, content, family, night)


static func _return_disruptions(state: PoliticsState, before: PoliticsState, family: StringName) -> void:
	var disruptions: Array = state.family(family).get(PoliticsState.KEY_DISRUPTIONS, [])
	var counted: int = before.family(family).get(PoliticsState.KEY_DISRUPTIONS, []).size()
	var kept: Array = []
	for i: int in disruptions.size():
		var disruption: Dictionary = disruptions[i]
		if i >= counted:
			kept.append(disruption)
			continue
		var left := int(disruption.get("nights_left", 0)) - 1
		if left > 0:
			disruption["nights_left"] = left
			kept.append(disruption)
			continue
		var name := StringName(disruption.get("attribute", &""))
		state.set_attribute(family, name, state.attribute(family, name) + int(disruption.get("amount", 0)))
	if state.families.has(family):
		state.families[family][PoliticsState.KEY_DISRUPTIONS] = kept


static func _tick_vacancy(state: PoliticsState, content: PoliticsContent, figure: KeyFigureData,
		before: PoliticsState, report: PoliticsReport, shown: Callable) -> void:
	if state.figure_state(figure.id) != Politics.FIGURE_VACANT \
			or before.figure_state(figure.id) != Politics.FIGURE_VACANT:
		return
	var entry: Dictionary = state.figures[figure.id]
	var left := int(entry.get(PoliticsState.KEY_NIGHTS_LEFT, 0)) - 1
	if left > 0:
		entry[PoliticsState.KEY_NIGHTS_LEFT] = left
		return
	var kind := replacement_type(state, figure)
	var taken: Dictionary = entry.get(PoliticsState.KEY_TAKEN, {})
	for name: StringName in Politics.ATTRIBUTES:
		var back := int(taken.get(name, 0))
		if kind == Politics.LESS_COMPETENT:
			back -= 1
		if back > 0:
			state.set_attribute(figure.family, name, state.attribute(figure.family, name) + back)
	var filled := PoliticsState.new_figure_entry()
	filled[PoliticsState.KEY_REPLACEMENT] = kind
	state.figures[figure.id] = filled
	if report != null and (not shown.is_valid() or shown.call(figure.family)):
		report.recovery_lines.append(IntelAssessment.fill(FILLED_POST, content, figure.family)
				.replace("{title}", figure.title))


static func _tick_succession(state: PoliticsState, before: PoliticsState, family: StringName) -> void:
	if state.head_state(family) != Politics.HEAD_SUCCESSION or before.head_state(family) != Politics.HEAD_SUCCESSION:
		return
	var head: Dictionary = state.family(family)[PoliticsState.KEY_HEAD]
	var left := int(head.get(PoliticsState.KEY_NIGHTS_LEFT, 0)) - 1
	head[PoliticsState.KEY_NIGHTS_LEFT] = maxi(left, 0)
	if left <= 0:
		end_succession(state, family)


static func _slow_recovery(state: PoliticsState, content: PoliticsContent, family: StringName, night: int) -> void:
	var entry: Dictionary = state.family(family)
	if entry.is_empty() or night - int(entry.get(PoliticsState.KEY_LAST_RECOVERY_NIGHT, 0)) \
			< Politics.RECOVERY_EVERY_NIGHTS:
		return
	entry[PoliticsState.KEY_LAST_RECOVERY_NIGHT] = night
	var data := content.find_family(family)
	if data == null or state.has_crisis(family, Politics.PARALYSED) \
			or state.attribute(family, Politics.RESOURCES) < Politics.RECOVERY_RESOURCES_FROM:
		return
	var pending := _pending(state, content, family)
	var lowest: StringName = &""
	for name: StringName in Politics.ATTRIBUTES:
		var value := state.attribute(family, name)
		if value + int(pending.get(name, 0)) >= int(data.start_attributes.get(name, 0)):
			continue
		if lowest.is_empty() or value < state.attribute(family, lowest):
			lowest = name
	if not lowest.is_empty():
		state.set_attribute(family, lowest, state.attribute(family, lowest) + 1)


## attribute → what this family's disruptions and vacant posts will give back.
static func _pending(state: PoliticsState, content: PoliticsContent, family: StringName) -> Dictionary:
	var pending: Dictionary = {}
	for disruption: Dictionary in state.family(family).get(PoliticsState.KEY_DISRUPTIONS, []):
		var name := StringName(disruption.get("attribute", &""))
		pending[name] = int(pending.get(name, 0)) + int(disruption.get("amount", 0))
	for figure: KeyFigureData in content.figures:
		if figure == null or figure.family != family or state.figure_state(figure.id) != Politics.FIGURE_VACANT:
			continue
		var taken: Dictionary = state.figures[figure.id].get(PoliticsState.KEY_TAKEN, {})
		for name: Variant in taken:
			pending[StringName(name)] = int(pending.get(StringName(name), 0)) + int(taken[name])
	return pending
