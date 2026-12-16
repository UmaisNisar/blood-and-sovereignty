class_name HqScreenClock
extends Node
## The HQ screen timer (TDD §11 "Combat and HQ time share"; M9 plan D16; GDD §1A.5's soft target of about
## 15% or less): every frame it adds the real time since the last frame (`Time.get_ticks_usec`, as the M8
## combat clock) to the session's play time while the tree isn't paused, and to the HQ time too while any of
## the HQ's planning and report screens is open (the operations board, the build prompt, the dawn report, the
## roster panel and the recruitment flow, the politics screen, the map screen (M14);
## followed through `EventBus.menu_opened`/`menu_closed`). Conversations and walking around the HQ don't
## count. Runs while paused, so paused time is seen and left out. Debug builds only (a release build frees it
## in `_ready`); never saved. The debug menu's Night page reads it through the group.

const GROUP := &"hq_screen_clock"
## The menu ids that count as HQ screen time.
## M10 adds the roster panel and the recruitment flow, M11 the politics screen (HQ planning screens, TDD §11).
const SCREENS: Array[StringName] = [OperationsBoard.MENU_ID, FacilityPrompt.MENU_ID, DawnReportScreen.MENU_ID,
		RosterPanel.MENU_ID, RecruitmentFlowScreen.MENU_ID, PoliticsScreen.MENU_ID, MapScreen.MENU_ID]

## Injected by tests. Unset: `OS.is_debug_build`. Must return a bool.
var debug_build_check: Callable = Callable()
## Injected by tests. Unset: the tree's `paused`. Must return a bool.
var paused_check: Callable = Callable()

var play_seconds: float = 0.0
var hq_seconds: float = 0.0

var _open_screens: Dictionary[StringName, bool] = {}
var _last_usec: int = 0


func _ready() -> void:
	if not (bool(debug_build_check.call()) if debug_build_check.is_valid() else OS.is_debug_build()):
		set_process(false)
		queue_free()
		return
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	_last_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	advance(float(now - _last_usec) / 1000000.0)
	_last_usec = now


## Adds `seconds` of real time: nothing while paused or for a step that is not above 0.
func advance(seconds: float) -> void:
	var paused: bool = bool(paused_check.call()) if paused_check.is_valid() else get_tree().paused
	if paused or seconds <= 0.0:
		return
	play_seconds += seconds
	if is_counting():
		hq_seconds += seconds


## Whether an HQ screen is open now.
func is_counting() -> bool:
	return not _open_screens.is_empty()


## HQ screen time as a share of play time, 0–1 (0 before any play).
func share() -> float:
	return hq_seconds / play_seconds if play_seconds > 0.0 else 0.0


## "HQ screens 42 s of 300 s (14%)": whole seconds (rounded down), the share to the nearest percent.
func describe() -> String:
	return "HQ screens %d s of %d s (%d%%)" % [floori(hq_seconds), floori(play_seconds), floori(share() * 100.0 + 0.5)]


func reset() -> void:
	play_seconds = 0.0
	hq_seconds = 0.0


func _on_menu_opened(menu_id: StringName) -> void:
	if menu_id in SCREENS:
		_open_screens[menu_id] = true


func _on_menu_closed(menu_id: StringName) -> void:
	_open_screens.erase(menu_id)
