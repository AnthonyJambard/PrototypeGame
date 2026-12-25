class_name AmbientOcclusionSetting
extends ChoiceSetting
## Darkens corners and gaps with screen-space ambient occlusion (SSAO).
##
## SSAO operates with the Forward+ and the Compatibility (OpenGL) renderer. A map can set its
## strength and radius in its environment. This setting also applies to maps that load later.

const OFF := &"off"
const QUALITIES: Dictionary[StringName, RenderingServer.EnvironmentSSAOQuality] = {
	&"low": RenderingServer.ENV_SSAO_QUALITY_LOW,
	&"medium": RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
	&"high": RenderingServer.ENV_SSAO_QUALITY_HIGH,
	&"ultra": RenderingServer.ENV_SSAO_QUALITY_ULTRA,
}
## These qualities calculate at half of the resolution, which is much faster.
const HALF_SIZE_QUALITIES: Array[StringName] = [&"low", &"medium"]
const PROJECT_SETTINGS := "rendering/environment/ssao/"

var _tree: SceneTree


func _init(tree: SceneTree) -> void:
	super("ambient_occlusion", "Ambient Occlusion", OFF)
	choices = {OFF: "Off", &"low": "Low", &"medium": "Medium", &"high": "High", &"ultra": "Ultra"}
	_tree = tree
	_tree.node_added.connect(_on_node_added)


func _apply() -> void:
	if value != OFF:
		RenderingServer.environment_set_ssao_quality(
				QUALITIES[value],
				HALF_SIZE_QUALITIES.has(value),
				ProjectSettings.get_setting(PROJECT_SETTINGS + "adaptive_target"),
				ProjectSettings.get_setting(PROJECT_SETTINGS + "blur_passes"),
				ProjectSettings.get_setting(PROJECT_SETTINGS + "fadeout_from"),
				ProjectSettings.get_setting(PROJECT_SETTINGS + "fadeout_to"))
	for node in _tree.root.find_children("*", "WorldEnvironment", true, false):
		_apply_to(node as WorldEnvironment)


func _on_node_added(node: Node) -> void:
	if node is WorldEnvironment:
		_apply_to(node as WorldEnvironment)


func _apply_to(world: WorldEnvironment) -> void:
	if world.environment != null:
		world.environment.ssao_enabled = value != OFF
