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

@onready var personal_productivity_bar: ProgressBar = $TodoListContainer/HBoxContainer/ProgressBar
var _personal_bar_style: StyleBoxFlat
var _personal_bar_tween: Tween

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_hud()
	_setup_personal_bar()

func _setup_personal_bar() -> void:
	personal_productivity_bar.step = 0.0 # Verhindert ruckeliges Einrasten beim Animieren
	var existing_fill: StyleBox = personal_productivity_bar.get_theme_stylebox("fill")
	if existing_fill is StyleBoxFlat:
		_personal_bar_style = existing_fill.duplicate()
	else:
		_personal_bar_style = StyleBoxFlat.new()

	personal_productivity_bar.add_theme_stylebox_override("fill", _personal_bar_style)
	personal_productivity_bar.value_changed.connect(_update_personal_bar_color)
	_update_personal_bar_color(personal_productivity_bar.value)

func set_personal_productivity(new_value: float, max_val: float = -1.0) -> void:
	if max_val > 0.0:
		personal_productivity_bar.max_value = max_val

	if _personal_bar_tween and _personal_bar_tween.is_running():
		_personal_bar_tween.kill()

	_personal_bar_tween = create_tween()
	_personal_bar_tween.set_trans(Tween.TRANS_CUBIC)
	_personal_bar_tween.set_ease(Tween.EASE_OUT)
	_personal_bar_tween.tween_property(personal_productivity_bar, "value", new_value, 0.4)

func _update_personal_bar_color(_value: float) -> void:
	var t: float = personal_productivity_bar.ratio
	var low_color := Color(0.9, 0.2, 0.2)   # Rot (0 %)
	var mid_color := Color(0.95, 0.8, 0.2)  # Gelb (50 %)
	var high_color := Color(0.2, 0.85, 0.3) # Grün (100 %)

	if t < 0.5:
		_personal_bar_style.bg_color = low_color.lerp(mid_color, t * 2.0)
	else:
		_personal_bar_style.bg_color = mid_color.lerp(high_color, (t - 0.5) * 2.0)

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
