extends SceneTree

# Tomas del video "después": menú y niveles, tienda y garaje (m*.jpg)
# y los modos nuevos sin marcadores (z*.jpg).
# Uso: godot --path . --fixed-fps 30 --resolution 1920x1080 -s res://herramientas/despues.gd -- CARPETA

const PROGRESO := "user://despues_progreso.cfg"
const ACCIONES: Array[String] = ["tactil_izquierda", "tactil_derecha", "tactil_acelerar",
	"tactil_frenar", "tactil_drift", "tactil_nitro"]

var _carpeta := ""
var _prefijo := "m"
var _numero := 0
var _datos: GDScript


func _init() -> void:
	_correr()


func _correr() -> void:
	_carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	_datos = load("res://scripts/datos.gd")
	var menu: GDScript = load("res://scripts/menu.gd")
	_datos.ruta_progreso = PROGRESO
	DirAccess.remove_absolute(PROGRESO)
	_datos.cargar_progreso()
	_datos.monedas = 20000
	for accion in ACCIONES:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)

	# Niveles.
	for nivel in 3:
		_datos.nivel = nivel
		_datos.guardar_progreso()
		await _abrir("res://escenas/menu.tscn", 14)
		await _grabar(16)

	# Tienda y garaje.
	menu.seccion_tienda = "vehiculos"
	menu.clase_tienda = "deportivo"
	await _abrir("res://escenas/tienda.tscn", 14)
	await _grabar(12)
	await _tocar_texto("Relámpago", 10)
	await _tocar("Comprar", 12)
	await _tocar("Seccion_mejoras", 10)
	await _tocar("Mejora0", 6)
	await _tocar("Mejora1", 6)
	await _tocar("Seccion_pinturas", 6)
	await _tocar("Pintura3", 10)
	await _tocar("Seccion_estelas", 12)
	await _tocar("Seccion_vehiculos", 4)
	for clase in [["todoterreno", "Mamut"], ["formula", "Centella"], ["moto", "Cascabel"],
			["jet", "Cóndor"], ["helicoptero", "Tábano"]]:
		await _tocar("Clase_" + clase[0], 9)
		await _tocar_texto(clase[1], 9)

	# Modos nuevos.
	_prefijo = "z"
	_numero = 0
	_datos.cargar_progreso()
	for clase in ["moto", "todoterreno"]:
		_datos.modo_cross = clase
		await _abrir("res://escenas/cross.tscn", 2)
		# Se vuelve a presionar en cada cuadro: un cambio de foco suelta las acciones.
		for i in 30 * 8:
			Input.action_press("tactil_acelerar")
			await process_frame
		_ocultar()
		for i in 36:
			Input.action_press("tactil_acelerar")
			await _grabar(1)
		Input.action_release("tactil_acelerar")
	for clase in ["jet", "helicoptero"]:
		_datos.modo_aire = clase
		await _abrir("res://escenas/aire.tscn", 2)
		await _volar(30 * (8 if clase == "jet" else 9), false)
		_ocultar()
		await _volar(36, true)
	await _abrir("res://escenas/dividido.tscn", 30 * 4)
	for tecla in [KEY_W, KEY_UP]:
		var e := InputEventKey.new()
		e.physical_keycode = tecla
		e.pressed = true
		Input.parse_input_event(e)
	await _pasar(30)
	for hijo in current_scene.get_children():
		if hijo is Label or hijo is Button:
			hijo.visible = false
	await _grabar(36)

	DirAccess.remove_absolute(PROGRESO)
	quit()


# Vuela hacia la base disparando.
func _volar(cuadros: int, grabando: bool) -> void:
	var modo := current_scene
	for i in cuadros:
		var hacia: Vector3 = modo.base + Vector3.UP * 22.0 - modo.jugador.position
		var desvio := wrapf(atan2(-hacia.x, -hacia.z) - modo.jugador.rumbo, -PI, PI)
		modo.jugador.vida = 500.0   # que no lo derriben a media toma
		for accion in ACCIONES:
			Input.action_release(accion)
		if desvio > 0.05:
			Input.action_press("tactil_izquierda")
		elif desvio < -0.05:
			Input.action_press("tactil_derecha")
		Input.action_press("tactil_drift")
		if grabando:
			await _grabar(1)
		else:
			await process_frame
	for accion in ACCIONES:
		Input.action_release(accion)


func _ocultar() -> void:
	for capa in current_scene.find_children("*", "CanvasLayer", true, false):
		capa.visible = false


func _abrir(ruta: String, espera: int) -> void:
	change_scene_to_file(ruta)
	await _pasar(espera)


func _tocar(nombre: String, cuadros: int) -> void:
	var boton := current_scene.find_child(nombre, true, false) as Button
	if boton and not boton.disabled:
		boton.pressed.emit()
	await _pasar(2)
	await _grabar(cuadros)


func _tocar_texto(inicio: String, cuadros: int) -> void:
	for boton in current_scene.find_children("*", "Button", true, false):
		if boton.text.begins_with(inicio):
			boton.pressed.emit()
			break
	await _pasar(2)
	await _grabar(cuadros)


func _pasar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame


func _grabar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s%05d.jpg" % [_carpeta, _prefijo, _numero], 0.95)
		_numero += 1
