class_name OutcomeData
extends Resource
## What one result of an operation does (TDD §5.1; M9 plan D6), applied at dawn by NightCycle. Demo content
## in M9. The resource changes are fields here, never story effects: Q-53 keeps money effects out of the
## dialogue and consequence vocabulary, so no conversation or consequence bundle can change them. TDD §5.1's
## exposure, attribution, effects, reputation_tags and civilian_harm arrive with Factions (M11).

## OperationResult.SUCCESS, PARTIAL or FAILURE. One outcome per result an operation can reach.
@export var result: StringName = OperationResult.SUCCESS
## The dawn report's line for this result. Authored text; it may say in words what changed.
@export_multiline var report_text: String = ""
## Added to the HQ's money (negative spends it; money never goes below 0).
@export var money: int = 0
## Added to the HQ's Blood reserve (clamped to 0 … Headquarters.MAX_BLOOD_RESERVE).
@export var blood_reserve: int = 0
## Added to notoriety (clamped to 0 … Headquarters.MAX_NOTORIETY). Never shown as a number (GDD §1A.5).
@export var notoriety: int = 0
## A `csq_…` id applied through GameState.apply_consequence at dawn, or empty. Story effects only (flags,
## attitudes, choice tags, items, quest progress), exactly as dialogue's.
@export var consequence: StringName
