class_name Attitude
extends RefCounted
## A named, important NPC's attitude toward Adrian: a closed list (GDD Q-55, TDD §8.4.1), saved as
## strings. It changes only through authored consequences, never by simulation, and is never shown as a
## number. An NPC with no recorded attitude reads as NEUTRAL (M5 plan D5).

const HOSTILE := &"hostile"
const FEARFUL := &"fearful"
const SUSPICIOUS := &"suspicious"
const NEUTRAL := &"neutral"
const COOPERATIVE := &"cooperative"
const TRUSTING := &"trusting"

const ALL: Array[StringName] = [HOSTILE, FEARFUL, SUSPICIOUS, NEUTRAL, COOPERATIVE, TRUSTING]
const DEFAULT := NEUTRAL


static func is_valid(value: StringName) -> bool:
	return value in ALL
