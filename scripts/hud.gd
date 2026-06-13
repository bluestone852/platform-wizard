extends CanvasLayer

var _score_label: Label
var _msg_label: Label
var _msg_tween: Tween


func _ready() -> void:
	_build_score_panel()
	_build_message_label()
	GameState.score_changed.connect(_on_score_changed)
	GameState.message_posted.connect(_on_message_posted)


func _build_score_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	add_child(panel)

	_score_label = Label.new()
	_score_label.text = "Gold: 0"
	_score_label.add_theme_font_size_override("font_size", 52)
	_score_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.15))
	_score_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_score_label.add_theme_constant_override("shadow_offset_x", 2)
	_score_label.add_theme_constant_override("shadow_offset_y", 2)
	panel.add_child(_score_label)


func _build_message_label() -> void:
	_msg_label = Label.new()
	_msg_label.add_theme_font_size_override("font_size", 38)
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_msg_label.add_theme_constant_override("shadow_offset_x", 2)
	_msg_label.add_theme_constant_override("shadow_offset_y", 2)
	_msg_label.custom_minimum_size = Vector2(640, 60)
	_msg_label.modulate.a = 0.0
	add_child(_msg_label)

	# Centre the label once the viewport size is known
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	_msg_label.position = Vector2((vp.x - 640.0) * 0.5, vp.y * 0.22)


func _on_score_changed(new_score: int) -> void:
	_score_label.text = "Gold: %d" % new_score


func _on_message_posted(text: String, is_success: bool) -> void:
	_msg_label.text = text
	var col := Color(1.0, 0.88, 0.15) if is_success else Color(1.0, 0.32, 0.32)
	_msg_label.add_theme_color_override("font_color", col)
	_msg_label.modulate.a = 1.0

	if _msg_tween:
		_msg_tween.kill()
	_msg_tween = create_tween()
	_msg_tween.tween_property(_msg_label, "modulate:a", 0.0, 1.5).set_delay(1.2)
