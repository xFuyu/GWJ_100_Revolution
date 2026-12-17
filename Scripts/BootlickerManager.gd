extends Node
class_name BootlickerManager

var game_manager = GameManager

@onready var bootlicker_scene:PackedScene = preload("res://Scenes/bootlicker.tscn")

var bootlicker_spawnpoints: Array[Node3D]
var bootlicker_pois: Array[Node3D]

# Areas
var smoker_area: Area3D
var printer_area: Area3D

var bootlicker_list: Array[Bootlicker]

func _ready() -> void:
	for object in game_manager.stage.get_children():
		if object.is_in_group("bootlicker_spawnpoint"):
			bootlicker_spawnpoints.append(object)
			print("Bootlicker spawnpoint found at: " + str(object.position))
			
		if object.name == "Smoking Area3D":
			print("Smoker Area Found")
			smoker_area = object
			smoker_area.body_entered.connect(smoker_entered)
			smoker_area.body_exited.connect(smoker_exited)
			
		if object.name == "Printing Room Area3D":
			print("Printer Area Found")
			printer_area = object
			printer_area.body_entered.connect(printer_entered)
			printer_area.body_exited.connect(printer_exited)
			
	for object in game_manager.stage.get_children():
		if object.is_in_group("bootlicker_poi"):
			bootlicker_pois.append(object)
			print("Bootlicker POI found at: " + str(object.position))
			
	for spawnpoint in bootlicker_spawnpoints:
		var bootlicker: Bootlicker = bootlicker_scene.instantiate()
		add_child(bootlicker)
		bootlicker_list.append(bootlicker)
		bootlicker.position = spawnpoint.position
		bootlicker.spawn_point = spawnpoint
		bootlicker.set_movement_target(bootlicker_pois[randi_range(0, bootlicker_pois.size()-1)].position)
		
func smoker_entered(_body: Node3D):
	for detected_body in smoker_area.get_overlapping_bodies():
		if detected_body is Bootlicker:
			print("Bootlicker entered area")
			detected_body.is_in_smoking_area = true
			detected_body.start_smoking()
			
func smoker_exited(_body: Node3D):
	for detected_body in smoker_area.get_overlapping_bodies():
		if detected_body is Bootlicker:
			print("A Bootlicker has entered the Smoking Area")
			detected_body.is_in_smoking_area = false
			
			
func printer_entered(_body: Node3D):
	for detected_body in printer_area.get_overlapping_bodies():
		if detected_body is Bootlicker:
			print("A Bootlicker has entered the Printing room")
			detected_body.start_printing()
	
func printer_exited(_body: Node3D):
	pass
