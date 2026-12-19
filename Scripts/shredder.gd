extends Node3D

var shred_area: Area3D
@onready var particles: GPUParticles3D = $GPUParticles3D
@onready var sound: AudioStreamPlayer3D = $AudioStreamPlayer3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for child in get_children():
		if child is Area3D:
			shred_area = child
	if(shred_area):
		shred_area.connect("body_entered", body_entered)


func _process(_delta: float) -> void:
	if(shred_area == null):
		return
	if(not shred_area.get_overlapping_bodies().is_empty()):
		for body in shred_area.get_overlapping_bodies():
			if(not body.is_in_group("CubeA") and shred_area.is_in_group("ShredAreaA")):
				if(body is RigidBody3D):
					body.apply_impulse(Vector3(.1, 0, 0))
			if(not body.is_in_group("CubeB") and shred_area.is_in_group("ShredAreaB")):
				if(body is RigidBody3D):
					body.apply_impulse(Vector3(.1, 0, 0))


func body_entered(body: Node3D):
	print("body entered")
	if(body.is_in_group("CubeA") and shred_area.is_in_group("ShredAreaA")):
		shred_cube(body)
	if(body.is_in_group("CubeB") and shred_area.is_in_group("ShredAreaB")):
		shred_cube(body)
	if(not body.is_in_group("CubeA") and shred_area.is_in_group("ShredAreaA")):
		if(body is RigidBody3D):
			body.apply_impulse(Vector3(5, 0, 0))
	if(not body.is_in_group("CubeB") and shred_area.is_in_group("ShredAreaB")):
		if(body is RigidBody3D):
			body.apply_impulse(Vector3(5, 0, 0))
	

		
func shred_cube(cube: Node3D):
	print("right cube shredded")
	GameManager.action_performed.emit(ClickActions.Action.CUBE_SHREDDED, self)
	ClickActions.run(ClickActions.Action.CUBE_SHREDDED, ClickableObject.new())
	cube.queue_free()
	particles.restart()
	sound.play()
