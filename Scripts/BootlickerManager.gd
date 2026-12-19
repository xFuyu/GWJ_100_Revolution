extends Node
class_name BootlickerManager

var game_manager = GameManager

@onready var bootlicker_scene: PackedScene = preload("res://Scenes/bootlicker.tscn")

# Bootlicker Spawnpoints
var bootlicker_spawnpoints: Array[Node3D]

# Areas
var smoker_area: Area3D
var printer_area: Area3D
var kitchen_area: Area3D
var fountain_area: Area3D
var toilet_area: Area3D

var bootlicker_list: Array[Bootlicker]

var smoking_point: Vector3
var printing_point: Vector3
var kitchen_point: Vector3
var fountain_point: Vector3
var toilet_point: Vector3


func _ready() -> void:
	for object:Node in game_manager.stage.get_children():
		if object.is_in_group("bootlicker_spawnpoint"):
			bootlicker_spawnpoints.append(object)
			print("Bootlicker spawnpoint found at: " + str(object.position))
		
		# Point assignment
		if object.is_in_group("smoking_point"):
			smoking_point = object.position
			if(not object.get_children().is_empty()):
				for child in object.get_children():
					if child is Area3D:
						smoker_area = child
						smoker_area.body_entered.connect(_smoker_entered)
						smoker_area.body_exited.connect(_smoker_exited)
						
		if object.is_in_group("printing_point"):
			printing_point = object.position
			if(not object.get_children().is_empty()):
				for child in object.get_children():
					if child is Area3D:
						printer_area = child
						printer_area.body_entered.connect(_printer_entered)
						printer_area.body_exited.connect(_printer_exited)
						
		if object.is_in_group("kitchen_point"):
			kitchen_point = object.position
			if(not object.get_children().is_empty()):
				for child in object.get_children():
					if child is Area3D:
						kitchen_area = child
						kitchen_area.body_entered.connect(_kitchen_entered)
						kitchen_area.body_exited.connect(_kitchen_exited)
						
		if object.is_in_group("fountain_point"):
			fountain_point = object.position
			if(not object.get_children().is_empty()):
				for child in object.get_children():
					if child is Area3D:
						fountain_area = child
						fountain_area.body_entered.connect(_fountain_entered)
						fountain_area.body_exited.connect(_fountain_exited)
						
		if object.is_in_group("toilet_point"):
			toilet_point = object.position
			if(not object.get_children().is_empty()):
				for child in object.get_children():
					if child is Area3D:
						toilet_area = child
						toilet_area.body_entered.connect(_toilet_entered)
						toilet_area.body_exited.connect(_toilet_exited)


	# Essentialy, Loop through every spawnpoint and instantiate a Bootlicker there
	for spawnpoint in bootlicker_spawnpoints:
		var bootlicker: Bootlicker = bootlicker_scene.instantiate()
		add_child(bootlicker)
		bootlicker_list.append(bootlicker)
		spawnpoint.position.y = 0.85
		bootlicker.position = spawnpoint.position
		bootlicker.rotation = spawnpoint.rotation
		bootlicker.spawn_point = spawnpoint
		if(not bootlicker.spawn_point.get_children().is_empty()):
			for object in bootlicker.spawn_point.get_children():
				if(object is Area3D):
					bootlicker.working_area = object
					GameManager.camera.mouse_interactor.exclude_list.append(object.get_rid())
		bootlicker.set_state(Bootlicker.STATE.WORKING)


func _smoker_entered(body: Node3D) -> void:
	if body is Bootlicker:
		print(body.bootlicker_name + " entered Smoking Area")
		body.is_in_smoking_area = true
		if body.current_state == Bootlicker.STATE.SMOKING:
			body.start_smoking()

func _smoker_exited(body: Node3D) -> void:
	if body is Bootlicker:
		print(body.bootlicker_name + " exited Smoking Area")
		body.is_in_smoking_area = false


func _printer_entered(body: Node3D) -> void:
	if body is Bootlicker:
		print(body.bootlicker_name + " entered Printing Room")
		if body.current_state == Bootlicker.STATE.PRINTING:
			body.start_printing()

func _printer_exited(_body: Node3D) -> void:
	if _body is Bootlicker:
		pass

func _kitchen_entered(body: Node3D) -> void:
	if body is Bootlicker:
		if body.current_state == Bootlicker.STATE.KITCHEN:
			body.start_eating()

func _kitchen_exited(body: Node3D) -> void:
	if body is Bootlicker:
		pass
		
func _fountain_entered(body: Node3D) -> void:
	if body is Bootlicker:
		if body.current_state == Bootlicker.STATE.FOUNTAIN:
			body.start_drinking()
func _fountain_exited(body: Node3D) -> void:
	if body is Bootlicker:
		pass
		
func _toilet_entered(body: Node3D) -> void:
	if body is Bootlicker:
		if body.current_state == Bootlicker.STATE.TOILET:
			body.start_toilet_process()
			
func _toilet_exited(body: Node3D) -> void:
	if body is Bootlicker:
		pass
