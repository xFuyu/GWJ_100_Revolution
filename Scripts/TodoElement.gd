extends RichTextLabel
class_name TodoElement

func _ready() -> void:
	bbcode_enabled = true
	fit_content = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text = "Placeholder Objective text"

	# Leicht schwarzer Schatten für bessere Lesbarkeit
	add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	add_theme_constant_override("shadow_offset_x", 1)
	add_theme_constant_override("shadow_offset_y", 1)

func complete_objective() -> void:
	add_theme_constant_override("strikethrough_alpha", 100)
	add_theme_color_override("default_color", Color(0.6, 0.6, 0.6, 0.75))
	text = "[s]" + text + "[/s]"
