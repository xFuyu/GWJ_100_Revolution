extends Node
class_name BootlickerManager

var game_manager: GameManager

@onready var bootlicker_scene:PackedScene = preload("res://Scenes/bootlicker.tscn")

var bootlicker_spawnpoints: Array[Node3D]
var bootlicker_pois: Array[Node3D]

var bootlicker_list: Array[Bootlicker]

func _ready() -> void:
	
	for object in game_manager.stage.get_children():
		if object.is_in_group("bootlicker_spawnpoint"):
			bootlicker_spawnpoints.append(object)
			print("Bootlicker spawnpoint found at: " + str(object.position))
			
	for object in game_manager.stage.get_children():
		if object.is_in_group("bootlicker_poi"):
			bootlicker_pois.append(object)
			print("Bootlicker POI found at: " + str(object.position))
			
	for spawnpoint in bootlicker_spawnpoints:
		var bootlicker: Bootlicker = bootlicker_scene.instantiate()
		add_child(bootlicker)
		bootlicker_list.append(bootlicker)
		bootlicker.position = spawnpoint.position
		bootlicker.set_movement_target(bootlicker_pois[randi_range(0, bootlicker_pois.size()-1)].position)


func _process(delta: float) -> void:
	pass


func setup(gm: GameManager):
	game_manager = gm
