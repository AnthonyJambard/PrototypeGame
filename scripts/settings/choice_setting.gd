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


func _init(setting_id: String, setting_label: String, setting_default: StringName) -> void:
	id = setting_id
	label = setting_label
	default_value = setting_default
	value = setting_default


## Sets and applies a value. Ignores a value that is not in the list, such as one from an old file.
func select(new_value: StringName) -> void:
	if new_value == value or not choices.has(new_value):
		return
	value = new_value
	_apply()
	changed.emit()


## False if this computer cannot use the setting. The menu then does not let the player change it.
func is_available() -> bool:
	return true


## Tells the player why the setting is not available.
func get_unavailable_reason() -> String:
	return ""


## False for a choice that has no effect at this time, because of a different setting.
func is_choice_available(_choice: StringName) -> bool:
	return true


func is_default() -> bool:
	return value == default_value


@abstract func _apply() -> void
