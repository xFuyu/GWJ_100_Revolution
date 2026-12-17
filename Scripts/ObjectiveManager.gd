extends Node
class_name ObjectiveManager

var all_objectives: Dictionary[String, Objective]
@onready var current_objective: Objective

var personal_productivity: int = 0

var game_manager = GameManager
@onready var hud: Hud = GameManager.hud # <-- Geändert (@onready hinzugefügt)

func _init() -> void:
	var path: String = "res://Objectives/"
	for file in ResourceLoader.list_directory(path):
		var obj: Objective = load(path+file)
		all_objectives.set(obj.title, obj)
		print("Found Objective: " + obj.title)


func paper_printed():
	if(current_objective.title == "Print Paper"):
		add_objective_progress(1)
		
func _ready() -> void:
	for object in game_manager.stage.get_children():
		if object.is_in_group("printer"):
			object.connect("paper_printed", paper_printed)
			
	set_new_objective.call_deferred("Print Paper") # Sonst machts probleme mit timing und so 
	



func add_objective_progress(amount: int):
	current_objective.progress += amount
	print("Added " + str(current_objective.progress)+"/"+str(current_objective.progress_goal) + " Progress to objective " + current_objective.title)
	hud.update_current_objective(current_objective)
	if(current_objective.progress >= current_objective.progress_goal):
		finish_objective(current_objective)
	

func set_new_objective(objective_name: String):
	current_objective = all_objectives.get(objective_name)
	current_objective.progress = 0
	hud.add_objective(current_objective)
	hud.update_current_objective(current_objective)
	
func finish_objective(objective: Objective):
	print("Finished objective: " + objective.title + "Gained " + str(objective.productivity) + " personal Productivity")
	personal_productivity += objective.productivity
	hud.active_objective.complete_objective()
	set_new_objective("Print Paper")
