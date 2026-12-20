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

@export_group("Stations")
@export var station_arrive_distance: float = 1.5

@export_group("State Tag")
@export var tag_threshold: float = 100.0
@export var tag_line_height: float = 0.18
@export var tag_dot_interval: float = 0.4
@export var tag_debug: bool = false
@export var tag_color_stress: Color = Color("e6482e")
@export var tag_color_toilet: Color = Color("394778")
@export var tag_color_hunger: Color = Color("bf7958")
@export var tag_color_thirst: Color = Color("28ccdf")
@export var tag_color_status: Color = Color("71aa34")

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

const STATUS_TEXT := {
	STATE.IDLE: "idle",
	STATE.PRINTING: "printing",
	STATE.SMOKING: "smoking",
	STATE.WORKING: "working",
	STATE.TOILET: "toilet",
	STATE.KITCHEN: "eating",
	STATE.FOUNTAIN: "drinking",
}

var char_anim_player: AnimationPlayer

var spawn_point: Node3D
var working_area: Area3D
var smoking_point: Vector3 = Vector3(8.735, 0.85, 26.181)
var printing_point: Vector3 = Vector3(-4.366, 0.85, 2.594)

# For lerping the lookat (smooth)
@onready var look_at_target: Node3D = Node3D.new()
var _action_timer: Timer

# Die Zeilen sind Kopien von "State Tag", Einstellungen also dort aendern
@onready var state_tag: Label3D = $"State Tag"
var _tag_lines: Dictionary = {}
var _status_line: Label3D
var _debug_line: Label3D
var _status_text: String = ""
var _last_dots: int = 0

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
	_setup_state_tag()

func _setup_state_tag() -> void:
	var defs := [
		["status", tag_color_status],
		["stress", tag_color_stress],
		["toilet", tag_color_toilet],
		["hunger", tag_color_hunger],
		["thirst", tag_color_thirst],
	]
	var texts := {
		"status": "working",
		"stress": "stressed out!",
		"toilet": "toilet break",
		"hunger": "hungry",
		"thirst": "thirsty",
	}
	for d in defs:
		var line: Label3D = state_tag.duplicate()
		line.text = texts[d[0]]
		line.modulate = d[1]
		line.position = Vector3.ZERO
		line.visible = false
		state_tag.add_child(line)
		_tag_lines[d[0]] = line
	_status_line = _tag_lines["status"]

	_debug_line = state_tag.duplicate()
	_debug_line.modulate = Color("dff6f5")
	_debug_line.position = Vector3(0.0, -tag_line_height, 0.0)
	_debug_line.visible = tag_debug
	state_tag.add_child(_debug_line)

	state_tag.text = ""
	_update_state_tag()

func _update_state_tag() -> void:
	if _tag_lines.is_empty():
		return

	var active := {
		"stress": stress >= tag_threshold,
		"toilet": toilet_pressure >= tag_threshold,
		"hunger": hunger >= tag_threshold,
		"thirst": thirst >= tag_threshold,
	}
	var count := 0
	for key in active:
		if active[key]:
			count += 1

	# working steht immer oben solange er arbeitet, sonst nur wenn nichts maxed ist
	var show_status := current_state == STATE.WORKING or count == 0
	active["status"] = show_status
	if show_status:
		count += 1
		_status_text = STATUS_TEXT.get(current_state, "working")
		_last_dots = 0

	# unterste Zeile bleibt am Kopf, Liste waechst nach oben
	var row := 0
	for key in _tag_lines:
		var line: Label3D = _tag_lines[key]
		line.visible = active[key]
		if line.visible:
			line.position.y = (count - 1 - row) * tag_line_height
			row += 1

	_update_status_dots()

func _update_status_dots() -> void:
	if _status_line == null or not _status_line.visible:
		return
	var dots := int(Time.get_ticks_msec() / (tag_dot_interval * 1000.0)) % 3 + 1
	if dots == _last_dots:
		return
	_last_dots = dots
	_status_line.text = _status_text + ".".repeat(dots)

func _update_debug_line() -> void:
	if _debug_line == null:
		return
	_debug_line.visible = tag_debug
	if not tag_debug:
		return
	var target := navigation_agent.target_position
	var dist := Vector2(global_position.x - target.x, global_position.z - target.z).length()
	_debug_line.text = "%s | nav_done=%s | dist=%.1f" % [STATE.keys()[current_state], navigation_agent.is_navigation_finished(), dist]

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
	_update_state_tag()

func _has_maxed_need() -> bool:
	return stress >= 100.0 or hunger >= 100.0 or thirst >= 100.0 or toilet_pressure >= 100.0

func _on_print_timer_timeout() -> void:
	if current_state == STATE.WORKING or current_state == STATE.IDLE:
		if _has_maxed_need():
			return # wartet auf eine freie Station, keine freiwilligen Ausfluege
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

# Kommt er an der Station an? Die Area-Signale feuern nicht, wenn er schon drin steht
func _check_station_arrival() -> void:
	if _action_timer != null or bootlicker_manager == null:
		return

	var station_pos: Vector3
	match current_state:
		STATE.SMOKING:
			station_pos = bootlicker_manager.smoking_point
		STATE.PRINTING:
			station_pos = bootlicker_manager.printing_point
		STATE.KITCHEN:
			station_pos = bootlicker_manager.kitchen_point
		STATE.FOUNTAIN:
			station_pos = bootlicker_manager.fountain_point
		STATE.TOILET:
			if bootlicker_manager.toilet_occupant != self:
				return
			station_pos = bootlicker_manager.toilet_point
		_:
			return

	var dist_xz := Vector2(global_position.x - station_pos.x, global_position.z - station_pos.z).length()
	if dist_xz > station_arrive_distance:
		return

	match current_state:
		STATE.SMOKING:
			is_in_smoking_area = true
			start_smoking()
		STATE.PRINTING:
			start_printing()
		STATE.KITCHEN:
			start_eating()
		STATE.FOUNTAIN:
			start_drinking()
		STATE.TOILET:
			start_toilet_process()

func _physics_process(_delta: float) -> void:
	if NavigationServer3D.map_get_iteration_id(navigation_agent.get_navigation_map()) == 0:
		_update_walk_animation(false)
		return

	_return_to_work_if_pushed()
	_check_station_arrival()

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
	_update_status_dots()
	_update_debug_line()

	if current_state != STATE.IDLE and current_state != STATE.WORKING:
		return

	# Reihenfolge = Prioritaet, ist die Station voll wird das naechste probiert
	if toilet_pressure >= 100.0 and set_state(STATE.TOILET):
		return
	if thirst >= 100.0 and set_state(STATE.FOUNTAIN):
		return
	if hunger >= 100.0 and set_state(STATE.KITCHEN):
		return
	if stress >= 100.0 and set_state(STATE.SMOKING):
		return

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

# false wenn die Station voll ist
func set_state(target_state: STATE) -> bool:
	if target_state == current_state:
		return true

	var previous_state: STATE = current_state
	finish_state(previous_state)
	current_state = target_state # vor request_station, die Toilet-Queue prueft den State

	if target_state in [STATE.SMOKING, STATE.PRINTING, STATE.KITCHEN, STATE.FOUNTAIN, STATE.TOILET]:
		if bootlicker_manager and not bootlicker_manager.request_station(self, target_state):
			current_state = previous_state
			return false

	_update_walk_animation(false)
	_on_state_change(previous_state)
	_update_state_tag()
	return true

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
			bootlicker_manager.update_toilet_queue_targets() # Ziel kommt vom BootlickerManager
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
