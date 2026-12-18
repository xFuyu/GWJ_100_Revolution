extends RichTextLabel
class_name TodoElement

var enter_animation_timer: Timer = Timer.new()

func _ready() -> void:
	bbcode_enabled = true
	fit_content = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text = "Placeholder Objective text"

	# Leicht schwarzer Schatten für bessere Lesbarkeit
	add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	add_theme_constant_override("shadow_offset_x", 1)
	add_theme_constant_override("shadow_offset_y", 1)
	
	enter_animation_timer.connect("timeout", func(): remove_active_bbcode())

func complete_objective() -> void:
	enter_animation_timer.stop()
	add_theme_constant_override("strikethrough_alpha", 100)
	add_theme_color_override("default_color", Color(0.6, 0.6, 0.6, 0.75))
	text = "[s]" + text + "[/s]"

func enter_animation():
	text = "[wave amp=16.0 freq=5.0 connected=1]" + text + "[/wave]"
	enter_animation_timer.start(1)

func strip_bbcode(source:String) -> String:
	var regex = RegEx.new()
	regex.compile("\\[.+?\\]")
	return regex.sub(source, "", true)
	
func remove_active_bbcode():
	text = strip_bbcode(text)
