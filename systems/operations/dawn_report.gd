class_name DawnReport
extends RefCounted
## What one dawn produced (GDD §8.2, §12.1 "Observe consequences"; M9 plan D12): built by NightCycle, shown
## by the dawn report screen. Plain data. Not saved: a load arrives at the following dusk.

## The night that ended (GameState's night before the dawn advanced it).
var night: int = 0
## True when dawn forced Adrian back to the HQ (the sunlight rule, Q-09) instead of him ending the night.
## False when dawn arrived with him already at the HQ.
var forced_retreat: bool = false
## One entry per resolved operation, the assignment first (TDD §8.3 order):
## {"operation": StringName, "title": String, "result": StringName (OperationResult), "text": String}.
var entries: Array[Dictionary] = []
## The total change to each HQ resource this dawn. Money and the Blood reserve are shown as numbers;
## notoriety only as words (never a number, GDD §1A.5).
var money_change: int = 0
var blood_reserve_change: int = 0
var notoriety_change: int = 0
## An assignment's report text names whoever went with this placeholder (owner's M10 closure fix); the dawn
## report screen puts `assignee_name` in its place. A playable operation's text never has it (content lint).
const WHO := "{who}"
const CONTACTS_NAME := "Your contacts"

## Who took the assignment (M10): a recruit id, or &"" for "your contacts".
var assignee: StringName = &""
## Their name for WHO: the recruit's authored name, or CONTACTS_NAME.
var assignee_name: String = CONTACTS_NAME
## The roster's dawn (M10 plan E9), in words, no numbers: the planned recruit who couldn't go (the contacts
## went), transition nights, a defector's betrayal.
var roster_lines: PackedStringArray = PackedStringArray()
## The political dawn (M11 plan F4, F10), in words, no numbers (Q-51): PoliticsReport.all_lines() — attribution,
## the families' events, recovery and crises, the Civilian Harm band, rumours, in that order. The screen shows
## them after the operations and before the roster lines.
var political_lines: PackedStringArray = PackedStringArray()
## The same political dawn by kind (M14 addendum 3, G12: the report screen groups attribution, the families'
## events and recoveries, and rumours under their own headings), or null when Factions didn't run. Read only.
var politics: PoliticsReport = null
## M14 §4G (F5): how the town changed (PoliticsReport.town_lines: the districts' dawn changes), the informants' reports
## and shelter lines, and their warnings and exposures (shown under "Important"). Words only, no numbers.
var town_lines: PackedStringArray = PackedStringArray()
var informant_lines: PackedStringArray = PackedStringArray()
var informant_warnings: PackedStringArray = PackedStringArray()
## The dawn autosave's result (OK, or why it failed), so the screen can tell the player.
var autosave_error: Error = OK
