extends GdUnitTestSuite
## ArtConvert: background removal, both resize modes, palette mapping, hard alpha, outline, the full
## pipeline and the comparison sheet. All images are built in memory; no files are written.

const NIGHT := Color("#2b3b5c")
const CANDLE := Color("#c9741f")
const DARK := Color("#0b0e1a")
const PAPER := Color("#e8e4dc")  # a reference-sheet background; deliberately not a palette colour

var _palette: ArtPalette


func before_test() -> void:
	_palette = ArtPalette.parse_gpl("GIMP Palette\n43 59 92 night\n201 116 31 candle\n11 14 26 dark\n")


func _row(colors: Array[Color]) -> Image:
	var image := Image.create_empty(colors.size(), 1, false, Image.FORMAT_RGBA8)
	for x: int in colors.size():
		image.set_pixel(x, 0, colors[x])
	return image


## A reference-like image: a soft-edged figure (off-palette shades) on a flat PAPER background.
func _reference() -> Image:
	var image := Image.create_empty(40, 80, false, Image.FORMAT_RGBA8)
	image.fill(PAPER)
	image.fill_rect(Rect2i(10, 10, 20, 60), Color8(46, 61, 95))
	image.fill_rect(Rect2i(15, 20, 6, 6), Color8(205, 120, 35))
	image.fill_rect(Rect2i(9, 10, 1, 60), Color8(150, 150, 160))  # an anti-aliased-looking edge
	return image


func _settings() -> Dictionary:
	return {"size": Vector2i(32, 32), "resize": "area", "fit": "contain", "anchor": "bottom",
		"region": Rect2i(), "background": PAPER, "background_tolerance": 10, "trim": true,
		"alpha_threshold": 128, "outline": DARK}


# --- Background removal -----------------------------------------------------------------------------

func test_background_removal_respects_tolerance() -> void:
	var image := _row([PAPER, Color8(237, 233, 225), Color8(250, 228, 220)])  # exact, +5, +18 on red
	var out := ArtConvert.remove_background(image, PAPER, 5)
	assert_float(out.get_pixel(0, 0).a).is_equal(0.0)
	assert_float(out.get_pixel(1, 0).a).is_equal(0.0)
	assert_float(out.get_pixel(2, 0).a).is_equal(1.0)


func test_background_tolerance_zero_removes_only_the_exact_colour() -> void:
	var out := ArtConvert.remove_background(_row([PAPER, Color8(233, 228, 220)]), PAPER, 0)
	assert_float(out.get_pixel(0, 0).a).is_equal(0.0)
	assert_float(out.get_pixel(1, 0).a).is_equal(1.0)


func test_without_a_background_colour_nothing_is_removed() -> void:
	var settings := _settings()
	settings["background"] = null
	settings["trim"] = false
	settings["outline"] = null
	var out: Image = ArtConvert.convert_image(_reference(), _palette, settings)["image"]
	# The opaque PAPER background survives (mapped to a palette colour): the whole 40x80 source is
	# scaled to 16x32 and stays opaque, instead of only the 20 px wide figure (8 px after scaling).
	assert_int(ArtConvert.opaque_bounds(out, 128).size.x).is_equal(16)
	assert_int(ArtConvert.opaque_bounds(out, 128).size.y).is_equal(32)


# --- Resize modes -----------------------------------------------------------------------------------

func test_nearest_copies_exact_source_pixels() -> void:
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, 2, 2), NIGHT)
	image.fill_rect(Rect2i(2, 0, 2, 2), CANDLE)
	image.fill_rect(Rect2i(0, 2, 2, 2), DARK)
	image.fill_rect(Rect2i(2, 2, 2, 2), PAPER)
	var out := ArtConvert.resize_nearest(image, 2, 2)
	assert_str(out.get_pixel(0, 0).to_html()).is_equal(NIGHT.to_html())
	assert_str(out.get_pixel(1, 0).to_html()).is_equal(CANDLE.to_html())
	assert_str(out.get_pixel(0, 1).to_html()).is_equal(DARK.to_html())
	assert_str(out.get_pixel(1, 1).to_html()).is_equal(PAPER.to_html())


func test_area_averages_the_covered_pixels() -> void:
	var out := ArtConvert.resize_area(_row([Color8(255, 0, 0), Color8(0, 0, 255)]), 1, 1)
	var c := out.get_pixel(0, 0)
	assert_int(c.r8).is_equal(128)
	assert_int(c.g8).is_equal(0)
	assert_int(c.b8).is_equal(128)


func test_area_does_not_darken_edges_with_transparent_pixels() -> void:
	var out := ArtConvert.resize_area(_row([Color8(255, 0, 0), Color(0, 1, 0, 0)]), 1, 1)
	var c := out.get_pixel(0, 0)
	assert_int(c.r8).is_equal(255)
	assert_int(c.g8).is_equal(0)
	assert_int(c.a8).is_equal(128)


func test_resize_modes_give_different_results_on_fine_detail() -> void:
	var image := Image.create_empty(3, 3, false, Image.FORMAT_RGBA8)
	image.fill(Color8(0, 0, 0))
	image.set_pixel(1, 1, Color8(255, 255, 255))
	assert_int(ArtConvert.resize_nearest(image, 1, 1).get_pixel(0, 0).r8).is_equal(255)
	assert_int(ArtConvert.resize_area(image, 1, 1).get_pixel(0, 0).r8).is_equal(28)


func test_contain_keeps_aspect_and_bottom_anchor_puts_feet_on_the_last_row() -> void:
	var tall := Image.create_empty(10, 20, false, Image.FORMAT_RGBA8)
	tall.fill(NIGHT)
	var out := ArtConvert.fit_into_canvas(tall, Vector2i(32, 32), "nearest", "contain", "bottom", 0)
	var bounds := ArtConvert.opaque_bounds(out, 128)
	assert_int(bounds.size.x).is_equal(16)
	assert_int(bounds.size.y).is_equal(32)
	assert_int(bounds.end.y).is_equal(32)


# --- Palette mapping, alpha and outline ---------------------------------------------------------------

func test_quantize_outputs_only_palette_colours_and_hard_alpha() -> void:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y: int in 16:
		for x: int in 16:
			image.set_pixel(x, y, Color8(x * 16, y * 16, 128, (x * 16 + y * 7) % 256))
	var out := ArtConvert.quantize(image, _palette, 128)
	for y: int in 16:
		for x: int in 16:
			var c := out.get_pixel(x, y)
			assert_bool(c.a8 == 0 or c.a8 == 255).is_true()
			if c.a8 == 255:
				assert_bool(_palette.has_color(c)).is_true()


func test_quantize_alpha_threshold_is_inclusive() -> void:
	var out := ArtConvert.quantize(_row([Color8(43, 59, 92, 127), Color8(43, 59, 92, 128)]), _palette, 128)
	assert_int(out.get_pixel(0, 0).a8).is_equal(0)
	assert_int(out.get_pixel(1, 0).a8).is_equal(255)


func test_quantize_maps_to_the_nearest_palette_colour_without_dithering() -> void:
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color8(50, 62, 95))
	var out := ArtConvert.quantize(image, _palette, 128)
	for y: int in 4:
		for x: int in 4:
			assert_str(out.get_pixel(x, y).to_html()).is_equal(NIGHT.to_html())


func test_outline_surrounds_the_shape_only() -> void:
	var image := Image.create_empty(5, 5, false, Image.FORMAT_RGBA8)
	image.set_pixel(2, 2, NIGHT)
	var out := ArtConvert.add_outline(image, DARK)
	assert_str(out.get_pixel(2, 2).to_html()).is_equal(NIGHT.to_html())
	for p: Vector2i in [Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1), Vector2i(2, 3)]:
		assert_str(out.get_pixel(p.x, p.y).to_html()).is_equal(DARK.to_html())
	for p: Vector2i in [Vector2i(1, 1), Vector2i(3, 3), Vector2i(0, 2)]:
		assert_int(out.get_pixel(p.x, p.y).a8).is_equal(0)


# --- Full pipeline ----------------------------------------------------------------------------------

func test_conversion_output_passes_the_checker() -> void:
	var result := ArtConvert.convert_image(_reference(), _palette, _settings())
	assert_str(result["error"]).is_empty()
	var out: Image = result["image"]
	assert_int(out.get_width()).is_equal(32)
	assert_int(out.get_height()).is_equal(32)
	# Content ends on row 30 (1 px margin for the outline); the outline adds row 31.
	var checks := ArtCheck.check(out, _palette, {"frame_size": Vector2i(32, 32), "grid": 16, "baseline": 31})
	assert_bool(ArtCheck.is_valid(checks)).is_true()


func test_conversion_never_modifies_the_input() -> void:
	var source := _reference()
	var before := source.get_data()
	ArtConvert.convert_image(source, _palette, _settings())
	assert_bool(source.get_data() == before).is_true()


func test_transparent_input_keeps_its_transparency() -> void:
	var source := Image.create_empty(20, 40, false, Image.FORMAT_RGBA8)
	source.fill_rect(Rect2i(5, 5, 10, 30), NIGHT)
	var settings := _settings()
	settings["background"] = null
	settings["outline"] = null
	var out: Image = ArtConvert.convert_image(source, _palette, settings)["image"]
	assert_int(out.get_pixel(0, 0).a8).is_equal(0)
	assert_int(out.get_pixel(16, 20).a8).is_equal(255)


func test_conversion_fails_clearly_when_the_background_removes_everything() -> void:
	var blank := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	blank.fill(PAPER)
	var result := ArtConvert.convert_image(blank, _palette, _settings())
	assert_object(result["image"]).is_null()
	assert_str(result["error"]).contains("background")


func test_region_outside_the_image_fails_clearly() -> void:
	var settings := _settings()
	settings["region"] = Rect2i(30, 70, 20, 20)
	var result := ArtConvert.convert_image(_reference(), _palette, settings)
	assert_object(result["image"]).is_null()
	assert_str(result["error"]).contains("outside")


func test_comparison_sheet_shows_each_image_at_1x_2x_4x() -> void:
	var a := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	var b := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	var images: Array[Image] = [a, b]
	var sheet := ArtConvert.comparison_sheet(images)
	assert_int(sheet.get_width()).is_equal(4 + (8 + 4) + (16 + 4) + (32 + 4))
	assert_int(sheet.get_height()).is_equal(4 + 2 * (32 + 4))
