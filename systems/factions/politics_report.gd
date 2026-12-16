class_name PoliticsReport
extends RefCounted
## What the political part of one dawn produced (M11 plan F4): lines for the dawn report, in words and never
## numbers (Q-51), plus what Factions must do afterwards outside the pure rules. Plain data, not saved.

## Attribution (TDD §8.3 step 3): who was blamed, and attacks that came to light.
var attribution_lines: PackedStringArray = PackedStringArray()
## The family turn (step 4): each fired event's report text, in order.
var event_lines: PackedStringArray = PackedStringArray()
## Recovery (step 5): filled posts, ended successions, crises placed or lifted.
var recovery_lines: PackedStringArray = PackedStringArray()
## Step 6: the Civilian Harm band's change, when it rose, in words.
var harm_lines: PackedStringArray = PackedStringArray()
## At most Politics.MAX_RUMOURS_PER_DAWN rumours.
var rumours: PackedStringArray = PackedStringArray()
## The events that fired, in order (ids), and the story consequences (`csq_…`) Factions applies for them.
var fired_events: Array[StringName] = []
var consequences: Array[StringName] = []
## Choice tags Factions records through GameState (source Politics.TAG_SOURCE), in order: a band rise, and
## each deliberate or leverage harm.
var tags: Array[StringName] = []
## M14 §4G (F5): how the town changed at this dawn (DistrictChangeData.report_text, CityRules), for the report's "The
## town". Not in all_lines(): it is the town's account, not the families'.
var town_lines: PackedStringArray = PackedStringArray()


## Every line, in report order.
func all_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for part: PackedStringArray in [attribution_lines, event_lines, recovery_lines, harm_lines, rumours]:
		lines.append_array(part)
	return lines
