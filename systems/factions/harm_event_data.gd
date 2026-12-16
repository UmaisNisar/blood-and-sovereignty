class_name HarmEventData
extends Resource
## One authored Civilian Harm event (GDD §12.7, Q-48, Q-57, Q-58; M11 plan F9). Weight = severity × intent +
## circumstance, at least 1. A threat alone is never one (that is the `threatened_innocent` choice tag).
## Deliberate harm, and using innocents as leverage even without injury, records
## Politics.TAG_TARGETED_INNOCENT (Seraphina's hard line 2) and feeds the Butcher strongly; accidental harm
## never crosses a hard line.

enum Severity { MINOR = 1, SERIOUS = 2, GRAVE = 3 }
enum Intent { ACCIDENTAL = 1, RECKLESS = 2, DELIBERATE = 3 }

@export var severity: Severity = Severity.MINOR
@export var intent: Intent = Intent.ACCIDENTAL
## Authored per outcome, −2 … +2: less when rescuing captives or under attack, more when hidden or repeated.
@export_range(-2, 2) var circumstance: int = 0
## Innocents used as leverage, with or without injury (Q-58). Only with intent DELIBERATE (the lint checks).
@export var leverage: bool = false
## For the debug log only; never shown.
@export var note: String = ""
