class_name VideoSettings
extends SettingsSection
## The video settings. The video page shows one row for each item in [member settings].

var settings: Array[ChoiceSetting] = []


func _init(tree: SceneTree, viewport: Viewport, upscaling: FsrUpscaling) -> void:
	add_setting(WindowModeSetting.new(tree.root))
	add_setting(VsyncSetting.new())
	add_setting(FrameLimitSetting.new())
	add_setting(UpscalingSetting.new(upscaling))
	add_setting(AntiAliasingSetting.new(viewport, upscaling))
	add_setting(AmbientOcclusionSetting.new(tree))


func add_setting(setting: ChoiceSetting) -> void:
	settings.append(setting)
	setting.changed.connect(changed.emit)


func get_setting(id: String) -> ChoiceSetting:
	for setting in settings:
		if setting.id == id:
			return setting
	return null


func get_id() -> String:
	return "video"


func load_from(config: ConfigFile) -> void:
	for setting in settings:
		if config.has_section_key(get_id(), setting.id):
			setting.restore(StringName(str(config.get_value(get_id(), setting.id))))


func save_to(config: ConfigFile) -> void:
	for setting in settings:
		var value := setting.get_value_to_save()
		if not value.is_empty():
			config.set_value(get_id(), setting.id, String(value))


func reset_to_defaults() -> void:
	for setting in settings:
		setting.select(setting.default_value)
