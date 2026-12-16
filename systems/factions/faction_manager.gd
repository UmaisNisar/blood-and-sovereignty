extends Node
## The `Factions` autoload (TDD §7 row 8, §10.1; M11 plan F2, F4): owns the PoliticsState, the night's queue
## of political consequences, and the `factions` save section. The rules are the pure classes beside it
## (PoliticsDawn and the rules it runs); this node only holds state, injects dependencies and sends `changed`.
##
## Contract (lead): the API below is what the dawn, the UI and the debug menu use. Agent A implements it.
## - Political numbers never reach release UI (Q-51): screens read assessment(), intel_tier(),
##   family_name() and the report's lines. attribute(), relation(), reputation_value(), civilian_harm() and
##   debug_*() are for the debug menu, tests and the balance run.
## - Political effects are applied only at dawn (TDD §8.4.3): queue_consequence() stores the consequence id;
##   run_dawn() resolves the queue through PoliticsDawn. Debug and family events apply directly.
## - Dependencies are explicit (M11 plan F5): `content`, `headquarters` and `game_state` are set by tests;
##   left null, _ready() takes the content from PoliticsContent.PATH and the autoloads by path, once.
##
## The queue (agent A): each entry is {"consequence": StringName, "source": StringName, "night": int}, oldest
## first. It holds only bundles with political effects or harm, resolved again from the consequence registry
## at dawn (the save keeps the ids, never the effects). Saved with the state in the `factions` section
## (FactionsSection, version 6). With no content every family reads as a new game's floor and run_dawn()
## changes nothing; the missing file is reported once.
## No class_name: an autoload's script must not declare its autoload name.

signal changed

## The source of every story consequence Factions applies at dawn (an event's), and of its choice tags.
const SOURCE := Politics.TAG_SOURCE
const HEADQUARTERS_PATH := ^"/root/Headquarters"
const GAME_STATE_PATH := ^"/root/GameState"
## GameState's script, for its MAX_NIGHT only (the node itself is `game_state`; its script doesn't load this one).
const GameStateScript := preload("res://core/autoload/game_state.gd")
const MAX_NIGHT := GameStateScript.MAX_NIGHT

var content: PoliticsContent = null
## M14 §4G (F5): the town's dawn changes (CityContent.districts). Injected by tests; loaded from CityContent.PATH on
## first use otherwise (none: districts never change).
var city: CityContent = null
## The Headquarters autoload (notoriety, the Map room) unless a test sets another.
var headquarters: Node = null
## The GameState autoload (night, world view, choice tags, story consequences) unless a test sets another.
var game_state: Node = null

var _state := PoliticsState.new()
var _queue: Array[Dictionary] = []
## Events the debug menu forces at the next dawn (not saved).
var _forced_events: Array[StringName] = []
var _reported_missing: bool = false
## M14 §4G (F5): district → the DistrictChangeData id chosen at the last dawn (CityRules.choose). Saved as the section's
## optional `districts` key.
var _districts: Dictionary[StringName, StringName] = {}
## M14 QA (S3): the DawnNoticeData ids already told at a dawn (the section's optional `told` key).
var _told: Array[StringName] = []
var _city_checked: bool = false


func _ready() -> void:
	if headquarters == null:
		headquarters = get_node_or_null(HEADQUARTERS_PATH)
	if game_state == null:
		game_state = get_node_or_null(GAME_STATE_PATH)
	_content()
	_state = PoliticsState.start(content) if content != null else PoliticsState.new()


# --- Reading (UI-safe) ----------------------------------------------------------------------------------

func family_name(family: StringName) -> String:
	return _content().family_name(family) if _content() != null else String(family)


## Adrian's intelligence on `family` tonight: Politics.LIMITED, RELIABLE or EXCELLENT.
func intel_tier(family: StringName) -> StringName:
	return IntelAssessment.tier(_state, family, _night(), _map_room())


## Every family's tier, for WorldView (ConditionData.INTEL_TIER_IN).
func intel_tiers() -> Dictionary[StringName, StringName]:
	var tiers: Dictionary[StringName, StringName] = {}
	var night := _night()
	var map_room := _map_room()
	for family: StringName in Politics.FAMILIES:
		tiers[family] = IntelAssessment.tier(_state, family, night, map_room)
	return tiers


## The authored phrases Adrian has on `family` at its tier (IntelAssessment): words only, never numbers.
func assessment(family: StringName) -> PackedStringArray:
	if _content() == null:
		return PackedStringArray()
	var night := _night()
	return IntelAssessment.assess(_state, content, family, intel_tier(family), night, _dawn_input(night))


func standing(family: StringName) -> StringName:
	return _state.standing(family)


func reputation_level(reputation: StringName) -> StringName:
	return Politics.level_of(reputation_value(reputation))


func civilian_harm_band() -> StringName:
	return Politics.harm_band_of(_state.civilian_harm)


## The family's crises, in Politics.CRISES order.
func crises(family: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	var active: Dictionary = _state.family(family).get(PoliticsState.KEY_CRISES, {})
	for crisis: StringName in Politics.CRISES:
		if active.has(crisis):
			found.append(crisis)
	return found


func head_state(family: StringName) -> StringName:
	return _state.head_state(family)


func figure_state(figure: StringName) -> StringName:
	return _state.figure_state(figure)


# --- Raw values (debug menu, tests, balance run only) ---------------------------------------------------

func attribute(family: StringName, name: StringName) -> int:
	return _state.attribute(family, name)


func relation(a: StringName, b: StringName) -> StringName:
	return _state.relation(a, b)


func reputation_value(reputation: StringName) -> int:
	return int(_state.reputation.get(reputation, 0))


func civilian_harm() -> int:
	return _state.civilian_harm


## A deep copy of the state (debug menu, tests).
func state() -> PoliticsState:
	return _state.duplicate_state()


## The queue, oldest first: {"consequence", "source", "night"} each. A copy (debug menu, tests).
func queued() -> Array[Dictionary]:
	return _queue.duplicate(true)


# --- Changing -------------------------------------------------------------------------------------------

## Queues consequence `id`'s political effects and harm for the next dawn (GameState calls it for every
## consequence it applies, follow-ups included). A consequence with none queues nothing.
func queue_consequence(id: StringName, source: StringName) -> void:
	var bundle := _find_consequence(id)
	if bundle == null or (bundle.political_effects.is_empty() and bundle.harm.is_empty()):
		return
	_queue.append({"consequence": id, "source": source, "night": _night()})
	_log("queued %s from %s" % [id, source])
	changed.emit()


func queued_count() -> int:
	return _queue.size()


## M14 §4G contract (F5 implements; the map reads it): who holds `district` now, after dawn changes, or empty while
## the map's authored holder stands. Changes only at a dawn (CityRules). Never more than Adrian could know: the
## change's own conditions keep to his knowledge (the city lint), and the map still applies MapKnowledge.
func district_holder(district: StringName) -> StringName:
	var change := _change_of(district)
	return change.holder if change != null else &""


## M14 §4G contract: the line that tells how `district` has changed, in words, or empty. Changes only at a dawn.
func district_note(district: StringName) -> String:
	var change := _change_of(district)
	return change.note if change != null else ""


## district → the change id chosen at the last dawn (debug menu, tests). A copy.
func districts() -> Dictionary[StringName, StringName]:
	return _districts.duplicate()


## TDD §8.3 steps 2b–6 (the queue, attribution, the family turn, recovery, reputation and Civilian Harm),
## then the report's story consequences and choice tags through GameState. Called by the dawn only.
## M14 §4G (F5): last, the town's districts are chosen again from the state after all of that (CityRules), and the
## ones that changed are the report's `town_lines`.
## The queue is cleared before those consequences apply, so anything they queue waits for the next dawn.
## The story view (input.view, GameState's world view) is taken before the queue applies, so its intelligence
## tiers are last night's: an INTEL_TIER_IN condition on an event or rumour sees the tier from before this dawn's
## RECORD_INTEL or SET_INFORMANT (accepted in the M11 review).
func run_dawn(night: int) -> PoliticsReport:
	if _content() == null:
		_queue.clear()
		_forced_events.clear()
		return PoliticsReport.new()
	var input := _dawn_input(night)
	input.queued = _resolved_queue()
	var forced: Array[StringName] = _forced_events.duplicate()
	_queue.clear()
	_forced_events.clear()
	var report := PoliticsDawn.run(_state, content, input, forced)
	for id: StringName in report.consequences:
		if game_state != null:
			game_state.call(&"apply_consequence", id, SOURCE)
	for tag: StringName in report.tags:
		if game_state != null:
			game_state.call(&"record_choice", tag, SOURCE)
	_town_dawn(report)
	_log("dawn of night %d: %d queued, events %s, tags %s" % [night, input.queued.size(), report.fired_events,
			report.tags])
	changed.emit()
	return report


## Applies `effects` now (debug menu and tests), logged with `reason` in debug builds.
func apply_effects(effects: Array[PoliticalEffectData], reason: StringName) -> void:
	if _content() == null:
		return
	_log("effects from %s" % reason)
	PoliticalEffectApplier.apply(_state, content, effects, _night())
	changed.emit()


func debug_set_attribute(family: StringName, name: StringName, value: int) -> void:
	var effect := _effect(PoliticalEffectData.Type.CHANGE_ATTRIBUTE, family)
	effect.subject = name
	effect.amount = clampi(value, Politics.ATTRIBUTE_MIN, Politics.ATTRIBUTE_MAX) - attribute(family, name)
	if effect.amount != 0:
		apply_effects([effect], &"debug")


func debug_shift_relation(a: StringName, b: StringName, steps: int) -> void:
	var effect := _effect(PoliticalEffectData.Type.SHIFT_RELATION, a)
	effect.other = b
	effect.amount = steps
	apply_effects([effect], &"debug")


func debug_set_standing(family: StringName, value: StringName) -> void:
	var effect := _effect(PoliticalEffectData.Type.SET_STANDING, family)
	effect.value = value
	apply_effects([effect], &"debug")


func debug_add_reputation(reputation: StringName, amount: int) -> void:
	var effect := _effect(PoliticalEffectData.Type.ADD_REPUTATION, &"")
	effect.subject = reputation
	effect.amount = amount
	apply_effects([effect], &"debug")


## Adds `harm` now, as the dawn would (its tags recorded through GameState); the band moves at the next dawn.
func debug_add_harm(harm: HarmEventData) -> void:
	var tags := CivilianHarmRules.apply(_state, harm)
	_log("harm from debug: %s" % (harm.note if harm != null else "none"))
	changed.emit()
	for tag: StringName in tags:
		if game_state != null:
			game_state.call(&"record_choice", tag, SOURCE)


## Fires event `id` at the next dawn regardless of its conditions and cooldown (once).
func debug_force_event(id: StringName) -> void:
	if _content() == null or content.find_event(id) == null:
		push_error("Factions.debug_force_event(%s): not an event in the politics content." % id)
		return
	if not _forced_events.has(id):
		_forced_events.append(id)


# --- Saving ---------------------------------------------------------------------------------------------

## Back to a new game's political world, with nothing queued. GameState.reset() calls it.
func reset() -> void:
	var before := to_save_data()
	_state = PoliticsState.start(content) if _content() != null else PoliticsState.new()
	_queue.clear()
	_forced_events.clear()
	_districts.clear()
	_told.clear()
	if to_save_data() != before:
		changed.emit()


## TDD §6.3. The `factions` section (FactionsSection), with the optional `districts` key (M14 §4G) only when a district
## has changed, so a save without any is written exactly as before.
func to_save_data() -> Dictionary:
	return FactionsSection.with_told(FactionsSection.with_districts(FactionsSection.to_data(_state, _queue), _districts),
			_told)


## "" when `data` is a valid section, or why not. Changes nothing. Strict.
func validate_save_data(data: Dictionary) -> String:
	return FactionsSection.problem(data, _content(), _consequence_registry(), MAX_NIGHT)


## Resets, then loads `data` ({} is a new game's political world). A section validate_save_data() refuses is
## reported and changes nothing.
func load_save_data(data: Dictionary) -> void:
	var problem := validate_save_data(data)
	if not problem.is_empty():
		push_error("Factions.load_save_data(): %s; nothing changed." % problem)
		return
	var before := to_save_data()
	_state = FactionsSection.read_state(data, _content())
	_queue = FactionsSection.read_queue(data, _consequence_registry())
	_districts = FactionsSection.read_districts(data, _city())
	_told = FactionsSection.read_told(data)
	_forced_events.clear()
	if to_save_data() != before:
		changed.emit()


## The queue as PoliticsDawnInput.queued: each bundle's political parts, oldest first. A bundle the registry
## no longer has (content changed since it was queued) is reported and skipped.
func _resolved_queue() -> Array[Dictionary]:
	var resolved: Array[Dictionary] = []
	for entry: Dictionary in _queue:
		var bundle := _find_consequence(entry["consequence"])
		if bundle == null:
			push_error("Factions: queued consequence '%s' is not in the registry; skipped." % entry["consequence"])
			continue
		resolved.append({"source": entry["source"], "effects": bundle.political_effects, "harm": bundle.harm})
	return resolved


## What the political rules read besides the state: the night, notoriety and the Map room from the HQ, and
## GameState's world view (story conditions). Nothing queued.
func _dawn_input(night: int) -> PoliticsDawnInput:
	var input := PoliticsDawnInput.new()
	input.night = night
	input.notoriety = int(headquarters.call(&"get_notoriety")) if headquarters != null else 0
	input.map_room = _map_room()
	input.view = game_state.call(&"world_view") as WorldView if game_state != null else null
	return input


func _find_consequence(id: StringName) -> ConsequenceData:
	if game_state == null or not game_state.has_method(&"find_consequence"):
		return null
	return game_state.call(&"find_consequence", id) as ConsequenceData


func _consequence_registry() -> ConsequenceRegistry:
	if game_state == null or not game_state.has_method(&"get_consequence_registry"):
		return null
	return game_state.call(&"get_consequence_registry") as ConsequenceRegistry


func _night() -> int:
	return int(game_state.call(&"get_night")) if game_state != null else 0


## M14 §4G (F5): the districts chosen again after the rest of the dawn, and the lines for those that changed.
func _town_dawn(report: PoliticsReport) -> void:
	var city_content := _city()
	if city_content == null:
		return
	var view: WorldView = game_state.call(&"world_view") as WorldView if game_state != null else null
	var after := CityRules.choose(city_content, view, _state, _districts)
	report.town_lines = CityRules.town_lines(city_content, _districts, after)
	if after != _districts:
		_log("districts %s" % after)
	_districts = after
	# M14 QA (S3): then a line for each lead's or night event's outcome not told yet.
	for notice: DawnNoticeData in CityRules.notices(city_content, view, _told):
		report.town_lines.append(notice.text)
		_told.append(notice.id)


func _change_of(district: StringName) -> DistrictChangeData:
	var id: StringName = _districts.get(district, &"")
	var city_content := _city() if not id.is_empty() else null
	return city_content.find_change(id) if city_content != null else null


## `city`, loaded from CityContent.PATH when nothing was injected; null (reported once) without it.
func _city() -> CityContent:
	if city == null and not _city_checked:
		_city_checked = true
		city = CityContent.load_default()
		if city == null:
			push_warning("Factions: no CityContent at '%s'; districts never change." % CityContent.PATH)
	return city


func _map_room() -> bool:
	return headquarters != null and bool(headquarters.call(&"has_facility", Politics.MAP_ROOM))


func _effect(type: PoliticalEffectData.Type, family: StringName) -> PoliticalEffectData:
	var effect := PoliticalEffectData.new()
	effect.type = type
	effect.family = family
	return effect


## `content`, loaded from PoliticsContent.PATH when nothing was injected; null (reported once) without it.
func _content() -> PoliticsContent:
	if content == null and not _reported_missing:
		if ResourceLoader.exists(PoliticsContent.PATH):
			content = load(PoliticsContent.PATH) as PoliticsContent
		if content == null:
			_reported_missing = true
			push_error("Factions: no PoliticsContent at '%s'; the families stay at a new game's floor."
					% PoliticsContent.PATH)
	return content


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[factions] %s" % message)
