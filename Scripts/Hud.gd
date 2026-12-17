extends Control
class_name Hud

var game_manager = GameManager

# Time Stuff
@onready var day_label: RichTextLabel = $CanvasLayer/DayLabel
@onready var time_label: RichTextLabel = $CanvasLayer/TimeLabel
var time:Time

# Todo List stuff
@onready var todo_element_container: VBoxContainer = $TodoListContainer/TodoElementContainer
var active_objective: TodoElement

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_hud()

func update_hud() -> void:
	day_label.set_text("Day " + str(game_manager.current_day))
	time_label.set("text", game_manager.current_time.time_to_string())


func add_objective(new_objective: Objective):
	print("Adding Objective to TODO List: " + new_objective.title)
	complete_active_objective()
	var new_objective_element: TodoElement = TodoElement.new()
	todo_element_container.add_child(new_objective_element) 
	active_objective = new_objective_element
	update_current_objective(new_objective)

func complete_active_objective():
	if(active_objective):
		active_objective.complete_objective()


func update_current_objective(obj: Objective):
	if(active_objective): # <-- Geändert (Null-Check zur Sicherheit)
		active_objective.text = obj.title + " " + str(obj.progress) + "/" + str(obj.progress_goal)
