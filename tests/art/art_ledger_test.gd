extends GdUnitTestSuite
## ArtLedger: coverage, rows, provenance and release, each passing on valid ledgers and failing on
## deliberately broken ones. Every test builds a small project in a temp folder under user:// and removes
## it afterwards.

const LICENCE_HEADER := "| Path (file or folder) | Method | Source (URL or tool) | Author | Licence or terms | Verified (date, archived proof) | Attribution text required | Modifications | Status | Added (date) |\n|---|---|---|---|---|---|---|---|---|---|\n"
const PROVENANCE_HEADER := "| Asset id and path | Method | Tool or code (and who wrote the code) | Created (date) | Prompt and settings, or code reference | Reference inputs (own approved images only) | Manual modifications (what, by whom, time) | Steam classification | Final approval (owner, date) or \"not approved\" |\n|---|---|---|---|---|---|---|---|---|\n"

var _root: String


func before_test() -> void:
	_root = create_temp_dir("art_ledger_test")


func after_test() -> void:
	GdUnitFileAccess.delete_directory(_root)


func _write(relative: String, text: String) -> void:
	var path := _root.path_join(relative)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## One licence row: `path`, method, status.
func _licence_row(path: String, method: String, status: String) -> String:
	return "| `%s` | `%s` | Claude | Claude | project | 2026-11-01 | none | none | `%s` | 2026-11-01 |\n" % [path, method, status]


## One PROVENANCE.md Assets row for `path`; `approval` is the last (final approval) column.
func _provenance_row(path: String, method: String = "procedural", approval: String = "Not approved (`candidate`)") -> String:
	return "| `id`: `%s` (source: x.txt) | `%s`: by Claude | Claude | 2026-11-01 | plan | none | none | No | %s |\n" % [
			path, method, approval]


## Licence rows start on line 7 of ASSET_LICENSES.md.
func _ledgers(licence_rows: String, provenance_rows: String = "") -> void:
	_write("assets/ASSET_LICENSES.md", "# Asset Licence Ledger\n\nIntro text.\n\n" + LICENCE_HEADER
			+ (licence_rows if not licence_rows.is_empty() else "| _(none yet)_ | | | | | | | | | |\n") + "\nAfter.\n")
	_write("assets/PROVENANCE.md", "# Asset Provenance Ledger\n\n## Assets\n\n" + PROVENANCE_HEADER
			+ (provenance_rows if not provenance_rows.is_empty() else "| _(none yet)_ | | | | | | | | |\n"))


func _detail(results: Array[Dictionary], rule: String) -> String:
	for r: Dictionary in results:
		if r["rule"] == rule:
			return r["detail"]
	return ""


func test_empty_ledgers_with_placeholder_rows_pass() -> void:
	_ledgers("")
	var results := ArtLedger.check(_root, false)
	for rule: String in ["coverage", "rows", "provenance"]:
		assert_str(ArtCheck.status_of(results, rule)).is_equal(ArtCheck.PASS)
	assert_str(ArtCheck.status_of(results, "release")).is_equal(ArtCheck.SKIPPED)
	assert_bool(ArtCheck.is_valid(results)).is_true()


func test_missing_ledger_fails() -> void:
	_write("assets/ASSET_LICENSES.md", "# Asset Licence Ledger\n\n" + LICENCE_HEADER)
	var results := ArtLedger.check(_root, false)
	assert_str(ArtCheck.status_of(results, "ledgers")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "ledgers")).contains("PROVENANCE.md")


# --- Coverage ---------------------------------------------------------------------------------------

func test_every_asset_file_needs_a_row() -> void:
	_write("assets/sprites/adrian.png", "png")
	_write("assets/sprites/stray.png", "png")
	_write("assets/sprites/adrian.png.import", "import")
	_write("assets/sprites/notes.md", "notes")
	_write("assets/sprites/.gdignore", "")
	_ledgers(_licence_row("assets/sprites/adrian.png", "procedural", "candidate"), _provenance_row("assets/sprites/adrian.png"))
	var results := ArtLedger.check(_root, false)
	assert_str(ArtCheck.status_of(results, "coverage")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "coverage")).is_equal("1 file(s) with no licence row: assets/sprites/stray.png")


func test_a_folder_row_covers_the_files_inside_it() -> void:
	_write("assets/tiles/a.png", "png")
	_write("assets/tiles/deep/b.png", "png")
	_ledgers(_licence_row("assets/tiles/", "third-party", "placeholder"))
	var results := ArtLedger.check(_root, false)
	assert_str(ArtCheck.status_of(results, "coverage")).is_equal(ArtCheck.PASS)
	assert_bool(ArtCheck.is_valid(results)).is_true()


# --- Rows -------------------------------------------------------------------------------------------

func test_bad_rows_are_all_reported() -> void:
	_write("assets/a.png", "png")
	_ledgers(_licence_row("assets/a.png", "ai-generated", "approved") + _licence_row("assets/gone.png", "human-made", "candidate")
			+ "| no path here | `procedural` | | | | | | | `candidate` | |\n",
			_provenance_row("assets/a.png", "ai-generated") + _provenance_row("assets/gone.png", "human-made"))
	var results := ArtLedger.check(_root, false)
	var detail := _detail(results, "rows")
	assert_str(ArtCheck.status_of(results, "rows")).is_equal(ArtCheck.FAIL)
	assert_str(detail).contains("Method 'ai-generated'")
	assert_str(detail).contains("Status 'approved'")
	assert_str(detail).contains("`assets/gone.png`: path does not exist")
	assert_str(detail).contains("no `path` in the Path column")


func test_duplicate_rows_for_one_path_fail() -> void:
	_write("assets/a.png", "png")
	_ledgers(_licence_row("assets/a.png", "procedural", "candidate") + _licence_row("assets/a.png", "procedural", "release-approved"),
			_provenance_row("assets/a.png"))
	var results := ArtLedger.check(_root, false)
	assert_str(ArtCheck.status_of(results, "rows")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "rows")).is_equal("`assets/a.png` has 2 rows (lines 7, 8)")


# --- Provenance -------------------------------------------------------------------------------------

func test_made_for_project_rows_need_provenance_and_third_party_rows_do_not() -> void:
	_write("assets/made.png", "png")
	_write("assets/bought.png", "png")
	var rows := _licence_row("assets/made.png", "ai-assisted", "candidate") + _licence_row("assets/bought.png", "third-party", "candidate")
	_ledgers(rows)
	var results := ArtLedger.check(_root, false)
	assert_str(ArtCheck.status_of(results, "provenance")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "provenance")).contains("`assets/made.png`")
	assert_str(_detail(results, "provenance")).not_contains("bought")
	_ledgers(rows, _provenance_row("assets/made.png", "ai-assisted"))
	assert_str(ArtCheck.status_of(ArtLedger.check(_root, false), "provenance")).is_equal(ArtCheck.PASS)


func test_ai_pixel_map_is_an_allowed_method_and_must_match_provenance() -> void:
	_write("assets/made.png", "png")
	_ledgers(_licence_row("assets/made.png", "ai-pixel-map", "candidate"), _provenance_row("assets/made.png", "ai-pixel-map"))
	var results := ArtLedger.check(_root, false)
	assert_str(ArtCheck.status_of(results, "rows")).is_equal(ArtCheck.PASS)
	assert_str(ArtCheck.status_of(results, "provenance")).is_equal(ArtCheck.PASS)
	_ledgers(_licence_row("assets/made.png", "ai-pixel-map", "candidate"), _provenance_row("assets/made.png", "procedural"))
	assert_str(ArtCheck.status_of(ArtLedger.check(_root, false), "provenance")).is_equal(ArtCheck.FAIL)


func test_provenance_method_must_match_the_licence_method() -> void:
	_write("assets/made.png", "png")
	_ledgers(_licence_row("assets/made.png", "procedural", "candidate"), _provenance_row("assets/made.png", "generative-ai"))
	var results := ArtLedger.check(_root, false)
	assert_str(ArtCheck.status_of(results, "provenance")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "provenance")).contains(
			"`assets/made.png`: PROVENANCE.md Method '`generative-ai`: by Claude' does not match the licence Method 'procedural'")


func test_release_approved_needs_a_final_approval_in_provenance() -> void:
	_write("assets/made.png", "png")
	var licence := _licence_row("assets/made.png", "procedural", "release-approved")
	for approval: String in ["Not approved (`candidate`)", "not approved", ""]:
		_ledgers(licence, _provenance_row("assets/made.png", "procedural", approval))
		var results := ArtLedger.check(_root, false)
		assert_str(ArtCheck.status_of(results, "provenance")).is_equal(ArtCheck.FAIL)
		assert_str(_detail(results, "provenance")).contains("release-approved, but the PROVENANCE.md final approval is")
	_ledgers(licence, _provenance_row("assets/made.png", "procedural", "Owner, 2026-11-02"))
	assert_str(ArtCheck.status_of(ArtLedger.check(_root, false), "provenance")).is_equal(ArtCheck.PASS)


# --- Release ----------------------------------------------------------------------------------------

func test_release_fails_on_a_candidate_reference_and_passes_once_approved() -> void:
	_write("assets/sprites/adrian.png", "png")
	_write("scenes/main.tscn", "[ext_resource type=\"Texture2D\" path=\"res://assets/sprites/adrian.png\" id=\"1\"]\n")
	_write("tests/probe.gd", "const T := preload(\"res://assets/sprites/missing.png\")\n")  # tests/ never ships
	_ledgers(_licence_row("assets/sprites/adrian.png", "procedural", "candidate"), _provenance_row("assets/sprites/adrian.png"))
	var results := ArtLedger.check(_root, true)
	assert_str(ArtCheck.status_of(results, "release")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "release")).contains(
			"res://assets/sprites/adrian.png (in scenes/main.tscn): status is 'candidate', not release-approved")
	assert_str(_detail(results, "release")).not_contains("missing.png")
	assert_bool(ArtCheck.is_valid(results)).is_false()  # what check_ledgers.gd prints as LEDGER_RESULT invalid
	assert_str(ArtCheck.status_of(ArtLedger.check(_root, false), "release")).is_equal(ArtCheck.SKIPPED)

	_ledgers(_licence_row("assets/sprites/adrian.png", "procedural", "release-approved"),
			_provenance_row("assets/sprites/adrian.png", "procedural", "Owner, 2026-11-02"))
	results = ArtLedger.check(_root, true)
	assert_str(ArtCheck.status_of(results, "release")).is_equal(ArtCheck.PASS)
	assert_bool(ArtCheck.is_valid(results)).is_true()


func test_release_fails_on_missing_and_unledgered_references() -> void:
	_write("assets/a.png", "png")
	_write("assets/b.png", "png")
	_write("scripts/game.gd", "const A := preload(\"res://assets/a.png\")\nconst G := \"res://assets/gone.png\"\n")
	_write("project.godot", "config/icon=\"res://assets/b.png\"\n")
	_ledgers(_licence_row("assets/a.png", "third-party", "release-approved"))
	var results := ArtLedger.check(_root, true)
	var detail := _detail(results, "release")
	assert_str(ArtCheck.status_of(results, "release")).is_equal(ArtCheck.FAIL)
	assert_str(detail).contains("res://assets/gone.png (in scripts/game.gd): file is missing")
	assert_str(detail).contains("res://assets/b.png (in project.godot): no licence row")
	assert_str(detail).not_contains("res://assets/a.png")


func test_release_uses_the_closest_folder_row() -> void:
	_write("assets/tiles/a.png", "png")
	_write("assets/tiles/test/b.png", "png")
	_write("levels/hall.tres", "path=\"res://assets/tiles/a.png\"\npath=\"res://assets/tiles/test/b.png\"\n")
	_ledgers(_licence_row("assets/tiles/", "third-party", "release-approved")
			+ _licence_row("assets/tiles/test/", "third-party", "placeholder"))
	var detail := _detail(ArtLedger.check(_root, true), "release")
	assert_str(detail).contains("res://assets/tiles/test/b.png (in levels/hall.tres): status is 'placeholder', not release-approved")
	assert_str(detail).not_contains("tiles/a.png")


func test_release_fails_on_every_unapproved_asset_file_even_unreferenced() -> void:
	_write("assets/sprites/unused.png", "png")
	_ledgers(_licence_row("assets/sprites/unused.png", "procedural", "candidate"), _provenance_row("assets/sprites/unused.png"))
	var results := ArtLedger.check(_root, true)
	assert_str(ArtCheck.status_of(results, "release")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "release")).is_equal(
			"assets/sprites/unused.png (ships with the export): status is 'candidate', not release-approved")


func test_release_skips_unreferenced_placeholders_but_not_referenced_ones() -> void:
	_write("assets/placeholder/grey.png", "png")
	_write("assets/placeholder/box.png", "png")
	_ledgers(_licence_row("assets/placeholder/", "procedural", "placeholder"), _provenance_row("assets/placeholder/"))
	var results := ArtLedger.check(_root, true)
	assert_str(ArtCheck.status_of(results, "release")).is_equal(ArtCheck.PASS)
	assert_bool(ArtCheck.is_valid(results)).is_true()

	_write("scenes/room.tscn", "[ext_resource type=\"Texture2D\" path=\"res://assets/placeholder/box.png\" id=\"1\"]\n")
	var detail := _detail(ArtLedger.check(_root, true), "release")
	assert_str(detail).is_equal(
			"res://assets/placeholder/box.png (in scenes/room.tscn): status is 'placeholder', not release-approved")
