extends Control

# Pantalla de inicio y piezas de interfaz que también usa la tienda.
const Datos := preload("res://scripts/datos.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Portada := preload("res://scripts/portada.gd")
const PISTA := "res://escenas/pista.tscn"
const TIENDA := "res://escenas/tienda.tscn"
const AIRE := "res://escenas/aire.tscn"
const CROSS := "res://escenas/cross.tscn"
const DIVIDIDO := "res://escenas/dividido.tscn"
const CLASES: Array[String] = ["deportivo", "todoterreno", "formula", "moto", "jet", "helicoptero"]
const TITULO_CLASE := {"deportivo": "Deportivos", "todoterreno": "Camionetas", "formula": "Fórmulas",
	"moto": "Motos", "jet": "Jets", "helicoptero": "Helicópteros"}
const NARANJA := Color(1, 0.65, 0.1)
const CELESTE := Color(0.62, 0.76, 0.92)

# La tienda abre en la clase y sección que se pidieron.
static var clase_tienda := "deportivo"
static var seccion_tienda := "vehiculos"

var _giratorio: Node3D   # vehículo de la vista 3D


func _ready() -> void:
	Datos.cargar_progreso()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _tema()
	var portada := Portada.new()
	add_child(portada)

	# Arriba: tienda a la izquierda, progreso al centro y salir a la derecha.
	var barra := _barra(self)
	var tienda := _boton("TIENDA", Vector2(170, 52))
	tienda.name = "Tienda"
	_pintar(tienda, Color(0.05, 0.08, 0.16, 0.85))
	tienda.pressed.connect(_ir_tienda.bind("vehiculos"))
	barra.add_child(tienda)
	var marcador := _texto("Monedas: %d     Trofeos: %d oro · %d plata · %d bronce     Copas: %d" % [
		Datos.monedas, Datos.trofeos[0], Datos.trofeos[1], Datos.trofeos[2], Datos.copas[0] + Datos.copas[1] + Datos.copas[2]], 19, Color.WHITE)
	marcador.size_flags_horizontal = SIZE_EXPAND_FILL
	marcador.add_theme_color_override("font_outline_color", Color.BLACK)
	marcador.add_theme_constant_override("outline_size", 6)
	barra.add_child(marcador)
	# En navegador y iPhone las apps no se cierran desde un botón.
	if not (OS.has_feature("web") or OS.has_feature("ios")):
		var salir := _boton("Salir  ✕", Vector2(130, 52))
		salir.name = "Salir"
		_pintar(salir, Color(0.05, 0.08, 0.16, 0.85))
		salir.pressed.connect(func(): get_tree().quit())
		barra.add_child(salir)

	var tarjeta := PanelContainer.new()
	var estilo := _caja_estilo(Color(0.04, 0.06, 0.13, 0.82))
	estilo.set_content_margin_all(18)
	tarjeta.add_theme_stylebox_override("panel", estilo)
	tarjeta.position = Vector2(28, 84)
	add_child(tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	tarjeta.add_child(columna)
	columna.add_child(_texto("ICIUHCA EHÉCATL", 50, NARANJA))
	columna.add_child(_texto("VIENTO VELOZ", 18, CELESTE))
	var nombre := LineEdit.new()
	nombre.name = "Nombre"
	nombre.placeholder_text = "Escribe tu nombre"
	nombre.text = Datos.nombre
	nombre.max_length = 14
	nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.custom_minimum_size = Vector2(260, 36)
	nombre.size_flags_horizontal = SIZE_SHRINK_CENTER
	nombre.text_changed.connect(func(escrito: String):
		Datos.nombre = escrito.strip_edges()
		Datos.guardar_progreso())
	columna.add_child(nombre)

	# La pista, el horario y la clase de vehículo los pone el juego.
	var n := Datos.nivel
	var carrera := _boton("CARRERA  ·  Nivel %d  ·  Copa %d\n%s  ·  Solo %s" % [
		n + 1, Datos.copa_de(n), Datos.PAISAJES[Datos.paisaje_de(n)].nombre,
		Datos.NOMBRE_CLASE[Datos.clase_de(n)]], Vector2(564, 90))
	carrera.name = "Carrera"
	_pintar(carrera, Color(0.93, 0.45, 0.04))
	carrera.pressed.connect(func():
		Datos.preparar_carrera()
		get_tree().change_scene_to_file(PISTA))
	columna.add_child(carrera)
	carrera.grab_focus.call_deferred()

	var tarjetas := GridContainer.new()
	tarjetas.columns = 3
	tarjetas.add_theme_constant_override("h_separation", 9)
	tarjetas.add_theme_constant_override("v_separation", 9)
	columna.add_child(tarjetas)
	_tarjeta(tarjetas, "Garaje", "GARAJE\nMejora tus vehículos", _ir_tienda.bind("mejoras"))
	_tarjeta(tarjetas, "Jets", "JETS\nNivel %d" % (Datos.nivel_aire + 1), _ir_aire.bind("jet"))
	_tarjeta(tarjetas, "Helicopteros", "HELICÓPTEROS\nAsalta la base", _ir_aire.bind("helicoptero"))
	_tarjeta(tarjetas, "Motocross", "MOTOCROSS\nSaltos y piruetas", _ir_cross.bind("moto"))
	_tarjeta(tarjetas, "Montana", "MONTAÑA 4x4\nTerracería", _ir_cross.bind("todoterreno"))
	# Pantalla dividida: solo con teclado, en computadora.
	if not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")):
		_tarjeta(tarjetas, "Dividido", "2 JUGADORES\nPantalla dividida", func():
			get_tree().change_scene_to_file(DIVIDIDO))

	_mis_vehiculos(portada)

	# Entrada suave.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


# Abajo a la derecha: el nombre del que se ve y flechas para recorrer los tuyos.
func _mis_vehiculos(portada: Node3D) -> void:
	var propios: Array[int] = []
	for i in Datos.AUTOS.size():
		if Datos.AUTOS[i].id in Datos.comprados:
			propios.append(i)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	add_child(fila)
	var letrero := _texto("", 22, Color.WHITE)
	letrero.custom_minimum_size.x = 250
	letrero.add_theme_color_override("font_outline_color", Color.BLACK)
	letrero.add_theme_constant_override("outline_size", 7)
	var actual := [maxi(propios.find(Datos.puesto), 0)]
	var poner := func(paso: int):
		actual[0] = posmod(actual[0] + paso, propios.size())
		var i: int = propios[actual[0]]
		letrero.text = "%s\n%d de %d tuyos" % [Datos.AUTOS[i].nombre, actual[0] + 1, propios.size()]
		if paso != 0:
			Datos.elegir_auto(i)
			portada.mostrar(i)
	for paso: int in [-1, 1]:
		var flecha := _boton("‹" if paso < 0 else "›", Vector2(52, 52))
		flecha.name = "Portada_%s" % ("antes" if paso < 0 else "despues")
		_pintar(flecha, Color(0.05, 0.08, 0.16, 0.85))
		flecha.pressed.connect(poner.bind(paso))
		fila.add_child(flecha)
		if paso < 0:
			fila.add_child(letrero)
	poner.call(0)
	fila.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 22)


func _process(delta: float) -> void:
	if is_instance_valid(_giratorio):
		_giratorio.rotate_y(0.7 * delta)


func _ir_tienda(seccion: String) -> void:
	seccion_tienda = seccion
	get_tree().change_scene_to_file(TIENDA)


func _ir_aire(clase: String) -> void:
	Datos.modo_aire = clase
	get_tree().change_scene_to_file(AIRE)


func _ir_cross(clase: String) -> void:
	Datos.modo_cross = clase
	get_tree().change_scene_to_file(CROSS)


func _tarjeta(padre: Node, nombre: String, texto: String, accion: Callable) -> void:
	var boton := _boton(texto, Vector2(182, 66))
	boton.name = nombre
	boton.add_theme_font_size_override("font_size", 15)
	boton.pressed.connect(accion)
	padre.add_child(boton)


# ---------- Piezas de interfaz ----------
func _fondo(padre: Control) -> void:
	var degradado := Gradient.new()
	degradado.colors = PackedColorArray([Color(0.04, 0.06, 0.13), Color(0.1, 0.16, 0.3), Color(0.33, 0.16, 0.2)])
	degradado.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	var textura := GradientTexture2D.new()
	textura.gradient = degradado
	textura.fill_to = Vector2(0, 1)
	var fondo := TextureRect.new()
	fondo.texture = textura
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.mouse_filter = MOUSE_FILTER_IGNORE
	padre.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _tema() -> Theme:
	var tema := Theme.new()
	for estado in [["normal", Color(1, 1, 1, 0.09)], ["hover", Color(1, 1, 1, 0.19)],
			["pressed", Color(1, 0.65, 0.1, 0.55)], ["disabled", Color(1, 1, 1, 0.03)]]:
		tema.set_stylebox(estado[0], "Button", _caja_estilo(estado[1]))
	var foco := _caja_estilo(Color(0, 0, 0, 0))
	foco.draw_center = false
	foco.set_border_width_all(2)
	foco.border_color = NARANJA
	tema.set_stylebox("focus", "Button", foco)
	return tema


func _caja_estilo(color: Color) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = color
	caja.set_corner_radius_all(14)
	caja.set_content_margin_all(8)
	return caja


func _pintar(boton: Button, color: Color) -> void:
	boton.add_theme_stylebox_override("normal", _caja_estilo(color))
	boton.add_theme_stylebox_override("hover", _caja_estilo(color.lightened(0.15)))
	boton.add_theme_stylebox_override("pressed", _caja_estilo(color.darkened(0.2)))


func _barra(padre: Control) -> HBoxContainer:
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 12)
	padre.add_child(barra)
	barra.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	barra.offset_left = 18
	barra.offset_right = -18
	barra.offset_top = 14
	barra.offset_bottom = 66
	return barra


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
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	var marcado := _caja_estilo(NARANJA)
	boton.add_theme_stylebox_override("pressed", marcado)
	boton.add_theme_stylebox_override("hover_pressed", marcado)
	boton.add_theme_color_override("font_pressed_color", Color.BLACK)
	boton.add_theme_color_override("font_hover_pressed_color", Color.BLACK)
	boton.button_pressed = marcada
	return boton


# Vehículo girando, con la pintura que tiene puesta.
func _vista(i: int, tamano: Vector2i, angulo: float) -> SubViewportContainer:
	var caja := SubViewportContainer.new()
	caja.mouse_filter = MOUSE_FILTER_IGNORE
	var mundo := SubViewport.new()
	mundo.size = tamano
	mundo.own_world_3d = true
	mundo.transparent_bg = true
	mundo.msaa_3d = Viewport.MSAA_4X
	caja.add_child(mundo)

	_giratorio = Node3D.new()
	_giratorio.rotation.y = angulo
	mundo.add_child(_giratorio)
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Datos.color_de(i)
	Modelos.armar(_giratorio, Datos.AUTOS[i].tipo, pintura, Datos.variante(i))

	var camara := Camera3D.new()
	var lejos := 1.35 if Datos.AUTOS[i].clase in Datos.AEREAS else 1.0
	camara.position = Vector3(0, 2.8, 6.4) * lejos
	camara.rotation_degrees.x = -21
	camara.fov = 45
	mundo.add_child(camara)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-45, 35, 0)
	mundo.add_child(sol)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color(0.6, 0.65, 0.8)
	mundo.add_child(ambiente)
	return caja
