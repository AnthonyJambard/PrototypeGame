@tool
class_name GreyboxRamp
extends GreyboxPiece
## A ramp that goes up from the floor (+Z end) to `size.y` (-Z end).


func _apply_size() -> void:
	# The prism slopes along its X axis. The mesh node turns that axis to -Z.
	(_mesh_instance.mesh as PrismMesh).size = Vector3(size.z, size.y, size.x)
	_mesh_instance.position = Vector3.UP * size.y * 0.5

	var half_width := size.x * 0.5
	var half_length := size.z * 0.5
	(_collision.shape as ConvexPolygonShape3D).points = PackedVector3Array([
		Vector3(-half_width, 0.0, half_length),
		Vector3(half_width, 0.0, half_length),
		Vector3(-half_width, 0.0, -half_length),
		Vector3(half_width, 0.0, -half_length),
		Vector3(-half_width, size.y, -half_length),
		Vector3(half_width, size.y, -half_length),
	])
