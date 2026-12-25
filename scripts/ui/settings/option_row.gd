class_name OptionRow
extends HBoxContainer
## One [ChoiceSetting] as a label and a drop-down list, with the reason if it is not available.

const UNAVAILABLE_TEXT := "Not Available"

@export var name_label: Label
@export var reason_label: Label
@export var options: OptionButton

var _setting: ChoiceSetting


func _ready() -> void:
	options.item_selected.connect(
			func(index: int) -> void: _setting.select(options.get_item_metadata(index)))


func show_setting(setting: ChoiceSetting) -> void:
	_setting = setting
	name_label.text = setting.label
	options.clear()
	for choice in setting.choices:
		options.add_item(setting.choices[choice])
		options.set_item_metadata(options.item_count - 1, choice)
	refresh()


func refresh() -> void:
	for index in options.item_count:
		var choice: StringName = options.get_item_metadata(index)
		options.set_item_disabled(index, not _setting.is_choice_available(choice))
		if choice == _setting.value:
			options.select(index)
	var is_available := _setting.is_available()
	options.disabled = not is_available
	reason_label.visible = not is_available
	if not is_available:
		options.text = UNAVAILABLE_TEXT
		reason_label.text = _setting.get_unavailable_reason()
