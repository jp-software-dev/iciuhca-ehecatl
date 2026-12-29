extends Control

# Pantalla de inicio. La interfaz se arma por código.
const Datos := preload("res://scripts/datos.gd")
const PISTA := "res://escenas/pista.tscn"
const TIENDA := "res://escenas/tienda.tscn"
const CLASES: Array[String] = ["deportivo", "todoterreno", "formula", "moto"]
const TITULO_CLASE := {"deportivo": "Deportivo", "todoterreno": "Camioneta", "formula": "Fórmula", "moto": "Moto"}

# La tienda abre en la clase que se tocó en el menú.
static var clase_tienda := "deportivo"


func _ready() -> void:
	Datos.cargar_progreso()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var columna := _columna_centrada(self, 14)

	columna.add_child(_texto("ICIUHCA EHÉCATL", 56, Color(1, 0.65, 0.1)))
	columna.add_child(_texto("Viento Veloz  ·  Monedas: %d  ·  Copas: %d oro, %d plata, %d bronce" % [
		Datos.monedas, Datos.copas[0], Datos.copas[1], Datos.copas[2]], 22, Color.WHITE))

	# La pista, el horario y la clase de vehículo los pone el juego.
	var n := Datos.nivel
	var carrera := _boton("CARRERA  ·  Nivel %d  ·  Copa %d\n%s  ·  Solo %s" % [
		n + 1, Datos.copa_de(n), Datos.PAISAJES[Datos.paisaje_de(n)].nombre,
		Datos.NOMBRE_CLASE[Datos.clase_de(n)]], Vector2(560, 92))
	carrera.name = "Carrera"
	carrera.pressed.connect(func():
		Datos.preparar_carrera()
		get_tree().change_scene_to_file(PISTA))
	columna.add_child(carrera)
	carrera.grab_focus.call_deferred()

	columna.add_child(_texto("Tus vehículos (toca para cambiar o mejorar)", 20, Color(0.6, 0.75, 0.9)))
	var garaje := _fila(columna)
	for clase: String in CLASES:
		var auto := Datos.AUTOS[Datos.auto_de[clase]]
		var boton := _boton("%s\n%s" % [TITULO_CLASE[clase], auto.nombre], Vector2(180, 64))
		boton.add_theme_font_size_override("font_size", 19)
		boton.pressed.connect(func():
			clase_tienda = clase
			get_tree().change_scene_to_file(TIENDA))
		garaje.add_child(boton)

	var final := _fila(columna)
	var tienda := _boton("Tienda", Vector2(280, 56))
	tienda.name = "Tienda"
	tienda.pressed.connect(func(): get_tree().change_scene_to_file(TIENDA))
	final.add_child(tienda)

	# En navegador y iPhone las apps no se cierran desde un botón.
	if not (OS.has_feature("web") or OS.has_feature("ios")):
		var salir := _boton("Salir", Vector2(160, 56))
		salir.pressed.connect(func(): get_tree().quit())
		final.add_child(salir)

	# La práctica va aparte: no da monedas ni avanza niveles.
	columna.add_child(_texto("Solo para practicar", 18, Color(0.55, 0.62, 0.72)))
	var practica := _boton("Práctica contrarreloj", Vector2(260, 40))
	practica.add_theme_font_size_override("font_size", 18)
	practica.name = "Practica"
	practica.pressed.connect(func():
		Datos.preparar_contrarreloj()
		get_tree().change_scene_to_file(PISTA))
	columna.add_child(practica)

	# Entrada suave.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


# Fondo y columna al centro de la pantalla.
func _columna_centrada(padre: Control, separacion: int) -> VBoxContainer:
	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.1, 0.16)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	padre.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fondo.add_child(centro)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", separacion)
	centro.add_child(columna)
	return columna


func _fila(columna: Node) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 10)
	columna.add_child(fila)
	return fila


func _texto(contenido: String, tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	return etiqueta


func _boton(contenido: String, tamano: Vector2) -> Button:
	var boton := Button.new()
	boton.text = contenido
	boton.custom_minimum_size = tamano
	boton.size_flags_horizontal = SIZE_SHRINK_CENTER
	boton.add_theme_font_size_override("font_size", 22)
	# Crece un poco al pasar el mouse o tocarlo.
	var escalar := func(cuanto: float):
		boton.pivot_offset = boton.size / 2.0
		boton.create_tween().tween_property(boton, "scale", Vector2.ONE * cuanto, 0.1)
	boton.mouse_entered.connect(escalar.bind(1.05))
	boton.mouse_exited.connect(escalar.bind(1.0))
	return boton


# Botón que queda marcado en naranja (uno por grupo).
func _opcion(texto: String, tamano: Vector2, marcada: bool, grupo: ButtonGroup) -> Button:
	var boton := _boton(texto, tamano)
	boton.toggle_mode = true
	boton.button_group = grupo
	var marcado := StyleBoxFlat.new()
	marcado.bg_color = Color(1, 0.65, 0.1)
	marcado.set_corner_radius_all(4)
	boton.add_theme_stylebox_override("pressed", marcado)
	boton.add_theme_stylebox_override("hover_pressed", marcado)
	boton.add_theme_color_override("font_pressed_color", Color.BLACK)
	boton.add_theme_color_override("font_hover_pressed_color", Color.BLACK)
	boton.button_pressed = marcada
	return boton
