extends Control

# Pantalla de inicio y piezas de interfaz que también usa la tienda.
const Datos := preload("res://scripts/datos.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Portada := preload("res://scripts/portada.gd")
const Configuracion := preload("res://scripts/configuracion.gd")
const Icono := preload("res://scripts/icono.gd")
const PISTA := "res://escenas/pista.tscn"
const TIENDA := "res://escenas/tienda.tscn"
const AIRE := "res://escenas/aire.tscn"
const CROSS := "res://escenas/cross.tscn"
const DIVIDIDO := "res://escenas/dividido.tscn"
const CLASES: Array[String] = ["deportivo", "todoterreno", "formula", "moto", "jet", "helicoptero"]
const TITULO_CLASE := {"deportivo": "Deportivos", "todoterreno": "Camionetas", "formula": "Fórmulas",
	"moto": "Motos", "jet": "Jets", "helicoptero": "Helicópteros"}
const NARANJA := Color(1, 0.65, 0.1)
const TURQUESA := Color(0.12, 0.78, 0.82)    # botones marcados y con foco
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

	# Arriba: tienda a la izquierda; configuración y salir, solo iconos, a la derecha.
	var barra := _barra(self)
	barra.mouse_filter = MOUSE_FILTER_IGNORE
	var tienda := _boton("TIENDA", Vector2(204, 52))
	tienda.name = "Tienda"
	_pintar(tienda, Color(0.02, 0.46, 0.55, 0.95))
	tienda.pressed.connect(_ir_tienda.bind("vehiculos"))
	barra.add_child(tienda)
	var hueco := Control.new()
	hueco.mouse_filter = MOUSE_FILTER_IGNORE
	hueco.size_flags_horizontal = SIZE_EXPAND_FILL
	barra.add_child(hueco)
	var ajustes := _redondo(barra, "Configuracion", "tuerca", "Configuración")
	ajustes.pressed.connect(func(): add_child(Configuracion.new()))
	# En navegador y iPhone las apps no se cierran desde un botón.
	if not (OS.has_feature("web") or OS.has_feature("ios")):
		var salir := _redondo(barra, "Salir", "cerrar", "Salir del juego")
		salir.pressed.connect(func(): get_tree().quit())
	_progreso()

	# Nombre del juego arriba y al centro; en medio se ve tu vehículo.
	var cabecera := VBoxContainer.new()
	cabecera.mouse_filter = MOUSE_FILTER_IGNORE
	cabecera.add_theme_constant_override("separation", 4)
	add_child(cabecera)
	cabecera.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	cabecera.offset_top = 72
	for dato in [["ICIUHCA EHÉCATL", 60, NARANJA], ["VIENTO VELOZ", 22, CELESTE]]:
		var letrero := _texto(dato[0], dato[1], dato[2])
		letrero.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08))
		letrero.add_theme_constant_override("outline_size", 10)
		cabecera.add_child(letrero)
	var nombre := LineEdit.new()
	nombre.name = "Nombre"
	nombre.placeholder_text = "Escribe tu nombre"
	nombre.text = Datos.nombre
	nombre.max_length = 14
	nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.custom_minimum_size = Vector2(280, 38)
	nombre.size_flags_horizontal = SIZE_SHRINK_CENTER
	nombre.text_changed.connect(func(escrito: String):
		Datos.nombre = escrito.strip_edges()
		Datos.guardar_progreso())
	cabecera.add_child(nombre)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 26)
	columna.alignment = BoxContainer.ALIGNMENT_END
	columna.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(columna)
	columna.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	columna.offset_bottom = -18

	# La pista, el horario y la clase de vehículo los pone el juego.
	var n := Datos.nivel
	var carrera := _boton("CARRERA  ·  Nivel %d  ·  Copa %d\n%s  ·  Solo %s" % [
		n + 1, Datos.copa_de(n), Datos.PAISAJES[Datos.paisaje_de(n)].nombre,
		Datos.NOMBRE_CLASE[Datos.clase_de(n)]], Vector2(430, 62))
	carrera.add_theme_font_size_override("font_size", 17)
	carrera.size_flags_horizontal = SIZE_SHRINK_CENTER
	carrera.name = "Carrera"
	_pintar(carrera, Color(0.02, 0.46, 0.55))
	carrera.pressed.connect(func():
		Datos.preparar_carrera()
		get_tree().change_scene_to_file(PISTA))
	columna.add_child(carrera)
	carrera.grab_focus.call_deferred()

	var tarjetas := HBoxContainer.new()
	tarjetas.alignment = BoxContainer.ALIGNMENT_CENTER
	tarjetas.add_theme_constant_override("separation", 10)
	tarjetas.mouse_filter = MOUSE_FILTER_IGNORE
	columna.add_child(tarjetas)
	_tarjeta(tarjetas, "Garaje", "GARAJE", "Mejora los tuyos", Datos.puesto, _ir_tienda.bind("mejoras"))
	_tarjeta(tarjetas, "Jets", "JETS", "Nivel %d" % (Datos.nivel_aire + 1), Datos.auto_de.jet, _ir_aire.bind("jet"))
	_tarjeta(tarjetas, "Helicopteros", "HELICÓPTEROS", "Nivel %d" % (Datos.nivel_heli + 1), Datos.auto_de.helicoptero,
		_ir_aire.bind("helicoptero"))
	_tarjeta(tarjetas, "Montana", "MONTAÑA 4x4", "Nivel %d" % (Datos.nivel_4x4 + 1), Datos.auto_de.todoterreno,
		_ir_cross.bind("todoterreno"))
	_tarjeta(tarjetas, "Motos", "MOTOS", "Montaña y pista", Datos.auto_de.moto, _ir_motos)
	# Pantalla dividida: solo con teclado, en computadora.
	if not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")):
		_tarjeta(tarjetas, "Dividido", "2 JUGADORES", "Pantalla dividida", Datos.auto_de.formula, func():
			load("res://scripts/dividido.gd").elegidos = []
			get_tree().change_scene_to_file(DIVIDIDO))
	_giratorio = null   # las miniaturas no giran

	# Entrada suave.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _process(delta: float) -> void:
	if is_instance_valid(_giratorio):
		_giratorio.rotate_y(0.7 * delta)


func _ir_motos() -> void:
	add_child(load("res://scripts/motos.gd").new())


func _ir_tienda(seccion: String) -> void:
	seccion_tienda = seccion
	get_tree().change_scene_to_file(TIENDA)


func _ir_aire(clase: String) -> void:
	Datos.modo_aire = clase
	get_tree().change_scene_to_file(AIRE)


func _ir_cross(clase: String) -> void:
	Datos.modo_cross = clase
	get_tree().change_scene_to_file(CROSS)


# Botón redondo con un icono.
func _redondo(padre: Node, nombre: String, icono: String, ayuda: String) -> Button:
	var boton := _boton("", Vector2(52, 52))
	boton.name = nombre
	boton.tooltip_text = ayuda
	_pintar(boton, Color(0.05, 0.08, 0.16, 0.7))
	var dibujo := Icono.new(icono)
	dibujo.position = Vector2(13, 13)
	boton.add_child(dibujo)
	padre.add_child(boton)
	return boton


# Monedas, trofeos y copas en una columna a la izquierda, bajo la tienda.
func _progreso() -> void:
	var panel := PanelContainer.new()
	var estilo := _caja_estilo(Color(0.04, 0.06, 0.13, 0.55))
	estilo.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", estilo)
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.position = Vector2(18, 76)
	panel.custom_minimum_size.x = 204
	add_child(panel)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 7)
	panel.add_child(lista)
	_renglon(lista, "moneda", Color.WHITE, "Monedas", Datos.monedas)
	_apartado(lista, "PREMIOS")
	# Cada medalla junta los trofeos de carrera y las copas.
	for medalla in [["Oro", Color(1.0, 0.8, 0.2)], ["Plata", Color(0.8, 0.84, 0.9)], ["Bronce", Color(0.8, 0.52, 0.3)]]:
		var k := ["Oro", "Plata", "Bronce"].find(medalla[0])
		_renglon(lista, "trofeo", medalla[1], medalla[0], Datos.trofeos[k] + Datos.copas[k])
	_apartado(lista, "NIVEL")
	_renglon(lista, "copa", NARANJA, "Carrera", Datos.nivel + 1)


func _apartado(lista: VBoxContainer, titulo: String) -> void:
	var texto := _texto(titulo, 12, NARANJA)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lista.add_child(texto)


func _renglon(lista: VBoxContainer, icono: String, color: Color, titulo: String, valor: int) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 9)
	lista.add_child(fila)
	fila.add_child(Icono.new(icono, color, 20.0))
	var nombre := _texto(titulo, 15, CELESTE)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nombre.size_flags_horizontal = SIZE_EXPAND_FILL
	fila.add_child(nombre)
	fila.add_child(_texto(str(valor), 17, Color.WHITE))


# Tarjeta de un modo: su vehículo en miniatura, el nombre y el nivel.
func _tarjeta(padre: Node, nombre: String, titulo: String, detalle: String, vehiculo: int, accion: Callable) -> void:
	var boton := _boton("", Vector2(178, 128))
	boton.name = nombre
	for estado in [["normal", 0.66], ["hover", 0.88], ["pressed", 0.95]]:
		var caja := _caja_estilo(Color(0.05, 0.08, 0.17, estado[1]))
		boton.add_theme_stylebox_override(estado[0], caja)
	boton.pressed.connect(accion)
	padre.add_child(boton)
	var columna := VBoxContainer.new()
	columna.mouse_filter = MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override("separation", -2)
	boton.add_child(columna)
	columna.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var vista := _vista(vehiculo, Vector2i(178, 76), 0.9)
	(vista.get_child(0) as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	# En miniatura, el vehículo de cerca.
	var camara: Camera3D = vista.get_child(0).find_children("*", "Camera3D", false, false)[0]
	camara.fov = 30.0
	columna.add_child(vista)
	columna.add_child(_texto(titulo, 16, Color.WHITE))
	columna.add_child(_texto(detalle, 13, CELESTE))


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
			["pressed", Color(0.12, 0.78, 0.82, 0.55)], ["disabled", Color(1, 1, 1, 0.03)]]:
		tema.set_stylebox(estado[0], "Button", _caja_estilo(estado[1]))
	var foco := _caja_estilo(Color(0, 0, 0, 0))
	foco.draw_center = false
	foco.set_border_width_all(2)
	foco.border_color = TURQUESA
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
	var marcado := _caja_estilo(TURQUESA)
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
	# Luz principal, de relleno y de contorno.
	for luz in [[Vector3(-45, 35, 0), Color(1.0, 0.96, 0.9), 1.1], [Vector3(-20, -60, 0), Color(0.6, 0.75, 1.0), 0.5],
			[Vector3(-25, 180, 0), Color(1.0, 0.7, 0.4), 0.9]]:
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = luz[0]
		sol.light_color = luz[1]
		sol.light_energy = luz[2]
		mundo.add_child(sol)
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color(0.25, 0.35, 0.6)
	cielo.sky_horizon_color = Color(0.95, 0.95, 1.0)
	cielo.ground_horizon_color = Color(0.35, 0.3, 0.3)
	cielo.ground_bottom_color = Color(0.05, 0.05, 0.08)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.sky = Sky.new()
	ambiente.environment.sky.sky_material = cielo
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color(0.6, 0.65, 0.8)
	ambiente.environment.ambient_light_energy = 0.7
	ambiente.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ambiente.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	mundo.add_child(ambiente)
	return caja
