extends GdUnitTestSuite
## ArtReadability: an outlined sprite reads on a contrasting floor and does not on a floor the colour of
## its outline; edge pairs and body medians are checked by hand on a tiny capture. All in memory.

const DARK := Color("#0b0e1a")
const BODY := Color("#c9741f")
const GREY := Color8(128, 128, 128)


## An 8x10 sprite: a 6x8 figure, one-pixel DARK outline around a BODY fill.
func _sprite() -> Image:
	var image := Image.create_empty(8, 10, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 1, 6, 8), DARK)
	image.fill_rect(Rect2i(2, 2, 4, 6), BODY)
	return image


## A 32x32 floor of `floor_colour` with `sprite` drawn on it at `offset`.
func _capture(floor_colour: Color, sprite: Image, offset: Vector2i) -> Image:
	var capture := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	capture.fill(floor_colour)
	capture.blend_rect(sprite, Rect2i(Vector2i.ZERO, sprite.get_size()), offset)
	return capture


func test_luma8_uses_itu_601_weights() -> void:
	assert_float(ArtReadability.luma8(Color8(255, 0, 0))).is_equal_approx(76.245, 0.001)
	assert_float(ArtReadability.luma8(Color8(0, 255, 0))).is_equal_approx(149.685, 0.001)
	assert_float(ArtReadability.luma8(Color8(0, 0, 255))).is_equal_approx(29.07, 0.001)


func test_outlined_sprite_on_a_mid_grey_floor_passes() -> void:
	var m := ArtReadability.measure(_capture(GREY, _sprite(), Vector2i(12, 10)), _sprite(), Vector2i(12, 10), DARK)
	assert_int(m["edge_pairs"]).is_equal(28)  # the 6x8 outline's perimeter
	assert_float(m["edge_fraction"]).is_equal(1.0)
	assert_bool(m["pass"]).is_true()


func test_outlined_sprite_on_a_floor_the_colour_of_its_outline_fails() -> void:
	var m := ArtReadability.measure(_capture(DARK, _sprite(), Vector2i(12, 10)), _sprite(), Vector2i(12, 10), DARK)
	assert_float(m["edge_fraction"]).is_equal(0.0)
	assert_bool(m["pass"]).is_false()
	assert_float(m["body_contrast"]).is_greater(16.0)  # the fill still differs; only the silhouette is lost


## Capture 12x12: the sprite is an outline pixel at (5,5) and a body pixel (luma 200) at (6,5). The ring
## (x 1-10, y 1-9 minus the mask) is 88 pixels: 44 of luma 80, 44 of luma 60. Everything outside the
## ring is 250, so a wrong ring size would move the median.
func _tiny() -> Image:
	var capture := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	capture.fill(Color8(250, 250, 250))
	capture.fill_rect(Rect2i(1, 1, 10, 9), Color8(60, 60, 60))
	capture.fill_rect(Rect2i(1, 1, 10, 4), Color8(80, 80, 80))
	capture.fill_rect(Rect2i(1, 5, 4, 1), Color8(80, 80, 80))
	capture.set_pixel(5, 5, DARK)
	capture.set_pixel(6, 5, Color8(200, 200, 200))
	return capture


func _tiny_sprite() -> Image:
	var sprite := Image.create_empty(2, 1, false, Image.FORMAT_RGBA8)
	sprite.set_pixel(0, 0, DARK)
	sprite.set_pixel(1, 0, BODY)
	return sprite


func test_body_medians_on_a_tiny_capture() -> void:
	var m := ArtReadability.measure(_tiny(), _tiny_sprite(), Vector2i(5, 5), DARK)
	assert_int(m["edge_pairs"]).is_equal(6)
	assert_float(m["edge_fraction"]).is_equal(1.0)
	assert_float(m["body_figure"]).is_equal_approx(200.0, 0.001)
	assert_float(m["body_ring"]).is_equal_approx(70.0, 0.001)
	assert_float(m["body_contrast"]).is_equal_approx(130.0, 0.001)


func test_without_an_outline_colour_every_mask_pixel_is_body() -> void:
	var m := ArtReadability.measure(_tiny(), _tiny_sprite(), Vector2i(5, 5))
	var expected := (ArtReadability.luma8(DARK) + 200.0) / 2.0
	assert_float(m["body_figure"]).is_equal_approx(expected, 0.001)


func test_weak_edges_lower_the_fraction() -> void:
	var capture := _tiny()
	capture.set_pixel(6, 4, Color8(190, 190, 190))  # 10 below the body pixel: under EDGE_DELTA
	capture.set_pixel(6, 6, Color8(195, 195, 195))
	var m := ArtReadability.measure(capture, _tiny_sprite(), Vector2i(5, 5), DARK)
	assert_float(m["edge_fraction"]).is_equal_approx(4 / 6.0, 0.0001)
	assert_bool(m["pass"]).is_false()


func test_mask_pixels_outside_the_capture_are_ignored() -> void:
	var m := ArtReadability.measure(_tiny(), _tiny_sprite(), Vector2i(-1, 5), DARK)
	assert_int(m["edge_pairs"]).is_equal(3)  # only the body pixel at (0,5) is inside
	var gone := ArtReadability.measure(_tiny(), _tiny_sprite(), Vector2i(40, 40), DARK)
	assert_int(gone["edge_pairs"]).is_equal(0)
	assert_bool(gone["pass"]).is_false()
