class_name VolumeRow
extends HBoxContainer
## The volume of one audio bus as a label, a slider and a percentage.

@export var name_label: Label
@export var slider: HSlider
@export var value_label: Label

var _settings: AudioSettings
var _bus: StringName


func _ready() -> void:
	slider.value_changed.connect(
			func(percent: float) -> void: _settings.set_volume(_bus, percent / 100.0))


func show_bus(settings: AudioSettings, bus: StringName) -> void:
	_settings = settings
	_bus = bus
	name_label.text = bus
	refresh()


func refresh() -> void:
	var percent := roundf(_settings.get_volume(_bus) * 100.0)
	slider.set_value_no_signal(percent)
	value_label.text = "%d%%" % percent
