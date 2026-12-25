extends RefCounted
## Checks that the game uses Vulkan first and OpenGL as the only fallback.
##
## The editor does not save a setting that has its default value in project.godot.
## Thus, this test also finds a change of the engine defaults.

const DEVICE := "rendering/rendering_device/"
const DESKTOP_PLATFORMS: Array[String] = ["windows", "linuxbsd", "macos"]


func test_renderer_is_forward_plus() -> void:
	var method: String = ProjectSettings.get_setting("rendering/renderer/rendering_method")
	assert(method == "forward_plus", "The desktop renderer must be Forward+")


func test_vulkan_is_the_default_driver_on_desktop() -> void:
	for platform in DESKTOP_PLATFORMS:
		var driver: String = ProjectSettings.get_setting(DEVICE + "driver." + platform)
		assert(driver == "vulkan", "The default driver must be Vulkan on %s" % platform)


func test_opengl_is_the_only_fallback() -> void:
	assert(ProjectSettings.get_setting(DEVICE + "fallback_to_opengl3"),
			"The OpenGL fallback must be on")
	assert(not ProjectSettings.get_setting(DEVICE + "fallback_to_d3d12"),
			"The Direct3D 12 fallback must be off")
