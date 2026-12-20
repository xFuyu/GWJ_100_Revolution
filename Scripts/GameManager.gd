extends Node

signal action_performed(action: ClickActions.Action, target: ClickableObject)
signal team_productivity_changed(new_value: float, max_value: float)

var current_day: int = -1
var current_time: TimeClass = TimeClass.new()

var productivity: int = 50 # Hinweis: HUD/ObjectiveManager nutzen aktuell ObjectiveManager.personal_productivity
var max_team_productivity: float = 100.0
var team_productivity: float = 0.0

@onready var player: CharacterBody3D = preload("res://Scenes/player.tscn").instantiate()
@onready var stage: Node3D = preload("res://Scenes/office_combined.tscn").instantiate()
@onready var camera: PlayerCamera = preload("res://Scenes/camera.tscn").instantiate()
@onready var hud: Hud = preload("res://Scenes/hud.tscn").instantiate()
@onready var bootlicker_manager: BootlickerManager = BootlickerManager.new()
@onready var objective_manager: ObjectiveManager = ObjectiveManager.new()
@onready var shift_timer: Timer = Timer.new()
@onready var menu_scene: PackedScene =preload("res://Scenes/main_menu.tscn")


func _ready() -> void:
	if current_day == -1:
		go_to_menu()
		return

	start_game()


func start_game():
	for child in get_children():
		child.queue_free()

	_instantiate()

	team_productivity = 0.0

	# Time Setup // Alle 5 Sekunden vergehen 15, heisst 20 sekunden fuer ne stunde und 150 Sekunden/ Tag
	# das heisst bei 7 tagen sinds mindestens 18 Minuten. In der Zeit laufen aber auch manche unskippable events wie
	# Chef Dialog
	current_time.set_time(8, 0)

	# Add as Children (HUD vor den Managern, damit Zeit und UI direkt bereit sind)
	add_child(player)
	add_child(stage)
	add_child(camera)
	camera.add_child(hud)
	add_child(bootlicker_manager)
	add_child(objective_manager)
	add_child(shift_timer)

	shift_timer.timeout.connect(func(): current_time.increase_time(15); hud.update_hud())
	shift_timer.start(5)

	# Provisorisch bis wir nen dedizierten Player spawnpoint haben
	player.position.y += 2
	player.position.x = 0
	player.position.z = 27
	
	if current_day > 1:
		GameManager.stage.get_node("Success2").play()


func add_team_productivity(amount: float) -> void:
	team_productivity = clampf(team_productivity + amount, 0.0, max_team_productivity)
	team_productivity_changed.emit(team_productivity, max_team_productivity)


func go_to_menu():
	for child in get_children():
		child.queue_free()
	
	var main_menu = menu_scene.instantiate()
	add_child(main_menu)


func _instantiate():
	player = preload("res://Scenes/player.tscn").instantiate()
	stage = preload("res://Scenes/office_combined.tscn").instantiate()	
	camera = preload("res://Scenes/camera.tscn").instantiate()
	hud = preload("res://Scenes/hud.tscn").instantiate()
	bootlicker_manager = BootlickerManager.new()
	objective_manager = ObjectiveManager.new()
	shift_timer = Timer.new()
	menu_scene =preload("res://Scenes/main_menu.tscn")
