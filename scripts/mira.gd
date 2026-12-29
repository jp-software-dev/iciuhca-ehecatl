extends Control

# Cuadro de puntería: busca al blanco, se cierra sobre él y avisa al fijarlo.
var activa := false
var centro := Vector2.ZERO
var avance := 0.0        # 0 buscando, 1 fijado
var texto := ""


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not activa:
		return
	var fijado := avance >= 1.0
	var color := Color(1.0, 0.2, 0.15) if fijado else Color(0.4, 1.0, 0.5)
	var lado := lerpf(70.0, 30.0, avance)
	# Cuatro escuadras, una por esquina.
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			var esquina := centro + Vector2(x, y) * lado
			draw_line(esquina, esquina - Vector2(x * 16.0, 0), color, 3.0)
			draw_line(esquina, esquina - Vector2(0, y * 16.0), color, 3.0)
	if fijado:
		draw_arc(centro, 9.0, 0.0, TAU, 20, color, 2.0)
	var letrero := ("FIJADO  " if fijado else "") + texto
	draw_string_outline(ThemeDB.fallback_font, centro + Vector2(-80, lado + 22), letrero, HORIZONTAL_ALIGNMENT_CENTER, 160, 16, 6, Color.BLACK)
	draw_string(ThemeDB.fallback_font, centro + Vector2(-80, lado + 22), letrero, HORIZONTAL_ALIGNMENT_CENTER, 160, 16, color)
