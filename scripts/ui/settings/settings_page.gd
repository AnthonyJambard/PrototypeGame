@abstract
class_name SettingsPage
extends VBoxContainer
## A page with one row for each setting of a [SettingsSection], and a reset button.

@export var row_scene: PackedScene
@export var rows: Container
@export var reset_button: Button

var _section: SettingsSection


func _ready() -> void:
	_section = _get_section()
	_add_rows()
	reset_button.pressed.connect(_section.reset_to_defaults)
	_section.changed.connect(_refresh_rows)


@abstract func _get_section() -> SettingsSection


@abstract func _add_rows() -> void


func _add_row() -> Node:
	var row := row_scene.instantiate()
	rows.add_child(row)
	return row


func _refresh_rows() -> void:
	for row in rows.get_children():
		row.call(&"refresh")
