extends SceneTree
## Headless project validation: loads every GDScript and scene outside addons/ and fails if Godot
## reports any error while doing so. Exits with code 1 on failure, so it can gate CI and sessions.
##
## Found in M2 (Godot 4.7.2), which is why this exists and works the way it does:
## - `--import` exits 0 even when scripts have parse errors, so it is not a validation step.
## - `load()` still returns a resource for a script with parse errors or a scene with a missing
##   dependency, so a null check misses them. Errors are caught through a Logger instead.
## - Reloading the running script recursively crashes the engine, so this file skips itself.
##
## Run: godot --headless --path . -s res://tests/tools/validate_project.gd

const SKIP_DIRS: Array[String] = ["res://addons", "res://.godot"]


class ErrorCounter extends Logger:
	var count: int = 0
	var _mutex := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		count += 1
		_mutex.unlock()


var _errors := ErrorCounter.new()
var _checked: int = 0
var _failed: PackedStringArray = []


func _initialize() -> void:
	OS.add_logger(_errors)
	_scan("res://")
	OS.remove_logger(_errors)
	for path: String in _failed:
		printerr("VALIDATION FAILED: ", path)
	print("VALIDATION checked=%d failed=%d" % [_checked, _failed.size()])
	quit(1 if not _failed.is_empty() else 0)


func _scan(dir_path: String) -> void:
	if dir_path.trim_suffix("/") in SKIP_DIRS:
		return
	var dir := DirAccess.open(dir_path)
	if dir == null:
		_failed.append(dir_path + " (cannot open directory)")
		return
	for sub: String in dir.get_directories():
		_scan(dir_path.path_join(sub))
	for file: String in dir.get_files():
		var path: String = dir_path.path_join(file)
		if path == (get_script() as Script).resource_path:
			continue
		if file.ends_with(".gd"):
			_check(path, "GDScript")
		elif file.ends_with(".tscn") or file.ends_with(".scn"):
			_check(path, "PackedScene")


func _check(path: String, type_hint: String) -> void:
	_checked += 1
	if OS.is_stdout_verbose():
		print("VALIDATING ", path)
	var errors_before: int = _errors.count
	var res: Resource = ResourceLoader.load(path, type_hint, ResourceLoader.CACHE_MODE_IGNORE)
	if res == null or _errors.count > errors_before:
		_failed.append(path)
	elif res is PackedScene and not (res as PackedScene).can_instantiate():
		_failed.append(path + " (cannot instantiate)")
