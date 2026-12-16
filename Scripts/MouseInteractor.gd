class_name MouseInteractor
extends Node

const RAY_LENGTH: float = 1000.0

@export var outline_material: Material

var game_manager = GameManager

var cursor_normal := load("res://Art/Cursor/Normal-Select.png")
var cursor_hand := load("res://Art/Cursor/Link-Select.png")

var camera: Camera3D
var player: CharacterBody3D
var wall_occlusion: WallOcclusionHandler
var hovered: ClickableObject = null

var exclude_list: Array[RID]

func setup(cam: Camera3D, target_player: CharacterBody3D, occlusion: WallOcclusionHandler) -> void:
	camera = cam
	player = target_player
	wall_occlusion = occlusion

func _physics_process(_delta: float) -> void:
	if not camera or not player:
		return

	if Input.is_action_just_pressed("click_left"):
		handle_click(0)
	if Input.is_action_just_pressed("click_right"):
		handle_click(1)
		
	update_hover()

func handle_click(mouse_button_index: int) -> void:
	var mouse: Vector2 = camera.get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse)
	var to: Vector3 = from + camera.project_ray_normal(mouse) * RAY_LENGTH
	var exclude: Array[RID] = [player.get_rid()]
	exclude.append_array(exclude_list)
	var result: Dictionary = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

	while result and wall_occlusion and wall_occlusion.is_collider_hidden(result.collider):
		exclude.append(result.rid)
		result = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

	if result:
		var target := find_clickable(result.collider)
		if target:
			target.click(mouse_button_index)

func update_hover() -> void:
	var target: ClickableObject = get_hovered_clickable()
	if target == hovered:
		return

	if is_instance_valid(hovered):
		set_outline(hovered, null)
		Input.set_custom_mouse_cursor(cursor_normal)


	hovered = target

	if is_instance_valid(hovered):
		set_outline(hovered, outline_material)
		Input.set_custom_mouse_cursor(cursor_hand)

func get_hovered_clickable() -> ClickableObject:
	var mouse: Vector2 = camera.get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse)
	var to: Vector3 = from + camera.project_ray_normal(mouse) * RAY_LENGTH
	var exclude: Array[RID] = [player.get_rid()]
	exclude.append_array(exclude_list)
	var result: Dictionary = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

	while result and wall_occlusion and wall_occlusion.is_collider_hidden(result.collider):
		exclude.append(result.rid)
		result = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

	if result:
		return find_clickable(result.collider)
	return null

func set_outline(obj: ClickableObject, material: Material) -> void:
	var meshes: Array = []
	var targets = obj.get("outline_targets")
	if targets != null and not targets.is_empty():
		meshes = targets
	else:
		meshes = find_geometry(obj.get_parent())
	for mesh in meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = material

func find_geometry(node: Node) -> Array:
	var found: Array = []
	if node is GeometryInstance3D:
		found.append(node)
	for child in node.get_children():
		found.append_array(find_geometry(child))
	return found

func find_clickable(collider: Node) -> ClickableObject:
	if collider.get_parent() is ClickableObject:
		return collider.get_parent()
	for c in collider.get_children():
		if c is ClickableObject:
			return c
	return null
	
func _ready() -> void:
	for object: Node in get_tree().get_nodes_in_group("bootlicker_area_collision_shape"):
		if object is CollisionObject3D:
			exclude_list.append(object.get_rid())
		elif object.get_parent() is CollisionObject3D:
			exclude_list.append(object.get_parent().get_rid())
