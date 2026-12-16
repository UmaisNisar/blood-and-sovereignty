extends SceneTree
## Writes assets/CREDITS.md from assets/ASSET_LICENSES.md (AssetCredits, tools/audio/asset_credits.gd).
##
## godot --headless --path . -s res://tools/audio/make_credits.gd
## Exit codes: 0 written (or unchanged), 1 the ledger could not be read or the file could not be written.


func _initialize() -> void:
	var text := AssetCredits.generate("res://")
	if text.is_empty():
		printerr("MAKE_CREDITS: cannot read %s" % ArtLedger.LICENSES_PATH)
		quit(1)
		return
	var path := "res://" + AssetCredits.CREDITS_PATH
	if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == text:
		print("unchanged ", path)
		quit(0)
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("MAKE_CREDITS: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		quit(1)
		return
	file.store_string(text)
	file.close()
	print("saved ", path)
	quit(0)
