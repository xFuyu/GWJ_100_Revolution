extends Node
class_name ObjectiveManager

var all_objectives: Dictionary[String, Objective]
var objective_pool: Array[Objective] = []
@onready var current_objective: Objective

@export var max_productivity: float = 100.0
@export var personal_productivity: float = 50.0
@export var drain_amount: float = 5.0 # Verlust pro 5 Sekunden (pro Sekunde also 1/5 davon)
@export var drain_interval: float = 1.0

var drain_timer: Timer

var game_manager = GameManager
@onready var hud: Hud = GameManager.hud # <-- Geändert (@onready hinzugefügt)


func _init() -> void:
	var path: String = "res://Objectives/"
	for file in ResourceLoader.list_directory(path):
		var obj: Objective = load(path + file)
		all_objectives.set(obj.title, obj)
		print("Found Objective: " + obj.title)
	refill_objective_pool()


func _ready() -> void:
	GameManager.action_performed.connect(_on_action_performed)
	set_new_objective.call_deferred(pick_objective())
	update_productivity_bar.call_deferred()

	drain_timer = Timer.new()
	drain_timer.wait_time = drain_interval
	drain_timer.one_shot = false
	drain_timer.autostart = true
	drain_timer.timeout.connect(_on_drain_timer_timeout)
	add_child(drain_timer)


func _on_drain_timer_timeout() -> void:
	var step_drain: float = drain_amount / 5.0
	personal_productivity = clampf(personal_productivity - step_drain, 0.0, max_productivity)
	update_productivity_bar()
	print("Productivity dropped to " + str(snappedf(personal_productivity, 0.01)) + "/" + str(max_productivity))


func update_productivity_bar() -> void:
	if hud and hud.personal_productivity_bar:
		hud.set_personal_productivity(personal_productivity, max_productivity)


func refill_objective_pool() -> void:
	objective_pool.assign(all_objectives.values())
	objective_pool.shuffle()


func pick_objective() -> Objective:
	if all_objectives.is_empty():
		return null

	if objective_pool.is_empty():
		refill_objective_pool()

	# Falls nach dem Neu-Befüllen zufällig dasselbe Objective wieder oben liegt, nach vorne schieben
	if objective_pool.size() > 1 and current_objective != null and objective_pool.back() == current_objective:
		var same_obj: Objective = objective_pool.pop_back()
		objective_pool.push_front(same_obj)

	return objective_pool.pop_back()


func _on_action_performed(action: ClickActions.Action, _target: ClickableObject) -> void:
	if current_objective == null:
		return

	if action == ClickActions.Action.PRINT_PAPER and current_objective.title == "Print Paper":
		add_objective_progress(1)
	if action == ClickActions.Action.PRESS_KEYBOARD and current_objective.title == "Type Text":
		add_objective_progress(1)
	if action == ClickActions.Action.MAKE_COFFEE and current_objective.title == "Make Coffee":
		add_objective_progress(1)
	if action == ClickActions.Action.TALK and current_objective.title == "Talk to Coworkers":
		add_objective_progress(1)


func add_objective_progress(amount: int):
	current_objective.progress += amount
	print("Added " + str(current_objective.progress) + "/" + str(current_objective.progress_goal) + " Progress to objective " + current_objective.title)
	hud.update_current_objective(current_objective)
	if current_objective.progress >= current_objective.progress_goal:
		finish_objective(current_objective)


func set_new_objective(objective: Objective):
	if objective == null:
		return
	current_objective = objective
	current_objective.progress = 0
	hud.add_objective(current_objective)
	hud.update_current_objective(current_objective)


func finish_objective(objective: Objective):
	print("Finished objective: " + objective.title + " Gained " + str(objective.productivity) + " personal Productivity")
	personal_productivity = clampf(personal_productivity + objective.productivity, 0.0, max_productivity)
	update_productivity_bar()
	hud.active_objective.complete_objective()
	set_new_objective(pick_objective())
