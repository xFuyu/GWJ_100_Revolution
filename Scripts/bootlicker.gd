extends CharacterBody3D
class_name Bootlicker

@export var movement_speed: float = 4.0
@export var bootlicker_name: String
@export var job_title: String
@onready var navigation_agent: NavigationAgent3D = get_node("NavigationAgent3D")

var game_manager = GameManager

var stress:float = 0
var hunger:float = 0
var thirst:float = 0
var toilet_pressure: float = 0


var stressability: float = randf_range(1, 3) # Multiplyer for all Stress gain
@export var is_in_smoking_area: bool = false


enum STATE {IDLE, PRINTING, SMOKING}
@export var current_state: STATE = STATE.IDLE

var spawn_point: Node3D = Node3D.new()
var smoking_point: Vector3 = Vector3(8.735, 0.85, 26.181)
var printing_point: Vector3 = Vector3(-4.366, 0.85, 2.594)

# For lerping the lookat (smooth)
@onready var look_at_target: Node3D = Node3D.new()

func _ready() -> void:
	navigation_agent.velocity_computed.connect(Callable(_on_velocity_computed))
	add_child(look_at_target)


func set_movement_target(movement_target: Vector3):
	navigation_agent.set_target_position(movement_target)

func _physics_process(_delta):
	# Do not query when the map has never synchronized and is empty.
	if NavigationServer3D.map_get_iteration_id(navigation_agent.get_navigation_map()) == 0:
		return
	if navigation_agent.is_navigation_finished():
		return

	var next_path_position: Vector3 = navigation_agent.get_next_path_position()
	
	
	# Look smoothly towards the next movement target
	var next_look_position: Vector3 = Vector3(next_path_position.x, 0.85, next_path_position.z)
	if (position != next_look_position):
		look_at_target.look_at_from_position(position, next_look_position)
	if(rotation != look_at_target.global_rotation):
		rotation = lerp(rotation, look_at_target.global_rotation, 0.1)
	
	var new_velocity: Vector3 = global_position.direction_to(next_path_position) * movement_speed
	if navigation_agent.avoidance_enabled:
		navigation_agent.set_velocity(new_velocity)
	else:
		_on_velocity_computed(new_velocity)
		
func _process(_delta: float) -> void:
		if(stress >= 100):
			set_state(STATE.SMOKING)



func _on_velocity_computed(safe_velocity: Vector3):
	velocity = safe_velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider()
		if body is RigidBody3D:
			body.apply_central_impulse(-c.get_normal() * 0.5)

func set_state(target_state: STATE):
	if(target_state == current_state):
		return
	
	var previous_state: STATE = current_state
	if(finish_state(current_state)):
		current_state = target_state
	_on_state_change(previous_state)

func _on_state_change(_previous_state: STATE):
	if(current_state == STATE.SMOKING):
		set_movement_target(smoking_point)
	if(current_state == STATE.IDLE):
		set_movement_target(spawn_point.position)
	if(current_state == STATE.PRINTING):
		set_movement_target(printing_point)

func finish_state(state: STATE) -> bool:
	if(state == STATE.SMOKING):
		print("Zigarette ausdruecken")
	return true

func increase_stress(amount: float):
	stress += amount * stressability
	
func talk():
	increase_stress(3)
	$CPUParticles3D.restart(false)
	print("Talking to: " + bootlicker_name + "current stress: " + str(stress))
	
func start_smoking():
	var timer: Timer = Timer.new()
	add_child(timer)
	timer.connect("timeout", func(): stress = 0; set_state(STATE.PRINTING); timer.queue_free())
	timer.start(10)
	
func start_printing():
	var timer: Timer = Timer.new()
	add_child(timer)
	timer.connect("timeout", func(): increase_stress(10); set_state(STATE.SMOKING); timer.queue_free())
	timer.start(10)
