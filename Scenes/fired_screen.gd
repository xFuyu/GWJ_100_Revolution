extends Control

@onready var game_manager: Node = $"/root/GameManager"

func _on_restart_day_button_button_down() -> void:
	for child in game_manager.get_children():
		child.queue_free()

	GameManager.start_game()


func _on_quit_button_down() -> void:
	get_tree().quit()


func _on_quit_to_menu_button_down() -> void:
	GameManager.go_to_menu()
