class_name OperationsBoardAssignee
extends RefCounted
## Who carries out tonight's assignment, for the operations board (M10 plan E8): "Your contacts" (M9's demo
## stand-in, always available) or one of the Roster's assignable recruits, shown by name and loyalty band word,
## never a number (Q-17). Choosing goes through `NightCycle.plan_assignee`; the board only displays.

## The empty id: your contacts.
const CONTACTS := &""

## The NightCycle (or a test's stand-in): `planned_assignee()`, `plan_assignee(id)`.
var cycle: Node = null
## The Roster (or a stand-in): `assignable()`, `display_name(id)`, `loyalty_band(id)`.
var roster: Node = null


## Your contacts first, then the assignable recruits in registry order.
func options() -> Array[StringName]:
	var found: Array[StringName] = [CONTACTS]
	if roster != null:
		for recruit: RecruitData in roster.call(&"assignable"):
			if recruit != null:
				found.append(recruit.id)
	return found


func current() -> StringName:
	return StringName(cycle.call(&"planned_assignee")) if cycle != null else CONTACTS


## "Your contacts", or "Mara, steady".
func describe(id: StringName) -> String:
	if id == CONTACTS or roster == null:
		return TranslationServer.translate("Your contacts")
	return "%s, %s" % [String(roster.call(&"display_name", id)),
			TranslationServer.translate(RosterWords.band_word(StringName(roster.call(&"loyalty_band", id))))]


## "Who goes: Mara, steady".
func line() -> String:
	return "%s %s" % [TranslationServer.translate("Who goes:"), describe(current())]


## Plans the next option after the current one (wrapping to your contacts). OK, or why NightCycle refused.
func choose_next() -> Error:
	if cycle == null:
		return ERR_UNAVAILABLE
	var all: Array[StringName] = options()
	var next: StringName = all[(all.find(current()) + 1) % all.size()]
	return cycle.call(&"plan_assignee", next) as Error
