extends Node
class_name ObjectiveManager

var all_objectives: Dictionary[String, Objective]
var objective_pool: Array[Objective] = []
@onready var current_objective: Objective

var max_productivity: float = 100.0
var personal_productivity: float = 50.0

var productivity_reduction_timer: Timer = Timer.new()

var game_manager = GameManager
@onready var hud: Hud = GameManager.hud

signal lose

func _init() -> void:
	var path: String = "res://Objectives/"
	for file in ResourceLoader.list_directory(path):
		var obj: Objective = load(path + file)
		all_objectives.set(obj.title, obj)
		print("Found Objective: " + obj.title)
	refill_objective_pool()


func _ready() -> void:
	GameManager.action_performed.connect(_on_action_performed)
	#set_new_objective.call_deferred(pick_objective())
	# Set tutorial objective if its the first day
	if(GameManager.current_day == 1):
		set_new_objective(load("res://Art/Tutorial Objectives/push_objects.tres"))
	else:
		set_new_objective(pick_objective())
	update_productivity_bar.call_deferred()

	add_child(productivity_reduction_timer)
	productivity_reduction_timer.connect("timeout", productivity_tick)
	
	productivity_reduction_timer.start(0.8)
	
func productivity_tick():
	if(personal_productivity > 1):
		personal_productivity -= 1
		update_productivity_bar()
		print(str(personal_productivity))

func update_productivity_bar() -> void:
	if hud and hud.personal_productivity_bar:
		hud.set_personal_productivity(personal_productivity, max_productivity)
		if(personal_productivity <= 1):
			lose.emit()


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
		
	#Tutorial:
	if action == ClickActions.Action.PUSH and current_objective.description == "push_objective":
		add_objective_progress(1)
	if action == ClickActions.Action.PULL and current_objective.description == "pull_objective":
		add_objective_progress(1)

	if action == ClickActions.Action.PRINT_PAPER and current_objective.title == "Print Paper":
		add_objective_progress(1)
	if action == ClickActions.Action.PRESS_KEYBOARD and current_objective.description == "type_text":
		add_objective_progress(1)
		GameManager.stage.get_node("Typing").play()
	if action == ClickActions.Action.MAKE_COFFEE and current_objective.title == "Make Coffee":
		add_objective_progress(1)
	if action == ClickActions.Action.TALK and current_objective.title == "Talk to Coworkers":
		add_objective_progress(1)
	if action == ClickActions.Action.CUBE_SHREDDED and current_objective.title == "Shred Archive Cubes":
		add_objective_progress(1)
	if action == ClickActions.Action.ANSWER_PHONE and current_objective.description == "answer_phone":
		add_objective_progress(1)
	if action == ClickActions.Action.MAIL_DELIVERED and current_objective.description == "deliver_mail":
		add_objective_progress(1)
	if action == ClickActions.Action.JUMP and current_objective.description == "jump":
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
	hud.active_objective.enter_animation()
	
	if objective.description == "deliver_mail":
		GameManager.stage.get_node("Honk").play()
	elif objective.description == "answer_phone":
		GameManager.stage.get_node("Phone").play()


func finish_objective(objective: Objective):
	GameManager.stage.get_node("Success").play()
	print("Finished objective: " + objective.title + " Gained " + str(objective.productivity) + " personal Productivity")
	personal_productivity = clampf(personal_productivity + objective.productivity, 0.0, max_productivity)
	GameManager.add_team_productivity(objective.productivity * 0.2)
	update_productivity_bar()
	hud.active_objective.complete_objective()
	if(objective.description == "push_objective"):
		set_new_objective(load("res://Art/Tutorial Objectives/pull_objects.tres"))
		return
	if(objective.description == "pull_objective"):
		set_new_objective(load("res://Art/Tutorial Objectives/jump.tres"))
		return
	if(objective.description == "jump"):
		hud.clear_objective_list()
		set_new_objective(pick_objective())
		return
	elif objective.description == "make_coffee":
		GameManager.stage.get_node("Poring").play()
	elif objective.description == "answer_phone":
		GameManager.stage.get_node("PhonePickup").play()
	
	set_new_objective(pick_objective())
