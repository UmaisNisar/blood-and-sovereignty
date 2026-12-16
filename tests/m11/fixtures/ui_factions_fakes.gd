extends RefCounted
## Stand-ins for the M11 UI tests (agent D): a Factions node with the lead's API
## (systems/factions/faction_manager.gd) holding plain values the test sets, and politics content made in code.
## Reading the raw values (attribute, relation, reputation_value, civilian_harm, state) is logged in `raw_reads`
## so a test can show a release screen never asks for one; every change is logged in `calls`. No autoload is
## touched.


class FakeFactions:
	extends Node
	signal changed

	var content: PoliticsContent = null
	var names: Dictionary[StringName, String] = {}
	var tiers: Dictionary[StringName, StringName] = {}
	var phrases: Dictionary[StringName, PackedStringArray] = {}
	## "family/attribute" → value; missing ones are 3.
	var attributes: Dictionary[String, int] = {}
	## Politics.pair_key → relation; missing ones are neutral.
	var relations: Dictionary[String, StringName] = {}
	var standings: Dictionary[StringName, StringName] = {}
	var reputations: Dictionary[StringName, int] = {}
	var harm: int = 0
	var figures: Dictionary[StringName, StringName] = {}
	var heads: Dictionary[StringName, StringName] = {}
	var family_crises: Dictionary[StringName, Array] = {}
	var queued: int = 0
	var raw_reads: PackedStringArray = []
	var calls: PackedStringArray = []
	## The last apply_effects call's effects.
	var applied: Array[PoliticalEffectData] = []
	var last_harm: HarmEventData = null

	func family_name(family: StringName) -> String:
		return names.get(family, String(family))

	func intel_tier(family: StringName) -> StringName:
		return tiers.get(family, Politics.LIMITED)

	func assessment(family: StringName) -> PackedStringArray:
		return phrases.get(family, PackedStringArray())

	func standing(family: StringName) -> StringName:
		return standings.get(family, Politics.UNAWARE)

	func reputation_level(reputation: StringName) -> StringName:
		return Politics.level_of(reputations.get(reputation, 0))

	func civilian_harm_band() -> StringName:
		return Politics.harm_band_of(harm)

	func crises(family: StringName) -> Array[StringName]:
		var found: Array[StringName] = []
		for crisis: StringName in family_crises.get(family, []):
			found.append(crisis)
		return found

	func head_state(family: StringName) -> StringName:
		return heads.get(family, Politics.HEAD_PRESENT)

	func figure_state(figure: StringName) -> StringName:
		return figures.get(figure, Politics.FIGURE_PRESENT)

	func attribute(family: StringName, name: StringName) -> int:
		raw_reads.append("attribute")
		return attributes.get("%s/%s" % [family, name], 3)

	func relation(a: StringName, b: StringName) -> StringName:
		raw_reads.append("relation")
		return relations.get(Politics.pair_key(a, b), Politics.NEUTRAL)

	func reputation_value(reputation: StringName) -> int:
		raw_reads.append("reputation_value")
		return reputations.get(reputation, 0)

	func civilian_harm() -> int:
		raw_reads.append("civilian_harm")
		return harm

	## The real one returns a PoliticsState copy; nothing in these tests needs one.
	func state() -> RefCounted:
		raw_reads.append("state")
		return null

	func queued_count() -> int:
		return queued

	func apply_effects(effects: Array[PoliticalEffectData], reason: StringName) -> void:
		applied = effects
		for effect: PoliticalEffectData in effects:
			calls.append("apply %s %s %s %s" % [PoliticalEffectData.Type.find_key(effect.type), effect.family,
					effect.subject, reason])
			if effect.type == PoliticalEffectData.Type.REMOVE_FIGURE:
				figures[effect.subject] = Politics.FIGURE_VACANT
			elif effect.type == PoliticalEffectData.Type.REMOVE_HEAD:
				heads[effect.family] = Politics.HEAD_SUCCESSION
		changed.emit()

	func debug_set_attribute(family: StringName, name: StringName, value: int) -> void:
		calls.append("set %s %s %d" % [family, name, value])
		attributes["%s/%s" % [family, name]] = clampi(value, Politics.ATTRIBUTE_MIN, Politics.ATTRIBUTE_MAX)
		changed.emit()

	func debug_shift_relation(a: StringName, b: StringName, steps: int) -> void:
		calls.append("shift %s %d" % [Politics.pair_key(a, b), steps])
		var index: int = Politics.RELATIONS.find(relations.get(Politics.pair_key(a, b), Politics.NEUTRAL))
		relations[Politics.pair_key(a, b)] = Politics.RELATIONS[clampi(index - steps, 0, Politics.RELATIONS.size() - 1)]
		changed.emit()

	func debug_set_standing(family: StringName, value: StringName) -> void:
		calls.append("standing %s %s" % [family, value])
		standings[family] = value
		changed.emit()

	func debug_add_reputation(reputation: StringName, amount: int) -> void:
		calls.append("reputation %s %d" % [reputation, amount])
		reputations[reputation] = reputations.get(reputation, 0) + amount
		changed.emit()

	func debug_add_harm(event: HarmEventData) -> void:
		calls.append("harm %d %d" % [event.severity, event.intent])
		last_harm = event
		harm += maxi(1, event.severity * event.intent + event.circumstance)
		changed.emit()

	func debug_force_event(id: StringName) -> void:
		calls.append("force %s" % id)


## Politics content with one test figure and two events, made in code.
static func content(figure: StringName, events: Array[StringName]) -> PoliticsContent:
	var made := PoliticsContent.new()
	var key := KeyFigureData.new()
	key.id = figure
	key.family = Politics.DRAVEN
	made.figures.append(key)
	for id: StringName in events:
		var event := FamilyEventData.new()
		event.id = id
		made.events.append(event)
	return made
