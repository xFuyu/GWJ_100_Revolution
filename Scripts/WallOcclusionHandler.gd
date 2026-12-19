class_name WallOcclusionHandler
extends Node

@export var wall_transparency: float = 0.7
@export var fade_speed: float = 10.0
@export var fade_delay: float = 1.0

var camera: Camera3D
var player: CharacterBody3D
var target_offset: Vector3
var hidden_walls: Array[Node3D] = []
var wall_timers: Dictionary = {}

func setup(cam: Camera3D, target_player: CharacterBody3D, offset: Vector3) -> void:
	camera = cam
	player = target_player
	target_offset = offset

func _physics_process(delta: float) -> void:
	if not camera or not player:
		return
	update_hidden_walls()
	update_wall_fading(delta)

func is_collider_hidden(collider: Node) -> bool:
	var wall: Node3D = get_wall(collider)
	return wall != null and (wall in hidden_walls or wall_timers.get(wall, 0.0) > 0.0)

func update_hidden_walls() -> void:
	hidden_walls.clear()

	var to: Vector3 = player.global_position + target_offset
	var from: Vector3 = camera.project_ray_origin(camera.unproject_position(to))
	var exclude: Array[RID] = [player.get_rid()]
	var result: Dictionary = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

	while result:
		var wall: Node3D = get_wall(result.collider)
		if wall:
			if wall not in hidden_walls:
				hidden_walls.append(wall)
			wall_timers[wall] = fade_delay
		exclude.append(result.rid)
		result = RaycastHelper.cast(camera.get_world_3d(), from, to, exclude)

func update_wall_fading(delta: float) -> void:
	var fade_factor: float = 1.0 - exp(-fade_speed * delta)

	for wall in wall_timers.keys():
		if not is_instance_valid(wall):
			wall_timers.erase(wall)
			continue

		var is_blocked: bool = wall in hidden_walls
		if not is_blocked:
			wall_timers[wall] -= delta

		var stay_hidden: bool = is_blocked or wall_timers[wall] > 0.0
		var target: float = wall_transparency if stay_hidden else 0.0
		var current: float = get_wall_transparency(wall)
		var next: float = lerpf(current, target, fade_factor)

		if absf(next - target) < 0.005:
			next = target

		set_wall_transparency(wall, next)

		if not stay_hidden and is_zero_approx(next):
			wall_timers.erase(wall)

func get_wall(node: Node) -> Node3D:
	while node and not node.is_in_group("hideable_wall"):
		node = node.get_parent()
	return node as Node3D

func get_wall_transparency(wall: Node3D) -> float:
	if wall is GeometryInstance3D:
		return wall.transparency
	return 0.0

func set_wall_transparency(wall: Node3D, value: float) -> void:
	if wall is GeometryInstance3D:
		wall.transparency = value
