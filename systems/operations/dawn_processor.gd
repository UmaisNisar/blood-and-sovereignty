class_name DawnProcessor
extends RefCounted
## Dawn's work (TDD §8.3; M9 plan D12; M11 plan F4), taken out of NightCycle.run_dawn with every manager it
## uses passed in (plan F5): the HQ, the Roster, Factions, GameState, the operation registry and the autosave.
## NightCycle keeps the phase, the clock, the plan and the records, and calls this in two parts around its own
## night advance:
##
## resolve():  1. the assignment and 2. the playable operation, both read from one WorldView taken before
##             anything is applied (DawnResolution); then each outcome in that order: its HQ changes, then its
##             consequence through GameState (which queues the bundle's political parts with Factions);
##             2b–6. Factions.run_dawn: the queue (effects, then harm, oldest first), attribution, the family
##             turn, recovery and crises, reputation and the Civilian Harm band, rumours; then the fired events'
##             story consequences and the choice tags through GameState, so a harm band rise reaches recruit
##             loyalty (M10's rule table) before 6b. the Roster's dawn (transitions, then betrayal); since M14
##             §4G the districts' dawn changes come last in run_dawn, and 6a. the informants run between (F5).
## autosave(): after NightCycle has advanced the night, begun dusk and cleared the plan.
##
## Without Factions (some unit tests) step 2b–6 is skipped and the report has no political lines.

const HeadquartersScript := preload("res://systems/headquarters/headquarters.gd")
const RosterScript := preload("res://systems/roster/roster_manager.gd")
const GameStateScript := preload("res://core/autoload/game_state.gd")
const FactionsScript := preload("res://systems/factions/faction_manager.gd")
## The keys of one operation's record (NightCycle's KEY_RESULT and KEY_NIGHT; NightCycle is not preloaded: it
## preloads this).
const KEY_RESULT := "result"
const KEY_NIGHT := "night"

var headquarters: HeadquartersScript = null
var roster: RosterScript = null
var factions: FactionsScript = null
var game_state: GameStateScript = null
var registry: OperationRegistry = null
## `func(location_id: StringName, spawn_id: StringName) -> Error`.
var autosave_call: Callable = Callable()


func _init(hq: HeadquartersScript, people: RosterScript, politics: FactionsScript, state: GameStateScript,
		operations: OperationRegistry, save: Callable) -> void:
	headquarters = hq
	roster = people
	factions = politics
	game_state = state
	registry = operations
	autosave_call = save


## Who takes an assignment planned for `planned` (&"" is "your contacts") now (DawnResolution.assignee): the
## dawn and the board's expectation use the same answer.
static func assignee_for(people: RosterScript, planned: StringName, contacts_rating: int) -> DawnResolution.Assignee:
	var recruit: RecruitData = people.find_recruit(planned) if not planned.is_empty() else null
	return DawnResolution.assignee(planned, recruit, people.get_state(planned), people.loyalty_band(planned),
			contacts_rating)


## Steps 1–6b for tonight's plan into `report` (whose `night` is set). Each resolved operation's result is
## written into `records` (operation id → {"result", "night"}) as it is applied, as NightCycle always did.
func resolve(report: DawnReport, operation_id: StringName, assignment_id: StringName, planned_assignee: StringName,
		contacts_rating: int, records: Dictionary[StringName, Dictionary]) -> void:
	var chosen := assignee_for(roster, planned_assignee, contacts_rating)
	report.assignee = chosen.id
	if not chosen.id.is_empty():
		report.assignee_name = roster.display_name(chosen.id)
	if chosen.fell_back and not assignment_id.is_empty():
		report.roster_lines.append(DawnResolution.fallback_line(roster.display_name(planned_assignee)))
	var entries := DawnResolution.resolve(operation_id, assignment_id, registry, game_state.world_view(),
			headquarters.intel_bonus(), chosen.rating, chosen.band)
	for entry: DawnResolution.Entry in entries:
		_apply_outcome(report, entry)
		records[entry.operation.id] = {KEY_RESULT: entry.result, KEY_NIGHT: report.night}
		report.entries.append({"operation": entry.operation.id, "title": entry.operation.title,
				"result": entry.result, "text": entry.outcome.report_text if entry.outcome != null else ""})
		_log("dawn of night %d: %s %s" % [report.night, entry.operation.id, entry.result])
	if factions != null:
		var politics := factions.run_dawn(report.night)
		report.political_lines = politics.all_lines()
		report.politics = politics
		report.town_lines = politics.town_lines
	_informants(report)
	report.roster_lines.append_array(roster.run_dawn())


## The dawn autosave at the checkpoint: its result, or FAILED when the callable gave back no error code.
func autosave(location_id: StringName, spawn_id: StringName) -> Error:
	var result: Variant = autosave_call.call(location_id, spawn_id) if autosave_call.is_valid() else FAILED
	return result if result is int else FAILED


## M14 §4G (F5), step 6a: the informants (Roster.run_informant_dawn) after the political dawn, so a danger reads the
## state this dawn left (a trace, a vacancy). Each family they listened on gets an intelligence operation recorded now
## (RECORD_INTEL: reliable from tonight for Politics.INTEL_RECENT_NIGHTS), then their reports' story consequences.
func _informants(report: DawnReport) -> void:
	var safe: Array[StringName] = []
	if headquarters.has_method(&"safehouse_districts"):
		safe.assign(headquarters.call(&"safehouse_districts"))
	var heard := roster.run_informant_dawn(report.night, factions.state() if factions != null else null, safe)
	report.informant_lines = heard.lines
	report.informant_warnings = heard.warnings
	if factions != null:
		for family: StringName in heard.intel:
			var intel := PoliticalEffectData.new()
			intel.type = PoliticalEffectData.Type.RECORD_INTEL
			intel.family = family
			factions.apply_effects([intel], &"informant")
	for id: StringName in heard.consequences:
		game_state.apply_consequence(id, &"informant")


## One outcome: its HQ changes, then its consequence (queued politically by GameState).
func _apply_outcome(report: DawnReport, entry: DawnResolution.Entry) -> void:
	var outcome := entry.outcome
	if outcome == null:
		return
	report.money_change += headquarters.change_money(outcome.money) if outcome.money != 0 else 0
	report.blood_reserve_change += headquarters.change_blood_reserve(outcome.blood_reserve) \
			if outcome.blood_reserve != 0 else 0
	report.notoriety_change += headquarters.change_notoriety(outcome.notoriety) if outcome.notoriety != 0 else 0
	if not outcome.consequence.is_empty():
		game_state.apply_consequence(outcome.consequence, entry.operation.id)


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[night] %s" % message)
