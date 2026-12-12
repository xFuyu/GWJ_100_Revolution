extends Camera3D

const RAY_LENGTH = 1000.0

func _physics_process(_delta):
	if Input.is_action_just_pressed("click_left"):
		var mouse_pos = get_viewport().get_mouse_position()
		var from = project_ray_origin(mouse_pos)
		var to = from + project_ray_normal(mouse_pos) * RAY_LENGTH

		var query = PhysicsRayQueryParameters3D.create(from, to)
		query.collide_with_areas = true  

		var result = get_world_3d().direct_space_state.intersect_ray(query)

		if result:
			print(result.collider.name, " -> ", result.collider)
		else:
			print("Nichts getroffen")
