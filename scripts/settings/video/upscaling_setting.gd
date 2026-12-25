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

var _upscaling: FsrUpscaling


func _init(upscaling: FsrUpscaling) -> void:
	_upscaling = upscaling
	super("fsr", "FSR 2 Upscaling",
			StringName(FsrUpscaling.Quality.find_key(FsrUpscaling.DEFAULT_QUALITY)))
	choices = LABELS.duplicate()


func is_available() -> bool:
	return _upscaling.is_available()


func get_unavailable_reason() -> String:
	return _upscaling.get_unavailable_reason()


func _apply() -> void:
	_upscaling.quality = FsrUpscaling.Quality[String(value)]
