extends Camera3D

const RAY_LENGTH: float = 1000.0

@export var player_target_offset: Vector3 = Vector3.ZERO
@export var camera_offset: Vector3 = Vector3(12, 12, 12)

var player: CharacterBody3D
var hidden_walls: Array[Node3D] = []
var game_manager: GameManager
var initialized: bool = false

func setup(gm: GameManager):
	game_manager = gm
	player = game_manager.player

func _physics_process(_delta: float):
	if Input.is_action_just_pressed("click_left"):
		handle_click()
	check_invisible_walls()

	var target: Vector3 = player.global_position + player_target_offset
	var desired: Vector3 = target + global_transform.basis.z * camera_offset.length()
	if initialized:
		global_position = global_position.lerp(desired, 0.05)
	else:
		global_position = desired
		initialized = true

func handle_click():
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = project_ray_origin(mouse)
	var to: Vector3 = from + project_ray_normal(mouse) * RAY_LENGTH
	var exclude: Array[RID] = [player.get_rid()]
	var result: Dictionary = raycast(from, to, exclude)

	# Transparente Wände überspringen
	while result and get_wall(result.collider) in hidden_walls:
		exclude.append(result.rid)
		result = raycast(from, to, exclude)

	if result:
		var target := find_clickable(result.collider)
		if target:
			target.click()

func find_clickable(collider: Node) -> ClickableObject:
	if collider.get_parent() is ClickableObject:
		return collider.get_parent()
	for c in collider.get_children():
		if c is ClickableObject:
			return c
	return null

func get_wall(node: Node) -> Node3D:
	while node and not node.is_in_group("hideable_wall"):
		node = node.get_parent()
	return node as Node3D

func raycast(from: Vector3, to: Vector3, exclude: Array[RID] = []) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_ray(query)

func check_invisible_walls():
	for wall: Node3D in hidden_walls:
		set_wall_transparency(wall, 0.0)
	hidden_walls.clear()

	if not player:
		return

	var to: Vector3 = player.global_position + player_target_offset
	var from: Vector3 = project_ray_origin(unproject_position(to))
	var exclude: Array[RID] = [player.get_rid()]
	var result: Dictionary = raycast(from, to, exclude)

	while result:
		var wall: Node3D = get_wall(result.collider)
		if wall:
			set_wall_transparency(wall, 0.7)
			hidden_walls.append(wall)

		exclude.append(result.rid)
		result = raycast(from, to, exclude)

func set_wall_transparency(wall: Node3D, value: float):
	if wall is GeometryInstance3D:
		wall.transparency = value
