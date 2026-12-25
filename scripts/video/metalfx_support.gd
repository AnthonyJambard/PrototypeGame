class_name MetalFxSupport
extends RefCounted
## Tells if the graphics device can use MetalFX temporal upscaling, and its smallest render scale.

## The engine reports the scale limits as integers, multiplied by this value.
const LIMIT_PRECISION := 1_000_000.0

var is_supported: bool
## A smaller scale makes the engine replace MetalFX with FSR 2, which is slow on Metal.
var min_scale: float


func _init(supported := false, smallest_scale := 1.0) -> void:
	is_supported = supported
	min_scale = smallest_scale


## Reads the values of the device that renders the game. OpenGL and headless have no device.
static func detect() -> MetalFxSupport:
	var device := RenderingServer.get_rendering_device()
	if device == null or not device.has_feature(RenderingDevice.SUPPORTS_METALFX_TEMPORAL):
		return MetalFxSupport.new()
	var limit := device.limit_get(RenderingDevice.LIMIT_METALFX_TEMPORAL_SCALER_MIN_SCALE)
	return MetalFxSupport.new(true, limit / LIMIT_PRECISION)
