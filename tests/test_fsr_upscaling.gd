extends Node
## Checks that FSR changes the viewport on Vulkan only, and that each mode can be set.

const ORIGINAL_SCALE := 0.9

var _viewport: SubViewport


func before_each() -> void:
	_viewport = SubViewport.new()
	_viewport.scaling_3d_scale = ORIGINAL_SCALE
	add_child(_viewport)


func test_vulkan_starts_with_the_default_quality() -> void:
	var upscaling := _add_upscaling("vulkan", "forward_plus")
	assert(upscaling.is_available(), "FSR must be available on Vulkan")
	assert(upscaling.quality == FsrUpscaling.DEFAULT_QUALITY, "The default mode must be set")
	_assert_fsr_scale(2.0 / 3.0)


func test_each_mode_sets_its_render_scale() -> void:
	var upscaling := _add_upscaling("vulkan", "forward_plus")
	for quality: FsrUpscaling.Quality in FsrUpscaling.Quality.values():
		if quality == FsrUpscaling.Quality.OFF:
			continue
		upscaling.quality = quality
		_assert_fsr_scale(FsrUpscaling.RENDER_SCALES[quality])


func test_off_restores_the_viewport() -> void:
	var upscaling := _add_upscaling("vulkan", "forward_plus")
	upscaling.quality = FsrUpscaling.Quality.OFF
	_assert_viewport_is_original("off")


func test_other_drivers_do_not_change_the_viewport() -> void:
	var renderers: Array[PackedStringArray] = [
		["metal", "forward_plus"],
		["d3d12", "forward_plus"],
		["opengl3", "gl_compatibility"],
		["vulkan", "mobile"],
	]
	for renderer in renderers:
		var upscaling := _add_upscaling(renderer[0], renderer[1])
		assert(not upscaling.is_available(), "FSR must not be available on %s" % renderer)
		upscaling.quality = FsrUpscaling.Quality.PERFORMANCE
		_assert_viewport_is_original(str(renderer))
		upscaling.free()


func test_quality_set_before_the_tree_is_applied_later() -> void:
	var upscaling := FsrUpscaling.new("vulkan", "forward_plus")
	upscaling.quality = FsrUpscaling.Quality.BALANCED
	_viewport.add_child(upscaling)
	_assert_fsr_scale(1.0 / 1.7)


func test_signal_is_sent_only_on_a_change() -> void:
	var upscaling := _add_upscaling("vulkan", "forward_plus")
	var received: Array[FsrUpscaling.Quality] = []
	upscaling.quality_changed.connect(
			func(quality: FsrUpscaling.Quality) -> void: received.append(quality))
	upscaling.quality = FsrUpscaling.Quality.BALANCED
	upscaling.quality = FsrUpscaling.Quality.BALANCED
	assert(received == [FsrUpscaling.Quality.BALANCED], "One change must send one signal")


func test_project_loads_the_autoload() -> void:
	var autoload := get_node_or_null(^"/root/Upscaling")
	assert(autoload is FsrUpscaling, "The autoload Upscaling must be in the project")


func _add_upscaling(driver: String, rendering_method: String) -> FsrUpscaling:
	var upscaling := FsrUpscaling.new(driver, rendering_method)
	_viewport.add_child(upscaling)
	return upscaling


func _assert_fsr_scale(expected: float) -> void:
	assert(_viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2, "FSR 2 must be on")
	assert(is_equal_approx(_viewport.scaling_3d_scale, expected),
			"The render scale must be %f" % expected)


func _assert_viewport_is_original(label: String) -> void:
	assert(_viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR,
			"The scaling mode must not change (%s)" % label)
	assert(is_equal_approx(_viewport.scaling_3d_scale, ORIGINAL_SCALE),
			"The render scale must not change (%s)" % label)
