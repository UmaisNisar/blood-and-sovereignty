class_name OwnerReviewGuard
extends RefCounted
## The owner-review build's second line of defence (M14 review build). That build is exported with the custom
## feature `owner_review`, and project.godot's feature overrides give it its own user-data folder,
## `%APPDATA%\BloodAndSovereignty_OwnerReview` (verified on Godot 4.7.2 with a throwaway probe export: the engine
## log, the first autoload and every `user://` path land there). The override is the protection: the engine
## writes its log before any script runs. This check makes the build fail closed if the override ever stops
## applying: in a build with the feature, a user-data folder that is not the review folder, or is any
## `Godot/app_userdata` folder (the default, the player's own saves and settings), stops the game before anything
## reads or writes a save or the settings. Without the feature (the editor, tests, the production export) it does
## nothing. It compares path strings only: it never opens, lists or checks any folder.
##
## Called by the first autoload (EventBus, `_ready`), so no later autoload and no launch straight into a scene can
## skip it, and again first thing in the title screen's `_ready`, the earliest script that touches `user://` (no
## autoload reads or writes `user://` at start-up: SaveManager and Audio only do when the title asks).

const FEATURE := "owner_review"
const DIR_NAME := "BloodAndSovereignty_OwnerReview"

## Whether a message box was shown in this run (one is enough).
static var _alerted: bool = false


## "" when the game may go on; otherwise why not, in words. `has_feature`: OS.has_feature(FEATURE); `user_dir`:
## OS.get_user_data_dir(); `default_dir`: the project's default folder (default_user_dir).
static func problem(has_feature: bool, user_dir: String, default_dir: String) -> String:
	if not has_feature:
		return ""
	var dir := _normal(user_dir)
	if dir.is_empty() or not dir.ends_with("/" + DIR_NAME.to_lower()):
		return "This review build is not using its own data folder (%s), so it will not start." % user_dir
	if dir == _normal(default_dir) or dir.contains("/godot/app_userdata/"):
		return "This review build would use the normal game data folder (%s), so it will not start." % user_dir
	return ""


## Where Godot keeps this project's data without a custom folder: `<data dir>/Godot/app_userdata/<name>`.
static func default_user_dir() -> String:
	return OS.get_data_dir().path_join("Godot").path_join("app_userdata") \
			.path_join(str(ProjectSettings.get_setting("application/config/name")))


## Stops the game after a failed check: the error printed, `alert(problem)` unless `headless` (an unattended or
## headless run never waits on a modal box; one box even when several callers stop), then `quit(1)`.
static func stop(problem: String, headless: bool, alert: Callable, quit: Callable) -> void:
	printerr("OWNER_REVIEW guard: %s" % problem)
	if not headless and not _alerted:
		_alerted = true
		alert.call(problem)
	quit.call(1)


## The game's own message box and quit.
static func stop_game(tree: SceneTree, problem: String) -> void:
	stop(problem, DisplayServer.get_name() == "headless", show_alert, tree.quit)


static func show_alert(problem: String) -> void:
	OS.alert(problem, "Blood & Sovereignty")


## Stops the game when the check fails; "" when it may go on (inert without the feature).
static func enforce(tree: SceneTree) -> String:
	var problem := check_this_build()
	if not problem.is_empty():
		stop_game(tree, problem)
	return problem


## The check for the running game: "" when it may go on.
static func check_this_build() -> String:
	return problem(OS.has_feature(FEATURE), OS.get_user_data_dir(), default_user_dir())


## Lower-case, forward slashes, no trailing slash: Windows paths compare without case.
static func _normal(path: String) -> String:
	return path.strip_edges().replace("\\", "/").trim_suffix("/").to_lower()
