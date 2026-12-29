extends CanvasLayer

# Controles táctiles. Los botones se dibujan por código (recurso propio).
# Cada uno activa una acción que auto.gd lee junto con el teclado.
@export var radio := 70
@export var margen := 40.0
# En PC se maneja con teclado. Actívalo solo para revisar los botones
# haciendo clic (un botón a la vez).
@export var mostrar_en_pc := false

var textos := {}   # acción -> letrero, para los modos que usan otros
var _botones := {}


func _ready() -> void:
	# web_android / web_ios: el juego abierto en el navegador de un teléfono.
	var es_movil := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if not es_movil:
		if not mostrar_en_pc:
			return
		Input.emulate_touch_from_mouse = true
	_crear("tactil_izquierda", "<", radio)
	_crear("tactil_derecha", ">", radio)
	_crear("tactil_acelerar", "GAS", radio)
	_crear("tactil_frenar", "FRENO", radio)
	_crear("tactil_drift", "DRIFT", radio)
	_crear("tactil_nitro", "NITRO", radio)
	_crear("tactil_reiniciar", "R", radio / 2)
	get_viewport().size_changed.connect(_acomodar)
	_acomodar()


func _crear(accion: String, texto: String, r: int) -> void:
	if not InputMap.has_action(accion):
		InputMap.add_action(accion)

	var boton := TouchScreenButton.new()
	boton.action = accion
	boton.texture_normal = _circulo(r, Color(1, 1, 1, 0.22))
	boton.texture_pressed = _circulo(r, Color(0.12, 0.78, 0.82, 0.65))
	# Permite deslizar el dedo de un botón a otro (izquierda <-> derecha).
	boton.passby_press = true

	var etiqueta := Label.new()
	etiqueta.text = textos.get(accion, texto)
	etiqueta.size = Vector2(r, r) * 2.0
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", int(r * 0.45))
	boton.add_child(etiqueta)

	add_child(boton)
	_botones[accion] = boton


# Coloca los botones según el tamaño de la pantalla.
func _acomodar() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var d := radio * 2.0
	var abajo := pantalla.y - margen - d
	var derecha := pantalla.x - margen - d

	_botones["tactil_izquierda"].position = Vector2(margen, abajo)
	_botones["tactil_derecha"].position = Vector2(margen + d + 30.0, abajo)
	_botones["tactil_acelerar"].position = Vector2(derecha, abajo - 60.0)
	_botones["tactil_frenar"].position = Vector2(derecha - d - 30.0, abajo)
	_botones["tactil_drift"].position = Vector2(derecha, abajo - 60.0 - d - 20.0)
	_botones["tactil_nitro"].position = Vector2(derecha - d - 30.0, abajo - d - 20.0)
	_botones["tactil_reiniciar"].position = Vector2(margen, abajo - radio - 24.0)   # a la izquierda, sin tapar los tiempos


func _circulo(r: int, color: Color) -> ImageTexture:
	var imagen := Image.create_empty(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	var centro := Vector2(r, r)
	for y in r * 2:
		for x in r * 2:
			if Vector2(x + 0.5, y + 0.5).distance_to(centro) <= r:
				imagen.set_pixel(x, y, color)
	return ImageTexture.create_from_image(imagen)
