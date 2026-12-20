extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

const OMNICLAMP := Vector3(3, 3, 3)

var ISO_ANGLE:= deg_to_rad(45)

var char_anim_player: AnimationPlayer

func _ready() -> void:
	for child in $char.get_children():
		if child is AnimationPlayer:
			char_anim_player = child

var can_move:bool = true

func _physics_process(delta: float) -> void:
	
	if not can_move:
		return
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		GameManager.action_performed.emit(ClickActions.Action.JUMP, self)
		ClickActions.run(ClickActions.Action.JUMP, ClickableObject.new())

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		var target_angle := atan2(-direction.x, -direction.z) + ISO_ANGLE
		$char.rotation.y = lerp_angle($char.rotation.y, target_angle, 15 * delta)
		
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)


	velocity.clamp(-OMNICLAMP, OMNICLAMP)
	move_and_slide()
	
	
	if(abs(velocity.x) > 0 or abs(velocity.z) > 0):
		#print("should be playing walking")
		if(char_anim_player.current_animation == "Walk"):
		#	print("good")
			pass
		else:
			char_anim_player.play("Walk")
	else:
		if(char_anim_player.current_animation == "Walk"):
			char_anim_player.play("Idle")
	
	
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider()
		if body is RigidBody3D:
			body.apply_central_impulse(-c.get_normal() * 0.5)
