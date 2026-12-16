class_name FactionsSection
extends RefCounted
## Pure: the `factions` save section (M11 plan F2; TDD §6.3): its shape, the PoliticsState and the night's
## queue to and from plain dictionaries, and the strict check that is Factions' validate_save_data(). Same style
## as RosterSection. After a JSON round trip (numbers may be whole floats, ids are Strings):
##   {} — a new game's political world (what the 5 → 6 migration writes), or every key below:
##   "families": {family: {"attributes": {attribute: 0–5}, "standing", "head": {"state", "nights_left",
##       "generation"}, "crises": {crisis: nights}, "disruptions": [{"attribute", "amount", "nights_left"}],
##       "informant": bool, "double_agent": bool, "last_intel_night", "blows": [{"night", "amount"}],
##       "last_recovery_night"}}   — all four families, every attribute (Q-46: none is ever removed);
##   "relations": {Politics.pair_key: relation}   — all six pairs;
##   "figures": {figure: {"state", "nights_left", "replacement", "taken": {attribute: amount}, and optionally
##       "was_compromised": bool (written only when the state holds it; absent reads as false)}};
##   "reputation": {reputation: int ≥ 0}, "civilian_harm": int ≥ 0, "harm_band";
##   "attacks": [{"victim", "attribution", "framed", "exposure", "night"}];
##   "event_nights": {event: night}, "rumour_nights": {rumour: night};
##   "queue": [{"consequence", "source", "night"}]   — the night's political consequences, oldest first;
##   optionally (M14 §4G, F5) "districts": {district: change id}   — the town's dawn changes (CityRules), written only
##       when a district has changed, so older saves (version 7 without it) load with none.
## Families, attributes, relations, standings, crises and the rest are checked against Politics' closed lists, and
## every value's shape strictly. Figure, event and rumour ids and queued consequence ids are content, which the
## greybox will be replaced by (M11 review W3): an id the current content or consequence registry no longer has is
## not damage but stale bookkeeping, so problem() accepts it and read_state() / read_queue() drop it with a
## push_warning naming it. A figure, reputation, event or rumour the save leaves out reads as a new game's
## (content may have grown).

const FAMILIES := "families"
const RELATIONS := "relations"
const FIGURES := "figures"
const REPUTATION := "reputation"
const CIVILIAN_HARM := "civilian_harm"
const HARM_BAND := "harm_band"
const ATTACKS := "attacks"
const EVENT_NIGHTS := "event_nights"
const RUMOUR_NIGHTS := "rumour_nights"
const QUEUE := "queue"
const KEYS: Array[String] = [FAMILIES, RELATIONS, FIGURES, REPUTATION, CIVILIAN_HARM, HARM_BAND, ATTACKS,
		EVENT_NIGHTS, RUMOUR_NIGHTS, QUEUE]
## M14 §4G (F5): the section's optional key.
const DISTRICTS := "districts"
## M14 QA (S3): the dawn notices already told, ["dn_…"], written only when there are any.
const TOLD := "told"
const OPTIONAL_KEYS: Array[String] = [DISTRICTS, TOLD]

const FAMILY_KEYS: Array[String] = [PoliticsState.KEY_ATTRIBUTES, PoliticsState.KEY_STANDING,
		PoliticsState.KEY_HEAD, PoliticsState.KEY_CRISES, PoliticsState.KEY_DISRUPTIONS,
		PoliticsState.KEY_INFORMANT, PoliticsState.KEY_DOUBLE_AGENT, PoliticsState.KEY_LAST_INTEL_NIGHT,
		PoliticsState.KEY_BLOWS, PoliticsState.KEY_LAST_RECOVERY_NIGHT]
const HEAD_KEYS: Array[String] = [PoliticsState.KEY_STATE, PoliticsState.KEY_NIGHTS_LEFT,
		PoliticsState.KEY_GENERATION]
const DISRUPTION_KEYS: Array[String] = ["attribute", "amount", PoliticsState.KEY_NIGHTS_LEFT]
const BLOW_KEYS: Array[String] = ["night", "amount"]
const FIGURE_KEYS: Array[String] = [PoliticsState.KEY_STATE, PoliticsState.KEY_NIGHTS_LEFT,
		PoliticsState.KEY_REPLACEMENT, PoliticsState.KEY_TAKEN]
## A figure entry's optional key: written only when the state has it, so a load gives back the same entry.
const FIGURE_OPTIONAL_KEYS: Array[String] = [PoliticsState.KEY_WAS_COMPROMISED]
const ATTACK_KEYS: Array[String] = ["victim", "attribution", "framed", "exposure", "night"]
const QUEUE_KEYS: Array[String] = ["consequence", "source", "night"]

## The ceiling for counts that only grow (reputation, Civilian Harm, generations, exposure, a blow): far
## beyond play, low enough that a corrupt or tampered number is refused instead of loaded.
const MAX_TOTAL := 99999


## The section for `state` and `queue` (entries {"consequence", "source", "night"}), with ids as Strings.
static func to_data(state: PoliticsState, queue: Array[Dictionary]) -> Dictionary:
	var families: Dictionary = {}
	for family: StringName in state.families:
		var entry: Dictionary = state.families[family]
		var head: Dictionary = entry.get(PoliticsState.KEY_HEAD, {})
		var disruptions: Array = []
		for disruption: Dictionary in entry.get(PoliticsState.KEY_DISRUPTIONS, []):
			disruptions.append({"attribute": String(disruption.get("attribute", "")),
					"amount": int(disruption.get("amount", 0)),
					PoliticsState.KEY_NIGHTS_LEFT: int(disruption.get(PoliticsState.KEY_NIGHTS_LEFT, 0))})
		var blows: Array = []
		for blow: Dictionary in entry.get(PoliticsState.KEY_BLOWS, []):
			blows.append({"night": int(blow.get("night", 0)), "amount": int(blow.get("amount", 0))})
		families[String(family)] = {
			PoliticsState.KEY_ATTRIBUTES: _ints(entry.get(PoliticsState.KEY_ATTRIBUTES, {})),
			PoliticsState.KEY_STANDING: String(entry.get(PoliticsState.KEY_STANDING, Politics.UNAWARE)),
			PoliticsState.KEY_HEAD: {
				PoliticsState.KEY_STATE: String(head.get(PoliticsState.KEY_STATE, Politics.HEAD_PRESENT)),
				PoliticsState.KEY_NIGHTS_LEFT: int(head.get(PoliticsState.KEY_NIGHTS_LEFT, 0)),
				PoliticsState.KEY_GENERATION: int(head.get(PoliticsState.KEY_GENERATION, 0)),
			},
			PoliticsState.KEY_CRISES: _ints(entry.get(PoliticsState.KEY_CRISES, {})),
			PoliticsState.KEY_DISRUPTIONS: disruptions,
			PoliticsState.KEY_INFORMANT: bool(entry.get(PoliticsState.KEY_INFORMANT, false)),
			PoliticsState.KEY_DOUBLE_AGENT: bool(entry.get(PoliticsState.KEY_DOUBLE_AGENT, false)),
			PoliticsState.KEY_LAST_INTEL_NIGHT: int(entry.get(PoliticsState.KEY_LAST_INTEL_NIGHT, -1)),
			PoliticsState.KEY_BLOWS: blows,
			PoliticsState.KEY_LAST_RECOVERY_NIGHT: int(entry.get(PoliticsState.KEY_LAST_RECOVERY_NIGHT, 0)),
		}
	var relations: Dictionary = {}
	for pair: String in state.relations:
		relations[pair] = String(state.relations[pair])
	var figures: Dictionary = {}
	for figure: StringName in state.figures:
		var entry: Dictionary = state.figures[figure]
		var saved := {
			PoliticsState.KEY_STATE: String(entry.get(PoliticsState.KEY_STATE, Politics.FIGURE_PRESENT)),
			PoliticsState.KEY_NIGHTS_LEFT: int(entry.get(PoliticsState.KEY_NIGHTS_LEFT, 0)),
			PoliticsState.KEY_REPLACEMENT: String(entry.get(PoliticsState.KEY_REPLACEMENT, "")),
			PoliticsState.KEY_TAKEN: _ints(entry.get(PoliticsState.KEY_TAKEN, {})),
		}
		if entry.has(PoliticsState.KEY_WAS_COMPROMISED):
			saved[PoliticsState.KEY_WAS_COMPROMISED] = bool(entry[PoliticsState.KEY_WAS_COMPROMISED])
		figures[String(figure)] = saved
	var attacks: Array = []
	for attack: Dictionary in state.attacks:
		attacks.append({"victim": String(attack.get("victim", "")),
				"attribution": String(attack.get("attribution", "")), "framed": String(attack.get("framed", "")),
				"exposure": int(attack.get("exposure", 0)), "night": int(attack.get("night", 0))})
	var saved_queue: Array = []
	for entry: Dictionary in queue:
		saved_queue.append({"consequence": String(entry["consequence"]), "source": String(entry["source"]),
				"night": int(entry["night"])})
	return {
		FAMILIES: families,
		RELATIONS: relations,
		FIGURES: figures,
		REPUTATION: _ints(state.reputation),
		CIVILIAN_HARM: state.civilian_harm,
		HARM_BAND: String(state.harm_band),
		ATTACKS: attacks,
		EVENT_NIGHTS: _ints(state.event_nights),
		RUMOUR_NIGHTS: _ints(state.rumour_nights),
		QUEUE: saved_queue,
	}


## The PoliticsState a section problem() accepted describes: a new game's from `content`, with every saved
## value written over it. `{}` is exactly the new game's.
static func read_state(data: Dictionary, content: PoliticsContent) -> PoliticsState:
	var state := PoliticsState.start(content)
	if data.is_empty():
		return state
	for family: Variant in data[FAMILIES]:
		var saved: Dictionary = data[FAMILIES][family]
		var head: Dictionary = saved[PoliticsState.KEY_HEAD]
		var disruptions: Array = []
		for disruption: Dictionary in saved[PoliticsState.KEY_DISRUPTIONS]:
			disruptions.append({"attribute": StringName(disruption["attribute"]), "amount": int(disruption["amount"]),
					PoliticsState.KEY_NIGHTS_LEFT: int(disruption[PoliticsState.KEY_NIGHTS_LEFT])})
		var blows: Array = []
		for blow: Dictionary in saved[PoliticsState.KEY_BLOWS]:
			blows.append({"night": int(blow["night"]), "amount": int(blow["amount"])})
		state.families[StringName(family)] = {
			PoliticsState.KEY_ATTRIBUTES: _named_ints(saved[PoliticsState.KEY_ATTRIBUTES]),
			PoliticsState.KEY_STANDING: StringName(saved[PoliticsState.KEY_STANDING]),
			PoliticsState.KEY_HEAD: {
				PoliticsState.KEY_STATE: StringName(head[PoliticsState.KEY_STATE]),
				PoliticsState.KEY_NIGHTS_LEFT: int(head[PoliticsState.KEY_NIGHTS_LEFT]),
				PoliticsState.KEY_GENERATION: int(head[PoliticsState.KEY_GENERATION]),
			},
			PoliticsState.KEY_CRISES: _named_ints(saved[PoliticsState.KEY_CRISES]),
			PoliticsState.KEY_DISRUPTIONS: disruptions,
			PoliticsState.KEY_INFORMANT: bool(saved[PoliticsState.KEY_INFORMANT]),
			PoliticsState.KEY_DOUBLE_AGENT: bool(saved[PoliticsState.KEY_DOUBLE_AGENT]),
			PoliticsState.KEY_LAST_INTEL_NIGHT: int(saved[PoliticsState.KEY_LAST_INTEL_NIGHT]),
			PoliticsState.KEY_BLOWS: blows,
			PoliticsState.KEY_LAST_RECOVERY_NIGHT: int(saved[PoliticsState.KEY_LAST_RECOVERY_NIGHT]),
		}
	for pair: Variant in data[RELATIONS]:
		state.relations[String(pair)] = StringName(data[RELATIONS][pair])
	for figure: Variant in data[FIGURES]:
		if content == null or content.find_figure(StringName(figure)) == null:
			push_warning("FactionsSection: figure '%s' is no longer in the politics content; dropped." % figure)
			continue
		var saved: Dictionary = data[FIGURES][figure]
		var entry := {
			PoliticsState.KEY_STATE: StringName(saved[PoliticsState.KEY_STATE]),
			PoliticsState.KEY_NIGHTS_LEFT: int(saved[PoliticsState.KEY_NIGHTS_LEFT]),
			PoliticsState.KEY_REPLACEMENT: StringName(saved[PoliticsState.KEY_REPLACEMENT]),
			PoliticsState.KEY_TAKEN: _named_ints(saved[PoliticsState.KEY_TAKEN]),
		}
		if saved.has(PoliticsState.KEY_WAS_COMPROMISED):
			entry[PoliticsState.KEY_WAS_COMPROMISED] = bool(saved[PoliticsState.KEY_WAS_COMPROMISED])
		state.figures[StringName(figure)] = entry
	for reputation: Variant in data[REPUTATION]:
		state.reputation[StringName(reputation)] = int(data[REPUTATION][reputation])
	state.civilian_harm = int(data[CIVILIAN_HARM])
	state.harm_band = StringName(data[HARM_BAND])
	state.attacks.clear()
	for attack: Dictionary in data[ATTACKS]:
		state.attacks.append({"victim": StringName(attack["victim"]), "attribution": StringName(attack["attribution"]),
				"framed": StringName(attack["framed"]), "exposure": int(attack["exposure"]), "night": int(attack["night"])})
	var events := _event_ids(content)
	for event: Variant in data[EVENT_NIGHTS]:
		if events.has(StringName(event)):
			state.event_nights[StringName(event)] = int(data[EVENT_NIGHTS][event])
		else:
			push_warning("FactionsSection: event '%s' is no longer in the politics content; dropped." % event)
	var rumours := _rumour_ids(content)
	for rumour: Variant in data[RUMOUR_NIGHTS]:
		if rumours.has(StringName(rumour)):
			state.rumour_nights[StringName(rumour)] = int(data[RUMOUR_NIGHTS][rumour])
		else:
			push_warning("FactionsSection: rumour '%s' is no longer in the politics content; dropped." % rumour)
	return state


## M14 §4G (F5): `data` (a section from to_data) with `districts` added when there are any; unchanged otherwise.
static func with_districts(data: Dictionary, districts: Dictionary[StringName, StringName]) -> Dictionary:
	if districts.is_empty():
		return data
	var ids: Array[StringName] = []
	ids.assign(districts.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var saved: Dictionary = {}
	for id: StringName in ids:
		saved[String(id)] = String(districts[id])
	data[DISTRICTS] = saved
	return data


## M14 QA (S3): `data` with `told` added when any notice was told; unchanged otherwise.
static func with_told(data: Dictionary, told: Array[StringName]) -> Dictionary:
	if told.is_empty():
		return data
	var saved: Array = []
	for id: StringName in told:
		saved.append(String(id))
	data[TOLD] = saved
	return data


## The told notice ids a section problem() accepted holds (none without the key). A stale id is harmless (never told
## again, never matched) and is kept.
static func read_told(data: Dictionary) -> Array[StringName]:
	var told: Array[StringName] = []
	for id: Variant in data.get(TOLD, []):
		told.append(StringName(id))
	return told


## The districts a section problem() accepted holds (none without the key), without the changes `city` no longer has
## or that now name another district (each dropped with a push_warning: stale content, not damage).
static func read_districts(data: Dictionary, city: CityContent) -> Dictionary[StringName, StringName]:
	var districts: Dictionary[StringName, StringName] = {}
	var saved: Dictionary = data.get(DISTRICTS, {})
	for district: Variant in saved:
		var change: DistrictChangeData = city.find_change(StringName(saved[district])) if city != null else null
		if change == null or change.district != StringName(district):
			push_warning("FactionsSection: district change '%s' for '%s' is no longer in the city content; dropped."
					% [saved[district], district])
			continue
		districts[StringName(district)] = change.id
	return districts


## The queue a section problem() accepted holds, oldest first ({} holds none), without the consequences
## `registry` no longer has (each dropped with a push_warning).
static func read_queue(data: Dictionary, registry: ConsequenceRegistry) -> Array[Dictionary]:
	var queue: Array[Dictionary] = []
	for entry: Dictionary in data.get(QUEUE, []):
		if registry == null or registry.find(StringName(entry["consequence"])) == null:
			push_warning("FactionsSection: queued consequence '%s' is no longer in the registry; dropped."
					% entry["consequence"])
			continue
		queue.append({"consequence": StringName(entry["consequence"]), "source": StringName(entry["source"]),
				"night": int(entry["night"])})
	return queue


## "" when `data` is a valid section, or why not, in words. Changes nothing. Ids the content no longer has are
## accepted (see the header); `content` and `registry` are kept for callers and future checks.
static func problem(data: Dictionary, _content: PoliticsContent, _registry: ConsequenceRegistry,
		max_night: int) -> String:
	if data.is_empty():
		return ""
	var keys := _keys_problem(data, KEYS, "", OPTIONAL_KEYS)
	if not keys.is_empty():
		return keys
	if data.has(DISTRICTS):
		var districts := _districts_problem(data[DISTRICTS])
		if not districts.is_empty():
			return districts
	if data.has(TOLD):
		if not data[TOLD] is Array:
			return "told is not a list"
		for id: Variant in data[TOLD]:
			if not id is String or (id as String).is_empty():
				return "told has an id that is not a non-empty string"
	for check: String in [_families_problem(data[FAMILIES], max_night), _relations_problem(data[RELATIONS]),
			_figures_problem(data[FIGURES], max_night), _reputation_problem(data[REPUTATION]),
			_attacks_problem(data[ATTACKS], max_night),
			_nights_problem(data[EVENT_NIGHTS], "event_nights", max_night),
			_nights_problem(data[RUMOUR_NIGHTS], "rumour_nights", max_night),
			_queue_problem(data[QUEUE], max_night)]:
		if not check.is_empty():
			return check
	if not SaveEnvelope.is_whole_number(data[CIVILIAN_HARM], 0, MAX_TOTAL):
		return "civilian_harm is not a whole number from 0 to %d" % MAX_TOTAL
	if not _is_one_of(data[HARM_BAND], Politics.HARM_BANDS):
		return "harm_band is not one of %s" % [Politics.HARM_BANDS]
	return ""


static func _families_problem(families: Variant, max_night: int) -> String:
	if not families is Dictionary:
		return "families is not a dictionary"
	var problem := _ids_problem(families, Politics.FAMILIES, "families", true)
	if not problem.is_empty():
		return problem
	for family: Variant in families:
		var entry := _family_problem(families[family], max_night)
		if not entry.is_empty():
			return "family '%s': %s" % [family, entry]
	return ""


static func _family_problem(entry: Variant, max_night: int) -> String:
	if not entry is Dictionary:
		return "not a dictionary"
	var family: Dictionary = entry
	var problem := _keys_problem(family, FAMILY_KEYS, "")
	if not problem.is_empty():
		return problem
	var attributes: Variant = family[PoliticsState.KEY_ATTRIBUTES]
	if not attributes is Dictionary:
		return "attributes is not a dictionary"
	problem = _ids_problem(attributes, Politics.ATTRIBUTES, "attributes", true)
	if not problem.is_empty():
		return problem
	for attribute: Variant in attributes:
		if not SaveEnvelope.is_whole_number(attributes[attribute], Politics.ATTRIBUTE_MIN, Politics.ATTRIBUTE_MAX):
			return "attribute '%s' is not a whole number from %d to %d" % [attribute, Politics.ATTRIBUTE_MIN,
					Politics.ATTRIBUTE_MAX]
	if not _is_one_of(family[PoliticsState.KEY_STANDING], Politics.STANDINGS):
		return "standing is not one of %s" % [Politics.STANDINGS]
	var head: Variant = family[PoliticsState.KEY_HEAD]
	if not head is Dictionary:
		return "head is not a dictionary"
	problem = _keys_problem(head, HEAD_KEYS, "head ")
	if not problem.is_empty():
		return problem
	if not _is_one_of(head[PoliticsState.KEY_STATE], Politics.HEAD_STATES):
		return "the head's state is not one of %s" % [Politics.HEAD_STATES]
	if not SaveEnvelope.is_whole_number(head[PoliticsState.KEY_NIGHTS_LEFT], 0, max_night) \
			or not SaveEnvelope.is_whole_number(head[PoliticsState.KEY_GENERATION], 0, MAX_TOTAL):
		return "the head's nights_left or generation is not a whole number in range"
	var crises: Variant = family[PoliticsState.KEY_CRISES]
	if not crises is Dictionary:
		return "crises is not a dictionary"
	problem = _ids_problem(crises, Politics.CRISES, "crises", false)
	if not problem.is_empty():
		return problem
	for crisis: Variant in crises:
		if not SaveEnvelope.is_whole_number(crises[crisis], 0, max_night):
			return "crisis '%s' is not a whole number of nights from 0 to %d" % [crisis, max_night]
	problem = _list_problem(family[PoliticsState.KEY_DISRUPTIONS], "disruptions", DISRUPTION_KEYS,
			_disruption_problem.bind(max_night))
	if not problem.is_empty():
		return problem
	problem = _list_problem(family[PoliticsState.KEY_BLOWS], "blows", BLOW_KEYS, _blow_problem.bind(max_night))
	if not problem.is_empty():
		return problem
	for key: String in [PoliticsState.KEY_INFORMANT, PoliticsState.KEY_DOUBLE_AGENT]:
		if not family[key] is bool:
			return "%s is not true or false" % key
	for key: String in [PoliticsState.KEY_LAST_INTEL_NIGHT, PoliticsState.KEY_LAST_RECOVERY_NIGHT]:
		if not SaveEnvelope.is_whole_number(family[key], -1, max_night):
			return "%s is not a whole number from -1 to %d" % [key, max_night]
	return ""


static func _disruption_problem(entry: Dictionary, max_night: int) -> String:
	if not _is_one_of(entry["attribute"], Politics.ATTRIBUTES):
		return "its attribute is not one of %s" % [Politics.ATTRIBUTES]
	if not SaveEnvelope.is_whole_number(entry["amount"], 1, Politics.ATTRIBUTE_MAX):
		return "its amount is not a whole number from 1 to %d" % Politics.ATTRIBUTE_MAX
	if not SaveEnvelope.is_whole_number(entry[PoliticsState.KEY_NIGHTS_LEFT], 0, max_night):
		return "its nights_left is not a whole number from 0 to %d" % max_night
	return ""


static func _blow_problem(entry: Dictionary, max_night: int) -> String:
	if not SaveEnvelope.is_whole_number(entry["night"], 0, max_night) \
			or not SaveEnvelope.is_whole_number(entry["amount"], 0, MAX_TOTAL):
		return "its night or amount is not a whole number in range"
	return ""


static func _relations_problem(relations: Variant) -> String:
	if not relations is Dictionary:
		return "relations is not a dictionary"
	var pairs: Array[StringName] = []
	for a: int in Politics.FAMILIES.size():
		for b: int in range(a + 1, Politics.FAMILIES.size()):
			pairs.append(StringName(Politics.pair_key(Politics.FAMILIES[a], Politics.FAMILIES[b])))
	var problem := _ids_problem(relations, pairs, "relations", true)
	if not problem.is_empty():
		return problem
	for pair: Variant in relations:
		if not _is_one_of(relations[pair], Politics.RELATIONS):
			return "relation '%s' is not one of %s" % [pair, Politics.RELATIONS]
	return ""


static func _figures_problem(figures: Variant, max_night: int) -> String:
	if not figures is Dictionary:
		return "figures is not a dictionary"
	for figure: Variant in figures:
		if not figure is String or (figure as String).is_empty():
			return "a figure's id is not a non-empty string"
		var entry: Variant = figures[figure]
		if not entry is Dictionary:
			return "figure '%s' is not a dictionary" % figure
		var problem := _keys_problem(entry, FIGURE_KEYS, "", FIGURE_OPTIONAL_KEYS)
		var was_compromised: Variant = (entry as Dictionary).get(PoliticsState.KEY_WAS_COMPROMISED, false)
		if problem.is_empty() and not was_compromised is bool:
			problem = "was_compromised is not true or false"
		if problem.is_empty() and not _is_one_of(entry[PoliticsState.KEY_STATE], Politics.FIGURE_STATES):
			problem = "state is not one of %s" % [Politics.FIGURE_STATES]
		if problem.is_empty() and not SaveEnvelope.is_whole_number(entry[PoliticsState.KEY_NIGHTS_LEFT], 0, max_night):
			problem = "nights_left is not a whole number from 0 to %d" % max_night
		if problem.is_empty() and not (entry[PoliticsState.KEY_REPLACEMENT] is String
				and (String(entry[PoliticsState.KEY_REPLACEMENT]).is_empty()
				or _is_one_of(entry[PoliticsState.KEY_REPLACEMENT], Politics.REPLACEMENTS))):
			problem = "replacement is not \"\" or one of %s" % [Politics.REPLACEMENTS]
		if problem.is_empty():
			problem = _amounts_problem(entry[PoliticsState.KEY_TAKEN], "taken")
		if not problem.is_empty():
			return "figure '%s': %s" % [figure, problem]
	return ""


## {attribute: 0 … ATTRIBUTE_MAX}, any subset of the attributes.
static func _amounts_problem(amounts: Variant, what: String) -> String:
	if not amounts is Dictionary:
		return "%s is not a dictionary" % what
	var problem := _ids_problem(amounts, Politics.ATTRIBUTES, what, false)
	if not problem.is_empty():
		return problem
	for attribute: Variant in amounts:
		if not SaveEnvelope.is_whole_number(amounts[attribute], 0, Politics.ATTRIBUTE_MAX):
			return "%s '%s' is not a whole number from 0 to %d" % [what, attribute, Politics.ATTRIBUTE_MAX]
	return ""


static func _reputation_problem(reputation: Variant) -> String:
	if not reputation is Dictionary:
		return "reputation is not a dictionary"
	var problem := _ids_problem(reputation, Politics.REPUTATIONS, "reputation", false)
	if not problem.is_empty():
		return problem
	for name: Variant in reputation:
		if not SaveEnvelope.is_whole_number(reputation[name], 0, MAX_TOTAL):
			return "reputation '%s' is not a whole number from 0 to %d" % [name, MAX_TOTAL]
	return ""


static func _attacks_problem(attacks: Variant, max_night: int) -> String:
	return _list_problem(attacks, "attacks", ATTACK_KEYS, _attack_problem.bind(max_night))


static func _attack_problem(entry: Dictionary, max_night: int) -> String:
	if not _is_one_of(entry["victim"], Politics.FAMILIES):
		return "its victim is not a family"
	if not _is_one_of(entry["attribution"], Politics.ATTRIBUTIONS):
		return "its attribution is not one of %s" % [Politics.ATTRIBUTIONS]
	if not (entry["framed"] is String and (String(entry["framed"]).is_empty()
			or _is_one_of(entry["framed"], Politics.FAMILIES))):
		return "its framed family is not \"\" or a family"
	if not SaveEnvelope.is_whole_number(entry["exposure"], 0, MAX_TOTAL):
		return "its exposure is not a whole number from 0 to %d" % MAX_TOTAL
	if not SaveEnvelope.is_whole_number(entry["night"], 0, max_night):
		return "its night is not a whole number from 0 to %d" % max_night
	return ""


## {id: night}, every id a non-empty String.
static func _nights_problem(nights: Variant, what: String, max_night: int) -> String:
	if not nights is Dictionary:
		return "%s is not a dictionary" % what
	for id: Variant in nights:
		if not id is String or (id as String).is_empty():
			return "%s has an id that is not a non-empty string" % what
		if not SaveEnvelope.is_whole_number(nights[id], 0, max_night):
			return "%s '%s' is not a whole number from 0 to %d" % [what, id, max_night]
	return ""


static func _districts_problem(districts: Variant) -> String:
	if not districts is Dictionary:
		return "districts is not a dictionary"
	for id: Variant in districts:
		if not id is String or (id as String).is_empty():
			return "districts has an id that is not a non-empty string"
		if not districts[id] is String or (districts[id] as String).is_empty():
			return "districts '%s' is not a non-empty change id" % id
	return ""


static func _queue_problem(queue: Variant, max_night: int) -> String:
	return _list_problem(queue, "queue", QUEUE_KEYS, _queued_problem.bind(max_night))


static func _queued_problem(entry: Dictionary, max_night: int) -> String:
	var id: Variant = entry["consequence"]
	if not id is String or (id as String).is_empty():
		return "its consequence is not a non-empty string"
	if not entry["source"] is String:
		return "its source is not a string"
	if not SaveEnvelope.is_whole_number(entry["night"], 0, max_night):
		return "its night is not a whole number from 0 to %d" % max_night
	return ""


## A list of dictionaries with exactly `keys`, each accepted by `check` (entry → "" or why not).
static func _list_problem(list: Variant, what: String, keys: Array[String], check: Callable) -> String:
	if not list is Array:
		return "%s is not a list" % what
	var index := 0
	for entry: Variant in list:
		var problem := "not a dictionary" if not entry is Dictionary else _keys_problem(entry, keys, "")
		if problem.is_empty():
			problem = check.call(entry)
		if not problem.is_empty():
			return "%s entry %d: %s" % [what, index, problem]
		index += 1
	return ""


## Every key of `data` is a String in `keys` or `optional`, and every one of `keys` is there.
static func _keys_problem(data: Dictionary, keys: Array[String], prefix: String,
		optional: Array[String] = []) -> String:
	for key: Variant in data:
		if not key is String or not (keys.has(key) or optional.has(key)):
			return "unknown %skey '%s'" % [prefix, str(key)]
	for key: String in keys:
		if not data.has(key):
			return "no %s'%s'" % [prefix, key]
	return ""


## Every key of `data` is a String naming one of `allowed`; with `all`, every one of them is there.
static func _ids_problem(data: Dictionary, allowed: Array[StringName], what: String, all: bool) -> String:
	for key: Variant in data:
		if not key is String or not allowed.has(StringName(key)):
			return "%s has an unknown key '%s'" % [what, str(key)]
	if all:
		for id: StringName in allowed:
			if not data.has(String(id)):
				return "%s has no '%s'" % [what, id]
	return ""


static func _is_one_of(value: Variant, allowed: Array[StringName]) -> bool:
	return value is String and allowed.has(StringName(value))


static func _event_ids(content: PoliticsContent) -> Array[StringName]:
	var ids: Array[StringName] = []
	if content != null:
		for event: FamilyEventData in content.events:
			if event != null:
				ids.append(event.id)
	return ids


static func _rumour_ids(content: PoliticsContent) -> Array[StringName]:
	var ids: Array[StringName] = []
	if content != null:
		for rumour: RumourData in content.rumours:
			if rumour != null:
				ids.append(rumour.id)
	return ids


## {id: int} with String keys, for the save.
static func _ints(values: Dictionary) -> Dictionary:
	var saved: Dictionary = {}
	for key: Variant in values:
		saved[String(key)] = int(values[key])
	return saved


## {StringName: int} from a checked section's {String: number}, untyped like PoliticsState's own entries.
static func _named_ints(values: Dictionary) -> Dictionary:
	var loaded: Dictionary = {}
	for key: Variant in values:
		loaded[StringName(key)] = int(values[key])
	return loaded
