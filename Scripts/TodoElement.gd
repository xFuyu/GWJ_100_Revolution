extends RichTextLabel
class_name TodoElement

func _ready() -> void:
	bbcode_enabled = true
	fit_content = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text = "Placeholder Objective text"

func complete_objective() -> void:
	add_theme_constant_override("strikethrough_alpha", 100)
	text = "[s]" + text + "[/s]"
