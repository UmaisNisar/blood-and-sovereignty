extends GdUnitTestSuite
## Guards the display and renderer settings decided in M2 (TDD §2). If one of these fails, a
## pixel-art rendering decision was changed: update the TDD decision log before updating this test.


func test_renderer_is_forward_plus() -> void:
	assert_str(ProjectSettings.get_setting("rendering/renderer/rendering_method")).is_equal("forward_plus")


func test_2d_transforms_snap_to_whole_pixels() -> void:
	# TDD §2.2: snapping removes light-band shimmer and keeps sprites consistent with the world.
	assert_bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel")).is_true()


func test_base_resolution_is_640_by_360() -> void:
	assert_int(ProjectSettings.get_setting("display/window/size/viewport_width")).is_equal(640)
	assert_int(ProjectSettings.get_setting("display/window/size/viewport_height")).is_equal(360)


func test_stretch_is_viewport_with_integer_scaling() -> void:
	assert_str(ProjectSettings.get_setting("display/window/stretch/mode")).is_equal("viewport")
	assert_str(ProjectSettings.get_setting("display/window/stretch/scale_mode")).is_equal("integer")


func test_canvas_textures_use_nearest_filtering() -> void:
	# 0 = Nearest in CanvasItem.TextureFilter's project-setting enum.
	assert_int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")).is_equal(0)
