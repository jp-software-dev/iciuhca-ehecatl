extends SceneTree

# Guarda las tomas del menú (varios niveles) y de la tienda (todos los vehículos).
# Uso: godot --path . --fixed-fps 30 --resolution 1920x1080 -s res://herramientas/menus.gd -- CARPETA

const PROGRESO := "user://menus_progreso.cfg"

var _carpeta := ""
var _numero := 0
var _datos: GDScript
var _escena: Node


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
	_datos.monedas = 9000

	# Niveles: el menú anuncia una carrera distinta cada vez.
	for nivel in 4:
		_datos.nivel = nivel
		_datos.guardar_progreso()
		_abrir("res://escenas/menu.tscn")
		await _pasar(14)
		await _grabar(15)

	# Tienda: cada clase y cada vehículo.
	menu.clase_tienda = "deportivo"
	_abrir("res://escenas/tienda.tscn")
	await _pasar(14)
	await _grabar(14)
	await _tocar_texto("Rayo", 12)
	await _tocar("Comprar", 14)
	await _tocar("Seccion_mejoras", 8)
	await _tocar("Mejora0", 8)
	await _tocar("Mejora1", 8)
	await _tocar("Seccion_pinturas", 8)
	await _tocar("Pintura3", 14)
	await _tocar("Seccion_vehiculos", 4)
	await _tocar_texto("Cometa", 12)
	await _tocar_texto("Halcón", 12)
	for clase in [["todoterreno", "Gigante"], ["formula", "Centella"], ["moto", "Cuervo"]]:
		await _tocar("Clase_" + clase[0], 16)
		await _tocar_texto(clase[1], 16)

	DirAccess.remove_absolute(PROGRESO)
	print("cuadros ", _numero)
	quit()


func _abrir(ruta: String) -> void:
	if is_instance_valid(_escena):
		_escena.queue_free()
	_escena = load(ruta).instantiate()
	root.add_child(_escena)
	current_scene = _escena


func _tocar(nombre: String, cuadros: int) -> void:
	var boton := _escena.find_child(nombre, true, false) as Button
	if boton and not boton.disabled:
		boton.pressed.emit()
	await _pasar(2)
	await _grabar(cuadros)


func _tocar_texto(inicio: String, cuadros: int) -> void:
	for boton in _escena.find_children("*", "Button", true, false):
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
		root.get_texture().get_image().save_jpg("%s/m%05d.jpg" % [_carpeta, _numero], 0.95)
		_numero += 1
