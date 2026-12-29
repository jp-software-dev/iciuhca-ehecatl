extends SceneTree

# Fotografía y graba los modelos 3D del juego en un estudio giratorio.
# Uso: godot --path . --fixed-fps 30 --resolution 1280x720 -s res://herramientas/escaparate.gd -- CARPETA

const CUADROS := 54
# archivo, letrero, color
const PIEZAS := [
	["calle", "Deportivo", Color(0.85, 0.12, 0.1)], ["pista", "Deportivo de pista", Color(0.1, 0.4, 0.9)],
	["formula", "Fórmula", Color(0.9, 0.15, 0.45)], ["camion", "Camioneta", Color(0.95, 0.6, 0.05)],
	["todoterreno", "Todoterreno", Color(0.25, 0.5, 0.2)], ["moto", "Motocross", Color(0.95, 0.75, 0.05)],
	["moto_pista", "Moto de pista", Color(0.1, 0.65, 0.7)], ["jet", "Avión de combate", Color(0.6, 0.66, 0.75)],
	["heli", "Helicóptero", Color(0.2, 0.45, 0.3)], ["pino", "Pino", Color(0.12, 0.36, 0.18)],
	["palmera", "Palmera", Color(0.16, 0.48, 0.2)],
]


func _init() -> void:
	_correr()


func _correr() -> void:
	var carpeta := OS.get_cmdline_user_args()[0]
	await process_frame
	var modelos: GDScript = load("res://scripts/modelos.gd")
	var vegetacion: GDScript = load("res://scripts/vegetacion.gd")
	var camara := _estudio()
	var letrero := Label.new()
	letrero.add_theme_font_size_override("font_size", 46)
	letrero.add_theme_color_override("font_color", Color(1, 0.65, 0.1))
	letrero.position = Vector2(48, 36)
	root.add_child(letrero)
	var numero := 0
	for pieza in PIEZAS:
		var plato := Node3D.new()
		root.add_child(plato)
		if pieza[0] in ["pino", "palmera"]:
			var planta := MeshInstance3D.new()
			planta.mesh = vegetacion.pino(pieza[2]) if pieza[0] == "pino" else vegetacion.palmera(pieza[2])
			planta.scale = Vector3.ONE * 4.0
			planta.position.y = 2.0
			plato.add_child(planta)
		else:
			var pintura := StandardMaterial3D.new()
			pintura.albedo_color = pieza[2]
			modelos.armar(plato, pieza[0], pintura)
		letrero.text = pieza[1]
		var caja := _medir(plato)
		var lejos := maxf(caja.size.length(), 2.5) * 1.5
		camara.position = caja.get_center() + Vector3(0, 0.38, 1.0).normalized() * lejos
		camara.look_at(caja.get_center())
		for i in CUADROS:
			plato.rotation.y = 0.7 + TAU * i / CUADROS
			await process_frame
			await RenderingServer.frame_post_draw
			var imagen := root.get_texture().get_image()
			imagen.save_jpg("%s/e%05d.jpg" % [carpeta, numero], 0.94)
			if i == 0:
				imagen.resize(640, 640 * imagen.get_height() / imagen.get_width())
				imagen.save_jpg("%s/%s.jpg" % [carpeta, pieza[0]], 0.9)
			numero += 1
		plato.queue_free()
		await process_frame
	quit()


func _estudio() -> Camera3D:
	var entorno := WorldEnvironment.new()
	var e := Environment.new()
	var cielo := Sky.new()
	cielo.sky_material = ProceduralSkyMaterial.new()
	e.sky = cielo
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.09, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	entorno.environment = e
	root.add_child(entorno)
	for dato in [[Vector3(-42, 35, 0), 1.3], [Vector3(-20, -130, 0), 0.6]]:
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = dato[0]
		luz.light_energy = dato[1]
		luz.shadow_enabled = true
		root.add_child(luz)
	var camara := Camera3D.new()
	camara.fov = 36.0
	root.add_child(camara)
	return camara


# Caja que encierra todas las piezas, para encuadrar cada modelo.
func _medir(plato: Node3D) -> AABB:
	var caja := AABB()
	var primera := true
	for nodo: MeshInstance3D in plato.find_children("*", "MeshInstance3D", true, false):
		var suya: AABB = plato.global_transform.affine_inverse() * nodo.global_transform * nodo.get_aabb()
		caja = suya if primera else caja.merge(suya)
		primera = false
	return caja
