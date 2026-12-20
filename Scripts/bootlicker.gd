extends CharacterBody3D
class_name Bootlicker

@export var movement_speed: float = 4.0
@export var bootlicker_name: String = "Bootlicker John"
@export var job_title: String = "Worker"
@export var home_leashes_distance: float = 0.0 # Max. Abstand zum Home-Punkt im WORKING/IDLE-State
@onready var navigation_agent: NavigationAgent3D = get_node("NavigationAgent3D")

var game_manager = GameManager
var bootlicker_manager = GameManager.bootlicker_manager

@export_group("Need Gain Rates (per sec)")
@export var need_gain_lower: float = 0.5
@export var need_gain_upper: float = 3.0
@export var stress_gain_lower: float = 0.5
@export var stress_gain_upper: float = 2.5
@export var hunger_gain_lower: float = 0.4
@export var hunger_gain_upper: float = 1.5
@export var thirst_gain_lower: float = 0.6
@export var thirst_gain_upper: float = 2.0
@export var toilet_gain_lower: float = 0.3
@export var toilet_gain_upper: float = 1.2

@export_group("Need Modifiers")
@export var working_stress_multiplier: float = 2.0
@export var idle_stress_multiplier: float = 0.6
@export var drink_toilet_boost: float = 35.0
@export var eat_toilet_boost: float = 15.0

@export_group("Printing")
@export var print_interval: float = 25.0

# Needs and Counters
var stress: float = randf_range(0, 30)
var hunger: float = randf_range(5, 10)
var thirst: float = randf_range(0, 10)
var toilet_pressure: float = randf_range(0, 90)

# Timers that increase these needs
var stress_timer: Timer = Timer.new()
var hunger_timer: Timer = Timer.new()
var thirst_timer: Timer = Timer.new()
var toilet_pressure_timer: Timer = Timer.new()
var print_timer: Timer = Timer.new()

var stressability: float = randf_range(1.0, 3.0) # Multiplier fuer allen Stress-Gain
@export var is_in_smoking_area: bool = false

enum STATE {IDLE, PRINTING, SMOKING, WORKING, TOILET, KITCHEN, FOUNTAIN}
@export var current_state: STATE = STATE.IDLE

var char_anim_player: AnimationPlayer

var spawn_point: Node3D
var working_area: Area3D
var smoking_point: Vector3 = Vector3(8.735, 0.85, 26.181)
var printing_point: Vector3 = Vector3(-4.366, 0.85, 2.594)

# For lerping the lookat (smooth)
@onready var look_at_target: Node3D = Node3D.new()
var _action_timer: Timer

func _ready() -> void:
	add_child(stress_timer)
	add_child(hunger_timer)
	add_child(thirst_timer)
	add_child(toilet_pressure_timer)
	add_child(print_timer)

	stress_timer.timeout.connect(_on_stress_tick)
	hunger_timer.timeout.connect(func(): hunger = minf(100.0, hunger + randf_range(hunger_gain_lower, hunger_gain_upper)))
	thirst_timer.timeout.connect(func(): thirst = minf(100.0, thirst + randf_range(thirst_gain_lower, thirst_gain_upper)))
	toilet_pressure_timer.timeout.connect(func(): toilet_pressure = minf(100.0, toilet_pressure + randf_range(toilet_gain_lower, toilet_gain_upper)))

	print_timer.one_shot = false
	print_timer.timeout.connect(_on_print_timer_timeout)

	stress_timer.start(1.0)
	hunger_timer.start(1.0)
	thirst_timer.start(1.0)
	toilet_pressure_timer.start(1.0)
	print_timer.start(randf_range(print_interval * 0.5, print_interval * 1.5))

	navigation_agent.velocity_computed.connect(Callable(_on_velocity_computed))
	add_child(look_at_target)

	for child in $"Bootlicker Target/char".get_children():
		if child is AnimationPlayer:
			char_anim_player = child

	_update_walk_animation(false)

func _on_stress_tick() -> void:
	var gain := randf_range(stress_gain_lower, stress_gain_upper)
	var state_mult := 1.0
	match current_state:
		STATE.WORKING:
			state_mult = working_stress_multiplier
		STATE.IDLE:
			state_mult = idle_stress_multiplier
		STATE.SMOKING, STATE.TOILET, STATE.KITCHEN, STATE.FOUNTAIN:
			state_mult = 0.25
	increase_stress(gain * state_mult)

func _on_print_timer_timeout() -> void:
	if current_state == STATE.WORKING or current_state == STATE.IDLE:
		if thirst > 55.0 and randf() < 0.35:
			set_state(STATE.FOUNTAIN)
		else:
			set_state(STATE.PRINTING)

func _bootlicker_enter_own_area():
	print("A bootlicker has entered his own area")

func set_movement_target(movement_target: Vector3) -> void:
	navigation_agent.set_target_position(movement_target)

func _get_home_position() -> Vector3:
	if working_area:
		return working_area.global_position
	if spawn_point:
		return spawn_point.global_position
	return global_position

func _return_to_work_if_pushed() -> void:
	if current_state != STATE.WORKING and current_state != STATE.IDLE:
		return
	if spawn_point == null and working_area == null:
		return

	var home_pos := _get_home_position()
	var dist_xz := Vector2(global_position.x - home_pos.x, global_position.z - home_pos.z).length()
	if dist_xz > home_leashes_distance:
		var target_xz := Vector2(navigation_agent.target_position.x - home_pos.x, navigation_agent.target_position.z - home_pos.z).length()
		if not navigation_agent.is_navigation_finished() and target_xz <= 0.5:
			return
		set_movement_target(home_pos)

func _face_spawn_point_rotation() -> void:
	if spawn_point == null:
		return
	var target_yaw := spawn_point.global_rotation.y
	rotation.y = lerp_angle(rotation.y, target_yaw, 0.1)

func _physics_process(_delta: float) -> void:
	if NavigationServer3D.map_get_iteration_id(navigation_agent.get_navigation_map()) == 0:
		_update_walk_animation(false)
		return

	_return_to_work_if_pushed()

	if navigation_agent.is_navigation_finished():
		velocity = Vector3.ZERO
		_update_walk_animation(false)
		if current_state == STATE.WORKING or current_state == STATE.IDLE:
			_face_spawn_point_rotation()
		return

	var next_path_position: Vector3 = navigation_agent.get_next_path_position()

	# Smooth zur naechsten Position schauen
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
	if current_state != STATE.IDLE and current_state != STATE.WORKING:
		return

	if toilet_pressure >= 100.0:
		set_state(STATE.TOILET)
	elif thirst >= 100.0:
		set_state(STATE.FOUNTAIN)
	elif hunger >= 100.0:
		set_state(STATE.KITCHEN)
	elif stress >= 100.0:
		set_state(STATE.SMOKING)

func _on_velocity_computed(safe_velocity: Vector3) -> void:
	velocity = safe_velocity
	move_and_slide()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	_update_walk_animation(horizontal_speed > 0.15)

	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider()
		if body is RigidBody3D:
			body.apply_central_impulse(-c.get_normal() * 0.5)

func _update_walk_animation(is_moving: bool) -> void:
	if char_anim_player == null:
		return
	if is_moving:
		if char_anim_player.current_animation != "Walk":
			char_anim_player.play("Walk")
	else:
		if char_anim_player.has_animation("Idle"):
			if char_anim_player.current_animation != "Idle":
				char_anim_player.play("Idle")
		elif char_anim_player.current_animation == "Walk":
			char_anim_player.stop()

func set_state(target_state: STATE) -> void:
	if target_state == current_state:
		return

	if target_state in [STATE.SMOKING, STATE.PRINTING, STATE.KITCHEN, STATE.FOUNTAIN, STATE.TOILET]:
		if bootlicker_manager and not bootlicker_manager.request_station(self, target_state):
			return

	var previous_state: STATE = current_state
	if finish_state(current_state):
		current_state = target_state
		_update_walk_animation(false)
		_on_state_change(previous_state)

func _on_state_change(_previous_state: STATE) -> void:
	match current_state:
		STATE.SMOKING:
			set_movement_target(bootlicker_manager.smoking_point)
		STATE.IDLE:
			if spawn_point or working_area:
				set_movement_target(_get_home_position())
		STATE.PRINTING:
			set_movement_target(bootlicker_manager.printing_point)
		STATE.WORKING:
			if spawn_point or working_area:
				set_movement_target(_get_home_position())
		STATE.TOILET:
			pass # Ziel wird vom BootlickerManager (Queue / Kabine) gesetzt
		STATE.KITCHEN:
			set_movement_target(bootlicker_manager.kitchen_point)
		STATE.FOUNTAIN:
			set_movement_target(bootlicker_manager.fountain_point)

func finish_state(state: STATE) -> bool:
	_clear_action_timer()
	if bootlicker_manager:
		bootlicker_manager.release_station(self)
	if state == STATE.SMOKING:
		print("Zigarette ausdruecken")
	return true

func increase_stress(amount: float) -> void:
	stress = clampf(stress + amount * stressability, 0.0, 100.0)

func talk() -> void:
	increase_stress(3)
	$CPUParticles3D.restart(false)
	print("Talking to: " + bootlicker_name + " current stress: " + str(stress))

# These are the Functions that are called when the Bootlicker enters the designated Area
func start_smoking() -> void:
	_start_action_timer(10.0, func():
		stress = 0.0
		print("Fertig mit rauchne")
		set_state(STATE.WORKING)
	)

func start_printing() -> void:
	_start_action_timer(10.0, func():
		increase_stress(10.0)
		print("Fertig mit druckne")
		set_state(STATE.WORKING)
	)

func start_eating() -> void:
	_start_action_timer(10.0, func():
		hunger = 0.0
		toilet_pressure = clampf(toilet_pressure + eat_toilet_boost, 0.0, 100.0)
		print("Fertig mit essen")
		set_state(STATE.WORKING)
	)

func start_toilet_process() -> void:
	_start_action_timer(10.0, func():
		toilet_pressure = 0.0
		print("Fertig mit Toilette")
		set_state(STATE.WORKING)
	)

func start_drinking() -> void:
	_start_action_timer(10.0, func():
		thirst = 0.0
		toilet_pressure = clampf(toilet_pressure + drink_toilet_boost, 0.0, 100.0)
		print("Fertig mit trinken")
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
		var timer: Timer = _action_timer
		_action_timer = null
		timer.stop()
		timer.queue_free()
