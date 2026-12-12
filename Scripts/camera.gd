extends Camera3D

const RAY_LENGTH = 1000.0

var hidden_walls: Array[Node3D] = []

func _physics_process(_delta):
	if Input.is_action_just_pressed("click_left"):
		var result = _raycast(get_viewport().get_mouse_position())
		if result:
			var target = result.collider.get_parent()
			if target is ClickableObject:
				target.click()

	_check_invisible_walls()

func _raycast(screen_pos: Vector2) -> Dictionary:
	var from = project_ray_origin(screen_pos)
	var to = from + project_ray_normal(screen_pos) * RAY_LENGTH
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(query)

func _check_invisible_walls():
	var result = _raycast(get_viewport().get_visible_rect().size / 2)

	var target: Node3D = null
	if result:
		var node: Node = result.collider
		while node and not node.is_in_group("hideable_wall"):
			node = node.get_parent()
		target = node as Node3D

	for wall in hidden_walls:
		if wall != target:
			_set_wall_transparency(wall, 0.0)
	hidden_walls.clear()

	if target:
		_set_wall_transparency(target, 0.7)
		hidden_walls.append(target)

func _set_wall_transparency(wall: Node3D, value: float):
	if wall is GeometryInstance3D:
		wall.transparency = value
