extends Node
class_name BootlickerManager

var game_manager = GameManager

@onready var bootlicker_scene: PackedScene = preload("res://Scenes/bootlicker.tscn")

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
		bootlicker.set_state(Bootlicker.STATE.WORKING)


func smoker_entered(body: Node3D) -> void:
	if body is Bootlicker:
		print(body.bootlicker_name + " entered Smoking Area")
		body.is_in_smoking_area = true
		if body.current_state == Bootlicker.STATE.SMOKING:
			body.start_smoking()


func smoker_exited(body: Node3D) -> void:
	if body is Bootlicker:
		print(body.bootlicker_name + " exited Smoking Area")
		body.is_in_smoking_area = false


func printer_entered(body: Node3D) -> void:
	if body is Bootlicker:
		print(body.bootlicker_name + " entered Printing Room")
		if body.current_state == Bootlicker.STATE.PRINTING:
			body.start_printing()


func printer_exited(_body: Node3D) -> void:
	pass
