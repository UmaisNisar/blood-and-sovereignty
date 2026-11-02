extends GdUnitTestSuite
## ArtPalette: .gpl parsing (valid and deliberately invalid text, in memory), colour matching, and guards
## that the committed master palette and swatch still match Art Bible §3.

# One colour from every group in Art Bible §3: Night, Stone, Crimson, Candle, Wood, Moss, Bone, skin,
# each family's accent pair, and every vampire skin variant.
const ART_BIBLE_SAMPLES: Array[String] = ["0B0E1A", "8397B8", "B4B8BF", "3A0A12", "E04A5A", "FFF1C9",
	"2E1E1A", "5E8C6A", "F6F0E2", "F2C9A0", "3E2618", "4B2A4F", "C9A54A", "3E4A34", "7C8A6A", "3F8A84",
	"A8C9A0", "1C1A1F", "9AA0A8", "DEC3A9", "BE977F", "8C6A57", "5B453B", "332722"]


func test_parses_a_valid_palette() -> void:
	var p := ArtPalette.parse_gpl("GIMP Palette\nName: test\nColumns: 2\n#\n# comment\n 43  59  92\tNight 4\n201 116 31 Candle 3\n")
	assert_str(p.error).is_empty()
	assert_int(p.size()).is_equal(2)
	assert_str(p.names[0]).is_equal("Night 4")
	assert_bool(p.has_color(Color("#c9741f"))).is_true()


func test_rejects_a_file_without_the_gimp_header() -> void:
	assert_str(ArtPalette.parse_gpl("43 59 92 Night\n").error).contains("GIMP Palette")


func test_rejects_a_malformed_line() -> void:
	assert_str(ArtPalette.parse_gpl("GIMP Palette\n43 59 Night\n").error).contains("line 2")


func test_rejects_out_of_range_values() -> void:
	assert_str(ArtPalette.parse_gpl("GIMP Palette\n43 59 300 Night\n").error).contains("outside 0-255")


func test_rejects_duplicate_colours() -> void:
	assert_str(ArtPalette.parse_gpl("GIMP Palette\n43 59 92 a\n43 59 92 b\n").error).contains("duplicate")


func test_rejects_an_empty_palette() -> void:
	assert_str(ArtPalette.parse_gpl("GIMP Palette\nName: empty\n").error).contains("no colours")


func test_reports_a_missing_file() -> void:
	assert_str(ArtPalette.load_file("res://does/not/exist.gpl").error).contains("cannot open")


func test_nearest_returns_palette_colours_and_keeps_exact_ones() -> void:
	var p := ArtPalette.parse_gpl("GIMP Palette\n43 59 92 night\n201 116 31 candle\n")
	assert_str(p.nearest(Color8(43, 59, 92)).to_html()).is_equal(Color8(43, 59, 92).to_html())
	assert_str(p.nearest(Color8(190, 120, 40)).to_html()).is_equal(Color8(201, 116, 31).to_html())
	assert_str(p.nearest(Color8(20, 30, 60)).to_html()).is_equal(Color8(43, 59, 92).to_html())


func test_master_palette_matches_art_bible_section_3() -> void:
	var p := ArtPalette.load_file(ArtPalette.DEFAULT_PATH)
	assert_str(p.error).is_empty()
	assert_int(p.size()).is_equal(51)
	for hex: String in ART_BIBLE_SAMPLES:
		assert_bool(p.has_color(Color("#" + hex))).override_failure_message("missing #" + hex).is_true()
	assert_bool(p.has_color(Color(0, 0, 0))).is_false()
	assert_bool(p.has_color(Color(1, 1, 1))).is_false()


func test_committed_swatch_matches_the_palette() -> void:
	var p := ArtPalette.load_file(ArtPalette.DEFAULT_PATH)
	var swatch := Image.new()
	assert_int(swatch.load(ProjectSettings.globalize_path(ArtPalette.SWATCH_PATH))).is_equal(OK)
	assert_bool(swatch.get_data() == p.make_swatch().get_data()).override_failure_message(
			"swatch is out of date: run tools/art/make_swatch.gd").is_true()
