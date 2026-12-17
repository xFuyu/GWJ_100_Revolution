extends Node

var current_day: int = 1
var current_time: TimeClass = TimeClass.new()
var productivity: int = 50

signal action_performed(action: ClickActions.Action, target: ClickableObject)

@onready var player:CharacterBody3D = preload("res://Scenes/player.tscn").instantiate()
@onready var stage:Node3D = preload("res://Scenes/office.tscn").instantiate()
@onready var camera:Camera3D = preload("res://Scenes/camera.tscn").instantiate()
@onready var hud:Hud = preload("res://Scenes/hud.tscn").instantiate()
@onready var bootlicker_manager: BootlickerManager = BootlickerManager.new()
@onready var objective_manager: ObjectiveManager = ObjectiveManager.new()

@onready var shift_timer: Timer = Timer.new()

func _ready() -> void:
	# Add as Children
	add_child(player)
	add_child(stage)
	add_child(camera)
	add_child(bootlicker_manager)
	add_child(objective_manager)
	add_child(shift_timer)
	camera.add_child(hud)
	
	
	# Time Setup // Alle 5 Sekunden vergehen 15, heisst 20 sekunden fuer ne stunde und 150 Sekunden/ Tag
	# das heisst bei 7 tagen sinds mindestens 18 Minuten. In der Zeit laufen aber auch manche unskippable events wie
	# Chef Dialog
	current_time.set_time(7, 30)
	shift_timer.connect("timeout", func(): current_time.increase_time(15); hud.update_hud())
	hud.update_hud()
	shift_timer.start(5)

	# Provisorisch bis wir nen dedizierten Player spawnpoint haben
	player.position.y += 2	

#func _process(_delta: float) -> void:
#	if(Input.is_action_just_pressed("ui_page_up")):
#		current_time.increase_time(5)
#		hud.update_hud()
#	if(Input.is_action_just_pressed("ui_page_down")):
#		current_time.decrease_time(5)
#		hud.update_hud()
#	pass
