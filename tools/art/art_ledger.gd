class_name ArtLedger
extends RefCounted
## Checks the asset ledgers (Art Bible §10, §11.1): assets/ASSET_LICENSES.md and assets/PROVENANCE.md
## against the files under assets/ and, for a release, against the assets the project references. Reads
## files under `root` only (res:// in normal use). Results use ArtCheck's {"rule", "status", "detail"}.
##
## Rules:
##   coverage    every file under assets/ (except *.import, *.uid, *.md, .gdignore) has a licence row,
##               for the file itself or for a folder (a path ending in "/") that holds it
##   rows        every licence row's path exists, appears in only one row, and its Method and Status are
##               allowed values
##   provenance  every licence row whose Method is not third-party has a PROVENANCE.md Assets row that
##               names its path in backticks, whose Method cell contains the same method, and, when the
##               licence Status is release-approved, whose last column (final approval) is filled in and
##               does not say "not approved"
##   release     (release only) both of:
##               - every file under assets/ (as for coverage) has a release-approved licence row, except
##                 files under assets/placeholder/, which the export preset leaves out of release builds;
##               - every "res://assets/..." string in a .tscn, .tres, .gd, .cfg or .godot file outside
##                 tests/, tools/, addons/ and .godot/ names an existing file whose licence row (exact, or
##                 the closest folder) is release-approved. This includes placeholders: referenced, they ship.
## When a ledger cannot be read, the only result is a "ledgers" FAIL.

const LICENSES_PATH := "assets/ASSET_LICENSES.md"
const PROVENANCE_PATH := "assets/PROVENANCE.md"
const METHODS: PackedStringArray = ["third-party", "generative-ai", "ai-assisted", "ai-referenced", "ai-pixel-map",
		"procedural", "human-made"]
const STATUSES: PackedStringArray = ["placeholder", "candidate", "release-approved"]
const RELEASE_STATUS := "release-approved"
const PLACEHOLDER_FOLDER := "assets/placeholder/"
const UNLEDGERED_SUFFIXES: PackedStringArray = [".import", ".uid", ".md"]
const REFERENCE_SUFFIXES: PackedStringArray = [".tscn", ".tres", ".gd", ".cfg", ".godot"]
const NOT_SHIPPED_FOLDERS: PackedStringArray = ["tests", "tools", "addons", ".godot"]
const REFERENCE_PATTERN := "res://assets/[^\"'\\s]+"


static func check(root: String, release: bool) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var licences := _read_table(root.path_join(LICENSES_PATH), "| Path")
	var provenance := _read_table(root.path_join(PROVENANCE_PATH), "| Asset id and path")
	for table: Dictionary in [licences, provenance]:
		if not table["error"].is_empty():
			results.append(_result("ledgers", ArtCheck.FAIL, table["error"]))
	if not results.is_empty():
		return results
	var parsed := _licence_rows(licences)
	if not parsed["error"].is_empty():
		results.append(_result("ledgers", ArtCheck.FAIL, parsed["error"]))
		return results
	var rows: Array[Dictionary] = parsed["rows"]
	_check_coverage(root, rows, results)
	_check_rows(root, rows, parsed["problems"], results)
	_check_provenance(rows, provenance, results)
	if release:
		_check_release(root, rows, results)
	else:
		results.append(_result("release", ArtCheck.SKIPPED, "only checked for a release (--release)"))
	return results


## The licence row that covers `path` (relative to root): the exact row, else the longest folder row
## holding it. {} when none does.
static func row_for(path: String, rows: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	for row: Dictionary in rows:
		var row_path: String = row["path"]
		if row_path == path:
			return row
		if row_path.ends_with("/") and path.begins_with(row_path) \
				and (best.is_empty() or row_path.length() > str(best["path"]).length()):
			best = row
	return best


static func _check_coverage(root: String, rows: Array[Dictionary], results: Array[Dictionary]) -> void:
	var files := _asset_files(root)
	var uncovered: PackedStringArray = []
	for path: String in files:
		if row_for(path, rows).is_empty():
			uncovered.append(path)
	if uncovered.is_empty():
		results.append(_result("coverage", ArtCheck.PASS, "%d asset file(s), all in the licence ledger" % files.size()))
	else:
		results.append(_result("coverage", ArtCheck.FAIL, "%d file(s) with no licence row: %s"
				% [uncovered.size(), ", ".join(uncovered)]))


static func _check_rows(root: String, rows: Array[Dictionary], problems: PackedStringArray,
		results: Array[Dictionary]) -> void:
	var lines_by_path: Dictionary = {}  # path -> Array of line numbers
	for row: Dictionary in rows:
		var path: String = row["path"]
		if not lines_by_path.has(path):
			lines_by_path[path] = []
		lines_by_path[path].append(row["line"])
		var where := "line %d `%s`" % [row["line"], path]
		var full := root.path_join(path)
		if not (DirAccess.dir_exists_absolute(full) if path.ends_with("/") else FileAccess.file_exists(full)):
			problems.append("%s: path does not exist" % where)
		if not METHODS.has(row["method"]):
			problems.append("%s: Method '%s' is not one of %s" % [where, row["method"], ", ".join(METHODS)])
		if not STATUSES.has(row["status"]):
			problems.append("%s: Status '%s' is not one of %s" % [where, row["status"], ", ".join(STATUSES)])
	for path: String in lines_by_path:
		var lines: Array = lines_by_path[path]
		if lines.size() > 1:
			var numbers: PackedStringArray = []
			for line: int in lines:
				numbers.append(str(line))
			problems.append("`%s` has %d rows (lines %s)" % [path, lines.size(), ", ".join(numbers)])
	if problems.is_empty():
		results.append(_result("rows", ArtCheck.PASS, "%d licence row(s) valid" % rows.size()))
	else:
		results.append(_result("rows", ArtCheck.FAIL, "; ".join(problems)))


static func _check_provenance(rows: Array[Dictionary], provenance: Dictionary, results: Array[Dictionary]) -> void:
	var header: PackedStringArray = provenance["header"]
	var method_column := header.find("Method")
	var approval_column := header.size() - 1
	var problems: PackedStringArray = []
	var checked := 0
	for row: Dictionary in rows:
		if row["method"] == "third-party":
			continue
		checked += 1
		var needle := "`%s`" % row["path"]
		var cells: PackedStringArray = []
		for entry: Dictionary in provenance["rows"]:
			var candidate: PackedStringArray = entry["cells"]
			if not candidate.is_empty() and candidate[0].contains(needle):
				cells = candidate
				break
		if cells.is_empty():
			problems.append("line %d %s: no PROVENANCE.md Assets row" % [row["line"], needle])
			continue
		var method := _cell(cells, method_column) if method_column >= 0 else ""
		if not method.contains(row["method"]):
			problems.append("%s: PROVENANCE.md Method '%s' does not match the licence Method '%s'"
					% [needle, method, row["method"]])
		var approval := _cell(cells, approval_column)
		if row["status"] == RELEASE_STATUS and (approval.is_empty() or approval.to_lower().contains("not approved")):
			problems.append("%s: release-approved, but the PROVENANCE.md final approval is '%s'" % [needle, approval])
	if problems.is_empty():
		results.append(_result("provenance", ArtCheck.PASS, "%d made-for-project row(s), all in PROVENANCE.md" % checked))
	else:
		results.append(_result("provenance", ArtCheck.FAIL, "; ".join(problems)))


static func _check_release(root: String, rows: Array[Dictionary], results: Array[Dictionary]) -> void:
	var references: Dictionary = {}  # "res://assets/..." -> PackedStringArray of referencing files
	_collect_references(root, "", references)
	var problems: PackedStringArray = []
	var shipped := 0
	for path: String in _asset_files(root):
		if path.begins_with(PLACEHOLDER_FOLDER):
			continue
		shipped += 1
		var row := row_for(path, rows)
		if row.is_empty():
			problems.append("%s (ships with the export): no licence row" % path)
		elif row["status"] != RELEASE_STATUS:
			problems.append("%s (ships with the export): status is '%s', not %s" % [path, row["status"], RELEASE_STATUS])
	for reference: String in references:
		var path := reference.trim_prefix("res://").get_slice("::", 0)
		var by := "%s (in %s)" % [reference, ", ".join(references[reference])]
		var full := root.path_join(path)
		var is_dir := DirAccess.dir_exists_absolute(full)
		if not is_dir and not FileAccess.file_exists(full):
			problems.append("%s: file is missing" % by)
			continue
		var row := row_for(path.trim_suffix("/") + "/" if is_dir else path, rows)
		if row.is_empty():
			problems.append("%s: no licence row" % by)
		elif row["status"] != RELEASE_STATUS:
			problems.append("%s: status is '%s', not %s" % [by, row["status"], RELEASE_STATUS])
	if problems.is_empty():
		results.append(_result("release", ArtCheck.PASS, "%d shipped asset file(s) and %d reference(s), all release-approved"
				% [shipped, references.size()]))
	else:
		results.append(_result("release", ArtCheck.FAIL, "; ".join(problems)))


## Every file under root/assets/ that needs a licence row (not *.import, *.uid, *.md or .gdignore), as
## paths relative to root.
static func _asset_files(root: String) -> PackedStringArray:
	var files: PackedStringArray = []
	_list_files(root, "assets", files)
	var ledgered: PackedStringArray = []
	for path: String in files:
		var file := path.get_file()
		if file != ".gdignore" and not UNLEDGERED_SUFFIXES.has("." + file.get_extension()):
			ledgered.append(path)
	return ledgered


## Appends every file under root/`relative` to `files`, as paths relative to root.
static func _list_files(root: String, relative: String, files: PackedStringArray) -> void:
	var dir := DirAccess.open(root.path_join(relative))
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_list_files(root, relative.path_join(sub), files)
	for file: String in dir.get_files():
		files.append(relative.path_join(file))


static func _collect_references(root: String, relative: String, references: Dictionary) -> void:
	var dir := DirAccess.open(root.path_join(relative))
	if dir == null:
		return
	for sub: String in dir.get_directories():
		if relative.is_empty() and NOT_SHIPPED_FOLDERS.has(sub):
			continue
		_collect_references(root, relative.path_join(sub), references)
	var pattern := RegEx.create_from_string(REFERENCE_PATTERN)
	for file: String in dir.get_files():
		if not REFERENCE_SUFFIXES.has("." + file.get_extension()):
			continue
		var source := relative.path_join(file)
		for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(root.path_join(source))):
			var reference := found.get_string()
			var by: PackedStringArray = references.get(reference, PackedStringArray())
			if not by.has(source):
				by.append(source)
				references[reference] = by  # packed arrays are copied, so store it back


## Turns the licence table into rows {"path", "method", "status", "line"}. Placeholder rows (no backticked
## path, text in _italics_ or empty) are skipped; any other row without a path is reported in "problems".
static func _licence_rows(table: Dictionary) -> Dictionary:
	var header: PackedStringArray = table["header"]
	var columns: Array[int] = []
	for name: String in ["Path (file or folder)", "Method", "Status"]:
		var index := header.find(name)
		if index < 0:
			return {"error": "%s: no '%s' column" % [LICENSES_PATH, name]}
		columns.append(index)
	var rows: Array[Dictionary] = []
	var problems: PackedStringArray = []
	for entry: Dictionary in table["rows"]:
		var cells: PackedStringArray = entry["cells"]
		var path_cell := _cell(cells, columns[0])
		var path := _first_code(path_cell)
		if path.is_empty():
			if not (path_cell.is_empty() or (path_cell.begins_with("_") and path_cell.ends_with("_"))):
				problems.append("line %d: no `path` in the Path column" % entry["line"])
			continue
		rows.append({"path": path, "method": _value(_cell(cells, columns[1])), "status": _value(_cell(cells, columns[2])),
				"line": entry["line"]})
	return {"rows": rows, "problems": problems, "error": ""}


static func _cell(cells: PackedStringArray, index: int) -> String:
	return cells[index] if index < cells.size() else ""


## Reads the first Markdown pipe table whose header line starts with `header_prefix`.
## Returns {"header": PackedStringArray, "rows": Array of {"cells", "line"}, "error": String}.
static func _read_table(path: String, header_prefix: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": "cannot read '%s' (%s)" % [path, error_string(FileAccess.get_open_error())]}
	var lines := file.get_as_text().replace("\r", "").split("\n")
	var header: PackedStringArray = []
	var rows: Array[Dictionary] = []
	for n: int in lines.size():
		var text := lines[n].strip_edges()
		if header.is_empty():
			if text.begins_with(header_prefix):
				header = _cells(text)
			continue
		if not text.begins_with("|"):
			break
		var cells := _cells(text)
		if "".join(cells).replace("-", "").replace(":", "").is_empty():
			continue  # the |---|---| separator
		rows.append({"cells": cells, "line": n + 1})
	if header.is_empty():
		return {"error": "%s: no table whose header starts with '%s'" % [path, header_prefix]}
	return {"header": header, "rows": rows, "error": ""}


## The cells of one table line; "\|" inside a cell is kept as "|".
static func _cells(line: String) -> PackedStringArray:
	var inner := line.trim_prefix("|").trim_suffix("|").replace("\\|", char(1))
	var cells: PackedStringArray = []
	for cell: String in inner.split("|"):
		cells.append(cell.replace(char(1), "|").strip_edges())
	return cells


## The text of the first `code span` in `text`, or "".
static func _first_code(text: String) -> String:
	var start := text.find("`")
	var end := text.find("`", start + 1) if start >= 0 else -1
	return text.substr(start + 1, end - start - 1).strip_edges() if end > start else ""


## A Method or Status cell: its first code span if it has one, else its whole text.
static func _value(text: String) -> String:
	var code := _first_code(text)
	return code if not code.is_empty() else text


static func _result(rule: String, status: String, detail: String) -> Dictionary:
	return {"rule": rule, "status": status, "detail": detail}
