class_name SaveFile
extends RefCounted
## Reading and writing one save file (M6 plan D2, D3). Pure file work: no game state, no autoloads.
##
## Writing is atomic, with a backup of the previous save:
##   1. write `<file>.tmp`, flush and close it, then read it back and parse it;
##   2. if the current file is a good save, it becomes `<file>.bak` (replacing an older backup); a damaged
##      current file is deleted instead, so it never pushes a good backup out;
##   3. move the `.tmp` into place.
## A process crash or an error at any point leaves the last good save as the file or as the `.bak`. A
## power cut is covered only as far as the OS has written its cache: flush() hands the bytes to the OS but
## is not an fsync, and GDScript can't force one, so after a power cut the newest file may be incomplete.
## The read-back check and the `.bak` make that case recoverable (the slot reads as BACKUP), not certain.
##
## Why nothing is ever renamed onto an existing file: on Windows, Godot 4.7.2's DirAccess.rename deletes
## an existing target first and then moves, and the target stays deleted when the move fails (a missing
## or locked source). That is neither atomic nor safe, so every target is removed explicitly, in an order
## that keeps a good copy on disk (verified with a scratch project and pinned in save_atomic_test.gd).

## The steps of write_atomic(), for the test seam `crash_before`.
enum Step {
	NONE,
	WRITE_TEMP,  ## Write and verify `<file>.tmp`.
	REMOVE_OLD_BACKUP,  ## Delete the older `.bak` (only when the current file is good).
	MOVE_TO_BACKUP,  ## Move the current file to `.bak`.
	REMOVE_DAMAGED,  ## Delete a damaged current file (the `.bak`, if any, stays).
	MOVE_INTO_PLACE,  ## Move the `.tmp` to the file's name.
}

const TEMP_SUFFIX := ".tmp"
const BACKUP_SUFFIX := ".bak"
## Some editors start UTF-8 files with this mark; it is not part of the JSON.
const _UTF8_BOM := [0xEF, 0xBB, 0xBF]

## Tests only: stop just before this step and return ERR_FILE_CANT_WRITE, leaving the files exactly as a
## process crash at that point would.
var crash_before: Step = Step.NONE


## What a read found: `error` is OK, ERR_FILE_NOT_FOUND or ERR_FILE_CORRUPT (later checks by the caller add
## their own); `reason` says why in words, for logs. `version` is free for the caller (SaveManager keeps
## the file's save_version there, before migration).
class ReadResult extends RefCounted:
	var error: Error = OK
	var reason: String = ""
	var data: Dictionary = {}
	var version: int = 0

	func fail(code: Error, why: String) -> ReadResult:
		error = code
		reason = why
		data = {}
		return self


## Reads `path` as a JSON object without trusting it: missing, empty, larger than `max_bytes`, not valid
## UTF-8, not JSON, or JSON that isn't an object all fail before anything else looks at it.
static func read_dictionary(path: String, max_bytes: int) -> ReadResult:
	var result := ReadResult.new()
	if not FileAccess.file_exists(path):
		return result.fail(ERR_FILE_NOT_FOUND, "no file")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return result.fail(ERR_FILE_CORRUPT, "can't open (%s)" % error_string(FileAccess.get_open_error()))
	var length := file.get_length()
	if length == 0:
		return result.fail(ERR_FILE_CORRUPT, "empty file")
	if length > max_bytes:
		return result.fail(ERR_FILE_CORRUPT, "%d bytes, over the %d-byte limit" % [length, max_bytes])
	var bytes := file.get_buffer(length)
	file.close()
	if bytes.size() != length:
		return result.fail(ERR_FILE_CORRUPT, "short read")
	if bytes.size() >= 3 and bytes[0] == _UTF8_BOM[0] and bytes[1] == _UTF8_BOM[1] and bytes[2] == _UTF8_BOM[2]:
		bytes = bytes.slice(3)
	var text := bytes.get_string_from_utf8()
	# Decoding replaces bad bytes (and stops at a NUL); only valid UTF-8 encodes back to the same bytes.
	if text.to_utf8_buffer() != bytes:
		return result.fail(ERR_FILE_CORRUPT, "not valid UTF-8 text")
	var json := JSON.new()
	if json.parse(text) != OK:
		return result.fail(ERR_FILE_CORRUPT,
				"not JSON (line %d: %s)" % [json.get_error_line(), json.get_error_message()])
	if not json.data is Dictionary:
		return result.fail(ERR_FILE_CORRUPT, "the JSON is not an object")
	result.data = json.data
	return result


## Writes `text` (a JSON object) to `path` atomically, keeping the previous save as `<path>.bak` when
## `current_is_good`. Returns OK or ERR_FILE_CANT_WRITE; on an error the last good save is still on disk
## (as the file or as the `.bak`). A leftover `.tmp` from an interrupted save is replaced.
func write_atomic(path: String, text: String, current_is_good: bool, max_bytes: int) -> Error:
	var temp := path + TEMP_SUFFIX
	var backup := path + BACKUP_SUFFIX
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return _fail("can't create the folder %s (%s)" % [path.get_base_dir(), error_string(error)])

	if crash_before == Step.WRITE_TEMP:
		return ERR_FILE_CANT_WRITE
	error = _write_verified(temp, text, max_bytes)
	if error != OK:
		_remove_if_present(temp)
		return error

	if FileAccess.file_exists(path):
		if current_is_good:
			if FileAccess.file_exists(backup):
				if crash_before == Step.REMOVE_OLD_BACKUP:
					return ERR_FILE_CANT_WRITE
				# Safe: the current file is a good save, and it stays until it has become the backup.
				if DirAccess.remove_absolute(backup) != OK:
					_remove_if_present(temp)
					return _fail("can't replace the old backup %s" % backup)
			if crash_before == Step.MOVE_TO_BACKUP:
				return ERR_FILE_CANT_WRITE
			if DirAccess.rename_absolute(path, backup) != OK or FileAccess.file_exists(path):
				_remove_if_present(temp)
				return _fail("can't move %s to its backup" % path)
		else:
			if crash_before == Step.REMOVE_DAMAGED:
				return ERR_FILE_CANT_WRITE
			# The current file is no save worth keeping; the backup, if any, stays the last good one.
			if DirAccess.remove_absolute(path) != OK:
				_remove_if_present(temp)
				return _fail("can't remove the damaged %s" % path)

	if crash_before == Step.MOVE_INTO_PLACE:
		return ERR_FILE_CANT_WRITE
	# Nothing is at `path` now, so the rename can't delete anything (see the top of this script). If it
	# fails, the verified .tmp stays (the next save replaces it) and the .bak still holds the last save.
	if DirAccess.rename_absolute(temp, path) != OK or not FileAccess.file_exists(path):
		return _fail("can't move %s into place" % temp)
	return OK


## Writes, flushes and closes `temp` (WRITE truncates a leftover one), then reads it back: the bytes must
## match and parse as a JSON object.
static func _write_verified(temp: String, text: String, max_bytes: int) -> Error:
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return _fail("can't open %s (%s)" % [temp, error_string(FileAccess.get_open_error())])
	var stored := file.store_string(text)
	# Hands the bytes to the OS (enough for a process crash); not a disk sync (see the top of the script).
	file.flush()
	var write_error := file.get_error()
	file.close()
	if not stored or write_error != OK:
		return _fail("writing %s failed (%s)" % [temp, error_string(write_error)])
	var check := read_dictionary(temp, max_bytes)
	if check.error != OK:
		return _fail("%s didn't read back: %s" % [temp, check.reason])
	if FileAccess.get_file_as_bytes(temp) != text.to_utf8_buffer():
		return _fail("%s didn't read back as written" % temp)
	return OK


static func _remove_if_present(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _fail(why: String) -> Error:
	if OS.is_debug_build():
		print("[save] write failed: %s" % why)
	return ERR_FILE_CANT_WRITE
