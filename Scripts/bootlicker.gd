extends CharacterBody3D
class_name Bootlicker

@export var movement_speed: float = 4.0
@export var bootlicker_name: String
@export var job_title: String
@onready var navigation_agent: NavigationAgent3D = get_node("NavigationAgent3D")

var game_manager = GameManager

var stress: float = 0.0
var hunger: float = 0.0
var thirst: float = 0.0
var toilet_pressure: float = 0.0

var stressability: float = randf_range(1.0, 3.0) # Multiplier für allen Stress-Gain
@export var is_in_smoking_area: bool = false
@export var office_arrival_radius: float = 1.5

enum STATE {IDLE, PRINTING, SMOKING, WORKING, TOILET, KITCHEN}
@export var current_state: STATE = STATE.IDLE

var spawn_point: Node3D
var smoking_point: Vector3 = Vector3(8.735, 0.85, 26.181)
var printing_point: Vector3 = Vector3(-4.366, 0.85, 2.594)

# For lerping the lookat (smooth)
@onready var look_at_target: Node3D = Node3D.new()
var _action_timer: Timer


func _ready() -> void:
	navigation_agent.velocity_computed.connect(Callable(_on_velocity_computed))
	add_child(look_at_target)


func set_movement_target(movement_target: Vector3) -> void:
	navigation_agent.set_target_position(movement_target)


func is_in_office() -> bool:
	if spawn_point == null:
		return false
	var flat_self := Vector2(global_position.x, global_position.z)
	var flat_spawn := Vector2(spawn_point.global_position.x, spawn_point.global_position.z)
	return flat_self.distance_to(flat_spawn) <= office_arrival_radius


func _physics_process(_delta: float) -> void:
	if NavigationServer3D.map_get_iteration_id(navigation_agent.get_navigation_map()) == 0:
		return
	if navigation_agent.is_navigation_finished():
		return

	var next_path_position: Vector3 = navigation_agent.get_next_path_position()

	# Smooth zur nächsten Position schauen
	var next_look_position: Vector3 = Vector3(next_path_position.x, 0.85, next_path_position.z)
	if position != next_look_position:
		look_at_target.look_at_from_position(position, next_look_position)
	if rotation != look_at_target.global_rotation:
		rotation = lerp(rotation, look_at_target.global_rotation, 0.1)

	var new_velocity: Vector3 = global_position.direction_to(next_path_position) * movement_speed
	if navigation_agent.avoidance_enabled:
		navigation_agent.set_velocity(new_velocity)
	else:
		_on_velocity_computed(new_velocity)


func _process(_delta: float) -> void:
	if stress >= 100.0:
		set_state(STATE.SMOKING)


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	velocity = safe_velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider()
		if body is RigidBody3D:
			body.apply_central_impulse(-c.get_normal() * 0.5)


func set_state(target_state: STATE) -> void:
	if target_state == current_state:
		return

	var previous_state: STATE = current_state
	if finish_state(current_state):
		current_state = target_state
		_on_state_change(previous_state)


func _on_state_change(_previous_state: STATE) -> void:
	match current_state:
		STATE.SMOKING:
			set_movement_target(smoking_point)
		STATE.IDLE, STATE.WORKING:
			if spawn_point:
				set_movement_target(spawn_point.global_position)
		STATE.PRINTING:
			set_movement_target(printing_point)


func finish_state(state: STATE) -> bool:
	_clear_action_timer()
	if state == STATE.SMOKING:
		print("Zigarette ausdruecken")
	return true


func increase_stress(amount: float) -> void:
	stress = clampf(stress + amount * stressability, 0.0, 100.0)


func talk() -> void:
	increase_stress(3)
	$CPUParticles3D.restart(false)
	print("Talking to: " + bootlicker_name + " current stress: " + str(stress))


func start_smoking() -> void:
	_start_action_timer(10.0, func():
		stress = 0.0
		set_state(STATE.WORKING)
	)


func start_printing() -> void:
	_start_action_timer(10.0, func():
		increase_stress(10.0)
		set_state(STATE.WORKING)
	)


func _start_action_timer(duration: float, on_finish: Callable) -> void:
	if _action_timer != null:
		return
	_action_timer = Timer.new()
	_action_timer.one_shot = true
	add_child(_action_timer)
	_action_timer.timeout.connect(func():
		_clear_action_timer()
		on_finish.call()
	)
	_action_timer.start(duration)


func _clear_action_timer() -> void:
	if _action_timer != null:
		var t := _action_timer
		_action_timer = null
		t.stop()
		t.queue_free()
