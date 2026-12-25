class_name FsrUpscaling
extends Node
## Renders the 3D view at a lower resolution and enlarges it with AMD FSR 2.2.
##
## FSR operates only while the game runs on Vulkan with the Forward+ renderer. On other
## drivers (Metal, OpenGL, headless) this node does not change the viewport.
## The project loads it as the autoload "Upscaling". It does not save the quality mode.

signal quality_changed(quality: Quality)

enum Quality {
	OFF,
	## Full resolution. FSR only smooths the edges.
	NATIVE_AA,
	QUALITY,
	BALANCED,
	PERFORMANCE,
	ULTRA_PERFORMANCE,
}

const DEFAULT_QUALITY := Quality.QUALITY

const DRIVER_NAMES: Dictionary[String, String] = {
	"metal": "Metal",
	"d3d12": "Direct3D 12",
	"opengl3": "OpenGL",
	"opengl3_angle": "OpenGL",
	"opengl3_es": "OpenGL",
}

## Render scale of each axis. These are the FSR 2 values from AMD.
const RENDER_SCALES: Dictionary[Quality, float] = {
	Quality.NATIVE_AA: 1.0,
	Quality.QUALITY: 1.0 / 1.5,
	Quality.BALANCED: 1.0 / 1.7,
	Quality.PERFORMANCE: 1.0 / 2.0,
	Quality.ULTRA_PERFORMANCE: 1.0 / 3.0,
}

## The selected mode. It keeps its value when FSR is not available, but has no effect then.
var quality := DEFAULT_QUALITY:
	set(value):
		if value == quality:
			return
		quality = value
		_apply()
		quality_changed.emit(quality)

var _driver: String
var _rendering_method: String
var _original_mode: Viewport.Scaling3DMode
var _original_scale: float


## The defaults are the driver and the renderer that run now, after a possible fallback.
func _init(
		driver := RenderingServer.get_current_rendering_driver_name(),
		rendering_method := RenderingServer.get_current_rendering_method()) -> void:
	_driver = driver
	_rendering_method = rendering_method


func _ready() -> void:
	var viewport := get_viewport()
	_original_mode = viewport.scaling_3d_mode
	_original_scale = viewport.scaling_3d_scale
	_apply()


func is_available() -> bool:
	return _driver == "vulkan" and _rendering_method == "forward_plus"


## Tells the player why FSR is not available. Empty if it is available.
func get_unavailable_reason() -> String:
	if is_available():
		return ""
	if _driver == "vulkan":
		return "FSR needs the Forward+ renderer."
	return "FSR needs Vulkan. The game uses %s." % DRIVER_NAMES.get(_driver, _driver)


func _apply() -> void:
	if not is_inside_tree() or not is_available():
		return
	var viewport := get_viewport()
	if quality == Quality.OFF:
		viewport.scaling_3d_mode = _original_mode
		viewport.scaling_3d_scale = _original_scale
	else:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		viewport.scaling_3d_scale = RENDER_SCALES[quality]
