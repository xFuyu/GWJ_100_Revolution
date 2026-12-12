@tool
class_name ClickActions

enum Action { NOTHING, PRINT_NAME, HIDE, DELETE }

static func run(action: Action, target: ClickableObject) -> void:
	match action:
		Action.PRINT_NAME:
			print(target.name, " got clicked")
		Action.HIDE:
			target.hide()
		Action.DELETE:
			target.queue_free()
