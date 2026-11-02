extends GdUnitTestSuite
## ArtPixelMap: parsing valid and deliberately broken maps (in memory), palette-only colours, sheet layout.

const PALETTE := "GIMP Palette\n 11  14  26\tNight 1\n140  26  43\tCrimson 3\n"
const HEADER := "frame_size: 2x2\nlegend:\nO = Night 1\nR = Crimson 3\n"


func _palette() -> ArtPalette:
	return ArtPalette.parse_gpl(PALETTE)


func test_renders_frames_with_palette_colours_and_transparency() -> void:
	var map := ArtPixelMap.parse(HEADER + "frame: a\nO.\n.R\n", _palette())
	assert_str(map["error"]).is_empty()
	var image := ArtPixelMap.render_frame(map, 0)
	assert_str(image.get_pixel(0, 0).to_html()).is_equal(Color8(11, 14, 26).to_html())
	assert_float(image.get_pixel(1, 0).a).is_equal(0.0)
	assert_str(image.get_pixel(1, 1).to_html()).is_equal(Color8(140, 26, 43).to_html())


func test_sheet_wraps_after_the_column_count() -> void:
	var text := HEADER.replace("legend:", "columns: 2\nlegend:") + "frame: a\nOO\nOO\nframe: b\nRR\nRR\nframe: c\nO.\n..\n"
	var map := ArtPixelMap.parse(text, _palette())
	assert_str(map["error"]).is_empty()
	var sheet := ArtPixelMap.render_sheet(map)
	assert_vector(Vector2(sheet.get_size())).is_equal(Vector2(4, 4))
	assert_str(sheet.get_pixel(2, 0).to_html()).is_equal(Color8(140, 26, 43).to_html())
	assert_str(sheet.get_pixel(0, 2).to_html()).is_equal(Color8(11, 14, 26).to_html())
	assert_float(sheet.get_pixel(2, 2).a).is_equal(0.0)


func test_without_columns_all_frames_share_one_row() -> void:
	var map := ArtPixelMap.parse(HEADER + "frame: a\nOO\nOO\nframe: b\nRR\nRR\n", _palette())
	assert_vector(Vector2(ArtPixelMap.render_sheet(map).get_size())).is_equal(Vector2(4, 2))


func test_rejects_a_symbol_missing_from_the_legend() -> void:
	assert_str(ArtPixelMap.parse(HEADER + "frame: a\nOX\nOO\n", _palette())["error"]).contains("'X' is not in the legend")


func test_rejects_a_row_of_the_wrong_width() -> void:
	assert_str(ArtPixelMap.parse(HEADER + "frame: a\nOOO\nOO\n", _palette())["error"]).contains("3 pixels wide")


func test_rejects_a_frame_with_too_few_rows() -> void:
	assert_str(ArtPixelMap.parse(HEADER + "frame: a\nOO\n", _palette())["error"]).contains("has 1 rows, expected 2")


func test_rejects_a_colour_name_not_in_the_palette() -> void:
	var map := ArtPixelMap.parse("frame_size: 2x2\nlegend:\nP = Pure Black\nframe: a\nPP\nPP\n", _palette())
	assert_str(map["error"]).contains("not a colour name in the palette")


func test_finds_palette_names_that_carry_a_hex_suffix() -> void:
	var palette := ArtPalette.parse_gpl("GIMP Palette\n 11  14  26\tNight 1 #0B0E1A\n 30  42  68\tNight 11 #1E2A44\n")
	var map := ArtPixelMap.parse("frame_size: 1x1\nlegend:\nO = Night 1\nframe: a\nO\n", palette)
	assert_str(map["error"]).is_empty()
	assert_str(ArtPixelMap.render_frame(map, 0).get_pixel(0, 0).to_html()).is_equal(Color8(11, 14, 26).to_html())
	# "Night 1" must not match "Night 11 #1E2A44".
	var only_11 := ArtPalette.parse_gpl("GIMP Palette\n 30  42  68\tNight 11 #1E2A44\n")
	assert_str(ArtPixelMap.parse("frame_size: 1x1\nlegend:\nO = Night 1\nframe: a\nO\n", only_11)["error"]).contains("not a colour name")


func test_rejects_redefining_the_transparent_symbol() -> void:
	var map := ArtPixelMap.parse("frame_size: 2x2\nlegend:\n. = Night 1\nframe: a\n..\n..\n", _palette())
	assert_str(map["error"]).contains("other than '.'")


func test_rejects_duplicate_frame_names_and_empty_maps() -> void:
	assert_str(ArtPixelMap.parse(HEADER + "frame: a\nOO\nOO\nframe: a\nOO\nOO\n", _palette())["error"]).contains("used twice")
	assert_str(ArtPixelMap.parse(HEADER, _palette())["error"]).contains("no frames")


func test_rejects_a_frame_before_the_frame_size() -> void:
	assert_str(ArtPixelMap.parse("frame: a\nOO\n", _palette())["error"]).contains("frame_size must come before")
