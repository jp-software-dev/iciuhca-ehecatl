extends CanvasLayer

# Panel de rendimiento (solo en versiones de desarrollo). F3, o tres dedos en el
# celular. Muestra FPS y costo de cada cuadro, apaga mejoras una por una y con
# "Medir todo" anota cuánto cuesta cada una en user://benchmark.csv.
const RUTA := "user://benchmark.csv"
const ASENTAR := 0.7    # segundos antes de medir
const MEDIR := 2.0

# id, nombre y si solo existe en Forward+.
const MEJORAS: Array = [
	["glow", "Glow / bloom", false],
	["niebla", "Niebla", false],
	["niebla_volumetrica", "Niebla volumétrica", true],
	["ssr", "Reflejos en pantalla (SSR)", true],
	["ssao", "Sombras de contacto (SSAO)", true],
	["color", "Ajuste de color", false],
	["sombras", "Sombras del sol", false],
	["faros", "Luces de faros", false],
	["haces", "Haces de luz", false],
	["particulas", "Partículas", false],
	["clima", "Lluvia y nieve", false],
	["velocidad", "Desenfoque de velocidad", false],
	["instancias", "Props repetidos (ocultos)", false],
	["msaa", "Suavizado MSAA", false],
]

var activas := {}           # id -> encendida
var _caja: PanelContainer
var _datos: Label
var _casillas := {}
var _resultado: Label
var _medir_boton: Button
var _cuadros: Array[float] = []
var _reloj := 0.0
var _repaso := 0.0
var _midiendo := false
var _adelante := false      # hay que seguir aplicando (algo está apagado)


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	for mejora in MEJORAS:
		activas[mejora[0]] = true
	_crear()
	_caja.visible = false


func _crear() -> void:
	_caja = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.02, 0.03, 0.06, 0.82)
	estilo.set_corner_radius_all(8)
	estilo.set_content_margin_all(10)
	_caja.add_theme_stylebox_override("panel", estilo)
	_caja.position = Vector2(10, 90)
	add_child(_caja)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 16)
	_caja.add_child(lados)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 1)
	lados.add_child(columna)
	_datos = _texto(columna, 13)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	columna.add_child(rejilla)
	var avanzado := RenderingServer.get_current_rendering_method() == "forward_plus"
	for mejora in MEJORAS:
		var casilla := _casilla(rejilla, mejora[1], true)
		casilla.disabled = mejora[2] and not avanzado
		casilla.toggled.connect(alternar.bind(mejora[0]))
		_casillas[mejora[0]] = casilla
	var sin_limite := _casilla(columna, "Sin límite de FPS (quita VSync)", false)
	sin_limite.toggled.connect(_sin_limite)
	_medir_boton = Button.new()
	_medir_boton.name = "Medir"
	_medir_boton.text = "Medir todo (pausa el juego)"
	_medir_boton.focus_mode = Control.FOCUS_NONE
	_medir_boton.pressed.connect(medir_todo)
	columna.add_child(_medir_boton)
	_resultado = _texto(lados, 12)   # a un lado, para que quepa en pantalla


func _texto(padre: Node, tamano: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamano)
	padre.add_child(l)
	return l


func _casilla(padre: Node, texto: String, marcada: bool) -> CheckBox:
	var c := CheckBox.new()
	c.text = texto
	c.button_pressed = marcada
	c.focus_mode = Control.FOCUS_NONE   # que Espacio siga siendo del juego
	c.add_theme_font_size_override("font_size", 12)
	padre.add_child(c)
	return c


func _input(evento: InputEvent) -> void:
	var tecla: bool = evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_F3
	var tres_dedos: bool = evento is InputEventScreenTouch and evento.pressed and evento.index == 2
	if tecla or tres_dedos:
		mostrar(not _caja.visible)


func mostrar(si: bool) -> void:
	_caja.visible = si
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), si)
	_cuadros.clear()


func _sin_limite(si: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if si else DisplayServer.VSYNC_ENABLED)
	Engine.max_fps = 0


func alternar(encendida: bool, id: String) -> void:
	activas[id] = encendida
	_aplicar()
	_adelante = activas.values().has(false)


func _process(delta: float) -> void:
	if _adelante:
		_repaso -= delta
		if _repaso <= 0.0:   # lo que aparezca después (otra escena) también se apaga
			_repaso = 0.5
			_aplicar()
	if not _caja.visible:
		return
	_cuadros.append(delta)
	_reloj += delta
	if _reloj < 0.25 or _midiendo:
		return
	_reloj = 0.0
	_datos.text = _resumen()
	while _cuadros.size() > 240:
		_cuadros.pop_front()


func _resumen() -> String:
	var ordenados := _cuadros.duplicate()
	ordenados.sort()
	var suma := 0.0
	for c in ordenados:
		suma += c
	var medio := suma / maxi(ordenados.size(), 1)
	var peor: float = ordenados[int(ordenados.size() * 0.99)] if ordenados else 0.0
	var vista := get_viewport().get_viewport_rid()
	return "%d FPS  ·  %.2f ms  ·  1%% peor %.2f ms\nCPU %.2f ms  ·  GPU %.2f ms\nDibujos %d  ·  Objetos %d  ·  Triángulos %d k\nMemoria %d MB  ·  Video %d MB\n%s  ·  F3 cierra" % [
		roundi(1.0 / maxf(medio, 0.0001)), medio * 1000.0, peor * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(vista), RenderingServer.viewport_get_measured_render_time_gpu(vista),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_current_rendering_method()]


# ---------- Apagar y encender ----------
func _aplicar() -> void:
	var nodos: Array[Node] = [get_tree().root]
	nodos.append_array(get_tree().root.find_children("*", "", true, false))
	for n in nodos:
		if n is WorldEnvironment and n.environment:
			var e: Environment = n.environment
			_poner(e, "glow_enabled", "glow", false)
			_poner(e, "fog_enabled", "niebla", false)
			_poner(e, "volumetric_fog_enabled", "niebla_volumetrica", false)
			_poner(e, "ssr_enabled", "ssr", false)
			_poner(e, "ssao_enabled", "ssao", false)
			_poner(e, "adjustment_enabled", "color", false)
		elif n is DirectionalLight3D:
			_poner(n, "shadow_enabled", "sombras", false)
		elif n is SpotLight3D:
			_poner(n, "visible", "faros", false)
		elif n is MultiMeshInstance3D:
			_poner(n, "visible", "instancias", false)
		elif n is Viewport:
			_poner(n, "msaa_3d", "msaa", Viewport.MSAA_DISABLED)
		if n.is_in_group("fx_haces"):
			_poner(n, "visible", "haces", false)
		elif n.is_in_group("fx_clima"):
			_poner(n, "visible", "clima", false)
		elif n.is_in_group("fx_velocidad"):
			_poner(n, "visible", "velocidad", false)
		elif n is CPUParticles3D or n is GPUParticles3D:
			_poner(n, "visible", "particulas", false)


# Guarda el valor original al apagar y lo devuelve al encender.
func _poner(cosa: Object, propiedad: String, id: String, apagado: Variant) -> void:
	var marca := "antes_" + propiedad
	if not activas[id]:
		if not cosa.has_meta(marca):
			cosa.set_meta(marca, cosa.get(propiedad))
		cosa.set(propiedad, apagado)
	elif cosa.has_meta(marca):
		cosa.set(propiedad, cosa.get_meta(marca))
		cosa.remove_meta(marca)


# ---------- Medición automática ----------
# Con el juego en pausa (la imagen no cambia) apaga una mejora a la vez.
func medir_todo() -> void:
	if _midiendo:
		return
	_midiendo = true
	_medir_boton.disabled = true
	var estaba_pausado := get_tree().paused
	var vsync := DisplayServer.window_get_vsync_mode()
	var limite := Engine.max_fps
	_sin_limite(true)
	get_tree().paused = true
	var avanzado := RenderingServer.get_current_rendering_method() == "forward_plus"
	var escena := get_tree().current_scene.scene_file_path.get_file().get_basename()
	var modo := RenderingServer.get_current_rendering_method()
	var vista := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vista, true)
	# Se espera a que el ritmo se estabilice (el VSync tarda en soltarse).
	_resultado.text = "Estabilizando..."
	var anterior: float = (await _promedio())[0]
	for intento in 8:
		var ahora: float = (await _promedio())[0]
		var estable := absf(ahora - anterior) < anterior * 0.04
		anterior = ahora
		if estable:
			break
	var lineas := ["escena,renderizado,mejora,fps_encendida,fps_apagada,ms_que_cuesta,gpu_ms_que_cuesta"]
	var texto := ""
	var topado := false
	var tope := DisplayServer.screen_get_refresh_rate()
	for mejora in MEJORAS:
		if (mejora[2] and not avanzado) or not activas[mejora[0]]:
			continue
		_resultado.text = "Midiendo %s..." % mejora[1]
		# Encendida y apagada seguidas, para compararlas en las mismas condiciones.
		var con: Array = await _promedio()
		alternar(false, mejora[0])
		var sin: Array = await _promedio()
		alternar(true, mejora[0])
		topado = topado or absf(1000.0 / con[0] - tope) < tope * 0.03
		lineas.append("%s,%s,%s,%.1f,%.1f,%.3f,%.3f" % [escena, modo, mejora[1], 1000.0 / con[0], 1000.0 / sin[0],
			con[0] - sin[0], con[1] - sin[1]])
		texto += "\n%s: %.2f ms  (GPU %.2f)  ·  %d → %d FPS" % [mejora[1], con[0] - sin[0], con[1] - sin[1],
			roundi(1000.0 / con[0]), roundi(1000.0 / sin[0])]
	texto = "Lo que cuesta cada mejora:" + texto
	if topado:
		texto += "\nOjo: los FPS siguen topados por la pantalla; fíjate en el tiempo de GPU."
	var archivo := FileAccess.open(RUTA, FileAccess.WRITE)
	if archivo:
		archivo.store_string("\n".join(lineas) + "\n")
	_resultado.text = texto + "\nGuardado en " + ProjectSettings.globalize_path(RUTA)
	print(_resultado.text)
	get_tree().paused = estaba_pausado
	DisplayServer.window_set_vsync_mode(vsync)
	Engine.max_fps = limite
	_medir_boton.disabled = false
	_midiendo = false


# [milisegundos por cuadro, milisegundos de GPU], ya asentado el cambio.
func _promedio() -> Array:
	await get_tree().create_timer(ASENTAR).timeout
	var vista := get_viewport().get_viewport_rid()
	var inicio := Time.get_ticks_usec()
	var cuadros := 0
	var gpu := 0.0
	while Time.get_ticks_usec() - inicio < MEDIR * 1000000.0:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vista)
		cuadros += 1
	return [(Time.get_ticks_usec() - inicio) / 1000.0 / cuadros, gpu / cuadros]
