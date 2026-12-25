extends Node
## Checks that the project starts: the main scene loads and can be displayed.

var _main: Node


func before_each() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var packed := load(path) as PackedScene
	assert(packed != null, "The main scene must load")
	_main = packed.instantiate()
	add_child(_main)
	await get_tree().process_frame


func test_main_scene_is_in_the_tree() -> void:
	assert(_main.is_inside_tree(), "The main scene must enter the scene tree")


func test_main_scene_has_an_active_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	assert(camera != null, "The main scene must have an active camera")
	assert(_main.is_ancestor_of(camera), "The active camera must be in the main scene")
