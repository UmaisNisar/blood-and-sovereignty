class_name StoryContext
extends RefCounted
## The managers a story change reaches besides the StoryState and the quest book (M11 plan F5): the Roster
## (recruit-state effects, and the recruits a WorldView copies) and Factions (political consequences queued
## for dawn, and the intelligence tiers a WorldView copies). GameState builds one per change from the
## autoloads and passes it to ConsequenceRunner, ConsequenceApplier and WorldView; tests pass their own.
## Either may be null: a recruit-state effect is then reported and skipped, nothing is queued, and the view
## reads every recruit as unknown and every family's intelligence as limited.
##
## Plain references, no lookups: nothing on the story path searches the tree for a manager any more.

## The Roster or a test double: get_state(id), loyalty_band(id), set_state_from_story(id, state), and
## optionally a `recruit_registry`.
var roster: Object = null
## Factions or a test double: queue_consequence(id, source) and intel_tiers().
var factions: Object = null


func _init(roster_object: Object = null, factions_object: Object = null) -> void:
	roster = roster_object
	factions = factions_object


## Queues consequence `id` (applied from `source`) with the factions for the next dawn (TDD §8.4.3). Factions
## itself decides whether the bundle has political parts; without factions nothing is queued.
func queue_political(id: StringName, source: StringName) -> void:
	if factions != null and factions.has_method(&"queue_consequence"):
		factions.call(&"queue_consequence", id, source)


## Family id → Politics.TIERS from the factions, or {} without them (every family then reads limited).
func intel_tiers() -> Dictionary[StringName, StringName]:
	var tiers: Dictionary[StringName, StringName] = {}
	if factions == null or not factions.has_method(&"intel_tiers"):
		return tiers
	var found: Variant = factions.call(&"intel_tiers")
	if found is Dictionary:
		for family: Variant in found:
			tiers[StringName(family)] = StringName(found[family])
	return tiers
