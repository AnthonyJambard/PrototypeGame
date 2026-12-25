@abstract
class_name ChoiceSetting
extends RefCounted
## A setting with a fixed list of values. A subclass adds the choices and applies the value.

signal changed

## The name of the setting in the settings file.
var id: String
## The name that the player sees.
var label: String
var default_value: StringName
var value: StringName

## The choices in display order: the value and the name that the player sees.
var choices: Dictionary[StringName, String] = {}

## A saved value that is not in the list, for example because this renderer does not have it.
## The file keeps it until the player selects a value.
var _unsupported_value := &""


func _init(setting_id: String, setting_label: String, setting_default: StringName) -> void:
	id = setting_id
	label = setting_label
	default_value = setting_default
	value = setting_default


## Sets and applies a value. Ignores a value that is not in the list, such as one from an old file.
func select(new_value: StringName) -> void:
	if not choices.has(new_value) or (new_value == value and _unsupported_value.is_empty()):
		return
	_unsupported_value = &""
	if new_value != value:
		value = new_value
		_apply()
	changed.emit()


## Uses a value from the settings file.
func restore(saved_value: StringName) -> void:
	if choices.has(saved_value):
		select(saved_value)
	else:
		_unsupported_value = saved_value


## Returns the value for the settings file, or an empty string for the default.
func get_value_to_save() -> StringName:
	if not _unsupported_value.is_empty():
		return _unsupported_value
	return &"" if value == default_value else value


## False if this computer cannot use the setting. The menu then does not let the player change it.
func is_available() -> bool:
	return true


## Tells the player why the setting is not available.
func get_unavailable_reason() -> String:
	return ""


## False for a choice that has no effect at this time, because of a different setting.
func is_choice_available(_choice: StringName) -> bool:
	return true


@abstract func _apply() -> void
