class_name PoliticsState
extends RefCounted
## The political world as plain values (TDD §10.1; M11 plan F2): what the pure rules read and change, what
## the `factions` save section holds. No node, no signal, no randomness. Tests build one with start().
##
## Contract (lead). Shapes, all keyed by plain ids:
## - families: family id → {
##     "attributes": {attribute: 0–5}, "standing": Politics.STANDINGS,
##     "head": {"state": Politics.HEAD_STATES, "nights_left": int, "generation": int},
##     "crises": {crisis: nights_left (0 = until cleared)}  (a civil war the rules place carries the
##       succession's nights_left, so it ends with the succession; agent B, no extra key),
##     "disruptions": [{"attribute", "amount", "nights_left"}]   (DISRUPT_ATTRIBUTE, oldest first),
##     "informant": bool, "double_agent": bool, "last_intel_night": int (-1 = never),
##     "blows": [{"night", "amount"}]   (attribute losses, for paralysis; only the window is kept),
##     "last_recovery_night": int }
## - relations: Politics.pair_key → Politics.RELATIONS (all six pairs).
## - figures: figure id → {"state": Politics.FIGURE_STATES, "nights_left": int (vacancy), "replacement":
##     Politics.REPLACEMENTS or "", "taken": {attribute: amount} (what the killing took, for the refill),
##     and while vacant optionally "was_compromised": bool (agent B: the refill is then politically vulnerable)}
## - reputation: Politics.REPUTATIONS → int ≥ 0.
## - civilian_harm: int ≥ 0, only rises. harm_band: the band at the last dawn (a rise is reported once).
## - attacks: [{"victim", "attribution", "framed", "exposure", "night"}] waiting to be investigated (exposure: more
##     is easier to trace, Attribution.traced()).
## - event_nights: event id → the night it last fired. rumour_nights: rumour id → the night it last showed.

const KEY_ATTRIBUTES := "attributes"
const KEY_STANDING := "standing"
const KEY_HEAD := "head"
const KEY_STATE := "state"
const KEY_NIGHTS_LEFT := "nights_left"
const KEY_GENERATION := "generation"
const KEY_CRISES := "crises"
const KEY_DISRUPTIONS := "disruptions"
const KEY_INFORMANT := "informant"
const KEY_DOUBLE_AGENT := "double_agent"
const KEY_LAST_INTEL_NIGHT := "last_intel_night"
const KEY_BLOWS := "blows"
const KEY_LAST_RECOVERY_NIGHT := "last_recovery_night"
const KEY_REPLACEMENT := "replacement"
const KEY_TAKEN := "taken"

## Set on a key figure while its post is vacant: it was compromised when it was killed, so its refill is
## politically vulnerable (M11 plan F8). Absent means false (agent B; older entries simply lack it).
const KEY_WAS_COMPROMISED := "was_compromised"
## The first night: a new game's slow-recovery clock starts here.
const START_NIGHT := 0
const START_GENERATION := 1

var families: Dictionary[StringName, Dictionary] = {}
var relations: Dictionary[String, StringName] = {}
var figures: Dictionary[StringName, Dictionary] = {}
var reputation: Dictionary[StringName, int] = {}
var civilian_harm: int = 0
var harm_band: StringName = Politics.HARM_NONE
var attacks: Array[Dictionary] = []
var event_nights: Dictionary[StringName, int] = {}
var rumour_nights: Dictionary[StringName, int] = {}


## A new game's political world from `content`: the starting attributes and relations, every standing
## unaware, every head present, every figure present, no reputation, no harm. The crises that follow from
## the starting values alone (fragmented, isolated) are placed at once and silently, so the first dawn
## reports only what changed. All four families are always present (Q-46): a family or value the content
## lacks is reported and starts at the floor (attributes 0, relations neutral).
static func start(content: PoliticsContent) -> PoliticsState:
	var state := PoliticsState.new()
	if content == null:
		push_error("PoliticsState.start(): no content; every family starts empty.")
	for id: StringName in Politics.FAMILIES:
		state.families[id] = _start_family(content, id)
	for i: int in Politics.FAMILIES.size():
		for j: int in range(i + 1, Politics.FAMILIES.size()):
			var key := Politics.pair_key(Politics.FAMILIES[i], Politics.FAMILIES[j])
			var value: StringName = content.start_relations.get(key, &"") if content != null else &""
			if not Politics.RELATIONS.has(value):
				push_error("PoliticsState.start(): no valid starting relation for %s; it starts neutral." % key)
				value = Politics.NEUTRAL
			state.relations[key] = value
	if content != null:
		for figure: KeyFigureData in content.figures:
			if figure != null:
				state.figures[figure.id] = new_figure_entry()
	for id: StringName in Politics.REPUTATIONS:
		state.reputation[id] = 0
	Crises.update_thresholds(state)
	return state


## A present figure with no history: what start() and a filled post begin from.
static func new_figure_entry() -> Dictionary:
	return {KEY_STATE: Politics.FIGURE_PRESENT, KEY_NIGHTS_LEFT: 0, KEY_REPLACEMENT: &"", KEY_TAKEN: {}}


## A deep copy, so a rule can work on it and a test can compare before and after.
func duplicate_state() -> PoliticsState:
	var copy := PoliticsState.new()
	copy.families = families.duplicate(true)
	copy.relations = relations.duplicate(true)
	copy.figures = figures.duplicate(true)
	copy.reputation = reputation.duplicate(true)
	copy.civilian_harm = civilian_harm
	copy.harm_band = harm_band
	copy.attacks = attacks.duplicate(true)
	copy.event_nights = event_nights.duplicate(true)
	copy.rumour_nights = rumour_nights.duplicate(true)
	return copy


## Every field as one plain dictionary (tests compare two states with it).
func snapshot() -> Dictionary:
	return {"families": families, "relations": relations, "figures": figures, "reputation": reputation,
			"civilian_harm": civilian_harm, "harm_band": harm_band, "attacks": attacks,
			"event_nights": event_nights, "rumour_nights": rumour_nights}


# --- Helpers the rules share (reading never adds a family; crises_of() adds an empty crises entry) ----

## The family's entry, or an empty dictionary (never stored) when there is none.
func family(id: StringName) -> Dictionary:
	return families.get(id, {})


func attribute(id: StringName, name: StringName) -> int:
	var values: Dictionary = family(id).get(KEY_ATTRIBUTES, {})
	return int(values.get(name, 0))


## Sets an attribute clamped to 0–5; returns the change actually made.
func set_attribute(id: StringName, name: StringName, value: int) -> int:
	if not families.has(id):
		return 0
	if not families[id].has(KEY_ATTRIBUTES):
		families[id][KEY_ATTRIBUTES] = {}
	var values: Dictionary = families[id][KEY_ATTRIBUTES]
	var old := int(values.get(name, 0))
	values[name] = clampi(value, Politics.ATTRIBUTE_MIN, Politics.ATTRIBUTE_MAX)
	return int(values[name]) - old


func standing(id: StringName) -> StringName:
	return StringName(family(id).get(KEY_STANDING, Politics.UNAWARE))


func relation(a: StringName, b: StringName) -> StringName:
	return relations.get(Politics.pair_key(a, b), Politics.NEUTRAL)


## crisis → nights left (0 = until cleared). The live dictionary of a present family.
func crises_of(id: StringName) -> Dictionary:
	if not families.has(id):
		return {}
	if not families[id].has(KEY_CRISES):
		families[id][KEY_CRISES] = {}
	return families[id][KEY_CRISES]


func has_crisis(id: StringName, crisis: StringName) -> bool:
	return crises_of(id).has(crisis)


func head_state(id: StringName) -> StringName:
	var head: Dictionary = family(id).get(KEY_HEAD, {})
	return StringName(head.get(KEY_STATE, Politics.HEAD_PRESENT))


func figure_state(id: StringName) -> StringName:
	var entry: Dictionary = figures.get(id, {})
	return StringName(entry.get(KEY_STATE, Politics.FIGURE_PRESENT))


static func _start_family(content: PoliticsContent, id: StringName) -> Dictionary:
	var data: FamilyData = content.find_family(id) if content != null else null
	if data == null and content != null:
		push_error("PoliticsState.start(): the content has no %s; its attributes start at 0." % id)
	var attributes: Dictionary = {}
	for name: StringName in Politics.ATTRIBUTES:
		var value: int = Politics.ATTRIBUTE_MIN
		if data != null and data.start_attributes.has(name):
			value = clampi(data.start_attributes[name], Politics.ATTRIBUTE_MIN, Politics.ATTRIBUTE_MAX)
		elif data != null:
			push_error("PoliticsState.start(): %s has no starting %s; it starts at 0." % [id, name])
		attributes[name] = value
	return {
		KEY_ATTRIBUTES: attributes, KEY_STANDING: Politics.UNAWARE,
		KEY_HEAD: {KEY_STATE: Politics.HEAD_PRESENT, KEY_NIGHTS_LEFT: 0, KEY_GENERATION: START_GENERATION},
		KEY_CRISES: {}, KEY_DISRUPTIONS: [], KEY_INFORMANT: false, KEY_DOUBLE_AGENT: false,
		KEY_LAST_INTEL_NIGHT: -1, KEY_BLOWS: [], KEY_LAST_RECOVERY_NIGHT: START_NIGHT,
	}
