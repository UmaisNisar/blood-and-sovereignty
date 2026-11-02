extends GdUnitTestSuite
## ArtCheck "pixel_scale" (upscaled art) and "frames" (frame consistency across a sheet row): each passes
## on valid data and fails on deliberately invalid data. All images are built in memory.

const NIGHT := Color("#2b3b5c")
const CANDLE := Color("#c9741f")
const DARK := Color("#0b0e1a")
const FRAME := Vector2i(32, 32)

var _palette: ArtPalette


func before_test() -> void:
	_palette = ArtPalette.parse_gpl("GIMP Palette\n43 59 92 night\n201 116 31 candle\n11 14 26 dark\n")


## A 32x32 frame holding an 8 px wide figure from row `top` down to row 30, starting at column `left`.
func _figure(top: int = 10, left: int = 12) -> Image:
	var image := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(left, top, 8, 31 - top), NIGHT)
	image.set_pixel(left + 3, top + 4, CANDLE)
	return image


## A sheet whose rows are the given lists of frames.
func _sheet(rows: Array[Array]) -> Image:
	var sheet := Image.create_empty(FRAME.x * rows[0].size(), FRAME.y * rows.size(), false, Image.FORMAT_RGBA8)
	for r: int in rows.size():
		for c: int in rows[r].size():
			sheet.blit_rect(rows[r][c], Rect2i(Vector2i.ZERO, FRAME), Vector2i(c * FRAME.x, r * FRAME.y))
	return sheet


func _check(image: Image, extra: Dictionary = {}) -> Array[Dictionary]:
	var config := {"frame_size": FRAME, "grid": 16, "baseline": 30}
	config.merge(extra, true)
	return ArtCheck.check(image, _palette, config)


func _detail(results: Array[Dictionary], rule: String) -> String:
	for r: Dictionary in results:
		if r["rule"] == rule:
			return r["detail"]
	return ""


# --- Pixel scale ------------------------------------------------------------------------------------

func test_native_resolution_art_passes_pixel_scale() -> void:
	var results := _check(_figure())
	assert_str(ArtCheck.status_of(results, "pixel_scale")).is_equal(ArtCheck.PASS)
	assert_bool(ArtCheck.is_valid(results)).is_true()


## A 16x16 figure with single-pixel details, scaled up by `factor` with nearest-neighbour.
func _upscaled(factor: int) -> Image:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(6, 3, 5, 12), NIGHT)
	image.set_pixel(8, 5, CANDLE)
	image.resize(16 * factor, 16 * factor, Image.INTERPOLATE_NEAREST)
	return image


func _check_upscaled(image: Image, extra: Dictionary = {}) -> Array[Dictionary]:
	var config := {"frame_size": Vector2i(image.get_width(), image.get_height()), "grid": 0, "baseline": -1}
	config.merge(extra, true)
	return _check(image, config)


func test_art_upscaled_by_two_fails_pixel_scale() -> void:
	var results := _check_upscaled(_upscaled(2))
	assert_str(ArtCheck.status_of(results, "pixel_scale")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "pixel_scale")).contains("upscaled by 2")
	assert_bool(ArtCheck.is_valid(results)).is_false()


func test_art_upscaled_by_three_reports_three() -> void:
	assert_str(_detail(_check_upscaled(_upscaled(3)), "pixel_scale")).contains("upscaled by 3")


func test_upscaled_art_with_an_odd_transparent_margin_still_fails() -> void:
	var shifted := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	shifted.blit_rect(_upscaled(2), Rect2i(0, 0, 31, 31), Vector2i(1, 1))  # 1 px down and right
	var results := _check_upscaled(shifted)
	assert_str(ArtCheck.status_of(results, "pixel_scale")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "pixel_scale")).contains("upscaled by 2")


func test_one_native_pixel_breaks_the_pattern() -> void:
	var image := _upscaled(2)
	image.set_pixel(13, 13, CANDLE)
	assert_str(ArtCheck.status_of(_check_upscaled(image), "pixel_scale")).is_equal(ArtCheck.PASS)


func test_hidden_rgb_under_transparency_does_not_hide_upscaling() -> void:
	var image := _upscaled(2)
	image.set_pixel(0, 0, Color(1, 0, 0, 0))
	assert_str(ArtCheck.status_of(_check_upscaled(image), "pixel_scale")).is_equal(ArtCheck.FAIL)


func test_single_colour_image_passes_pixel_scale() -> void:
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(NIGHT)
	assert_str(ArtCheck.status_of(_check_upscaled(image), "pixel_scale")).is_equal(ArtCheck.PASS)


func test_pixel_scale_can_be_turned_off() -> void:
	var results := _check_upscaled(_upscaled(2), {"pixel_scale": false})
	assert_str(ArtCheck.status_of(results, "pixel_scale")).is_equal(ArtCheck.SKIPPED)


# --- Frames -----------------------------------------------------------------------------------------

func test_consistent_frames_pass() -> void:
	var results := _check(_sheet([[_figure(10), _figure(11), _figure(12)], [_figure(), _figure(10, 13)]]))
	assert_str(ArtCheck.status_of(results, "frames")).is_equal(ArtCheck.PASS)
	assert_bool(ArtCheck.is_valid(results)).is_true()


func test_bob_above_the_limit_fails_and_names_the_frames() -> void:
	var results := _check(_sheet([[_figure(10), _figure(10), _figure(13)]]))
	assert_str(ArtCheck.status_of(results, "frames")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "frames")).contains("row 0: bob 3 px > 2 (frame 0 top row 10, frame 2 top row 13)")
	assert_str(ArtCheck.status_of(_check(_sheet([[_figure(10), _figure(13)]]), {"max_bob": 3}),
			"frames")).is_equal(ArtCheck.PASS)


func test_shift_above_the_limit_fails_and_names_the_row() -> void:
	var sheet := _sheet([[_figure(), _figure()], [_figure(10, 10), _figure(10, 14)]])
	var results := _check(sheet)
	assert_str(ArtCheck.status_of(results, "frames")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "frames")).contains("row 1: shift 4 px > 3 (frame 0 centre x 13, frame 1 centre x 17)")
	assert_str(_detail(results, "frames")).not_contains("row 0")
	assert_str(ArtCheck.status_of(_check(sheet, {"max_shift": 4}), "frames")).is_equal(ArtCheck.PASS)


func test_new_colour_in_a_later_frame_fails() -> void:
	var odd := _figure()
	odd.set_pixel(13, 20, DARK)
	var sheet := _sheet([[_figure(), _figure(), odd]])
	var results := _check(sheet)
	assert_str(ArtCheck.status_of(results, "frames")).is_equal(ArtCheck.FAIL)
	assert_str(_detail(results, "frames")).contains("row 0 frame 2: colour(s) #0b0e1a not in frame 0")
	assert_str(ArtCheck.status_of(_check(sheet, {"frame_colours": false}), "frames")).is_equal(ArtCheck.PASS)


func test_empty_frames_are_ignored_and_one_frame_rows_are_skipped() -> void:
	var empty := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	assert_str(ArtCheck.status_of(_check(_sheet([[_figure(), empty], [empty, _figure(14)]])),
			"frames")).is_equal(ArtCheck.SKIPPED)
	assert_str(ArtCheck.status_of(_check(_sheet([[_figure(10), empty, _figure(13)]])),
			"frames")).is_equal(ArtCheck.FAIL)


func test_frames_are_skipped_when_the_size_rule_fails() -> void:
	var results := _check(_figure(), {"frame_size": Vector2i(30, 30)})
	assert_str(ArtCheck.status_of(results, "size")).is_equal(ArtCheck.FAIL)
	assert_str(ArtCheck.status_of(results, "frames")).is_equal(ArtCheck.SKIPPED)


func test_atlas_skips_the_frames_rule_but_not_the_other_rules() -> void:
	var mixed := _sheet([[_figure(10), _figure(20, 2)]])
	assert_str(ArtCheck.status_of(_check(mixed), "frames")).is_equal(ArtCheck.FAIL)
	var results := _check(mixed, {"atlas": true})
	assert_str(ArtCheck.status_of(results, "frames")).is_equal(ArtCheck.SKIPPED)
	assert_str(ArtCheck.status_of(results, "palette")).is_equal(ArtCheck.PASS)
