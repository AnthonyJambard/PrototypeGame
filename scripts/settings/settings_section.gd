@abstract
class_name SettingsSection
extends RefCounted
## One group of settings. A new value takes effect immediately, then [signal changed] is emitted.

# The subclasses emit it.
@warning_ignore("unused_signal")
signal changed


## The name of the section in the settings file.
@abstract func get_id() -> String


## Uses the values in the file. Values that are not in the file do not change.
@abstract func load_from(config: ConfigFile) -> void


## Writes only the values that are different from the defaults.
@abstract func save_to(config: ConfigFile) -> void


@abstract func reset_to_defaults() -> void
