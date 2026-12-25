class_name FrameLimitSetting
extends ChoiceSetting
## Limits the frames per second. It does not change the simulation tick rate.

const LIMITS: Array[int] = [60, 90, 120, 144, 165, 240]
const UNLIMITED := &"unlimited"


func _init() -> void:
	super("frame_limit", "Frame Rate Limit", UNLIMITED)
	for limit in LIMITS:
		choices[StringName(str(limit))] = "%d FPS" % limit
	choices[UNLIMITED] = "Unlimited"


func _apply() -> void:
	Engine.max_fps = 0 if value == UNLIMITED else String(value).to_int()
