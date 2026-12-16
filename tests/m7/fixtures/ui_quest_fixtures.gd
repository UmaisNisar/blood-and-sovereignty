extends RefCounted
## Fixture content for the M7 UI tests: quests and items made in code, never the real content. Words only, so
## the journal's "no numbers" check means something. Approach ids are distinctive, so a test can prove the
## journal never shows them.

const Q_LANTERN := &"quest_test_lantern"
const Q_SEAL := &"quest_test_seal"
const Q_RIVER := &"quest_test_river"
const Q_ASH := &"quest_test_ash"
const Q_UNSTARTED := &"quest_test_unstarted"
const APPROACH_IDS: Array[StringName] = [&"zz_approach_whisper", &"zz_approach_crowbar"]
## A quest whose two approaches each own an objective (the journal must list only the route taken).
const Q_FORK := &"quest_test_fork"
const ITEM_KEY := &"item_test_brass_key"
const ITEM_LETTER := &"item_test_letter"
const ITEM_GLOVE := &"item_test_glove"


## Five quests in this registry order: lantern, seal, river, ash, unstarted.
static func quests() -> QuestRegistry:
	var registry := QuestRegistry.new()
	registry.quests = [
		quest(Q_LANTERN, "The Lantern Keeper", "Find out who lights the lamps on the old bridge.",
				[objective(&"obj_ask", "Ask the watchman"), objective(&"obj_follow", "Follow the lamplighter"),
				objective(&"obj_gift", "Leave a gift at the shrine", true)]),
		quest(Q_SEAL, "A Broken Seal", "Someone opened the letter before it reached you.",
				[objective(&"obj_find", "Find the letter"), objective(&"obj_confront", "Confront the courier")]),
		quest(Q_RIVER, "Below the River", "The cellars flood at high tide.",
				[objective(&"obj_map", "Map the cellars")]),
		quest(Q_ASH, "Ash and Ink", "The archive burned.", [objective(&"obj_save", "Save the ledgers")]),
		quest(Q_UNSTARTED, "Never Begun", "Not yet.", [objective(&"obj_none", "Nothing")]),
	]
	return registry


static func quest(id: StringName, title: String, summary: String, objectives: Array[ObjectiveData]) -> QuestData:
	var made := QuestData.new()
	made.id = id
	made.title = title
	made.summary = summary
	made.objectives = objectives
	made.convergence_objective = objectives[objectives.size() - 1].id
	var approaches: Array[ApproachData] = []
	for approach_id: StringName in APPROACH_IDS:
		var approach := ApproachData.new()
		approach.id = approach_id
		approaches.append(approach)
	made.approaches = approaches
	made.outcomes = [&"zz_outcome_spared", &"zz_outcome_exposed"]
	return made


## Common: find, settle (the convergence), an optional candle. Whisper owns "charm", crowbar owns "force".
static func forked_quest() -> QuestData:
	var made := quest(Q_FORK, "The Locked Archive", "The archivist keeps the ledger close.", [
		objective(&"obj_find", "Find the courier"), objective(&"obj_charm", "Charm the clerk"),
		objective(&"obj_force", "Force the cabinet"), objective(&"obj_settle", "Settle the matter"),
		objective(&"obj_candle", "Light a candle", true)])
	made.convergence_objective = &"obj_settle"
	made.approaches[0].objectives = [&"obj_charm"]
	made.approaches[1].objectives = [&"obj_force"]
	return made


static func objective(id: StringName, description: String, optional: bool = false) -> ObjectiveData:
	var made := ObjectiveData.new()
	made.id = id
	made.description = description
	made.optional = optional
	return made


## Three items in this order: key, letter, glove.
static func items() -> ItemRegistry:
	var registry := ItemRegistry.new()
	registry.items = [
		item(ITEM_KEY, "Brass key", ItemData.Kind.KEY, "Cold, heavy, and too clean for its age."),
		item(ITEM_LETTER, "Resealed letter", ItemData.Kind.EVIDENCE,
				"The wax is newer than the paper. Someone read it first."),
		item(ITEM_GLOVE, "Torn glove", ItemData.Kind.EVIDENCE, "Kid leather, stained at the cuff."),
	]
	return registry


static func item(id: StringName, display_name: String, kind: ItemData.Kind, description: String) -> ItemData:
	var made := ItemData.new()
	made.id = id
	made.display_name = display_name
	made.kind = kind
	made.description = description
	return made
