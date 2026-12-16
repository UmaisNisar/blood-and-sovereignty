class_name SaveSlotSummary
extends RefCounted
## What a save or load menu shows for one slot, read without loading it (M6 plan). Built by SaveManager.

enum Status {
	EMPTY,  ## No save in this slot.
	READY,  ## A valid save; can be loaded.
	BACKUP,  ## The latest save is damaged, but the previous one (the backup) is valid; loading uses it.
	DAMAGED,  ## Neither the save nor a backup can be read. Can't be loaded; saving over it is allowed.
	TOO_NEW,  ## Made by a newer version of the game (save_version above SaveManager.SAVE_VERSION).
}

var slot: int = 0
var status: Status = Status.EMPTY
## The fields below are filled for READY and BACKUP (from the file that would be loaded).
var location_id: StringName = &""
## Unix time, UTC.
var saved_at_unix: int = 0
var playtime_seconds: int = 0
var night: int = 0
var save_version: int = 0
