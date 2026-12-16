class_name NightPhase
extends RefCounted
## The night cycle's phases (GDD §8.2; M9 plan D2): dusk at the HQ, night in Gravenholm, dawn back at the
## HQ. Dawn lasts only while the night is resolved and its report is shown, so a save holds dusk or night,
## never dawn (the dawn autosave is written once the next dusk has begun). Saved as strings.

const DUSK := &"dusk"
const NIGHT := &"night"
const DAWN := &"dawn"

const ALL: Array[StringName] = [DUSK, NIGHT, DAWN]
## The phases a save may hold.
const SAVED: Array[StringName] = [DUSK, NIGHT]


static func is_valid(value: StringName) -> bool:
	return value in ALL
