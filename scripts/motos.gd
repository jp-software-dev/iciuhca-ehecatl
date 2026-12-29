extends "res://scripts/menu.gd"

# Las motos corren en dos lados: montaña (terracería) o pista de asfalto.
# Se muestra encima de la portada.
var _caja_motos: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _tema()
	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.03, 0.08, 0.96)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var columna := VBoxContainer.new()
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", 22)
	add_child(columna)
	columna.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	columna.add_child(_texto("MOTOS", 40, NARANJA))
	var vista := _vista(Datos.auto_de.moto, Vector2i(420, 240), 0.9)
	vista.size_flags_horizontal = SIZE_SHRINK_CENTER
	columna.add_child(vista)
	_giratorio = null
	columna.add_child(_texto("Vas con %s  ·  cámbiala en el garaje" % Datos.AUTOS[Datos.auto_de.moto].nombre, 16, CELESTE))
	var fila := _fila(columna)
	fila.add_theme_constant_override("separation", 20)
	var monte := _boton("MONTAÑA\nTerracería y saltos  ·  Nivel %d" % (Datos.nivel_moto + 1), Vector2(360, 96))
	monte.name = "Monte"
	monte.pressed.connect(func():
		Datos.modo_cross = "moto"
		get_tree().change_scene_to_file(CROSS))
	fila.add_child(monte)
	var asfalto := _boton("PISTA\nCarrera de motos  ·  Nivel %d" % (Datos.nivel_motopista + 1), Vector2(360, 96))
	asfalto.name = "Asfalto"
	asfalto.pressed.connect(func():
		Datos.preparar_motos()
		get_tree().change_scene_to_file(PISTA))
	fila.add_child(asfalto)
	var volver := _boton("‹  Menú", Vector2(160, 50))
	volver.name = "Volver"
	volver.pressed.connect(queue_free)
	add_child(volver)
	volver.position = Vector2(18, 14)
	monte.grab_focus.call_deferred()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		queue_free()
