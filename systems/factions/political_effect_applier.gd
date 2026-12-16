class_name PoliticalEffectApplier
extends RefCounted
## Pure: applies political effects to a PoliticsState (TDD §10.1 EffectApplier; M11 plan F3, F7, F8). Used by
## the dawn (the queue, fired events), the debug menu and tests.
##
## - A bad effect is an authoring error: reported with push_error and skipped, the others still apply
##   (problem_of() says what is wrong).
## - Attributes clamp to 0–5. Every attribute actually lost is a blow (`blows`, for paralysis), whatever caused
##   it; a loss the floor absorbs is not.
## - Acting on what is already so changes nothing and is not an error: killing a vacant figure, compromising a
##   vacant or compromised one, killing a head already in succession.
## - REMOVE_FIGURE: the figure's supports fall (what was actually lost is kept in `taken` for the refill), then
##   Stability −1, then the post is vacant for Recovery.vacancy_delay() (read after the losses).
## - REMOVE_HEAD: Stability −2, the head in succession for Politics.SUCCESSION_NIGHTS dawns, the SUCCESSION
##   crisis. SET_CRISIS refuses SUCCESSION (only REMOVE_HEAD starts one); CLEAR_CRISIS of SUCCESSION ends the
##   succession now (a new head).
## - RECORD_ATTACK goes to Attribution.record(); with a report, who was blamed becomes a line.

const T := PoliticalEffectData.Type


static func apply(state: PoliticsState, content: PoliticsContent, effects: Array[PoliticalEffectData], night: int,
		report: PoliticsReport = null) -> void:
	if state == null:
		push_error("PoliticalEffectApplier.apply(): no state; nothing applied.")
		return
	for effect: PoliticalEffectData in effects:
		var problem := problem_of(effect, state, content)
		if not problem.is_empty():
			push_error("PoliticalEffectApplier: %s; skipped." % problem)
			continue
		_apply_one(state, content, effect, night, report)


## Why `effect` can't be applied, or "" when it can.
static func problem_of(effect: PoliticalEffectData, state: PoliticsState, content: PoliticsContent) -> String:
	if effect == null:
		return "an empty effect"
	var names: Array = T.keys()
	if effect.type < 0 or effect.type >= names.size():
		return "an effect of unknown type %d" % effect.type
	var what := "%s on '%s'" % [names[effect.type], effect.family]
	var needs_family := effect.type not in [T.ADD_REPUTATION, T.REMOVE_FIGURE, T.COMPROMISE_FIGURE]
	if needs_family and not state.families.has(effect.family):
		return "%s names no known family" % what
	match effect.type:
		T.CHANGE_ATTRIBUTE:
			if not Politics.ATTRIBUTES.has(effect.subject) or effect.amount == 0:
				return "%s needs an attribute and an amount that is not 0" % what
		T.DISRUPT_ATTRIBUTE:
			if not Politics.ATTRIBUTES.has(effect.subject) or effect.amount <= 0 or effect.nights <= 0:
				return "%s needs an attribute, an amount above 0 and nights above 0" % what
		T.SHIFT_RELATION:
			if not state.families.has(effect.other) or effect.other == effect.family or effect.amount == 0:
				return "%s needs another family and steps that are not 0" % what
		T.SET_STANDING:
			if not Politics.STANDINGS.has(effect.value):
				return "%s has an unknown standing '%s'" % [what, effect.value]
		T.ADD_REPUTATION:
			if not Politics.REPUTATIONS.has(effect.subject) or effect.amount <= 0:
				return "%s needs a reputation and an amount above 0" % what
		T.REMOVE_FIGURE, T.COMPROMISE_FIGURE:
			var figure: KeyFigureData = content.find_figure(effect.subject) if content != null else null
			if figure == null or not state.figures.has(effect.subject) or not state.families.has(figure.family):
				return "%s names no known key figure '%s'" % [what, effect.subject]
		T.SET_CRISIS:
			if not Politics.CRISES.has(effect.subject) or effect.nights < 0:
				return "%s needs a crisis and nights of 0 or more" % what
			if effect.subject == Politics.SUCCESSION:
				return "%s cannot start a succession (REMOVE_HEAD does)" % what
		T.CLEAR_CRISIS:
			if not Politics.CRISES.has(effect.subject):
				return "%s has an unknown crisis '%s'" % [what, effect.subject]
		T.SET_INFORMANT, T.SET_DOUBLE_AGENT:
			if effect.amount != 0 and effect.amount != 1:
				return "%s needs an amount of 1 (has) or 0 (loses)" % what
		T.RECORD_ATTACK:
			if not Politics.ATTRIBUTIONS.has(effect.value) or effect.amount < 0 or effect.amount > Politics.EXPOSURE_MAX:
				return "%s needs an attribution and an exposure of 0 to 5" % what
			if effect.value == Politics.BY_FRAMED and (not state.families.has(effect.other)
					or effect.other == effect.family):
				return "%s is framed on no other known family" % what
	return ""


## Lowers `family`'s `name` by `amount` (clamped); records what was actually lost as a blow. Returns it.
static func lower(state: PoliticsState, family: StringName, name: StringName, amount: int, night: int) -> int:
	var lost := -state.set_attribute(family, name, state.attribute(family, name) - amount)
	if lost > 0:
		var blows: Array = state.family(family).get(PoliticsState.KEY_BLOWS, [])
		blows.append({"night": night, "amount": lost})
		state.families[family][PoliticsState.KEY_BLOWS] = blows
	return lost


## Moves the relation between `a` and `b` by `steps` (+ better, − worse), clamped to the list's ends.
static func shift_relation(state: PoliticsState, a: StringName, b: StringName, steps: int) -> void:
	var index := Politics.RELATIONS.find(state.relation(a, b))
	index = clampi(index - steps, 0, Politics.RELATIONS.size() - 1)
	state.relations[Politics.pair_key(a, b)] = Politics.RELATIONS[index]


static func _apply_one(state: PoliticsState, content: PoliticsContent, effect: PoliticalEffectData, night: int,
		report: PoliticsReport) -> void:
	var entry: Dictionary = state.family(effect.family)
	match effect.type:
		T.CHANGE_ATTRIBUTE:
			if effect.amount < 0:
				lower(state, effect.family, effect.subject, -effect.amount, night)
			else:
				state.set_attribute(effect.family, effect.subject, state.attribute(effect.family, effect.subject)
						+ effect.amount)
		T.DISRUPT_ATTRIBUTE:
			var lost := lower(state, effect.family, effect.subject, effect.amount, night)
			if lost > 0:
				var disruptions: Array = entry.get(PoliticsState.KEY_DISRUPTIONS, [])
				disruptions.append({"attribute": effect.subject, "amount": lost, "nights_left": effect.nights})
				entry[PoliticsState.KEY_DISRUPTIONS] = disruptions
		T.SHIFT_RELATION:
			shift_relation(state, effect.family, effect.other, effect.amount)
		T.SET_STANDING:
			entry[PoliticsState.KEY_STANDING] = effect.value
		T.ADD_REPUTATION:
			ReputationRules.add(state, effect.subject, effect.amount)
		T.REMOVE_FIGURE:
			_remove_figure(state, content.find_figure(effect.subject), night)
		T.COMPROMISE_FIGURE:
			if state.figure_state(effect.subject) == Politics.FIGURE_PRESENT:
				state.figures[effect.subject][PoliticsState.KEY_STATE] = Politics.FIGURE_COMPROMISED
		T.REMOVE_HEAD:
			_remove_head(state, effect.family, night)
		T.SET_CRISIS:
			state.crises_of(effect.family)[effect.subject] = effect.nights
		T.CLEAR_CRISIS:
			if effect.subject == Politics.SUCCESSION:
				Recovery.end_succession(state, effect.family)
			else:
				state.crises_of(effect.family).erase(effect.subject)
		T.RECORD_INTEL:
			entry[PoliticsState.KEY_LAST_INTEL_NIGHT] = night
		T.SET_INFORMANT:
			entry[PoliticsState.KEY_INFORMANT] = effect.amount == 1
		T.SET_DOUBLE_AGENT:
			entry[PoliticsState.KEY_DOUBLE_AGENT] = effect.amount == 1
		T.RECORD_ATTACK:
			Attribution.record(state, content, effect.family, effect.value, effect.other, effect.amount, night,
					report)


static func _remove_figure(state: PoliticsState, figure: KeyFigureData, night: int) -> void:
	var entry: Dictionary = state.figures[figure.id]
	var was_state := StringName(entry.get(PoliticsState.KEY_STATE, Politics.FIGURE_PRESENT))
	if was_state == Politics.FIGURE_VACANT:
		return
	var taken: Dictionary = {}
	for name: StringName in Politics.ATTRIBUTES:
		var lost := lower(state, figure.family, name, int(figure.supports.get(name, 0)), night)
		if lost > 0:
			taken[name] = lost
	lower(state, figure.family, Politics.STABILITY, 1, night)
	entry[PoliticsState.KEY_STATE] = Politics.FIGURE_VACANT
	entry[PoliticsState.KEY_NIGHTS_LEFT] = Recovery.vacancy_delay(state, figure)
	entry[PoliticsState.KEY_TAKEN] = taken
	entry[PoliticsState.KEY_WAS_COMPROMISED] = was_state == Politics.FIGURE_COMPROMISED


static func _remove_head(state: PoliticsState, family: StringName, night: int) -> void:
	if state.head_state(family) == Politics.HEAD_SUCCESSION:
		return
	lower(state, family, Politics.STABILITY, Politics.SUCCESSION_STABILITY_LOSS, night)
	var head: Dictionary = state.family(family).get(PoliticsState.KEY_HEAD, {})
	head[PoliticsState.KEY_STATE] = Politics.HEAD_SUCCESSION
	head[PoliticsState.KEY_NIGHTS_LEFT] = Politics.SUCCESSION_NIGHTS
	head[PoliticsState.KEY_GENERATION] = int(head.get(PoliticsState.KEY_GENERATION, PoliticsState.START_GENERATION))
	state.families[family][PoliticsState.KEY_HEAD] = head
	state.crises_of(family)[Politics.SUCCESSION] = 0
