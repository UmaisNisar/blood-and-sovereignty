extends RefCounted
## The hint lint (M14 plan E4). Every check returns problems naming what is wrong and where; empty means it passes.
## - Ids are unique and start with `hint_`; every hint has text.
## - Every `{token}` in a hint's text names an input action that exists (InputGlyphs fills it).
## - An EVENT hint names an event from GuidanceDirector.EVENTS; a ZONE hint names none.
## - Every hint's seen flag (`flag_` + id) is registered, and every FLAG_SET condition names a registered flag.
## - Every HintZone placed in a location names a ZONE hint (`zones`: hint id → where it is placed).
## - `unplaced()`: the ZONE hints no location has a HintZone for yet (a hint nobody can see).

const TOKEN := "\\{([a-z0-9_]+)\\}"

var hints: HintRegistry
var flags: IdRegistry
## Placed HintZones: [hint id, where] pairs.
var zones: Array[Array] = []


func _init(hint_registry: HintRegistry, flag_registry: IdRegistry) -> void:
	hints = hint_registry
	flags = flag_registry


func check_all() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Dictionary[StringName, bool] = {}
	var tokens := RegEx.create_from_string(TOKEN)
	for hint: HintData in hints.hints:
		if hint == null:
			problems.append("hint registry: an empty entry")
			continue
		var where := "hint '%s'" % hint.id
		if seen.has(hint.id):
			problems.append("%s: listed more than once" % where)
		seen[hint.id] = true
		if not String(hint.id).begins_with("hint_"):
			problems.append("%s: the id must start with hint_" % where)
		if hint.text.strip_edges().is_empty():
			problems.append("%s: no text" % where)
		for found: RegExMatch in tokens.search_all(hint.text):
			if not InputMap.has_action(StringName(found.get_string(1))):
				problems.append("%s: {%s} is not an input action" % [where, found.get_string(1)])
		if hint.trigger == HintData.Trigger.EVENT and not hint.event in GuidanceDirector.EVENTS:
			problems.append("%s: unknown event '%s'" % [where, hint.event])
		if hint.trigger == HintData.Trigger.ZONE and not hint.event.is_empty():
			problems.append("%s: a zone hint names no event" % where)
		if not flags.ids.has(hint.seen_flag()):
			problems.append("%s: its seen flag '%s' is not registered" % [where, hint.seen_flag()])
		for condition: ConditionData in hint.conditions:
			if condition != null and condition.type == ConditionData.Type.FLAG_SET \
					and not flags.ids.has(condition.subject):
				problems.append("%s: condition on unregistered flag '%s'" % [where, condition.subject])
	for zone: Array in zones:
		var hint: HintData = hints.find(zone[0])
		if hint == null or hint.trigger != HintData.Trigger.ZONE:
			problems.append("%s: HintZone names '%s', which is no zone hint" % [zone[1], zone[0]])
	return problems


func unplaced() -> PackedStringArray:
	var placed: Dictionary[StringName, bool] = {}
	for zone: Array in zones:
		placed[zone[0]] = true
	var missing := PackedStringArray()
	for hint: HintData in hints.hints:
		if hint != null and hint.trigger == HintData.Trigger.ZONE and not placed.has(hint.id):
			missing.append(String(hint.id))
	return missing
