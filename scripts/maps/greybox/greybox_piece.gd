@tool
@abstract
class_name GreyboxPiece
extends StaticBody3D
## Placeholder level geometry with a size that you can edit in the inspector.
##
## The origin is at the center of the bottom face, so `position.y` is the
## height of the surface below the piece.

@export var size := Vector3.ONE:
	set(value):
		size = value.max(Vector3.ONE * 0.01)
		_refresh()

@export var material: Material:
	set(value):
		material = value
		_refresh()

@onready var _mesh_instance: MeshInstance3D = $Mesh
# The subclasses use it in _apply_size().
@warning_ignore("unused_private_class_variable")
@onready var _collision: CollisionShape3D = $Collision


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_mesh_instance.material_override = material
	_apply_size()


## Fits the mesh and the collision shape to `size`.
@abstract func _apply_size() -> void
