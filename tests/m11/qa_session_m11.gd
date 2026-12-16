extends "res://tests/m10/qa_session_m10.gd"
## QA M11 (test harness, not game code): M10's session (registries, GameState.reset() — which since M11 also
## resets Factions —, the suite's own folder under user://test_saves/, never user://saves, 0 s fades, the real
## core/main/main.tscn), with the M11 driver. stop() also resets Factions, so no political state leaks out.

const Driver11 := preload("res://tests/m11/qa_driver_m11.gd")


func start(parent: Node, save_dir: String) -> Driver:
	Factions.reset()
	var first: Driver = await super(parent, save_dir)
	first.dispose()
	d = Driver11.new(main)
	return d


func stop() -> void:
	await super()
	Factions.reset()
