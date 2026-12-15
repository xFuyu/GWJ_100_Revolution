@tool
class_name ClickActions

enum Action { NOTHING, PRINT_NAME, HIDE, DELETE, PRINT_PAPER}

static func run(action: Action, target: ClickableObject) -> void:
	match action:
		Action.PRINT_NAME:
			print(target.name, " got clicked")
		Action.HIDE:
			target.hide()
		Action.DELETE:
			target.queue_free()
		Action.PRINT_PAPER:
			target.get_parent().print_paper()
