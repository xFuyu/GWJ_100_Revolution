class_name WallOcclusionHandler
extends Node

@export var wall_transparency: float = 0.7

var camera: Camera3D
var player: CharacterBody3D
var target_offset: Vector3
var hidden_walls: Array[Node3D] = []

func setup(cam: Camera3D, target_player: CharacterBody3D, offset: Vector3) -> void:
	camera = cam
	player = target_player
	target_offset = offset

func _physics_process(_delta: float) -> void:
	if not camera or not player:
		return
	update_hidden_walls()

func is_collider_hidden(collider: Node) -> bool:
	return get_wall(collider) in hidden_walls

func update_hidden_walls() -> void:
	for wall: Node3D in hidden_walls:
		set_wall_transparency(wall, 0.0)
	hidden_walls.clear()

	var to: Vector3 = player.global_position + target_offset
	var from: Vector3 = camera.project_ray_origin(camera.unproject_position(to))
	var exclude: Array[RID] = [player.get_rid()]
	var result: Dictionary = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

	while result:
		var wall: Node3D = get_wall(result.collider)
		if wall:
			set_wall_transparency(wall, wall_transparency)
			hidden_walls.append(wall)
		exclude.append(result.rid)
		result = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

func get_wall(node: Node) -> Node3D:
	while node and not node.is_in_group("hideable_wall"):
		node = node.get_parent()
	return node as Node3D

func set_wall_transparency(wall: Node3D, value: float) -> void:
	if wall is GeometryInstance3D:
		wall.transparency = value
