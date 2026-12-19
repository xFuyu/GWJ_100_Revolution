extends Node3D

@onready var cube_a: PackedScene = preload("res://Scenes/ArchiveShredding/ArchiveCubeA.tscn")
@onready var cube_b: PackedScene = preload("res://Scenes/ArchiveShredding/ArchiveCubeB.tscn")

var cube:PackedScene


func _ready() -> void:
	GameManager.connect("action_performed", _on_action_performed)

func button_pressed():
	$ArchiveOmatButton/Cylinder/AnimationPlayer.play("button_push")
	$ArchiveOmatButton/Cylinder/AudioStreamPlayer3D.play()
	spawn_cube()



func spawn_cube() -> void:
	var ran: int = randi_range(0, 1)
	if(ran == 0):
		cube = cube_a
	else:
		cube = cube_b
	
	var cube_body: RigidBody3D = cube.instantiate()
	$Spawnpoint.add_child(cube_body)
	var cube_destory_timer: Timer = Timer.new()
	cube_body.add_child(cube_destory_timer)
	cube_destory_timer.connect("timeout", func(): cube_body.queue_free())
	cube_destory_timer.start(60)
	cube_body.apply_impulse(Vector3(randf_range(1, 1.4), randf_range(-1, -1.5), randf_range(-1, 1)))

func _on_action_performed(action: ClickActions.Action, _target: ClickableObject) -> void:

	if action == ClickActions.Action.PRESS_ARCHIVE_OMAT:
		button_pressed()
