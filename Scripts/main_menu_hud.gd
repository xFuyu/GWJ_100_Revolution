extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$"CanvasLayer/VBoxContainer/Start Button".button_down.connect(_start_pressed)
	$"CanvasLayer/VBoxContainer/Quit Button".button_down.connect(_quit_pressed)
	
func _start_pressed():
	GameManager.current_day = 1
	GameManager.start_game()

func _quit_pressed():
	get_tree().quit()
