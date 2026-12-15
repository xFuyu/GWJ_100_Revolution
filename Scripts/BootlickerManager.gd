extends Node
class_name BootlickerManager

var game_manager = GameManager

@onready var bootlicker_scene:PackedScene = preload("res://Scenes/bootlicker.tscn")

var bootlicker_spawnpoints: Array[Node3D]
var bootlicker_pois: Array[Node3D]
var smoker_area: Area3D

var bootlicker_list: Array[Bootlicker]

func _ready() -> void:
	for object in game_manager.stage.get_children():
		if object.is_in_group("bootlicker_spawnpoint"):
			bootlicker_spawnpoints.append(object)
			print("Bootlicker spawnpoint found at: " + str(object.position))
		if object.name == "Smoking Area3D":
			print("Smoker area found")
			smoker_area = object
			#smoker_area.connect("body_entered", smoker_entered)
			smoker_area.body_entered.connect(smoker_entered)
			
			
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
		
func smoker_entered(body: Node3D):
	print("A smoker has entered the Smoking Area")
	for detected_body in smoker_area.get_overlapping_bodies():
		if detected_body is Bootlicker:
			detected_body.stress = 0
			detected_body.set_state(Bootlicker.STATE.PRINTING)
		
