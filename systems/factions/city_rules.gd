class_name CityRules
extends RefCounted
## Pure: the town's dawn changes (M14 §4G, F5; owner brief OB-2026-11-11 gameplay fun §6 "territory changes at
## dawn"). Factions calls choose() once per dawn, after the political dawn and its story consequences, and keeps the
## result until the next dawn, so a district never changes mid-night. No randomness (Q-21), no numbers (Q-51).
##
## Per district (CityContent.changed_districts, content order): the eligible change with the highest priority (ties:
## content order). Eligible: its story conditions hold in `view` and its political conditions in `state`. A district
## keeps the change it has (`current`) unless an eligible one outranks it: what Adrian has learned is never unlearned
## when his intelligence lapses, and the slice's changes only ever move forward. A later change that undoes an earlier
## one (a district retaken) is authored with a higher priority.
## Knowledge is the content's to keep (the city lint): a change with political conditions also asks for reliable or
## better intelligence on that family, so nothing the map or the report says is more than Adrian knows.


## district → change id, for every district with an eligible change or a kept one.
static func choose(content: CityContent, view: WorldView, state: PoliticsState,
		current: Dictionary[StringName, StringName] = {}) -> Dictionary[StringName, StringName]:
	var chosen: Dictionary[StringName, StringName] = {}
	if content == null:
		return chosen
	for district: StringName in content.changed_districts():
		var kept := content.find_change(current.get(district, &""))
		var best: DistrictChangeData = kept if kept != null and kept.district == district else null
		for change: DistrictChangeData in content.districts:
			if change == null or change.district != district or change == best \
					or not holds(change.conditions, change.political_conditions, view, state):
				continue
			if best == null or change.priority > best.priority:
				best = change
		if best != null:
			chosen[district] = best.id
	return chosen


## The report lines for the districts whose change is new at this dawn (in `after`'s content order), each change's
## report_text where it has one. A district that went back to no change says nothing.
static func town_lines(content: CityContent, before: Dictionary[StringName, StringName],
		after: Dictionary[StringName, StringName]) -> PackedStringArray:
	var lines := PackedStringArray()
	if content == null:
		return lines
	for district: StringName in content.changed_districts():
		var id: StringName = after.get(district, &"")
		if id.is_empty() or before.get(district, &"") == id:
			continue
		var change := content.find_change(id)
		if change != null and not change.report_text.is_empty():
			lines.append(change.report_text)
	return lines


## M14 QA (S3): the notices to give at this dawn: those whose conditions hold and that were never told (`told`), in
## content order.
static func notices(content: CityContent, view: WorldView, told: Array[StringName]) -> Array[DawnNoticeData]:
	var found: Array[DawnNoticeData] = []
	if content == null or view == null:
		return found
	for notice: DawnNoticeData in content.notices:
		if notice != null and not notice.text.is_empty() and not told.has(notice.id) \
				and ConditionEvaluator.all_met(notice.conditions, view):
			found.append(notice)
	return found


## Story conditions in `view` and political ones in `state`, all of them (empty lists hold). Without a state, any
## political condition fails (never unlocks by accident).
static func holds(conditions: Array[ConditionData], political: Array[PoliticalConditionData], view: WorldView,
		state: PoliticsState) -> bool:
	if not conditions.is_empty() and (view == null or not ConditionEvaluator.all_met(conditions, view)):
		return false
	if political.is_empty():
		return true
	return state != null and PoliticalConditionEvaluator.all_met(political, state, null)
