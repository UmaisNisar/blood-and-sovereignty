extends GdUnitTestSuite
## ArtCheck: every rule passes on valid data and fails on deliberately invalid data. All images are
## built in memory; no files are written.

const NIGHT := Color("#2b3b5c")
const CANDLE := Color("#c9741f")
const DARK := Color("#0b0e1a")
const ALL_RULES: Array[String] = ["size", "grid", "palette", "pure_black_white", "alpha", "baseline"]

var _palette: ArtPalette


func before_test() -> void:
	_palette = ArtPalette.parse_gpl("GIMP Palette\n43 59 92 night\n201 116 31 candle\n11 14 26 dark\n")


## A transparent canvas holding a 10x20 figure whose lowest row is `feet_row`.
func _sprite(size: Vector2i = Vector2i(32, 32), feet_row: int = 30) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(11, feet_row - 19, 10, 20), NIGHT)
	image.set_pixel(15, feet_row - 15, CANDLE)
	return image


func _config(baseline: int = 30) -> Dictionary:
	return {"frame_size": Vector2i(32, 32), "grid": 16, "baseline": baseline}


func _status(image: Image, config: Dictionary, rule: String) -> String:
	return ArtCheck.status_of(ArtCheck.check(image, _palette, config), rule)


func test_valid_sprite_passes_every_rule() -> void:
	var results := ArtCheck.check(_sprite(), _palette, _config())
	for rule: String in ALL_RULES:
		assert_str(ArtCheck.status_of(results, rule)).is_equal(ArtCheck.PASS)
	assert_bool(ArtCheck.is_valid(results)).is_true()


# --- Dimensions and grid ---------------------------------------------------------------------------

func test_wrong_dimensions_fail_size() -> void:
	var results := ArtCheck.check(_sprite(Vector2i(32, 30), 28), _palette, _config(28))
	assert_str(ArtCheck.status_of(results, "size")).is_equal(ArtCheck.FAIL)
	assert_bool(ArtCheck.is_valid(results)).is_false()


func test_missing_frame_size_fails_size() -> void:
	assert_str(_status(_sprite(), {"grid": 16, "baseline": 30}, "size")).is_equal(ArtCheck.FAIL)


func test_sheet_of_whole_frames_passes_size() -> void:
	var sheet := Image.create_empty(64, 32, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(_sprite(), Rect2i(0, 0, 32, 32), Vector2i(0, 0))
	sheet.blit_rect(_sprite(), Rect2i(0, 0, 32, 32), Vector2i(32, 0))
	var results := ArtCheck.check(sheet, _palette, _config())
	assert_str(ArtCheck.status_of(results, "size")).is_equal(ArtCheck.PASS)
	assert_bool(ArtCheck.is_valid(results)).is_true()


func test_off_grid_image_fails_grid() -> void:
	var image := _sprite(Vector2i(20, 20), 18)
	var config := {"frame_size": Vector2i(20, 20), "grid": 16, "baseline": 18}
	assert_str(_status(image, config, "size")).is_equal(ArtCheck.PASS)
	assert_str(_status(image, config, "grid")).is_equal(ArtCheck.FAIL)


func test_grid_zero_is_skipped() -> void:
	assert_str(_status(_sprite(), {"frame_size": Vector2i(32, 32), "grid": 0}, "grid")).is_equal(ArtCheck.SKIPPED)


# --- Palette, black and white -----------------------------------------------------------------------

func test_off_palette_pixel_fails_palette() -> void:
	var image := _sprite()
	image.set_pixel(12, 20, Color8(200, 30, 30))
	var results := ArtCheck.check(image, _palette, _config())
	assert_str(ArtCheck.status_of(results, "palette")).is_equal(ArtCheck.FAIL)
	assert_str(str(results[2]["detail"])).contains("(12,20)")
	assert_bool(ArtCheck.is_valid(results)).is_false()


func test_pure_black_fails_even_if_the_palette_had_it() -> void:
	var with_black := ArtPalette.parse_gpl("GIMP Palette\n43 59 92 night\n201 116 31 candle\n0 0 0 black\n")
	var image := _sprite()
	image.set_pixel(12, 20, Color(0, 0, 0))
	var results := ArtCheck.check(image, with_black, _config())
	assert_str(ArtCheck.status_of(results, "palette")).is_equal(ArtCheck.PASS)
	assert_str(ArtCheck.status_of(results, "pure_black_white")).is_equal(ArtCheck.FAIL)


func test_pure_white_fails() -> void:
	var image := _sprite()
	image.set_pixel(12, 20, Color(1, 1, 1))
	assert_str(_status(image, _config(), "pure_black_white")).is_equal(ArtCheck.FAIL)


func test_fully_transparent_pixels_are_not_colour_checked() -> void:
	var image := _sprite()
	image.set_pixel(0, 0, Color(1, 0, 0, 0))
	assert_bool(ArtCheck.is_valid(ArtCheck.check(image, _palette, _config()))).is_true()


# --- Alpha ------------------------------------------------------------------------------------------

func test_semi_transparent_pixel_fails_alpha() -> void:
	var image := _sprite()
	image.set_pixel(12, 20, Color(NIGHT, 0.5))
	var results := ArtCheck.check(image, _palette, _config())
	assert_str(ArtCheck.status_of(results, "alpha")).is_equal(ArtCheck.FAIL)
	assert_bool(ArtCheck.is_valid(results)).is_false()


func test_soft_edge_pixel_outside_the_figure_fails_alpha() -> void:
	var image := _sprite()
	image.set_pixel(10, 20, Color(NIGHT, 0.2))
	assert_str(_status(image, _config(), "alpha")).is_equal(ArtCheck.FAIL)


# --- Feet baseline ----------------------------------------------------------------------------------

func test_matching_baseline_passes() -> void:
	assert_str(_status(_sprite(Vector2i(32, 32), 30), _config(30), "baseline")).is_equal(ArtCheck.PASS)


func test_baseline_off_by_one_fails() -> void:
	var results := ArtCheck.check(_sprite(Vector2i(32, 32), 29), _palette, _config(30))
	assert_str(ArtCheck.status_of(results, "baseline")).is_equal(ArtCheck.FAIL)
	assert_bool(ArtCheck.is_valid(results)).is_false()


func test_baseline_is_skipped_not_inferred_when_unconfigured() -> void:
	var results := ArtCheck.check(_sprite(Vector2i(32, 32), 29), _palette, _config(-1))
	assert_str(ArtCheck.status_of(results, "baseline")).is_equal(ArtCheck.SKIPPED)
	assert_bool(ArtCheck.is_valid(results)).is_true()


func test_baseline_is_checked_in_every_frame() -> void:
	var sheet := Image.create_empty(64, 32, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(_sprite(Vector2i(32, 32), 30), Rect2i(0, 0, 32, 32), Vector2i(0, 0))
	sheet.blit_rect(_sprite(Vector2i(32, 32), 31), Rect2i(0, 0, 32, 32), Vector2i(32, 0))
	var results := ArtCheck.check(sheet, _palette, _config(30))
	assert_str(ArtCheck.status_of(results, "baseline")).is_equal(ArtCheck.FAIL)
	assert_str(str(results[5]["detail"])).contains("(32,0)")


func test_empty_frames_do_not_fail_baseline() -> void:
	var sheet := Image.create_empty(64, 32, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(_sprite(), Rect2i(0, 0, 32, 32), Vector2i(0, 0))
	assert_str(_status(sheet, _config(30), "baseline")).is_equal(ArtCheck.PASS)


func test_baseline_outside_the_frame_fails() -> void:
	assert_str(_status(_sprite(), _config(40), "baseline")).is_equal(ArtCheck.FAIL)
