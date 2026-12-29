extends Control

# Ventana de configuración: volúmenes y la lista de controles.
const Ajustes := preload("res://scripts/ajustes.gd")
const NOMBRES := {"Musica": "Música", "Motor": "Motores", "Efectos": "Efectos"}
const CONTROLES := [
	["Carreras", "W A S D o flechas: manejar\nEspacio: derrapar\nShift: nitro\nR: volver a la pista\nEsc: pausa"],
	["Motocross y 4x4", "W S: acelerar y frenar\nA D: moverse de lado\nShift: nitro\nEspacio: pirueta (moto) o freno de mano (4x4)\nR: centrar"],
	["Jets y helicópteros", "A D: girar    W S: subir y bajar\nEspacio o clic: disparar\nQ: cambiar de arma\nShift: turbo\nX: frenar (helicóptero)"],
	["2 jugadores", "Jugador 1: W A S D, Espacio, Shift\nJugador 2: flechas, Ctrl derecho, N\nEnter: otra vez"],
]

var _cuerpo: VBoxContainer


func _ready() -> void:
	Ajustes.preparar()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.7)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var tarjeta := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.07, 0.15, 0.97)
	estilo.set_corner_radius_all(16)
	estilo.set_content_margin_all(22)
	tarjeta.add_theme_stylebox_override("panel", estilo)
	tarjeta.custom_minimum_size = Vector2(720, 520)
	centro.add_child(tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	tarjeta.add_child(columna)
	var pestanas := HBoxContainer.new()
	pestanas.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_child(pestanas)
	for dato in [["Sonido", _sonido], ["Controles", _controles]]:
		var boton := _boton(dato[0], dato[1])
		boton.name = "Config_" + dato[0]
		pestanas.add_child(boton)
	_cuerpo = VBoxContainer.new()
	_cuerpo.size_flags_vertical = SIZE_EXPAND_FILL
	_cuerpo.add_theme_constant_override("separation", 16)
	columna.add_child(_cuerpo)
	var cerrar := _boton("Listo", queue_free)
	cerrar.name = "Config_cerrar"
	cerrar.size_flags_horizontal = SIZE_SHRINK_CENTER
	columna.add_child(cerrar)
	_sonido()


func _sonido() -> void:
	_limpiar()
	for canal in Ajustes.CANALES:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 18)
		_cuerpo.add_child(fila)
		var nombre := _texto(NOMBRES[canal], 24)
		nombre.custom_minimum_size.x = 150
		fila.add_child(nombre)
		var barra := HSlider.new()
		barra.max_value = 1.0
		barra.step = 0.05
		barra.value = Ajustes.volumen[canal]
		barra.custom_minimum_size = Vector2(320, 32)
		barra.size_flags_vertical = SIZE_SHRINK_CENTER
		barra.value_changed.connect(func(v: float):
			Ajustes.volumen[canal] = v
			Ajustes.guardar())
		fila.add_child(barra)
		var si := CheckButton.new()
		si.text = "Activado"
		si.button_pressed = Ajustes.activo[canal]
		si.toggled.connect(func(prendido: bool):
			Ajustes.activo[canal] = prendido
			Ajustes.guardar())
		fila.add_child(si)


func _controles() -> void:
	_limpiar()
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 36)
	rejilla.add_theme_constant_override("v_separation", 16)
	_cuerpo.add_child(rejilla)
	for modo in CONTROLES:
		var bloque := VBoxContainer.new()
		var titulo := _texto(modo[0], 20)
		titulo.add_theme_color_override("font_color", Color(1.0, 0.65, 0.1))
		bloque.add_child(titulo)
		bloque.add_child(_texto(modo[1], 15))
		rejilla.add_child(bloque)
	_cuerpo.add_child(_texto("En el celular se juega con los botones en pantalla.", 14))


func _limpiar() -> void:
	for hijo in _cuerpo.get_children():
		_cuerpo.remove_child(hijo)
		hijo.queue_free()


func _texto(texto: String, tamano: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamano)
	return l


func _boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(180, 46)
	b.pressed.connect(accion)
	return b
