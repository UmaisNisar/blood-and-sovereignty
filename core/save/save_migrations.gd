class_name SaveMigrations
extends RefCounted
## Brings an older save up to the current format (TDD §6.4, M6 plan D4). Pure: dictionaries in and out.
##
## The chain is a list of steps, one per version: the step at key n takes a version-n save and returns
## it as version n+1. migrate() runs them in order from the file's version up to `target_version`. A
## missing step or a failing one (it returns an empty or non-dictionary value, which is also what a call
## gives back after a script error) fails the whole migration, and the caller loads nothing.
##
## The game's chain (game_chain()), one step per format change:
##   1 → 2 (M7 plan D5): adds the empty `quests` section. Version 1 (M6) had no quests, so every quest is
##         inactive; nothing else changes. Tested against genuine M6 saves (tests/m7/fixtures/m6_genuine_*).
##   2 → 3 (M8 plan D9): adds the `vitals` section with a new game's Blood (100). Version 2 (M7) had no
##         Blood; nothing else changes. Tested against genuine M7 saves (tests/m8/fixtures/m7_genuine_*).
##   3 → 4 (M9 plan D13): adds `headquarters` with a new game's HQ and `night_cycle` in the opening night.
##         Version 3 (M8) had neither; nothing else changes. Tested against genuine M8 saves
##         (tests/m9/fixtures/m8_genuine_*).
##   4 → 5 (M10 plan E10): adds the empty `roster` section and the plan's `assignee` "" (your contacts).
##         Version 4 (M9) had no recruits; nothing else changes. Tested against genuine M9 saves
##         (tests/m10/fixtures/m9_genuine_*).
##   5 → 6 (M11 plan F2): adds the empty `factions` section, which loads as a new game's political world (the
##         starting attributes and relations, nothing queued). Version 5 (M10) had no politics; nothing else
##         changes. Tested against genuine M10 saves (tests/m11/fixtures/m10_genuine_*).
##   6 → 7 (M14 plan §4C, G3): drops the `vitals` section. Adrian's numerical Blood (the Vitals autoload) is
##         removed from the game; nothing else changes (the HQ's Blood reserve, in `headquarters`, stays). Tested
##         against every genuine fixture through the whole chain (tests/m14/blood_removal_test.gd).
## To change the format: bump SaveManager.SAVE_VERSION, add the step here, and test it against a stored
## file in the old format (TDD §6.4).

## The version migrate() produces.
var target_version: int = 1
## Version n → a Callable(Dictionary) -> Dictionary that returns the save as version n+1.
var steps: Dictionary[int, Callable] = {}
## Why the last migrate() failed, in words; "" after a success.
var failure: String = ""


func _init(target: int = 1, chain: Dictionary[int, Callable] = {}) -> void:
	target_version = target
	steps = chain


## The game's own chain: version n → the step that makes it version n+1.
static func game_chain() -> Dictionary[int, Callable]:
	return {1: _migrate_1_to_2, 2: _migrate_2_to_3, 3: _migrate_3_to_4, 4: _migrate_4_to_5, 5: _migrate_5_to_6,
			6: _migrate_6_to_7}


## Version 1 → 2: adds `quests` as an empty section (no quest started). A `quests` key in a version-1 file
## was never written by the game, and version 1 ignored it as an unknown key, so it is replaced: the save
## loads exactly as it did before, and nothing in it can start or finish a quest.
static func _migrate_1_to_2(data: Dictionary) -> Dictionary:
	data["quests"] = {}
	return data


## Version 2 → 3: adds `vitals` with Blood 100, a new game's Blood when version 3 was written. A literal, not
## Vitals.START_BLOOD: a migration describes the format change it was written for, so a later change to a
## new game's Blood must not change what an old save loads as (and this class stays pure, with no autoload).
## A `vitals` key in a version-2 file was never written by the game, and version 2 ignored it as an unknown
## key, so it is replaced: the save loads with the Blood a version-2 game had, which was always full.
static func _migrate_2_to_3(data: Dictionary) -> Dictionary:
	data["vitals"] = {"blood": 100}
	return data


## Version 3 → 4: adds `headquarters` (money 30, Blood reserve 20, notoriety 0, nothing built: a new game's
## HQ when version 4 was written) and `night_cycle` in the opening night (phase night, clock stopped and
## full at 480 s, nothing planned, no records): every version-3 game was in the opening night, which has no
## dusk and so no deadline (plan D2). Literals, not Headquarters' or NightCycle's constants, for the reason
## _migrate_2_to_3 gives: a later change to a new game's values must not change what an old save loads as.
## Keys of these names in a version-3 file were never written by the game, and version 3 ignored them as
## unknown, so they are replaced.
static func _migrate_3_to_4(data: Dictionary) -> Dictionary:
	data["headquarters"] = {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []}
	data["night_cycle"] = {
		"phase": "night",
		"clock": {"running": false, "seconds_left": 480},
		"plan": {"operation": "", "assignment": ""},
		"records": {},
	}
	return data


## Version 4 → 5: adds `roster` with no recruit known (every version-4 game had none: there was no Roster) and
## `night_cycle.plan.assignee` "" (your contacts, the only assignee version 4 had). Literals, for the reason
## _migrate_2_to_3 gives. A `roster` key, or a plan `assignee`, in a version-4 file was never written by the
## game, and version 4 ignored or refused them, so they are replaced. A `night_cycle` (or its plan) that is
## not a dictionary is left as it is: the section check refuses the save afterwards.
static func _migrate_4_to_5(data: Dictionary) -> Dictionary:
	data["roster"] = {}
	var cycle: Variant = data.get("night_cycle")
	if cycle is Dictionary and (cycle as Dictionary).get("plan") is Dictionary:
		((cycle as Dictionary)["plan"] as Dictionary)["assignee"] = ""
	return data


## Version 5 → 6: adds `factions` as the literal {} (FactionsSection: a new game's political world, nothing
## queued). Every version-5 game had no political state (there was no Factions), and a new game's world is
## what it would have had; `{}` rather than today's starting values, so a later change to the content's
## starting profiles reaches old saves only through the content, never through a stale literal here. A
## `factions` key in a version-5 file was never written by the game, and version 5 ignored it as an unknown
## key, so it is replaced.
static func _migrate_5_to_6(data: Dictionary) -> Dictionary:
	data["factions"] = {}
	return data


## Version 6 → 7: removes `vitals` (Adrian's Blood, M8). Version 7 has no Vitals manager, so the section would
## only be an ignored unknown key; dropping it keeps the file honest about the format. A version-6 file without
## one (never written by the game, but harmless) migrates the same way. Nothing else changes: the HQ's Blood
## reserve lives in `headquarters` and is kept as it is.
static func _migrate_6_to_7(data: Dictionary) -> Dictionary:
	data.erase("vitals")
	_mark_hanne_heard(data)
	return data


## Also in 6 → 7 (M14 §4C G7): the slice quest gained a first step, hearing Hanne out before planning. A version-6
## save that already has the quest going was past that moment, so the step is recorded as done there (otherwise its
## next step would point back to Hanne until the ledger or the Factor completes it). Ids are literals: they name the
## content as it was when version 7 was written.
static func _mark_hanne_heard(data: Dictionary) -> void:
	var quests: Variant = data.get("quests")
	if not quests is Dictionary:
		return
	var entry: Variant = (quests as Dictionary).get("quest_slice_factors_books")
	if not entry is Dictionary or not (entry as Dictionary).get("objectives") is Array:
		return
	var objectives: Array = (entry as Dictionary)["objectives"]
	if not "obj_slice_hear_hanne" in objectives:
		objectives.append("obj_slice_hear_hanne")
		objectives.sort()


## `data` (a version-`from_version` save) as a `target_version` save, with save_version updated after each
## step; or {} with `failure` set. `data` itself is never changed.
func migrate(data: Dictionary, from_version: int) -> Dictionary:
	failure = ""
	if from_version < 1 or from_version > target_version:
		failure = "can't migrate version %d to %d" % [from_version, target_version]
		return {}
	# The whole chain must be there before any step runs.
	for version: int in range(from_version, target_version):
		if not steps.has(version) or not steps[version].is_valid():
			failure = "no migration from version %d to %d" % [version, version + 1]
			return {}
	var current: Dictionary = data.duplicate(true)
	for version: int in range(from_version, target_version):
		var migrated: Variant = steps[version].call(current.duplicate(true))
		if not migrated is Dictionary or (migrated as Dictionary).is_empty():
			failure = "the migration from version %d to %d failed" % [version, version + 1]
			return {}
		current = migrated
		current[SaveEnvelope.KEY_SAVE_VERSION] = version + 1
	return current
