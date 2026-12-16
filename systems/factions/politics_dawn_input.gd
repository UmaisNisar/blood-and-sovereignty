class_name PoliticsDawnInput
extends RefCounted
## What the political part of dawn reads besides the state and the content (M11 plan F4), passed in
## explicitly so PoliticsDawn stays pure and the balance run can build one without autoloads.

## GameState's night that is ending.
var night: int = 0
## The HQ's notoriety (it stays in Headquarters, M11 plan F2).
var notoriety: int = 0
## Whether the Map room is built (excellent intelligence with reliable, GDD §12.4.8).
var map_room: bool = false
## Story state for events' and rumours' ConditionData (flags, choices, quests, recruits).
var view: WorldView = null
## The night's queued political parts, oldest first: [{"source": StringName, "effects":
## Array[PoliticalEffectData], "harm": Array[HarmEventData]}].
var queued: Array[Dictionary] = []
