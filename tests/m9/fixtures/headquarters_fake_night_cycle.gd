extends Node
## Stands in for the NightCycle autoload in agent C1's M9 tests (tests/m9/headquarters_test.gd,
## respawn_dawn_test.gd): installed at /root/NightCycle, it counts the reset() GameState.reset() reaches by
## path; as a free node, it is the `dawn_reported` the Respawn tests send. `uninstall()` gives the real
## autoload its path back.

## Sent by tests (Respawn follows the real autoload's signal of this name).
signal dawn_reported(report: DawnReport)

const PATH := ^"/root/NightCycle"
const REAL_NAME := &"NightCycleRealDuringTest"

var resets: int = 0

var _real: Node = null


## Renames the real autoload and puts a new stand-in at its path. Always pair with uninstall().
static func install(tree: SceneTree) -> Node:
	var fake: Node = (load("res://tests/m9/fixtures/headquarters_fake_night_cycle.gd") as GDScript).new()
	var real := tree.root.get_node_or_null(PATH)
	if real != null:
		real.name = REAL_NAME
	fake.set(&"_real", real)
	fake.name = &"NightCycle"
	tree.root.add_child(fake)
	return fake


## Removes `fake` (a node install() returned) and gives the real autoload its name back.
static func uninstall(fake: Node) -> void:
	var real: Node = fake.get(&"_real")
	fake.get_parent().remove_child(fake)
	fake.free()
	if real != null:
		real.name = &"NightCycle"


func reset() -> void:
	resets += 1
