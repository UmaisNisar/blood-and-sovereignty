class_name ObjectiveTracker
extends Control
## The objective tracker (M14 plan E2, R1; addendum 3, G9: "Remove the persistent objective display from the
## gameplay screen"). It draws nothing over play. It keeps what to do next (the GuidanceDirector sets the line,
## GuidanceSteps.tracker_line) and, when the line really changes, sends one "New objective" notice to `notice`
## (the notice card, top right), which shows it for its reading time and fades it away. The full list stays in the
## journal, where optional objectives are told apart.
## - **Only real changes are announced (QA B2):** `set_line(line, false)` records a line without a notice (the
##   director's first read, a load, a restore). An empty line is never announced.
## - **Never the same instruction twice:** a line already announced is not announced again (an objective that
##   comes back after a detour), and a newer line replaces one still waiting on the card.
## - The notice card defers it while a menu, a conversation, an inspect notice or a fight is up, so a change made
##   in a conversation is announced after it.

## The notice's key on the card.
const NOTICE_KEY := &"objective"
const HEADING := "New objective"

## Where the announcement goes. Set by the GuidanceDirector (its notice card); unset: nothing is announced.
var notice: GuidanceCard = null

var _line: String = ""
var _announced: Dictionary[String, bool] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Records `line` as what to do next and, when `announce` and it is new, sends its notice. The same line again
## changes nothing.
func set_line(line: String, announce: bool = true) -> void:
	if line == _line:
		return
	_line = line
	if line.is_empty():
		return
	if not announce:
		_announced[line] = true
		return
	if _announced.has(line) or notice == null:
		return
	_announced[line] = true
	notice.drop(NOTICE_KEY)
	notice.push(NOTICE_KEY, tr(HEADING), line)


func get_line() -> String:
	return _line


## The objective line drawn over play: always empty (G9; the journal holds it).
func get_text() -> String:
	return ""


## Whether a persistent objective shows over play: never (G9).
func is_shown() -> bool:
	return false


## Whether its "New objective" notice is waiting or on the card now.
func is_announcing() -> bool:
	return notice != null and (notice.get_current_key() == NOTICE_KEY or NOTICE_KEY in notice.get_queued_keys())


## Forgets which lines were announced (a load: a fresh story), except the line now, which the player already has.
func forget_announced() -> void:
	_announced.clear()
	if not _line.is_empty():
		_announced[_line] = true
