class_name SpawnPoint
extends Marker2D
## Where the player arrives in a location (TDD §4.2). The node's name is the spawn id, for example
## "from_street". Place it on the feet position.

## The way the player faces on arrival: one of the four cardinal directions.
@export var facing: Vector2i = Vector2i.DOWN
