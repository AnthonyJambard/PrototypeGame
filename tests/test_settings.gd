extends Node
## Checks that each group of settings applies, saves, loads and resets its values.


func after_each() -> void:
	GameSettings.keybinds.reset_to_defaults()
	GameSettings.video.reset_to_defaults()
	GameSettings.audio.reset_to_defaults()


func test_defaults_are_the_project_bindings() -> void:
	var keybinds := GameSettings.keybinds
	assert(keybinds.get_actions().has(&"jump"), "Game actions must be in the list")
	assert(not keybinds.get_actions().has(&"ui_accept"), "Engine actions must not be in the list")
	assert(_is_pressed_by(&"jump", _key(KEY_SPACE)), "Space must be the default jump key")
	assert(_is_pressed_by(&"crouch", _key(KEY_C)), "Crouch must keep its second key")


func test_new_key_replaces_the_old_key() -> void:
	GameSettings.keybinds.bind(&"jump", 0, _key(KEY_J))
	assert(_is_pressed_by(&"jump", _key(KEY_J)), "The new key must jump")
	assert(not _is_pressed_by(&"jump", _key(KEY_SPACE)), "The old key must not jump")


func test_key_in_use_is_exchanged() -> void:
	GameSettings.keybinds.bind(&"jump", 0, _key(KEY_W))
	assert(_is_pressed_by(&"jump", _key(KEY_W)), "Jump must get the key")
	assert(not _is_pressed_by(&"move_forward", _key(KEY_W)), "One key must not have two actions")
	assert(_is_pressed_by(&"move_forward", _key(KEY_SPACE)), "Forward must get the old jump key")


func test_mouse_button_and_clear() -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_XBUTTON1
	button.pressed = true
	GameSettings.keybinds.bind(&"crouch", 1, button)
	assert(_is_pressed_by(&"crouch", button), "A mouse button must be possible")
	GameSettings.keybinds.clear(&"crouch", 1)
	assert(not _is_pressed_by(&"crouch", button), "A cleared slot must do nothing")


func test_values_survive_save_and_load() -> void:
	GameSettings.keybinds.bind(&"sprint", 1, _key(KEY_V))
	GameSettings.keybinds.clear(&"crouch", 0)
	GameSettings.video.get_setting("frame_limit").select(&"144")
	GameSettings.audio.set_volume(&"Music", 0.25)
	GameSettings.audio.set_volume(&"Effects", 0.0)
	GameSettings.save()
	after_each()
	assert(Engine.max_fps == 0, "The reset must remove the frame rate limit")
	GameSettings.load_settings()
	assert(_is_pressed_by(&"sprint", _key(KEY_V)), "The keybind must load")
	assert(not _is_pressed_by(&"crouch", _key(KEY_CTRL)), "The empty slot must load")
	assert(Engine.max_fps == 144, "The frame rate limit must load")
	var music := AudioServer.get_bus_index(&"Music")
	assert(is_equal_approx(AudioServer.get_bus_volume_linear(music), 0.25), "The volume must load")
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")), "Zero must mute")


func test_damaged_values_are_ignored() -> void:
	var config := ConfigFile.new()
	config.set_value("keybinds", "jump", 7)
	config.set_value("video", "frame_limit", "wrong")
	config.set_value("audio", "Music", "loud")
	GameSettings.keybinds.load_from(config)
	GameSettings.video.load_from(config)
	GameSettings.audio.load_from(config)
	assert(_is_pressed_by(&"jump", _key(KEY_SPACE)), "Jump must keep its key")
	assert(Engine.max_fps == 0, "The frame rate limit must stay off")
	assert(GameSettings.audio.get_volume(&"Music") == 1.0, "The volume must stay at full")


func test_value_that_the_renderer_does_not_have_stays_in_the_file() -> void:
	var video := GameSettings.video
	var file := ConfigFile.new()
	file.set_value("video", "anti_aliasing", "other_renderer_only")
	video.load_from(file)
	assert(video.get_setting("anti_aliasing").value == &"off", "The game must use the default")
	var saved := ConfigFile.new()
	video.save_to(saved)
	assert(saved.get_value("video", "anti_aliasing", "") == "other_renderer_only", "It must stay")
	video.get_setting("anti_aliasing").select(&"off")
	saved = ConfigFile.new()
	video.save_to(saved)
	assert(not saved.has_section_key("video", "anti_aliasing"), "The player's choice must replace it")


func test_window_mode_follows_the_window() -> void:
	var setting := GameSettings.video.get_setting("window_mode") as WindowModeSetting
	setting.follow(DisplayServer.WINDOW_MODE_FULLSCREEN)
	assert(setting.value == &"borderless", "The setting must show the mode of the window")
	setting.follow(DisplayServer.WINDOW_MODE_MINIMIZED)
	assert(setting.value == &"borderless", "A minimized window must not change the setting")
	setting.follow(DisplayServer.WINDOW_MODE_MAXIMIZED)
	assert(setting.value == &"windowed", "A maximized window is a window")


func test_anti_aliasing_uses_one_method() -> void:
	var setting := GameSettings.video.get_setting("anti_aliasing")
	var root := get_tree().root
	setting.select(&"msaa_4x")
	assert(root.msaa_3d == Viewport.MSAA_4X, "MSAA must be on")
	setting.select(&"off")
	assert(root.msaa_3d == Viewport.MSAA_DISABLED and not root.use_taa, "All methods must be off")


func test_fsr_mode_and_taa() -> void:
	var upscaling := FsrUpscaling.new("vulkan", "forward_plus")
	var video := VideoSettings.new(get_tree(), get_viewport(), upscaling)
	var fsr := video.get_setting("fsr")
	var anti_aliasing := video.get_setting("anti_aliasing")
	for mode: String in FsrUpscaling.Quality:
		assert(fsr.choices.has(StringName(mode)), "The menu must have the mode %s" % mode)
	assert(not anti_aliasing.is_choice_available(&"taa"), "TAA must be off while FSR is on")
	assert(anti_aliasing.is_choice_available(&"msaa_4x"), "FSR must not block MSAA")
	fsr.select(&"OFF")
	assert(upscaling.quality == FsrUpscaling.Quality.OFF, "The mode must reach the FSR module")
	assert(anti_aliasing.is_choice_available(&"taa"), "TAA must be possible without FSR")
	upscaling.free()


func test_metalfx_row_and_anti_aliasing() -> void:
	var support := MetalFxSupport.new(true, 0.5)
	var upscaling := FsrUpscaling.new("metal", "forward_plus", support)
	var video := VideoSettings.new(get_tree(), get_viewport(), upscaling)
	var row := video.get_setting("fsr")
	var anti_aliasing := video.get_setting("anti_aliasing")
	assert(row.is_available() and row.label == "MetalFX Upscaling", "The row must name MetalFX")
	assert(row.is_choice_available(&"PERFORMANCE"), "The device supports this mode")
	assert(not row.is_choice_available(&"ULTRA_PERFORMANCE"), "The device limit must apply")
	for choice: StringName in [&"taa", &"msaa_4x"]:
		assert(not anti_aliasing.is_choice_available(choice), "MetalFX must block %s" % choice)
	row.select(&"OFF")
	for choice: StringName in [&"taa", &"msaa_4x"]:
		assert(anti_aliasing.is_choice_available(choice), "%s must be possible again" % choice)
	upscaling.free()


func test_menu_gives_the_reason_when_there_is_no_upscaler() -> void:
	var upscaling := FsrUpscaling.new("metal", "forward_plus", MetalFxSupport.new())
	var row := (load("res://scenes/ui/settings/option_row.tscn") as PackedScene).instantiate()
	add_child(row)
	(row as OptionRow).show_setting(UpscalingSetting.new(upscaling))
	assert((row as OptionRow).options.disabled, "The player must not change the mode")
	assert((row as OptionRow).reason_label.text.contains("MetalFX"), "The reason must name MetalFX")
	upscaling.free()


func test_ambient_occlusion_applies_to_maps_now_and_later() -> void:
	var setting := GameSettings.video.get_setting("ambient_occlusion")
	var first := _add_world_environment()
	setting.select(&"high")
	assert(first.environment.ssao_enabled, "The map that is loaded must change")
	var second := _add_world_environment()
	assert(second.environment.ssao_enabled, "A map that loads later must change")
	setting.select(&"off")
	assert(not first.environment.ssao_enabled and not second.environment.ssao_enabled,
			"Off must apply to all maps")


func _add_world_environment() -> WorldEnvironment:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	add_child(world)
	return world


func _is_pressed_by(action: StringName, event: InputEvent) -> bool:
	return InputMap.event_is_action(event, action)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event
