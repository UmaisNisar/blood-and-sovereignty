class_name ApproachData
extends Resource
## One way through a quest (TDD §8.4.1; GDD §8A.3 Level 2). Approaches converge on the quest's convergence
## objective; what differs afterwards is state (B-7).

## For example &"talk"; unique within its quest.
@export var id: StringName
## The mission verb (QuestData.VERBS, GDD §8.4). Metadata for writers, tests and the lint.
@export var verb: StringName = &"talk"
## Empty: always available. Every main-story quest has at least one such approach (the lint checks it).
@export var available_if: Array[ConditionData] = []
## The objectives (ids from the quest's `objectives`) that belong to this approach. They are required only
## when this approach is the one recorded.
@export var objectives: Array[StringName] = []
## `csq_…` applied once, when the quest completes with this approach recorded; empty for none.
@export var consequence: StringName
