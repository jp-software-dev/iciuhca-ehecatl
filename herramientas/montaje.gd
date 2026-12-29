extends SceneTree

# Guarda las tomas de un montaje corto: un momento de cada paisaje, sin textos.
# Uso: godot --path . --fixed-fps 30 --resolution 1920x1080 -s res://herramientas/montaje.gd -- CARPETA
# Después se unen las imágenes en un video con ffmpeg.

const FPS := 30
const CUADROS_POR_TOMA := 36          # 1.2 s: todas duran lo mismo
const CUADROS_PREVIOS := FPS * 7      # cuenta regresiva y arranque, sin grabar
const CUADROS_FINAL := 48
const ACCIONES: Array[String] = ["tactil_izquierda", "tactil_derecha", "tactil_acelerar", "tactil_nitro"]

# [paisaje, vehículo, horario]
const TOMAS := [
	[0, 1, 0], [1, 4, 0], [2, 8, 1], [3, 2, 1], [4, 5, 0],
	[6, 4, 0], [5, 9, 0], [7, 8, 1], [8, 3, 2], [9, 7, 0],
]

var _carpeta := ""
var _numero := 0


func _init() -> void:
	_correr()


func _correr() -> void:
	_carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	var datos: GDScript = load("res://scripts/datos.gd")
	datos.ruta_progreso = "user://montaje_progreso.cfg"
	DirAccess.remove_absolute(datos.ruta_progreso)
	datos.cargar_progreso()
	for accion in ACCIONES:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)

	for toma in TOMAS:
		datos.paisaje = toma[0]
		datos.auto = toma[1]
		datos.horario = toma[2]
		datos.carrera = true
		datos.nivel_actual = 0
		var pista: Node = load("res://escenas/pista.tscn").instantiate()
		pista.get_node("Cronometro").ruta_guardado = "user://montaje_records.cfg"
		root.add_child(pista)
		current_scene = pista
		for capa in pista.find_children("*", "CanvasLayer", true, false):
			capa.visible = false   # sin marcadores ni letreros
		await _manejar(pista)
		pista.queue_free()
		await process_frame

	await _portada()
	DirAccess.remove_absolute("user://montaje_progreso.cfg")
	DirAccess.remove_absolute("user://montaje_records.cfg")
	quit()


# Piloto automático; solo se graban los últimos cuadros.
func _manejar(pista: Node) -> void:
	var auto: CharacterBody3D = pista.get_node("Auto")
	var trazado: RefCounted
	for hijo in pista.get_children():
		if "rivales" in hijo:
			trazado = hijo._trazado
	for i in CUADROS_PREVIOS + CUADROS_POR_TOMA:
		var s: float = trazado.s_de(Vector2(auto.position.x, auto.position.z))
		var meta: Vector2 = trazado.punto(s + 9.0)
		var local := auto.to_local(Vector3(meta.x, auto.position.y, meta.y))
		var angulo := atan2(local.x, -local.z)
		var recta: bool = absf(trazado.tangente(s).angle_to(trazado.tangente(s + 26.0))) < 0.2
		for accion in ACCIONES:
			Input.action_release(accion)
		if angulo < -0.06:
			Input.action_press("tactil_izquierda")
		elif angulo > 0.06:
			Input.action_press("tactil_derecha")
		if auto.velocity.length() < (auto.velocidad_maxima * 1.3 if recta else 19.0):
			Input.action_press("tactil_acelerar")
			if recta and i >= CUADROS_PREVIOS:
				Input.action_press("tactil_nitro")
		await process_frame
		if i >= CUADROS_PREVIOS:
			await _guardar()
	for accion in ACCIONES:
		Input.action_release(accion)


func _portada() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.1, 0.16)
	root.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var titulo := Label.new()
	titulo.text = "ICIUHCA EHÉCATL"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 90)
	titulo.add_theme_color_override("font_color", Color(1, 0.65, 0.1))
	fondo.add_child(titulo)
	titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in CUADROS_FINAL:
		await process_frame
		await _guardar()


func _guardar() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/c%05d.jpg" % [_carpeta, _numero], 0.95)
	_numero += 1
