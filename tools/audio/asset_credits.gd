class_name AssetCredits
extends RefCounted
## The asset credits (Art Bible §10 Process 3: "the credits screen is generated from or checked against the
## ledger"), generated from assets/ASSET_LICENSES.md into assets/CREDITS.md by tools/audio/make_credits.gd
## (M12, agent R). It covers every row of the ledger, art and audio alike, so there is one credits file.
##
## A row needs credit when the first code span of its "Licence or terms" cell starts with `CC-BY` or `OGA-BY`
## (CC-BY-SA would too). Its "Attribution text required" cell is the credit, verbatim. Third-party rows under
## any other licence (CC0) are thanked in a second list; project-made rows are not listed.
## The credits file sits next to the ledger it comes from; *.md under assets/ needs no ledger row and is not
## imported by Godot.

const CREDITS_PATH := "assets/CREDITS.md"
const PATH_COLUMN := "Path (file or folder)"
const COLUMNS: PackedStringArray = ["Path (file or folder)", "Method", "Source (URL or tool)", "Author",
		"Licence or terms", "Attribution text required", "Status"]
const CREDIT_PREFIXES: PackedStringArray = ["CC-BY", "OGA-BY"]


## The ledger's rows as dictionaries keyed by COLUMNS (plus "line"), or {"error": ...}.
static func rows(root: String) -> Dictionary:
	var table := ArtLedger._read_table(root.path_join(ArtLedger.LICENSES_PATH), "| Path")
	if not str(table["error"]).is_empty():
		return {"error": table["error"], "rows": []}
	var header: PackedStringArray = table["header"]
	var index := {}
	for name: String in COLUMNS:
		var column := header.find(name)
		if column < 0:
			return {"error": "%s: no '%s' column" % [ArtLedger.LICENSES_PATH, name], "rows": []}
		index[name] = column
	var list: Array[Dictionary] = []
	for entry: Dictionary in table["rows"]:
		var cells: PackedStringArray = entry["cells"]
		var row := {"line": entry["line"]}
		for name: String in COLUMNS:
			var column: int = index[name]
			row[name] = cells[column] if column < cells.size() else ""
		row["path"] = ArtLedger._first_code(row[PATH_COLUMN])
		if str(row["path"]).is_empty():
			continue
		row["licence"] = ArtLedger._first_code(row["Licence or terms"])
		row["method"] = ArtLedger._value(row["Method"])
		list.append(row)
	return {"error": "", "rows": list}


## Whether a ledger row's licence requires credit.
static func needs_credit(row: Dictionary) -> bool:
	var licence := str(row.get("licence", "")).to_upper()
	for prefix: String in CREDIT_PREFIXES:
		if licence.begins_with(prefix):
			return true
	return false


## The full text of assets/CREDITS.md for the ledger under `root`; "" when the ledger cannot be read.
static func generate(root: String) -> String:
	var parsed := rows(root)
	if not str(parsed["error"]).is_empty():
		return ""
	var credited: PackedStringArray = []
	var thanked: PackedStringArray = []
	for row: Dictionary in parsed["rows"]:
		if row["method"] != "third-party":
			continue
		var source := str(row["Source (URL or tool)"])
		if needs_credit(row):
			credited.append("- %s\n  Files: `%s`. Source: %s. Licence: `%s`." % [row["Attribution text required"], row["path"],
					source, row["licence"]])
		else:
			thanked.append("- %s: %s (`%s`, `%s`)" % [row["Author"], source, row["path"], row["licence"]])
	var lines: PackedStringArray = [
		"# Asset credits",
		"",
		"Generated from [ASSET_LICENSES.md](ASSET_LICENSES.md) by `tools/audio/make_credits.gd`; do not edit by hand.",
		"Regenerate it after any ledger change:",
		"`godot --headless --path . -s res://tools/audio/make_credits.gd`. The audio lint",
		"(`tests/m12/content_audio_lint.gd`) fails when it is out of date or a credit is missing.",
		"",
		"It lists every third-party asset in the project, whatever its status; only `release-approved` assets may",
		"ship (see the ledger).",
		"",
		"## Attribution required (CC BY, OGA-BY)",
		"",
	]
	lines.append_array(credited if not credited.is_empty() else PackedStringArray(["- (none)"]))
	lines.append_array(["", "## Also used, with thanks (CC0: no credit required)", ""])
	lines.append_array(thanked if not thanked.is_empty() else PackedStringArray(["- (none)"]))
	return "\n".join(lines) + "\n"
