extends "res://tests/m9/qa_session_m9.gd"
## QA M10 (test harness, not game code): M9's session (registries, reset, the suite's own folder under
## user://test_saves/, never user://saves, 0 s fades, the real core/main/main.tscn), with the M10 driver.

const Driver10 := preload("res://tests/m10/qa_driver_m10.gd")


func start(parent: Node, save_dir: String) -> Driver:
	var first: Driver = await super(parent, save_dir)
	first.dispose()
	d = Driver10.new(main)
	return d
