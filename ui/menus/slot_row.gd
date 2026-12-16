class_name SlotRow
extends Control
## One save slot's row in the load and save menus (M6 plan D7, D9–D11). Fixed size: nothing in it moves or
## resizes with its text, and long text ends with an ellipsis.
##
## Line 1: the cursor, the slot's name, then the place, the play time (h:mm) and the save date in local
## time. A slot without a usable save shows what is wrong in words there instead ("Empty"). Line 2 is for
## a backup only: it says the latest save is damaged and when the backup that loads instead was made. The
## night is not shown (D11: it is 0 until M9).

const SIZE := Vector2(400, 32)
## The labels' rectangles inside the row.
const NAME_RECT := Rect2(MenuStyle.CURSOR_WIDTH, 0, 62, MenuStyle.LABEL_HEIGHT)
const PLACE_RECT := Rect2(76, 0, 150, MenuStyle.LABEL_HEIGHT)
const TIME_RECT := Rect2(230, 0, 44, MenuStyle.LABEL_HEIGHT)
const DATE_RECT := Rect2(280, 0, 120, MenuStyle.LABEL_HEIGHT)
const STATUS_RECT := Rect2(76, 0, 324, MenuStyle.LABEL_HEIGHT)
## The note starts under the slot name: a backup's note with its date needs the width.
const NOTE_RECT := Rect2(MenuStyle.CURSOR_WIDTH, MenuStyle.ROW_PITCH, 390, MenuStyle.LABEL_HEIGHT)

var _cursor: Label
var _name: Label
var _place: Label
var _time: Label
var _date: Label
var _status: Label
var _note: Label
var _selected: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	_cursor = MenuStyle.label(self, "Cursor", Rect2(0, 0, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_2)
	_name = MenuStyle.label(self, "SlotName", NAME_RECT, PixelUi.BONE_1)
	_place = MenuStyle.label(self, "Place", PLACE_RECT, PixelUi.BONE_1)
	_time = MenuStyle.label(self, "Time", TIME_RECT, PixelUi.BONE_1, HORIZONTAL_ALIGNMENT_RIGHT)
	_date = MenuStyle.label(self, "Date", DATE_RECT, PixelUi.BONE_1, HORIZONTAL_ALIGNMENT_RIGHT)
	_status = MenuStyle.label(self, "Status", STATUS_RECT, PixelUi.BONE_1)
	_note = MenuStyle.label(self, "Note", NOTE_RECT, PixelUi.BONE_1)


## Fills the row for `summary`. `place` is the untranslated location name; `utc_offset_minutes` turns the
## UTC save time into local time.
func show_summary(slot_name: String, summary: SaveSlotSummary, place: String, utc_offset_minutes: int) -> void:
	_name.text = slot_name
	var has_save: bool = can_load(summary.status)
	var date: String = format_date(summary.saved_at_unix, utc_offset_minutes) if has_save else ""
	_place.text = tr(place) if has_save else ""
	_time.text = format_playtime(summary.playtime_seconds) if has_save else ""
	_date.text = date
	_status.text = "" if has_save else status_text(summary.status)
	_note.text = tr("Latest save damaged — loads the backup from %s") % date \
			if summary.status == SaveSlotSummary.Status.BACKUP else ""
	set_selected(_selected)


func set_selected(selected: bool) -> void:
	_selected = selected
	MenuStyle.mark(_cursor, _name, selected)
	for label: Label in [_place, _status]:
		label.add_theme_color_override(&"font_color",
				PixelUi.role_color(PixelUi.Role.PRIMARY if selected else PixelUi.Role.SECONDARY))


## Everything the row shows, as "Slot 1 | Study | 1:02 | 2026-11-02 21:04 | note": the visible texts in
## order, empty ones left out. For tests and logs.
func get_shown_text() -> String:
	var parts := PackedStringArray()
	for label: Label in [_name, _place, _time, _date, _status, _note]:
		if not label.text.is_empty():
			parts.append(label.text)
	return " | ".join(parts)


## What the slot holds in one line: "Study, 0:25, 2026-10-31 13:40", or the status ("Empty").
func describe() -> String:
	if not _status.text.is_empty():
		return _status.text
	return ", ".join(PackedStringArray([_place.text, _time.text, _date.text]))


func get_cursor() -> String:
	return _cursor.text


## What a slot without a usable save says on line 1.
func status_text(status: SaveSlotSummary.Status) -> String:
	match status:
		SaveSlotSummary.Status.EMPTY:
			return tr("Empty")
		SaveSlotSummary.Status.DAMAGED:
			return tr("Damaged — can't be loaded")
		SaveSlotSummary.Status.TOO_NEW:
			return tr("Made by a newer version")
	return ""


## True for READY and BACKUP: there is a save that loads (a backup loads the previous one).
static func can_load(status: SaveSlotSummary.Status) -> bool:
	return status == SaveSlotSummary.Status.READY or status == SaveSlotSummary.Status.BACKUP


## Whole hours and minutes: 3725 seconds is "1:02".
static func format_playtime(seconds: int) -> String:
	var minutes: int = floori(maxi(seconds, 0) / 60.0)
	return "%d:%02d" % [floori(minutes / 60.0), minutes % 60]


## The UTC unix time as local "YYYY-MM-DD HH:MM", shifted by `utc_offset_minutes`.
static func format_date(unix_utc: int, utc_offset_minutes: int) -> String:
	var local: Dictionary = Time.get_datetime_dict_from_unix_time(unix_utc + utc_offset_minutes * 60)
	return "%04d-%02d-%02d %02d:%02d" % [local["year"], local["month"], local["day"], local["hour"],
			local["minute"]]


## This machine's offset from UTC now, in minutes. Today's offset is used for every save, so a save made
## on the other side of a daylight-saving change shows an hour off; acceptable for a save list.
static func system_utc_offset_minutes() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0))
