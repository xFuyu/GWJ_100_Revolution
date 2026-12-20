extends Area3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: PhysicsBody3D):
	if body.is_in_group("mail_package"):
		print("mail has been delivered")
		GameManager.action_performed.emit(ClickActions.Action.MAIL_DELIVERED, self)
		ClickActions.run(ClickActions.Action.MAIL_DELIVERED, ClickableObject.new())
