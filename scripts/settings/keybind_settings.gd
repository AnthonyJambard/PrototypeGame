class_name KeybindSettings
extends SettingsSection
## The keys and mouse buttons of each game action. It changes [InputMap] directly.
##
## Each action has [constant SLOT_COUNT] slots. A slot holds [InputBinding] text, or an empty string.
## The default bindings are the input map of the project settings.

const SLOT_COUNT := 2
## The engine uses this prefix for its own menu actions.
const ENGINE_ACTION_PREFIX := "ui_"

var _slots: Dictionary[StringName, PackedStringArray] = {}


func _init() -> void:
	for action in get_actions():
		_slots[action] = _get_default_slots(action)


func get_id() -> String:
	return "keybinds"


## All game actions. A new action in the project settings appears automatically.
func get_actions() -> Array[StringName]:
	return InputMap.get_actions().filter(
			func(action: StringName) -> bool: return not action.begins_with(ENGINE_ACTION_PREFIX))


## Returns null for an empty slot.
func get_binding(action: StringName, slot: int) -> InputEvent:
	return InputBinding.decode(_slots[action][slot])


## Binds a key or a mouse button. If another slot has it, the two slots exchange their bindings.
func bind(action: StringName, slot: int, event: InputEvent) -> void:
	var binding := InputBinding.encode(event)
	if InputBinding.decode(binding) == null or _slots[action][slot] == binding:
		return
	var previous := _slots[action][slot]
	for other: StringName in _slots:
		var other_slot := _slots[other].find(binding)
		if other_slot >= 0:
			_set_slot(other, other_slot, previous)
	_set_slot(action, slot, binding)
	changed.emit()


func clear(action: StringName, slot: int) -> void:
	_set_slot(action, slot, "")
	changed.emit()


func load_from(config: ConfigFile) -> void:
	for action: StringName in _slots:
		var saved: Variant = config.get_value(get_id(), action, "")
		if saved is not PackedStringArray:
			continue
		for slot in mini(SLOT_COUNT, (saved as PackedStringArray).size()):
			_set_slot(action, slot, InputBinding.encode(InputBinding.decode(saved[slot])))
	changed.emit()


func save_to(config: ConfigFile) -> void:
	for action: StringName in _slots:
		if _slots[action] != _get_default_slots(action):
			config.set_value(get_id(), action, _slots[action])


func reset_to_defaults() -> void:
	for action: StringName in _slots:
		var defaults := _get_default_slots(action)
		for slot in SLOT_COUNT:
			_set_slot(action, slot, defaults[slot])
	changed.emit()


func _set_slot(action: StringName, slot: int, binding: String) -> void:
	_slots[action][slot] = binding
	_update_input_map(action)


## Replaces the keys and mouse buttons. Other events, such as gamepad buttons, stay.
func _update_input_map(action: StringName) -> void:
	for event in InputMap.action_get_events(action):
		if InputBinding.is_supported(event):
			InputMap.action_erase_event(action, event)
	for binding in _slots[action]:
		var event := InputBinding.decode(binding)
		if event != null:
			InputMap.action_add_event(action, event)


func _get_default_slots(action: StringName) -> PackedStringArray:
	var slots := PackedStringArray()
	var project_action: Dictionary = ProjectSettings.get_setting("input/" + action, {})
	for event: InputEvent in project_action.get("events", []):
		if InputBinding.is_supported(event) and slots.size() < SLOT_COUNT:
			slots.append(InputBinding.encode(event))
	slots.resize(SLOT_COUNT)
	return slots
