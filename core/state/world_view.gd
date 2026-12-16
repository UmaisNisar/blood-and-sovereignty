class_name WorldView
extends RefCounted
## A read-only snapshot of what conditions read (TDD §8.4.3). Built from GameState, the quest book and a
## StoryContext (M11 plan F5: the Roster and Factions); tests build one directly with `of()`. It holds its own
## copies, so it never changes after it is built.
##
## The Roster (M10 plan E11): from_state() copies each registered recruit's state and loyalty band, read
## through the context's roster's own get_state() and loyalty_band(), so the view agrees with it exactly. With
## no roster in the context (or no context), every recruit reads as unknown. A recruit never met (unknown) has
## no band, so a LOYALTY_BAND_IN on them is never met (negated, always met). Only the state and the band are
## copied: conditions never read loyalty as a number (Q-17).
##
## Factions (M11): from_state() copies Adrian's intelligence tier on each family (Factions.intel_tiers()). A
## family with no entry, or no factions in the context, reads as Politics.LIMITED. Only the tier is copied:
## dialogue and conditions read no other political state (Q-51, M11 plan F3).

## The keys of one quest's entry in `of()`'s `quests` argument.
const QUEST_STATUS := &"status"
const QUEST_APPROACH := &"approach"
const QUEST_OUTCOME := &"outcome"
## The keys of one recruit's entry in `of()`'s `recruits` argument (M10).
const RECRUIT_STATE := &"state"
const RECRUIT_BAND := &"band"
## Where the Roster autoload lives (M10). Looked up by path (PresenceCondition): it has no class_name, and its
## script reads story state, so a preload would make the two load each other.
const ROSTER_PATH := ^"/root/Roster"

var _flags: Dictionary[StringName, bool] = {}
var _attitudes: Dictionary[StringName, StringName] = {}
var _choice_tags: Dictionary[StringName, bool] = {}
var _items: Dictionary[StringName, bool] = {}
## Quest id -> {QUEST_STATUS, QUEST_APPROACH, QUEST_OUTCOME: StringName}, for quests that aren't inactive.
var _quests: Dictionary[StringName, Dictionary] = {}
## Recruit id -> {RECRUIT_STATE, RECRUIT_BAND: StringName}, for the recruits the roster knows of (M10).
var _recruits: Dictionary[StringName, Dictionary] = {}
## Family id -> Politics.TIERS (M11). A family with no entry reads as limited.
var _intel: Dictionary[StringName, StringName] = {}


## A view of `state` and, when given, `quests` (copies: later changes to either don't show through). With
## no quest book every quest reads as inactive, with no approach or outcome. `context` holds the roster and
## the factions (StoryContext); with none, every recruit is unknown and every family's intelligence limited.
static func from_state(state: StoryState, quests: QuestBook = null, context: StoryContext = null) -> WorldView:
	var view := WorldView.new()
	if state == null:
		push_error("WorldView.from_state(): no state; the view is empty.")
		return view
	for id: StringName in state.flag_ids():
		view._flags[id] = true
	view._attitudes = state.attitudes()
	for entry: Dictionary in state.choices():
		view._choice_tags[entry["tag"]] = true
	for id: StringName in state.item_ids():
		view._items[id] = true
	if quests != null:
		for id: StringName in quests.quest_ids():
			view._quests[id] = {QUEST_STATUS: quests.status(id), QUEST_APPROACH: quests.approach(id),
					QUEST_OUTCOME: quests.outcome(id)}
	if context != null:
		view._copy_roster(context.roster)
		view._intel = context.intel_tiers()
	return view


## A view for tests: these flags, these attitudes (character id -> Attitude) and these choice tags; then,
## optionally, these held items, these quests (quest id -> {"status", "approach", "outcome"}, each
## optional: a missing status reads as inactive, a missing approach or outcome as none) and these recruits
## (recruit id -> {"state", "band"}, each optional: a missing state reads as unknown, a missing band as none;
## an unknown recruit has no band whatever the entry says) and these intelligence tiers (family id ->
## Politics.TIERS; a family left out reads as limited) (M11).
static func of(flags: Array[StringName], attitudes: Dictionary[StringName, StringName],
		choice_tags: Array[StringName], items: Array[StringName] = [], quests: Dictionary = {},
		recruits: Dictionary = {}, intel: Dictionary = {}) -> WorldView:
	var view := WorldView.new()
	for id: StringName in flags:
		view._flags[id] = true
	view._attitudes = attitudes.duplicate()
	for tag: StringName in choice_tags:
		view._choice_tags[tag] = true
	for id: StringName in items:
		view._items[id] = true
	for id: Variant in quests:
		var entry: Dictionary = {}
		if quests[id] is Dictionary:
			entry = quests[id]
		view._quests[StringName(id)] = {
			QUEST_STATUS: StringName(entry.get(QUEST_STATUS, QuestStatus.INACTIVE)),
			QUEST_APPROACH: StringName(entry.get(QUEST_APPROACH, &"")),
			QUEST_OUTCOME: StringName(entry.get(QUEST_OUTCOME, &"")),
		}
	for id: Variant in recruits:
		var entry: Dictionary = {}
		if recruits[id] is Dictionary:
			entry = recruits[id]
		view._recruits[StringName(id)] = {
			RECRUIT_STATE: StringName(entry.get(RECRUIT_STATE, RecruitState.UNKNOWN)),
			RECRUIT_BAND: StringName(entry.get(RECRUIT_BAND, &"")),
		}
	for family: Variant in intel:
		view._intel[StringName(family)] = StringName(intel[family])
	return view


func has_flag(id: StringName) -> bool:
	return _flags.has(id)


## The character's attitude, or Attitude.DEFAULT when none is recorded.
func attitude(character_id: StringName) -> StringName:
	return _attitudes.get(character_id, Attitude.DEFAULT)


func has_choice(tag: StringName) -> bool:
	return _choice_tags.has(tag)


func has_item(id: StringName) -> bool:
	return _items.has(id)


## QuestStatus.INACTIVE for a quest never started (or unknown).
func quest_status(quest_id: StringName) -> StringName:
	return _quest_value(quest_id, QUEST_STATUS, QuestStatus.INACTIVE)


## The recorded approach id, or &"".
func quest_approach(quest_id: StringName) -> StringName:
	return _quest_value(quest_id, QUEST_APPROACH, &"")


## The recorded outcome id, or &"".
func quest_outcome(quest_id: StringName) -> StringName:
	return _quest_value(quest_id, QUEST_OUTCOME, &"")


func _quest_value(quest_id: StringName, key: StringName, default: StringName) -> StringName:
	if not _quests.has(quest_id):
		return default
	return _quests[quest_id].get(key, default)


## RecruitState.UNKNOWN for a recruit the roster doesn't know of (or with no roster) (M10).
func recruit_state(recruit_id: StringName) -> StringName:
	if not _recruits.has(recruit_id):
		return RecruitState.UNKNOWN
	return _recruits[recruit_id].get(RECRUIT_STATE, RecruitState.UNKNOWN)


## The recruit's loyalty band (RecruitState.BANDS), or &"" for one never met (unknown) or not registered:
## loyalty starts when they are met (M10).
func loyalty_band(recruit_id: StringName) -> StringName:
	if recruit_state(recruit_id) == RecruitState.UNKNOWN:
		return &""
	return _recruits[recruit_id].get(RECRUIT_BAND, &"")


## Adrian's intelligence on `family` (Politics.TIERS): Politics.LIMITED when the view has no entry (M11).
func intel_tier(family: StringName) -> StringName:
	return _intel.get(family, Politics.LIMITED)


## Copies every registered recruit's state and, once met, band from `roster`. Its registry is its `recruit_registry`
## when set, else the one at RecruitRegistry.PATH; with neither there is nothing to copy.
func _copy_roster(roster: Object) -> void:
	if roster == null or not roster.has_method(&"get_state") or not roster.has_method(&"loyalty_band"):
		return
	var registry := roster.get(&"recruit_registry") as RecruitRegistry
	if registry == null and ResourceLoader.exists(RecruitRegistry.PATH):
		registry = load(RecruitRegistry.PATH) as RecruitRegistry
	if registry == null:
		return
	for recruit: RecruitData in registry.recruits:
		if recruit == null or recruit.id.is_empty():
			continue
		var state := StringName(roster.call(&"get_state", recruit.id))
		var band: StringName = &"" if state == RecruitState.UNKNOWN \
				else StringName(roster.call(&"loyalty_band", recruit.id))
		_recruits[recruit.id] = {RECRUIT_STATE: state, RECRUIT_BAND: band}
