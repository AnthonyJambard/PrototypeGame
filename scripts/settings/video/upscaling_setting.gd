class_name UpscalingSetting
extends ChoiceSetting
## Selects the quality mode of [FsrUpscaling]. The values are the key names of its enum.

const LABELS: Dictionary[StringName, String] = {
	&"OFF": "Off",
	&"NATIVE_AA": "Native AA",
	&"QUALITY": "Quality",
	&"BALANCED": "Balanced",
	&"PERFORMANCE": "Performance",
	&"ULTRA_PERFORMANCE": "Ultra Performance",
}
const METHOD_LABELS: Dictionary[FsrUpscaling.Method, String] = {
	FsrUpscaling.Method.NONE: "Upscaling",
	FsrUpscaling.Method.FSR2: "FSR 2 Upscaling",
	FsrUpscaling.Method.METALFX: "MetalFX Upscaling",
}

var _upscaling: FsrUpscaling


func _init(upscaling: FsrUpscaling) -> void:
	_upscaling = upscaling
	super("fsr", METHOD_LABELS[upscaling.method],
			StringName(FsrUpscaling.Quality.find_key(FsrUpscaling.DEFAULT_QUALITY)))
	choices = LABELS.duplicate()


func is_available() -> bool:
	return _upscaling.is_available()


func is_choice_available(choice: StringName) -> bool:
	return _upscaling.is_quality_available(FsrUpscaling.Quality[String(choice)])


func get_unavailable_reason() -> String:
	return _upscaling.get_unavailable_reason()


func _apply() -> void:
	_upscaling.quality = FsrUpscaling.Quality[String(value)]
