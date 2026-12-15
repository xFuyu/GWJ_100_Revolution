extends Node
class_name GameManager

var current_day: int = 1
var current_time: TimeClass = TimeClass.new()
var productivity: int = 50

@onready var player:CharacterBody3D = preload("res://Scenes/player.tscn").instantiate()
@onready var stage:Node3D = preload("res://Scenes/office.tscn").instantiate()
@onready var camera:Camera3D = preload("res://Scenes/camera.tscn").instantiate()
@onready var hud:Hud = preload("res://Scenes/hud.tscn").instantiate()

@onready var bootlicker_manager: BootlickerManager = BootlickerManager.new()



@export var offset:Vector3 = Vector3(12, 12, 12)



func _ready() -> void:
	
	# Setup
	hud.setup(self)
	camera.setup(self)
	bootlicker_manager.setup(self)
	
	# Add as Children
	add_child(player)
	add_child(stage)
	add_child(camera)
	add_child(bootlicker_manager)
	camera.add_child(hud)
	
	# Time Setup
	current_time.set_time(7, 30)
	hud.update_hud()

	player.position.y += 2
	
	

func _process(_delta: float) -> void:
	if(Input.is_action_just_pressed("ui_page_up")):
		current_time.increase_time(5)
		hud.update_hud()
	if(Input.is_action_just_pressed("ui_page_down")):
		current_time.decrease_time(5)
		hud.update_hud()
