@tool
extends Node3D
class_name ClickableObject

@export var action: ClickActions.Action

func _ready() -> void:
	if get_parent() is PhysicsBody3D:
		return
	
	var body := StaticBody3D.new()
	add_child(body)

	for child in get_children():
		if child is MeshInstance3D and child.mesh:
			var shape := CollisionShape3D.new()
			shape.shape = child.mesh.create_trimesh_shape()
			shape.transform = child.transform
			body.add_child(shape)

func click() -> void:
	ClickActions.run(action, self)

func start_hover() -> void:
	pass

func stop_hover() -> void:
	pass
