extends Control
class_name Hud

var game_manager = GameManager

# Time Stuff
@onready var day_label: RichTextLabel = $CanvasLayer/DayLabel
@onready var time_label: RichTextLabel = $CanvasLayer/TimeLabel
var time: Time

# Todo List stuff
@onready var todo_element_container: VBoxContainer = $TodoListContainer/TodoElementContainer
var active_objective: TodoElement

# Productivity Bars
@onready var personal_productivity_bar: ProgressBar = $TodoListContainer/HBoxContainer/ProgressBar
var _personal_bar_style: StyleBoxFlat
var _personal_bar_tween: Tween


@onready var team_productivity_bar: ProgressBar = $"CanvasLayer/Team Productivity Bar"
var _team_bar_style: StyleBoxFlat
var _team_bar_tween: Tween


func _ready() -> void:
	GameManager.objective_manager.lose.connect(_on_lose)
	
	update_hud()

	_personal_bar_style = _setup_bar(personal_productivity_bar)
	personal_productivity_bar.value_changed.connect(_on_personal_bar_value_changed)
	_on_personal_bar_value_changed(personal_productivity_bar.value)

	_team_bar_style = _setup_bar(team_productivity_bar)
	team_productivity_bar.max_value = game_manager.max_team_productivity
	team_productivity_bar.value = game_manager.team_productivity
	team_productivity_bar.value_changed.connect(_on_team_bar_value_changed)
	_on_team_bar_value_changed(team_productivity_bar.value)
	game_manager.team_productivity_changed.connect(set_team_productivity)


func _setup_bar(bar: ProgressBar) -> StyleBoxFlat:
	bar.step = 0.0
	var existing_fill: StyleBox = bar.get_theme_stylebox("fill")
	var fill_style: StyleBoxFlat
	if existing_fill is StyleBoxFlat:
		fill_style = existing_fill.duplicate()
	else:
		fill_style = StyleBoxFlat.new()

	bar.add_theme_stylebox_override("fill", fill_style)
	return fill_style


func set_personal_productivity(new_value: float, max_val: float = -1.0) -> void:
	_personal_bar_tween = _tween_bar(personal_productivity_bar, _personal_bar_tween, new_value, max_val)


func set_team_productivity(new_value: float, max_val: float = -1.0) -> void:
	_team_bar_tween = _tween_bar(team_productivity_bar, _team_bar_tween, new_value, max_val)


func _tween_bar(bar: ProgressBar, current_tween: Tween, new_value: float, max_val: float) -> Tween:
	if max_val > 0.0:
		bar.max_value = max_val

	if current_tween and current_tween.is_running():
		current_tween.kill()

	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(bar, "value", new_value, 0.4)
	return tween


func _on_personal_bar_value_changed(_value: float) -> void:
	_update_bar_color(personal_productivity_bar, _personal_bar_style, false)


func _on_team_bar_value_changed(_value: float) -> void:
	_update_bar_color(team_productivity_bar, _team_bar_style, true)
	
	if GameManager.team_productivity >= GameManager.max_team_productivity:
		_on_lose()


func _update_bar_color(bar: ProgressBar, style: StyleBoxFlat, inverted: bool) -> void:
	var t: float = bar.ratio
	if inverted:
		t = 1.0 - t

	var low_color := Color(0.9, 0.2, 0.2)   # Rot
	var mid_color := Color(0.95, 0.8, 0.2)  # Gelb
	var high_color := Color(0.2, 0.85, 0.3) # Grün

	if t < 0.5:
		style.bg_color = low_color.lerp(mid_color, t * 2.0)
	else:
		style.bg_color = mid_color.lerp(high_color, (t - 0.5) * 2.0)


func update_hud() -> void:
	if game_manager.current_time.time_to_string() == "16:00":
		game_manager.current_day += 1
		game_manager.current_time.set_time(8, 0)
		
		for child in game_manager.get_children():
			child.queue_free()

		GameManager.start_game()
	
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
	if active_objective:
		active_objective.complete_objective()


func update_current_objective(obj: Objective):
	if active_objective:
		active_objective.text = obj.title + " " + str(obj.progress) + "/" + str(obj.progress_goal)


func clear_objective_list():
	for element in todo_element_container.get_children():
		element.queue_free()
		
func _on_lose():
	GameManager.player.can_move = false
	GameManager.player.hide()
	
	GameManager.shift_timer.stop()

	for child in get_children():
		child.hide()
	
	var fired_screen_scene = load("res://Scenes/Fired_screen.tscn")
	var fired_screen = fired_screen_scene.instantiate()
	add_child(fired_screen)
	
