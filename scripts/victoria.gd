extends Control

# Festejo al ganar: letrero que entra rebotando y lluvia de confeti.
const COLORES: Array[Color] = [Color(1.0, 0.65, 0.1), Color(0.3, 0.75, 1.0), Color(0.35, 0.9, 0.45),
	Color(1.0, 0.35, 0.45), Color(1.0, 0.9, 0.3), Color(0.75, 0.4, 1.0)]

var texto := "¡GANASTE!"
var _confeti: Array = []    # [posición, velocidad, giro, color]
var _letrero: Label


func _init(que := "¡GANASTE!") -> void:
	texto = que
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS   # el juego ya está detenido


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var medida := get_viewport_rect().size
	for i in 180:
		_confeti.append([Vector2(randf() * medida.x, randf_range(-medida.y, 0.0)),
			Vector2(randf_range(-40, 40), randf_range(130, 300)), randf() * TAU, COLORES[i % COLORES.size()]])
	_letrero = Label.new()
	_letrero.text = texto
	_letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letrero.add_theme_font_size_override("font_size", 72)
	_letrero.add_theme_color_override("font_color", Color(1.0, 0.82, 0.2))
	_letrero.add_theme_color_override("font_outline_color", Color(0.15, 0.06, 0.0))
	_letrero.add_theme_constant_override("outline_size", 14)
	add_child(_letrero)
	_letrero.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_letrero.offset_top = 24
	_letrero.pivot_offset = Vector2(medida.x / 2.0, 50)
	_letrero.scale = Vector2.ZERO
	var t := create_tween()
	t.tween_property(_letrero, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for vez in 3:
		t.tween_property(_letrero, "scale", Vector2.ONE * 1.08, 0.25)
		t.tween_property(_letrero, "scale", Vector2.ONE, 0.25)


func _process(delta: float) -> void:
	for c in _confeti:
		c[0] += c[1] * delta
		c[2] += 6.0 * delta
	queue_redraw()


func _draw() -> void:
	for c in _confeti:
		if c[0].y > -10.0 and c[0].y < size.y + 10.0:
			draw_set_transform(c[0], c[2], Vector2(absf(cos(c[2] * 0.7)) + 0.15, 1.0))
			draw_rect(Rect2(-5, -3, 10, 6), c[3])
	draw_set_transform(Vector2.ZERO)
