extends MeshInstance3D
class_name ClickableObject

@export var action: ClickActions.Action = ClickActions.Action.NOTHING

func _ready() -> void:
	if mesh == null:
		return
	
	var cs_child := CollisionShape3D.new()
	var sb_child := StaticBody3D.new()
	
	cs_child.shape = BoxShape3D.new()

	sb_child.add_child(cs_child)
	add_child(sb_child)


func click() -> void:
	ClickActions.run(action, self)

func start_hover() -> void:
	pass

func stop_hover() -> void:
	pass
