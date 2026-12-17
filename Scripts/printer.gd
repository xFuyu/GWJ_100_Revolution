extends Node3D

@onready var paper_scene: PackedScene = preload("res://Scenes/paper_sheet.tscn")


signal paper_printed

func print_paper():
	var paper_sheet: RigidBody3D = paper_scene.instantiate()
	$Printer/Printpoint.add_child(paper_sheet)
	paper_sheet.apply_impulse(Vector3(1, .1, 0))
	paper_printed.emit()
