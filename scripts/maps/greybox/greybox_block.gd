@tool
class_name GreyboxBlock
extends GreyboxPiece
## A box for floors, walls, platforms and bars.


func _apply_size() -> void:
	(_mesh_instance.mesh as BoxMesh).size = size
	(_collision.shape as BoxShape3D).size = size
	var center := Vector3.UP * size.y * 0.5
	_mesh_instance.position = center
	_collision.position = center
