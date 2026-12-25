extends Node
## Autoload "GameSettings": loads the settings at start and saves them after a change.

const FILE_PATH := "user://settings.cfg"
## A slider makes many changes, so wait before the file is written.
const SAVE_DELAY := 0.5

var keybinds: KeybindSettings
var video: VideoSettings
var audio: AudioSettings

var _sections: Array[SettingsSection] = []
var _save_timer := Timer.new()


func _ready() -> void:
	keybinds = KeybindSettings.new()
	video = VideoSettings.new(get_tree(), get_tree().root, Upscaling)
	audio = AudioSettings.new()
	_sections = [keybinds, video, audio]

	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY
	_save_timer.timeout.connect(save)
	add_child(_save_timer)

	load_settings()
	for section in _sections:
		section.changed.connect(_save_timer.start.bind(SAVE_DELAY))


func _exit_tree() -> void:
	if not _save_timer.is_stopped():
		save()


func load_settings() -> void:
	var config := ConfigFile.new()
	# There is no file before the first change. Then the defaults stay.
	if config.load(FILE_PATH) != OK:
		return
	for section in _sections:
		section.load_from(config)


func save() -> void:
	_save_timer.stop()
	var config := ConfigFile.new()
	for section in _sections:
		section.save_to(config)
	var error := config.save(FILE_PATH)
	if error != OK:
		push_warning("Cannot save the settings: %s" % error_string(error))
