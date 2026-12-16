extends GdUnitTestSuite
## M14 world (lead's pass 2, item 4): the demo builder (tools/world/build_demo.gd) is all or nothing. Run as a real
## Godot process in dry-run mode (it writes nothing): a clean build reports OK and exits 0; a build with an error at
## any stage (`--fault`, a deliberate missing-node error, like the layout bug that once cut the quay short while the
## builder still printed OK) reports FAILED and exits 1. And a real build into a scratch folder (`--out-root`) that
## fails part-way puts every file back and removes what it created. No test here writes the project's files.

const BUILDER := "res://tools/world/build_demo.gd"
## The scratch output root of the real-build test (removed after it), and the outputs seeded there with stale copies
## before it: one of each kind, written before the warehouse stage (where the fault is).
const OUT_ROOT := "user://test_builds/m14_world_guard"
const SEEDED: Array[String] = ["res://world/tilesets/slice_docks.tres", "res://world/props/prop.tscn",
		"res://world/locations/demo/hq.tscn", "res://world/locations/slice/docks.tscn"]
## The builder's outputs that a dry run must leave untouched (one per kind).
const WATCHED: Array[String] = ["res://world/locations/slice/docks.tscn", "res://world/locations/demo/hq.tscn",
		"res://world/tilesets/slice_docks.tres", "res://content/locations/location_registry.tres"]


func test_a_clean_dry_run_reports_ok_and_writes_nothing() -> void:
	var before := _hashes()
	var run := _build(["--dry-run"])
	assert_int(run["code"]).override_failure_message(run["out"]).is_equal(0)
	assert_str(run["out"]).contains("BUILD_DEMO OK (dry run: nothing written)")
	assert_dict(_hashes()).is_equal(before)


func test_an_error_at_any_stage_fails_the_build() -> void:
	var before := _hashes()
	for stage: String in ["resources", "hq", "docks", "warehouse"]:
		var run := _build(["--dry-run", "--fault=%s" % stage])
		assert_int(run["code"]).override_failure_message("%s: %s" % [stage, run["out"]]).is_equal(1)
		assert_str(run["out"]).contains("BUILD_DEMO FAILED")
		assert_str(run["out"]).contains("__build_fault_%s__" % stage)
		assert_str(run["out"]).not_contains("BUILD_DEMO OK")
	assert_dict(_hashes()).is_equal(before)


func test_a_fault_outside_a_dry_run_is_refused() -> void:
	var run := _build(["--fault=docks"])
	assert_int(run["code"]).is_equal(1)
	assert_str(run["out"]).contains("--fault is for dry runs or --out-root builds only")


## A real build into a scratch copy of its outputs (`--out-root`), failing at the warehouse after it has written the
## resources, the HQ and the quay: every file that was there before is back byte for byte (each seeded with stale
## content the build would replace, so a broken rollback can't pass by writing the same bytes), and every file the
## build created is gone.
func test_a_failed_real_build_puts_every_file_back_and_removes_what_it_created() -> void:
	var root: String = ProjectSettings.globalize_path(OUT_ROOT)
	_remove_tree(root)
	var seeded: Dictionary = {}
	for path: String in SEEDED:
		var target: String = root.path_join(path.trim_prefix("res://"))
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		var stale: PackedByteArray = FileAccess.get_file_as_bytes(path)
		stale.append_array("\n; stale copy for the rollback test\n".to_utf8_buffer())
		var file := FileAccess.open(target, FileAccess.WRITE)
		file.store_buffer(stale)
		file.close()
		seeded[target] = stale
	var run := _build(["--out-root=%s" % root, "--fault=warehouse"])
	assert_int(run["code"]).override_failure_message(run["out"]).is_equal(1)
	assert_str(run["out"]).contains("BUILD_DEMO FAILED")
	# The build really wrote: the HQ and the quay are saved before the warehouse fails.
	assert_str(run["out"]).contains("saved %s" % root.path_join("world/locations/slice/docks.tscn"))
	for target: String in seeded:
		assert_bool(FileAccess.get_file_as_bytes(target) == seeded[target]).override_failure_message(
				"%s was not put back as it was" % target).is_true()
	var left: PackedStringArray = _files_under(root)
	left.sort()
	var expected := PackedStringArray(seeded.keys())
	expected.sort()
	assert_array(Array(left)).override_failure_message("files left: %s" % [left]).is_equal(Array(expected))
	_remove_tree(root)


func _build(options: Array[String]) -> Dictionary:
	var args: Array[String] = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", BUILDER, "--"]
	args.append_array(options)
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	return {"code": code, "out": "\n".join(output)}


func _files_under(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return found
	for file: String in DirAccess.get_files_at(dir):
		found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(_files_under(dir.path_join(sub)))
	return found


func _remove_tree(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub: String in DirAccess.get_directories_at(dir):
		_remove_tree(dir.path_join(sub))
	for file: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)


func _hashes() -> Dictionary:
	var found: Dictionary = {}
	for path: String in WATCHED:
		found[path] = FileAccess.get_sha256(path)
	return found
