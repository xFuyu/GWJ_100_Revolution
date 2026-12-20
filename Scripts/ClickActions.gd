@tool
class_name ClickActions

enum Action { NOTHING, PRINT_NAME, HIDE, DELETE, PRINT_PAPER, PICKUP, PUSH, PULL, TALK, PRESS_KEYBOARD, MAKE_COFFEE, PRESS_ARCHIVE_OMAT, CUBE_SHREDDED, ANSWER_PHONE, MAIL_DELIVERED, START_GAME, QUIT_GAME, QUIT_TITLE, JUMP}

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
			GameManager.action_performed.emit(action, target)
		Action.PICKUP:
			target.queue_free()
		Action.PUSH:
			if(target.get_parent().is_class("RigidBody3D")):
				print("pushing: " + target.get_parent().name)
				target.get_parent().apply_impulse(((target.global_position - GameManager.player.global_position - Vector3(0, -1, 0)).normalized()) * target.push_force)
				GameManager.action_performed.emit(action, target)
		Action.PULL:
			if(target.get_parent().is_class("RigidBody3D")):
				print("pulling: " + target.get_parent().name)
				target.get_parent().apply_impulse(((target.global_position - GameManager.player.global_position - Vector3(0, -1, 0)).normalized()) * -target.pull_force)
				GameManager.action_performed.emit(action, target)
		Action.TALK:
			if(target.get_parent().is_in_group("bootlicker")):
				target.get_parent().talk()
			GameManager.action_performed.emit(action, target)
		Action.PRESS_KEYBOARD:
			GameManager.action_performed.emit(action, target)
		Action.MAKE_COFFEE:
			GameManager.action_performed.emit(action, target)
		Action.PRESS_ARCHIVE_OMAT:
			GameManager.action_performed.emit(action, target)
		Action.CUBE_SHREDDED:
			GameManager.action_performed.emit(action, target)
		Action.ANSWER_PHONE:
			GameManager.action_performed.emit(action, target)
		Action.MAIL_DELIVERED:
			GameManager.action_performed.emit(action, target)
		Action.JUMP:
			GameManager.action_performed.emit(action, target)
