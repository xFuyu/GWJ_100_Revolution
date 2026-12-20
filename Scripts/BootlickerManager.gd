extends Node
class_name BootlickerManager

var game_manager = GameManager

@onready var bootlicker_scene: PackedScene = preload("res://Scenes/bootlicker.tscn")
@onready var decay_timer: Timer = Timer.new()

@export_group("Station Capacities")
@export var max_smokers: int = 2
@export var max_printers: int = 2
@export var max_kitchen: int = 3
@export var max_fountain: int = 2
@export var toilet_queue_spacing: float = 1.6
@export var toilet_refresh_interval: float = 0.5

@export_group("Team Productivity")
@export var base_productivity_per_worker: float = 2.0 # pro Sekunde im WORKING-State
@export var min_need_productivity_factor: float = 0.25 # Mindestfaktor bei 100% Hunger/Durst
@export var productivity_tick_interval: float = 0.5

var _productivity_accum: float = 0.0
var _toilet_refresh_accum: float = 0.0
var team_productivity_rate: float = 0.0 # Aktuelle Summe/Sek. (nützlich für Debug/UI)

var bootlicker_spawnpoints: Array[Node3D] = []
var bootlicker_list: Array[Bootlicker] = []

var smoker_area: Area3D
var printer_area: Area3D
var kitchen_area: Area3D
var fountain_area: Area3D
var toilet_area: Area3D

var smoking_point: Vector3
var printing_point: Vector3
var kitchen_point: Vector3
var fountain_point: Vector3
var toilet_point: Vector3
var toilet_forward: Vector3 = Vector3.FORWARD

var _active_users: Dictionary = {
	Bootlicker.STATE.SMOKING: [],
	Bootlicker.STATE.PRINTING: [],
	Bootlicker.STATE.KITCHEN: [],
	Bootlicker.STATE.FOUNTAIN: [],
}

var toilet_occupant: Bootlicker = null
var toilet_queue: Array[Bootlicker] = []

func _ready() -> void:
	for object: Node in game_manager.stage.get_children():
		if object.is_in_group("bootlicker_spawnpoint"):
			bootlicker_spawnpoints.append(object)

		if object.is_in_group("smoking_point"):
			smoking_point = object.position
			smoker_area = _connect_area(object, _smoker_entered, _smoker_exited)
		elif object.is_in_group("printing_point"):
			printing_point = object.position
			printer_area = _connect_area(object, _printer_entered, _printer_exited)
		elif object.is_in_group("kitchen_point"):
			kitchen_point = object.position
			kitchen_area = _connect_area(object, _kitchen_entered, _kitchen_exited)
		elif object.is_in_group("fountain_point"):
			fountain_point = object.position
			fountain_area = _connect_area(object, _fountain_entered, _fountain_exited)
		elif object.is_in_group("toilet_point"):
			toilet_point = object.position
			toilet_forward = (-object.global_transform.basis.z).normalized()
			toilet_forward.y = 0.0
			if toilet_forward.length_squared() < 0.001:
				toilet_forward = Vector3.FORWARD
			toilet_area = _connect_area(object, _toilet_entered, _toilet_exited)

	for spawnpoint in bootlicker_spawnpoints:
		var bootlicker: Bootlicker = bootlicker_scene.instantiate()
		add_child(bootlicker)
		bootlicker_list.append(bootlicker)

		spawnpoint.position.y = 0.85
		bootlicker.position = spawnpoint.position
		bootlicker.rotation = spawnpoint.rotation
		bootlicker.spawn_point = spawnpoint

		# Startbeduerfnisse streuen, damit nicht alle gleichzeitig ausfallen
		bootlicker.stress = randf_range(0.0, 85.0)
		bootlicker.hunger = randf_range(5.0, 75.0)
		bootlicker.thirst = randf_range(5.0, 75.0)
		bootlicker.toilet_pressure = randf_range(0.0, 80.0)

		for child in spawnpoint.get_children():
			if child is Area3D:
				bootlicker.working_area = child
				if GameManager.camera and GameManager.camera.mouse_interactor:
					GameManager.camera.mouse_interactor.exclude_list.append(child.get_rid())

		bootlicker.set_state(Bootlicker.STATE.WORKING)
	
	add_child(decay_timer)
	decay_timer.timeout.connect(_decay_team_productivity)
	
	decay_timer.start(1)

func _connect_area(parent: Node, on_enter: Callable, on_exit: Callable) -> Area3D:
	for child in parent.get_children():
		if child is Area3D:
			child.body_entered.connect(on_enter)
			child.body_exited.connect(on_exit)
			return child
	return null

func _cap_for_state(state: Bootlicker.STATE) -> int:
	match state:
		Bootlicker.STATE.SMOKING: return max_smokers
		Bootlicker.STATE.PRINTING: return max_printers
		Bootlicker.STATE.KITCHEN: return max_kitchen
		Bootlicker.STATE.FOUNTAIN: return max_fountain
		_: return 999

func request_station(bootlicker: Bootlicker, state: Bootlicker.STATE) -> bool:
	release_station(bootlicker)

	if state == Bootlicker.STATE.TOILET:
		if bootlicker not in toilet_queue:
			toilet_queue.append(bootlicker)
		update_toilet_queue_targets()
		return true

	if not _active_users.has(state):
		return true

	var users: Array = _active_users[state]
	if users.size() >= _cap_for_state(state):
		return false

	users.append(bootlicker)
	return true

func release_station(bootlicker: Bootlicker) -> void:
	for state in _active_users.keys():
		var users: Array = _active_users[state]
		users.erase(bootlicker)

	var was_occupant := toilet_occupant == bootlicker
	var was_queued := bootlicker in toilet_queue
	if was_occupant:
		toilet_occupant = null
	if was_queued:
		toilet_queue.erase(bootlicker)

	if was_occupant or was_queued:
		update_toilet_queue_targets()

# Wer im TOILET-State ist aber nicht in der Queue steht, wird nachgetragen.
# Nicht aus release_station aufrufen, da steht der gehende noch auf TOILET.
func _heal_toilet_queue() -> void:
	for b in bootlicker_list:
		if is_instance_valid(b) and b.current_state == Bootlicker.STATE.TOILET and b not in toilet_queue:
			toilet_queue.append(b)

func update_toilet_queue_targets() -> void:
	# kein Array.filter(), das gibt bei typed Arrays ein untyped Array zurueck
	for i in range(toilet_queue.size() - 1, -1, -1):
		var q = toilet_queue[i]
		if not is_instance_valid(q) or q.current_state != Bootlicker.STATE.TOILET:
			toilet_queue.remove_at(i)

	if not is_instance_valid(toilet_occupant) or toilet_occupant.current_state != Bootlicker.STATE.TOILET:
		toilet_occupant = null

	if toilet_occupant == null and not toilet_queue.is_empty():
		toilet_occupant = toilet_queue[0]

	var slot := 0
	for b in toilet_queue:
		var pos: Vector3
		if b == toilet_occupant:
			pos = toilet_point
		else:
			slot += 1
			pos = toilet_point - toilet_forward * (toilet_queue_spacing * slot)
			pos.y = toilet_point.y
		if b.navigation_agent.target_position.distance_to(pos) > 0.1:
			b.set_movement_target(pos)

func _smoker_entered(body: Node3D) -> void:
	if body is Bootlicker and body.current_state == Bootlicker.STATE.SMOKING:
		body.is_in_smoking_area = true
		body.start_smoking()

func _smoker_exited(body: Node3D) -> void:
	if body is Bootlicker:
		body.is_in_smoking_area = false

func _printer_entered(body: Node3D) -> void:
	if body is Bootlicker and body.current_state == Bootlicker.STATE.PRINTING:
		body.start_printing()

func _printer_exited(_body: Node3D) -> void:
	pass

func _kitchen_entered(body: Node3D) -> void:
	if body is Bootlicker and body.current_state == Bootlicker.STATE.KITCHEN:
		body.start_eating()

func _kitchen_exited(_body: Node3D) -> void:
	pass

func _fountain_entered(body: Node3D) -> void:
	if body is Bootlicker and body.current_state == Bootlicker.STATE.FOUNTAIN:
		body.start_drinking()

func _fountain_exited(_body: Node3D) -> void:
	pass

func _toilet_entered(body: Node3D) -> void:
	if body is Bootlicker and body.current_state == Bootlicker.STATE.TOILET:
		if toilet_occupant == null:
			toilet_occupant = body
		if toilet_occupant == body:
			body.start_toilet_process()

func _toilet_exited(_body: Node3D) -> void:
	pass


func _process(delta: float) -> void:
	_toilet_refresh_accum += delta
	if _toilet_refresh_accum >= toilet_refresh_interval:
		_toilet_refresh_accum = 0.0
		_heal_toilet_queue()
		update_toilet_queue_targets()

	_productivity_accum += delta
	if _productivity_accum < productivity_tick_interval:
		return

	var dt := _productivity_accum
	_productivity_accum = 0.0

	var rate := 0.0
	for b in bootlicker_list:
		if not is_instance_valid(b):
			continue
		if b.current_state != Bootlicker.STATE.WORKING:
			continue

		var hunger_factor := lerpf(1.0, min_need_productivity_factor, clampf(b.hunger / 100.0, 0.0, 1.0))
		var thirst_factor := lerpf(1.0, min_need_productivity_factor, clampf(b.thirst / 100.0, 0.0, 1.0))
		var stress_factor := lerpf(1.0, 0.65, clampf(b.stress / 100.0, 0.0, 1.0))

		rate += base_productivity_per_worker * hunger_factor * thirst_factor * stress_factor

	team_productivity_rate = rate
	if rate > 0.0 and game_manager:
		if game_manager.has_method("add_team_productivity"):
			game_manager.add_team_productivity(rate * dt)
		else:
			game_manager.team_productivity = clampf(
				game_manager.team_productivity + rate * dt,
				0.0,
				game_manager.max_team_productivity
			)
			if game_manager.has_signal("team_productivity_changed"):
				game_manager.team_productivity_changed.emit(
					game_manager.team_productivity,
					game_manager.max_team_productivity
				)


func _decay_team_productivity():
	GameManager.team_productivity -= 1
