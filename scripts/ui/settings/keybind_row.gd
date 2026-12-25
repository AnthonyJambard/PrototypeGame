class_name KeybindRow
extends HBoxContainer
## The bindings of one action. Each button is one slot of [KeybindSettings].

@export var name_label: Label
@export var buttons: Array[KeybindButton] = []

var _settings: KeybindSettings
var _action: StringName


func _ready() -> void:
	for slot in buttons.size():
		buttons[slot].binding_chosen.connect(
				func(event: InputEvent) -> void: _settings.bind(_action, slot, event))
		buttons[slot].clear_requested.connect(func() -> void: _settings.clear(_action, slot))


func show_action(settings: KeybindSettings, action: StringName) -> void:
	_settings = settings
	_action = action
	name_label.text = action.capitalize()
	refresh()


func refresh() -> void:
	for slot in buttons.size():
		buttons[slot].show_binding(_settings.get_binding(_action, slot))
