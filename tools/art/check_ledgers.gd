extends SceneTree
## Checks the asset ledgers, assets/ASSET_LICENSES.md and assets/PROVENANCE.md (see art_ledger.gd).
##
## godot --headless --path . -s res://tools/art/check_ledgers.gd -- [--release] [--root=<dir>]
##   --release      also check for a release build: every file under assets/ except assets/placeholder/
##                  (which the export preset leaves out) is release-approved, and every res://assets/...
##                  reference outside tests/, tools/, addons/ and .godot/ names an existing, release-approved
##                  asset (a referenced placeholder fails: it would ship)
##   --root=<dir>   project folder to check (default res://)
## Exit codes: 0 valid, 1 invalid (a rule failed), 2 bad arguments or unreadable ledgers.

const OPTIONS: PackedStringArray = ["release", "root"]


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var parsed := ArtCli.parse_args(OS.get_cmdline_user_args(), OPTIONS)
	if not parsed["error"].is_empty():
		return _usage(parsed["error"])
	var o: Dictionary = parsed["options"]
	if o.has("release") and not (o["release"] is bool):
		return _usage("--release takes no value")
	if o.has("root") and not (o["root"] is String):
		return _usage("--root needs a folder: --root=<dir>")
	var root := str(o.get("root", "res://"))
	var release := o.has("release")
	if not DirAccess.dir_exists_absolute(root):
		return _usage("--root '%s' is not a folder" % root)
	for ledger: String in [ArtLedger.LICENSES_PATH, ArtLedger.PROVENANCE_PATH]:
		if not FileAccess.file_exists(root.path_join(ledger)):
			return _usage("cannot read '%s'" % root.path_join(ledger))

	var results := ArtLedger.check(root, release)
	print("LEDGERS %s%s" % [root, " (release)" if release else ""])
	for r: Dictionary in results:
		print("  %-7s %-17s %s" % [str(r["status"]).to_upper(), r["rule"], r["detail"]])
	var valid := ArtCheck.is_valid(results)
	print("LEDGER_RESULT %s" % ("valid" if valid else "invalid"))
	return ArtCli.EXIT_OK if valid else ArtCli.EXIT_INVALID


func _usage(message: String) -> int:
	ArtCli.print_error(message)
	printerr("Usage: see the comment at the top of res://tools/art/check_ledgers.gd")
	return ArtCli.EXIT_USAGE
