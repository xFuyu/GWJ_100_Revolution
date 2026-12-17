class_name RaycastHelper

static func cast(world: World3D, from: Vector3, to: Vector3, exclude: Array[RID] = []) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.exclude = exclude
	return world.direct_space_state.intersect_ray(query)
