extends RefCounted
## Checks the graphics driver of each desktop platform and the OpenGL fallback.
##
## The editor does not save a setting that has its default value in project.godot.
## Thus, this test also finds a change of the engine defaults.

const DEVICE := "rendering/rendering_device/"
const DESKTOP_DRIVERS: Dictionary[String, String] = {
	"windows": "vulkan",
	"linuxbsd": "vulkan",
	"macos": "metal",
}


func test_renderer_is_forward_plus() -> void:
	var method: String = ProjectSettings.get_setting("rendering/renderer/rendering_method")
	assert(method == "forward_plus", "The desktop renderer must be Forward+")


func test_default_driver_of_each_desktop_platform() -> void:
	for platform in DESKTOP_DRIVERS:
		var driver: String = ProjectSettings.get_setting(DEVICE + "driver." + platform)
		var expected := DESKTOP_DRIVERS[platform]
		assert(driver == expected, "The driver on %s must be %s" % [platform, expected])


func test_opengl_is_the_fallback() -> void:
	assert(ProjectSettings.get_setting(DEVICE + "fallback_to_opengl3"),
			"The OpenGL fallback must be on")
	assert(not ProjectSettings.get_setting(DEVICE + "fallback_to_d3d12"),
			"The Direct3D 12 fallback must be off")
