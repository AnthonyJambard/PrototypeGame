class_name AntiAliasingSetting
extends ChoiceSetting
## Sets one anti-aliasing method on a viewport. The other methods are off.

const MSAA_LEVELS: Dictionary[StringName, Viewport.MSAA] = {
	&"msaa_2x": Viewport.MSAA_2X,
	&"msaa_4x": Viewport.MSAA_4X,
	&"msaa_8x": Viewport.MSAA_8X,
}
const SCREEN_SPACE_METHODS: Dictionary[StringName, Viewport.ScreenSpaceAA] = {
	&"fxaa": Viewport.SCREEN_SPACE_AA_FXAA,
	&"smaa": Viewport.SCREEN_SPACE_AA_SMAA,
}

var _viewport: Viewport
var _upscaling: FsrUpscaling


func _init(viewport: Viewport, upscaling: FsrUpscaling) -> void:
	super("anti_aliasing", "Anti-Aliasing", &"off")
	_viewport = viewport
	_upscaling = upscaling
	choices[&"off"] = "Off"
	# The OpenGL renderer supports only MSAA.
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		choices[&"fxaa"] = "FXAA"
		choices[&"smaa"] = "SMAA"
		choices[&"taa"] = "TAA"
	choices[&"msaa_2x"] = "MSAA 2x"
	choices[&"msaa_4x"] = "MSAA 4x"
	choices[&"msaa_8x"] = "MSAA 8x"


## The upscalers have their own temporal method, and the engine ignores TAA while one is on.
## The engine also ignores MSAA while MetalFX is on.
func is_choice_available(choice: StringName) -> bool:
	if not _upscaling.is_active():
		return true
	if MSAA_LEVELS.has(choice):
		return _upscaling.method != FsrUpscaling.Method.METALFX
	return choice != &"taa"


func _apply() -> void:
	_viewport.msaa_3d = MSAA_LEVELS.get(value, Viewport.MSAA_DISABLED)
	_viewport.screen_space_aa = SCREEN_SPACE_METHODS.get(value, Viewport.SCREEN_SPACE_AA_DISABLED)
	_viewport.use_taa = value == &"taa"
