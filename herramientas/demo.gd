extends SceneTree

# Modo demostración para grabar video: recorre el juego solo.
# Usa un progreso aparte, así no toca tus monedas ni tus récords.
# ESPACIO comienza, ESC cierra. Dura menos de un minuto;
# con "-- largo" al final del comando hace el recorrido completo.

# Lugar y tamaño (en píxeles) del panel de juego del editor en 1920x1080.
const VENTANA := Rect2i(486, 177, 956, 538)
const PROGRESO := "user://demo_progreso.cfg"
const RECORDS := "user://demo_records.cfg"
const ACCIONES: Array[String] = ["tactil_izquierda", "tactil_derecha", "tactil_acelerar", "tactil_nitro"]

# [paisaje, clase, horario, vehículo, segundos]. 0 segundos = carrera completa.
const CARRERAS := [
	[0, "deportivo", 0, 0, 18],
	[1, "todoterreno", 0, 4, 16],
	[2, "moto", 1, 8, 16],
	[3, "deportivo", 1, 1, 16],
	[4, "todoterreno", 2, 5, 16],
	[5, "moto", 0, 9, 15],
	[6, "todoterreno", 0, 4, 15],
	[7, "moto", 1, 8, 15],
	[8, "deportivo", 2, 3, 16],
	[9, "formula", 0, 7, 0],
]

# Versión corta: [paisaje, clase, horario, vehículo, segundos a la vista].
const CORTAS := [
	[0, "deportivo", 0, 1, 5],
	[1, "todoterreno", 0, 4, 4],
	[2, "moto", 1, 8, 4],
	[4, "todoterreno", 2, 5, 4],
	[7, "moto", 0, 9, 4],
	[8, "deportivo", 2, 3, 4],
	[9, "formula", 0, 7, 6],
]

var _largo := false
var _datos: GDScript
var _menu: GDScript
var _escena: Node
var _rotulo: Label
var _portada: ColorRect
var _titulo: Label
var _rapido := false   # "-- rapido" salta la espera (para probar)


func _init() -> void:
	_correr()


func _correr() -> void:
	_rapido = "rapido" in OS.get_cmdline_user_args()
	_largo = "largo" in OS.get_cmdline_user_args()
	await process_frame
	_datos = load("res://scripts/datos.gd")
	_menu = load("res://scripts/menu.gd")
	_datos.ruta_progreso = PROGRESO
	DirAccess.remove_absolute(PROGRESO)
	for accion in ACCIONES:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
	if not _rapido:
		_acomodar_ventana()
	_crear_letreros()

	_mostrar_portada("ICIUHCA EHÉCATL\nViento Veloz\n\nPresiona ESPACIO para comenzar")
	while not _rapido and not Input.is_physical_key_pressed(KEY_SPACE):
		await _cuadro()
	await _portada_por("ICIUHCA EHÉCATL\nViento Veloz", 3.0 if _largo else 1.5)

	await _menu_y_tienda()
	var lista: Array = CARRERAS if _largo else CORTAS
	var numero := 0
	for carrera in lista:
		numero += 1
		await _carrera(numero, carrera)

	await _portada_por("ICIUHCA EHÉCATL\n\n10 paisajes  ·  4 tipos de vehículo\nCarreras, copas y tienda", 6.0 if _largo else 4.0)
	DirAccess.remove_absolute(PROGRESO)
	DirAccess.remove_absolute(RECORDS)
	quit()


# Ventana sin bordes, encima del panel "Juego" del editor maximizado.
func _acomodar_ventana() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_set_size(VENTANA.size)
	DisplayServer.window_set_position(DisplayServer.screen_get_position() + VENTANA.position)
	DisplayServer.window_move_to_foreground()
	print("ventana ", DisplayServer.window_get_position(), " ", DisplayServer.window_get_size(),
		" pantalla ", DisplayServer.screen_get_size())


# ---------- Menú y tienda ----------
func _menu_y_tienda() -> void:
	_datos.cargar_progreso()
	_datos.monedas = 6000
	_datos.guardar_progreso()

	_abrir("res://escenas/menu.tscn")
	_rotulo.text = "Menú principal"
	await _esperar(4.0 if _largo else 2.0)

	if not _largo:
		_menu.clase_tienda = "deportivo"
		_abrir("res://escenas/tienda.tscn")
		_rotulo.text = "Tienda"
		await _esperar(0.8)
		await _tocar_texto("Rayo", 0.6)
		await _tocar("Comprar", 0.8)
		await _tocar("Seccion_mejoras", 0.5)
		await _tocar("Mejora0", 0.5)
		await _tocar("Seccion_pinturas", 0.5)
		await _tocar("Pintura3", 0.8)
		for clase in ["todoterreno", "formula", "moto"]:
			await _tocar("Clase_" + clase, 0.9)
		return

	_menu.clase_tienda = "deportivo"
	_abrir("res://escenas/tienda.tscn")
	_rotulo.text = "Tienda: deportivos"
	await _esperar(2.5)
	await _tocar_texto("Rayo")
	await _tocar("Comprar")
	await _tocar("Seccion_mejoras")
	for i in 3:
		await _tocar("Mejora0", 0.6)
	await _tocar("Mejora1", 0.6)
	await _tocar("Mejora3", 0.6)
	await _tocar("Seccion_pinturas")
	await _tocar("Pintura3")

	for clase in [["todoterreno", "camionetas"], ["formula", "fórmulas"], ["moto", "motos"]]:
		_rotulo.text = "Tienda: " + clase[1]
		await _tocar("Clase_" + clase[0], 3.0)


func _tocar(nombre: String, despues := 1.4) -> void:
	var boton := _escena.find_child(nombre, true, false) as Button
	if boton and not boton.disabled:
		boton.pressed.emit()
	await _esperar(despues)


func _tocar_texto(inicio: String, despues := 1.4) -> void:
	for boton in _escena.find_children("*", "Button", true, false):
		if boton.text.begins_with(inicio):
			boton.pressed.emit()
			break
	await _esperar(despues)


# ---------- Carreras ----------
func _carrera(numero: int, carrera: Array) -> void:
	var paisaje: Dictionary = _datos.PAISAJES[carrera[0]]
	var vehiculo: Dictionary = _datos.AUTOS[carrera[3]]
	var nombre := "%s  ·  %s  ·  %s" % [paisaje.nombre, vehiculo.nombre, _datos.HORARIOS[carrera[2]].nombre]
	_rotulo.text = ""
	if _largo:
		await _portada_por("%d / %d\n%s" % [numero, CARRERAS.size(), nombre.replace("  ·  ", "\n")], 1.6)
	else:
		# La salida queda tapada: el paisaje aparece ya en movimiento.
		_mostrar_portada("%s\n%s" % [paisaje.nombre, vehiculo.nombre])

	_datos.paisaje = carrera[0]
	_datos.horario = carrera[2]
	_datos.auto = carrera[3]
	_datos.carrera = true
	_datos.nivel_actual = 0
	var pista: Node = load("res://escenas/pista.tscn").instantiate()
	pista.get_node("Cronometro").ruta_guardado = RECORDS
	_poner(pista)
	_rotulo.text = nombre
	await _esperar(0.2)
	# En la corta: 3 s de cuenta regresiva más 1.5 s de arranque, tapados.
	await _manejar(pista, carrera[4], 0.0 if _largo else 4.5)
	_soltar()
	paused = false


# Piloto automático; usa nitro en las rectas.
func _manejar(pista: Node, segundos: int, tapado: float) -> void:
	var auto: CharacterBody3D = pista.get_node("Auto")
	var competencia: Node
	for hijo in pista.get_children():
		if "rivales" in hijo:
			competencia = hijo
	var trazado = competencia._trazado
	var limite := segundos if segundos > 0 else 120
	var ocultos := int(tapado * 60)
	for i in limite * 60 + ocultos:
		if i == ocultos:
			_portada.visible = false
		if competencia.acabada:
			break
		var s: float = trazado.s_de(Vector2(auto.position.x, auto.position.z))
		var meta: Vector2 = trazado.punto(s + 9.0)
		var local := auto.to_local(Vector3(meta.x, auto.position.y, meta.y))
		var angulo := atan2(local.x, -local.z)
		var recta: bool = absf(trazado.tangente(s).angle_to(trazado.tangente(s + 26.0))) < 0.2
		_soltar()
		if angulo < -0.06:
			Input.action_press("tactil_izquierda")
		elif angulo > 0.06:
			Input.action_press("tactil_derecha")
		if auto.velocity.length() < (auto.velocidad_maxima * 1.3 if recta else 19.0):
			Input.action_press("tactil_acelerar")
			if recta and auto.nitro > 0.2:
				Input.action_press("tactil_nitro")
		await _cuadro()
	_soltar()
	if segundos == 0:
		await _esperar(6.0)   # pantalla de resultados


func _soltar() -> void:
	for accion in ACCIONES:
		Input.action_release(accion)


# ---------- Apoyo ----------
func _abrir(ruta: String) -> void:
	_poner(load(ruta).instantiate())


func _poner(escena: Node) -> void:
	if is_instance_valid(_escena):
		_escena.queue_free()
	_escena = escena
	root.add_child(escena)
	current_scene = escena


func _cuadro() -> void:
	await physics_frame
	if Input.is_physical_key_pressed(KEY_ESCAPE):
		DirAccess.remove_absolute(PROGRESO)
		DirAccess.remove_absolute(RECORDS)
		quit()


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60):
		await _cuadro()


func _crear_letreros() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(capa)

	_rotulo = Label.new()
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.add_theme_font_size_override("font_size", 28)
	_rotulo.add_theme_color_override("font_color", Color(1, 0.75, 0.2))
	_rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	_rotulo.add_theme_constant_override("outline_size", 8)
	capa.add_child(_rotulo)
	_rotulo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_rotulo.offset_top = -46
	_rotulo.offset_bottom = -6

	_portada = ColorRect.new()
	_portada.color = Color(0.07, 0.1, 0.16)
	_portada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_portada)
	_titulo = Label.new()
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_size_override("font_size", 52)
	_titulo.add_theme_color_override("font_color", Color(1, 0.65, 0.1))
	_portada.add_child(_titulo)
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _mostrar_portada(texto: String) -> void:
	_titulo.text = texto
	_portada.visible = true


func _portada_por(texto: String, segundos: float) -> void:
	_mostrar_portada(texto)
	await _esperar(segundos)
	_portada.visible = false
