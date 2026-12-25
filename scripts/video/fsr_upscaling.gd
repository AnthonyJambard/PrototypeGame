class_name FsrUpscaling
extends Node
## Renders the 3D view at a lower resolution and enlarges it with a temporal upscaler.
##
## With the Forward+ renderer, Vulkan uses AMD FSR 2.2, and Metal uses Apple MetalFX if the
## device supports it. In all other cases this node does not change the viewport.
## The project loads it as the autoload "Upscaling". It does not save the quality mode.

signal quality_changed(quality: Quality)

enum Method {
	NONE,
	FSR2,
	METALFX,
}

enum Quality {
	OFF,
	## Full resolution. The upscaler only smooths the edges.
	NATIVE_AA,
	QUALITY,
	BALANCED,
	PERFORMANCE,
	ULTRA_PERFORMANCE,
}

const DEFAULT_QUALITY := Quality.QUALITY

const SCALING_MODES: Dictionary[Method, Viewport.Scaling3DMode] = {
	Method.FSR2: Viewport.SCALING_3D_MODE_FSR2,
	Method.METALFX: Viewport.SCALING_3D_MODE_METALFX_TEMPORAL,
}

const DRIVER_NAMES: Dictionary[String, String] = {
	"d3d12": "Direct3D 12",
	"opengl3": "OpenGL",
	"opengl3_angle": "OpenGL",
	"opengl3_es": "OpenGL",
}

## Render scale of each axis. These are the FSR 2 values from AMD. MetalFX uses them too.
const RENDER_SCALES: Dictionary[Quality, float] = {
	Quality.NATIVE_AA: 1.0,
	Quality.QUALITY: 1.0 / 1.5,
	Quality.BALANCED: 1.0 / 1.7,
	Quality.PERFORMANCE: 1.0 / 2.0,
	Quality.ULTRA_PERFORMANCE: 1.0 / 3.0,
}

## The selected mode. It keeps its value when there is no upscaler, but has no effect then.
var quality := DEFAULT_QUALITY:
	set(value):
		if value == quality:
			return
		quality = value
		_apply()
		quality_changed.emit(quality)

## The upscaler of this computer.
var method: Method:
	get:
		return _method

var _driver: String
var _rendering_method: String
var _method: Method
var _min_scale := 0.0
var _original_mode: Viewport.Scaling3DMode
var _original_scale: float


## The defaults are the driver and the renderer that run now, after a possible fallback.
func _init(
		driver := RenderingServer.get_current_rendering_driver_name(),
		rendering_method := RenderingServer.get_current_rendering_method(),
		metalfx := MetalFxSupport.detect()) -> void:
	_driver = driver
	_rendering_method = rendering_method
	if rendering_method != "forward_plus":
		return
	if driver == "vulkan":
		_method = Method.FSR2
	elif driver == "metal" and metalfx.is_supported:
		_method = Method.METALFX
		_min_scale = metalfx.min_scale


func _ready() -> void:
	var viewport := get_viewport()
	_original_mode = viewport.scaling_3d_mode
	_original_scale = viewport.scaling_3d_scale
	_apply()


func is_available() -> bool:
	return _method != Method.NONE


## True while the upscaler changes the picture.
func is_active() -> bool:
	return is_available() and quality != Quality.OFF


## False if the render scale of the mode is too small for the device.
func is_quality_available(mode: Quality) -> bool:
	return mode == Quality.OFF or RENDER_SCALES[mode] >= _min_scale


## Tells the player why there is no upscaler. Empty if it is available.
func get_unavailable_reason() -> String:
	if is_available():
		return ""
	if _driver not in ["vulkan", "metal"]:
		return "Upscaling needs Vulkan or Metal. The game uses %s." % DRIVER_NAMES.get(_driver, _driver)
	if _rendering_method != "forward_plus":
		return "Upscaling needs the Forward+ renderer."
	return "This Mac does not support MetalFX."


func _apply() -> void:
	if not is_inside_tree() or not is_available():
		return
	var viewport := get_viewport()
	if quality == Quality.OFF:
		viewport.scaling_3d_mode = _original_mode
		viewport.scaling_3d_scale = _original_scale
	else:
		viewport.scaling_3d_mode = SCALING_MODES[_method]
		viewport.scaling_3d_scale = maxf(RENDER_SCALES[quality], _min_scale)
