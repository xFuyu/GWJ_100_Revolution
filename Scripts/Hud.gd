extends Control
class_name Hud

var game_manager: GameManager

@onready var day_label: RichTextLabel = $CanvasLayer/DayLabel
@onready var time_label: RichTextLabel = $CanvasLayer/TimeLabel
var time:Time

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_hud()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass


func update_hud() -> void:
	day_label.set("text", "Day: " + str(game_manager.current_day))
	time_label.set("text", game_manager.current_time.time_to_string())

func setup(gm: GameManager):
	game_manager = gm
