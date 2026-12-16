class_name ConsequenceData
extends Resource
## One reusable consequence bundle (TDD §8.4.1), shared by dialogue responses and, later, quest approaches
## and operation outcomes. In M5 it holds story effects only; the political effects, reputation tags and
## Civilian Harm fields arrive with Factions and the dawn queue (M5 plan D3).

## `csq_…`, stable once saves exist (TDD §5.2).
@export var id: StringName
@export var story_effects: Array[StoryEffectData] = []
## M11 (plan F3): applied only at dawn. GameState queues the bundle's id with Factions when it applies the
## story effects; Factions applies these then (TDD §8.4.3).
@export var political_effects: Array[PoliticalEffectData] = []
@export var harm: Array[HarmEventData] = []
