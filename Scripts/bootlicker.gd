extends CharacterBody3D
class_name Bootlicker

@export var movement_speed: float = 4.0
@export var bootlicker_name: String = "Bootlicker John"
@export var job_title: String = "Worker"
@onready var navigation_agent: NavigationAgent3D = get_node("NavigationAgent3D")

var game_manager = GameManager
var bootlicker_manager = GameManager.bootlicker_manager

@export var need_gain_lower: float = 0.5
@export var need_gain_upper: float = 3.0

# Needs and Counters
var stress: float = randf_range(0,  30)
var hunger: float = randf_range(5,  10)
var thirst: float = randf_range(0,  10)
var toilet_pressure: float = randf_range(0,  90)

# Timers that increase these needs
var stress_timer: Timer = Timer.new()
var hunger_timer: Timer = Timer.new()
var thirst_timer: Timer = Timer.new()
var toilet_pressure_timer: Timer = Timer.new()

var stressability: float = randf_range(1.0, 3.0) # Multiplier für allen Stress-Gain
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
	
	stress_timer.timeout.connect(func(): stress += randf_range(need_gain_lower, need_gain_upper))
	hunger_timer.timeout.connect(func(): hunger += randf_range(need_gain_lower, need_gain_upper))
	thirst_timer.timeout.connect(func(): thirst += randf_range(need_gain_lower, need_gain_upper))
	toilet_pressure_timer.timeout.connect(func(): toilet_pressure += randf_range(need_gain_lower, need_gain_upper))
	
	stress_timer.start(1)
	hunger_timer.start(1)
	thirst_timer.start(1)
	toilet_pressure_timer.start(1)
	
	navigation_agent.velocity_computed.connect(Callable(_on_velocity_computed))
	add_child(look_at_target)
	
	for child in $"Bootlicker Target/char".get_children():
		if child is AnimationPlayer:
			char_anim_player = child



func _bootlicker_enter_own_area():
	print("A bootlicker has entered his own area")


func set_movement_target(movement_target: Vector3) -> void:
	navigation_agent.set_target_position(movement_target)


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
	
	
	if(abs(velocity.x) > 0 or abs(velocity.z) > 0):
		print("should be playing walking")
		if(char_anim_player.current_animation == "Walk"):
			print("good")
		else:
			char_anim_player.play("Walk")
	else:
		if(char_anim_player.current_animation == "Walk"):
			char_anim_player.pause()


func _process(_delta: float) -> void:
	if stress >= 100.0 and (current_state == STATE.IDLE or current_state == STATE.WORKING):
		set_state(STATE.SMOKING) # Start Navigation to the Smoking area
	if hunger >= 100.0 and (current_state == STATE.IDLE or current_state == STATE.WORKING):
		set_state(STATE.KITCHEN) # Start Navigation to the Kitchen
	if thirst >= 100.0 and (current_state == STATE.IDLE or current_state == STATE.WORKING):
		set_state(STATE.FOUNTAIN) # Start Navigation to the Water Fountain
	if toilet_pressure >= 100.0 and (current_state == STATE.IDLE or current_state == STATE.WORKING):
		set_state(STATE.TOILET) # Start Navigation to the Toilet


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
			set_movement_target(bootlicker_manager.smoking_point)
		STATE.IDLE:
			if spawn_point:
				set_movement_target(spawn_point.global_position)
		STATE.PRINTING:
			set_movement_target(bootlicker_manager.printing_point)
		STATE.WORKING:
			if spawn_point:
				set_movement_target(spawn_point.global_position)
		STATE.TOILET:
			set_movement_target(bootlicker_manager.toilet_point)
		STATE.KITCHEN:
			set_movement_target(bootlicker_manager.kitchen_point)
		STATE.FOUNTAIN:
			set_movement_target(bootlicker_manager.fountain_point)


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
		hunger = 0
		print("Fertig mit essen")
		set_state(STATE.WORKING)
	)

func start_toilet_process() -> void:
	_start_action_timer(10.0, func():
		toilet_pressure = 0
		print("Fertig mit Toilette")
		set_state(STATE.WORKING)
	)

func start_drinking() -> void:
	_start_action_timer(10.0, func():
		thirst = 0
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
		var timer : Timer = _action_timer
		_action_timer = null
		timer.stop()
		timer.queue_free()
