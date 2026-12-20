class_name MouseInteractor
extends Node

const RAY_LENGTH: float = 1000.0
const MAX_OCCLUSION_SKIPS: int = 32
const MAX_PARENT_SEARCH_DEPTH: int = 3

@export var outline_material: Material
@export var out_of_range_outline_material: Material
@export var interaction_range: float = 4.0
@export var extra_excludes: Array[CollisionObject3D] = []
@export var ignore_group: StringName = &"mouse_ignore"

var cursor_normal: Texture2D = load("res://Art/Cursor/Normal-Select.png")
var cursor_hand: Texture2D = load("res://Art/Cursor/Link-Select.png")

var camera: Camera3D
var player: CharacterBody3D
var wall_occlusion: WallOcclusionHandler
var hovered: ClickableObject = null
var hovered_in_range: bool = false

var exclude_list: Array[RID] = []


func _ready() -> void:
	_collect_group_excludes("bootlicker_area_collision_shape")
	if ignore_group != &"":
		_collect_group_excludes(ignore_group)
	_auto_setup()


func setup(cam: Camera3D, target_player: CharacterBody3D, occlusion: WallOcclusionHandler) -> void:
	camera = cam
	player = target_player
	wall_occlusion = occlusion


func _auto_setup() -> void:
	if not is_instance_valid(camera):
		camera = get_parent() as Camera3D
		if not camera:
			camera = get_viewport().get_camera_3d()
	if not is_instance_valid(player) and camera and camera.get_parent():
		player = camera.get_parent().get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(wall_occlusion) and camera:
		wall_occlusion = camera.get_node_or_null("WallOcclusionHandler") as WallOcclusionHandler


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		_auto_setup()
		if not is_instance_valid(camera) or not is_instance_valid(player):
			push_warning("MouseInteractor: camera=%s player=%s" % [camera, player])
			return

	if Input.is_action_just_pressed("click_left"):
		handle_click(0)
	if Input.is_action_just_pressed("click_right"):
		handle_click(1)

	update_hover()


func get_mouse_raycast() -> Dictionary:
	var mouse: Vector2 = camera.get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse)
	var to: Vector3 = from + camera.project_ray_normal(mouse) * RAY_LENGTH

	var exclude: Array[RID] = [player.get_rid()]
	for obj in extra_excludes:
		if is_instance_valid(obj):
			exclude.append(obj.get_rid())
	exclude.append_array(exclude_list)

	var world := camera.get_world_3d()
	var result: Dictionary = RaycastHelper.cast(world, from, to, exclude)

	var skips := 0
	while result and wall_occlusion and wall_occlusion.is_collider_hidden(result.collider):
		if skips >= MAX_OCCLUSION_SKIPS:
			return {}
		exclude.append(result.rid)
		result = RaycastHelper.cast(world, from, to, exclude)
		skips += 1

	return result


func is_in_range(hit_position: Vector3) -> bool:
	return player.global_position.distance_to(hit_position) <= interaction_range


func handle_click(mouse_button_index: int) -> void:
	var result: Dictionary = get_mouse_raycast()
	if result.is_empty() or not is_in_range(result.position):
		return

	var target := find_clickable(result.collider)
	if target:
		target.click(mouse_button_index)


func update_hover() -> void:
	if hovered != null and not is_instance_valid(hovered):
		hovered = null
		hovered_in_range = false
		Input.set_custom_mouse_cursor(cursor_normal)

	var result: Dictionary = get_mouse_raycast()
	var target: ClickableObject = null
	var in_range := false

	if not result.is_empty():
		target = find_clickable(result.collider)
		if target:
			in_range = is_in_range(result.position)

	if target == hovered and in_range == hovered_in_range:
		return

	if hovered and hovered != target:
		set_outline(hovered, null)
		Input.set_custom_mouse_cursor(cursor_normal)

	hovered = target
	hovered_in_range = in_range

	if hovered:
		var mat: Material = outline_material if hovered_in_range else out_of_range_outline_material
		set_outline(hovered, mat)
		Input.set_custom_mouse_cursor(cursor_hand if hovered_in_range else cursor_normal)


func get_hovered_clickable() -> ClickableObject:
	var result: Dictionary = get_mouse_raycast()
	if result.is_empty():
		return null
	return find_clickable(result.collider)


func set_outline(obj: ClickableObject, material: Material) -> void:
	if not is_instance_valid(obj):
		return

	var meshes: Array = []
	var targets = obj.get("outline_targets")
	if targets != null and not targets.is_empty():
		meshes = targets
	elif obj.get_parent():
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


func find_clickable(collider: Object) -> ClickableObject:
	var node := collider as Node
	if node == null:
		return null

	for c in node.get_children():
		if c is ClickableObject:
			return c

	var current: Node = node
	for i in MAX_PARENT_SEARCH_DEPTH:
		current = current.get_parent()
		if current == null:
			break
		if current is ClickableObject:
			return current
		for c in current.get_children():
			if c is ClickableObject:
				return c

	return null


func _collect_group_excludes(group_name: StringName) -> void:
	for object: Node in get_tree().get_nodes_in_group(group_name):
		if object is CollisionObject3D:
			exclude_list.append(object.get_rid())
		elif object.get_parent() is CollisionObject3D:
			exclude_list.append(object.get_parent().get_rid())
