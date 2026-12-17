@tool
extends Node3D
class_name ClickableObject

@export var action_left: ClickActions.Action
@export var action_right: ClickActions.Action
@export var outline_targets: Array[GeometryInstance3D] = []

var game_manager: GameManager

var _meshes: Array[GeometryInstance3D] = []
@export var push_force: float = 3
@export var pull_force: float = 3

func _ready() -> void:
	
	
	if Engine.is_editor_hint():
		return

	_meshes = _resolve_outline_targets()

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

func click(mouse_button_index: int) -> void:
	if(mouse_button_index == 0):
		ClickActions.run(action_left, self)
	if(mouse_button_index == 1):
		ClickActions.run(action_right, self)

func start_hover(outline_mat: Material = null) -> void:
	_set_outline(outline_mat)

func stop_hover() -> void:
	_set_outline(null)

func _set_outline(material: Material) -> void:
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = material

func _resolve_outline_targets() -> Array[GeometryInstance3D]:
	if not outline_targets.is_empty():
		return outline_targets
	var search_root: Node = get_parent() if get_parent() is PhysicsBody3D else self
	return _find_geometry(search_root)

func _find_geometry(node: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	if node is GeometryInstance3D:
		found.append(node)
	for child in node.get_children():
		found.append_array(_find_geometry(child))
	return found
