extends "res://scripts/menu.gd"

# Tienda: vehículos por clase, vista 3D, mejoras y pinturas.
const Modelos := preload("res://scripts/modelos.gd")
const MENU := "res://escenas/menu.tscn"

var _viendo := 0          # vehículo que se está mirando
var _contenido: Control
var _giratorio: Node3D    # vehículo de la vista 3D


func _ready() -> void:
	Datos.cargar_progreso()
	_viendo = Datos.auto_de[clase_tienda]
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dibujar()


func _process(delta: float) -> void:
	if is_instance_valid(_giratorio):
		_giratorio.rotate_y(0.7 * delta)


# Se vuelve a armar después de cada compra.
func _dibujar() -> void:
	var angulo := _giratorio.rotation.y if is_instance_valid(_giratorio) else 0.6
	if _contenido:
		_contenido.queue_free()
	_contenido = Control.new()
	_contenido.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_contenido)
	var columna := _columna_centrada(_contenido, 8)

	columna.add_child(_texto("TIENDA  ·  Monedas: %d" % Datos.monedas, 32, Color(1, 0.65, 0.1)))

	var pestanas := _fila(columna)
	var grupo_clase := ButtonGroup.new()
	for clase: String in CLASES:
		var pestana := _opcion(TITULO_CLASE[clase], Vector2(170, 40), clase == clase_tienda, grupo_clase)
		pestana.name = "Clase_" + clase
		pestana.pressed.connect(func():
			clase_tienda = clase
			_viendo = Datos.auto_de[clase]
			_dibujar.call_deferred())
		pestanas.add_child(pestana)
	var jets := _boton("Jets: pronto", Vector2(170, 40))
	jets.disabled = true
	pestanas.add_child(jets)

	var fila := _fila(columna)
	var grupo_auto := ButtonGroup.new()
	for i in Datos.AUTOS.size():
		var auto := Datos.AUTOS[i]
		if auto.clase != clase_tienda:
			continue
		var boton := _opcion("%s\n%s" % [auto.nombre, auto.detalle], Vector2(200, 56), i == _viendo, grupo_auto)
		boton.add_theme_font_size_override("font_size", 17)
		boton.pressed.connect(func():
			_viendo = i
			Datos.elegir_auto(i)
			_dibujar.call_deferred())
		fila.add_child(boton)

	var centro := _fila(columna)
	centro.add_theme_constant_override("separation", 24)
	centro.add_child(_vista(angulo))
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(520, 250)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 6)
	centro.add_child(panel)

	var elegido := Datos.AUTOS[_viendo]
	if elegido.id in Datos.comprados:
		_mejoras(panel)
		_pinturas(columna)
	else:
		var comprar := _compra("Desbloquear %s  ·  %d" % [elegido.nombre, elegido.precio],
			elegido.precio, Vector2(420, 72), func(): Datos.comprar_auto(_viendo))
		comprar.name = "Comprar"
		panel.add_child(comprar)
		panel.add_child(_texto("Gana monedas en el modo Carrera", 20, Color(0.6, 0.75, 0.9)))

	var volver := _boton("Volver", Vector2(320, 48))
	volver.name = "Volver"
	volver.pressed.connect(_salir)
	columna.add_child(volver)
	volver.grab_focus.call_deferred()


# Vehículo girando, con la pintura que tiene puesta.
func _vista(angulo: float) -> SubViewportContainer:
	var caja := SubViewportContainer.new()
	var mundo := SubViewport.new()
	mundo.size = Vector2i(340, 250)
	mundo.own_world_3d = true
	mundo.transparent_bg = true
	mundo.msaa_3d = Viewport.MSAA_4X
	caja.add_child(mundo)

	_giratorio = Node3D.new()
	_giratorio.rotation.y = angulo
	mundo.add_child(_giratorio)
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Datos.color_de(_viendo)
	Modelos.armar(_giratorio, Datos.AUTOS[_viendo].tipo, pintura)

	var camara := Camera3D.new()
	camara.position = Vector3(0, 2.8, 6.4)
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


func _mejoras(panel: VBoxContainer) -> void:
	for i in Datos.MEJORAS.size():
		var n := Datos.nivel_mejora(_viendo, i)
		var fila := _fila(panel)
		fila.add_theme_constant_override("separation", 14)
		var nombre := _texto("%s   %d/%d" % [Datos.MEJORAS[i].nombre, n, Datos.COSTO_MEJORA.size()], 19, Color.WHITE)
		nombre.custom_minimum_size.x = 280
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fila.add_child(nombre)
		var boton: Button
		if n < Datos.COSTO_MEJORA.size():
			var precio: int = Datos.COSTO_MEJORA[n]
			boton = _compra("Mejorar  ·  %d" % precio, precio, Vector2(210, 40),
				func(): Datos.comprar_mejora(_viendo, i))
		else:
			boton = _boton("Al máximo", Vector2(210, 40))
			boton.disabled = true
		boton.add_theme_font_size_override("font_size", 18)
		boton.name = "Mejora%d" % i
		fila.add_child(boton)


func _pinturas(columna: VBoxContainer) -> void:
	var fila := _fila(columna)
	var puesta: String = Datos.pintura_de.get(Datos.AUTOS[_viendo].id, "original")
	for i in Datos.PINTURAS.size():
		var pintura := Datos.PINTURAS[i]
		var tuya: bool = pintura.id in Datos.pinturas
		var estado := "Puesta" if pintura.id == puesta else ("Usar" if tuya else str(pintura.precio))
		var boton := _compra("%s\n%s" % [pintura.nombre, estado], 0 if tuya else pintura.precio,
			Vector2(150, 74), func(): Datos.usar_pintura(_viendo, i))
		boton.name = "Pintura%d" % i
		boton.add_theme_font_size_override("font_size", 16)
		# Franja con el color de la pintura.
		var muestra := ColorRect.new()
		muestra.color = Datos.AUTOS[_viendo].color if pintura.id == "original" else pintura.color
		muestra.mouse_filter = MOUSE_FILTER_IGNORE
		muestra.position = Vector2(10, 5)
		muestra.size = Vector2(130, 8)
		boton.add_child(muestra)
		fila.add_child(boton)


# Botón que se apaga si no alcanzan las monedas.
func _compra(texto: String, precio: int, tamano: Vector2, accion: Callable) -> Button:
	var boton := _boton(texto, tamano)
	boton.disabled = Datos.monedas < precio
	boton.pressed.connect(func():
		accion.call()
		_dibujar.call_deferred())
	return boton


func _salir() -> void:
	get_tree().change_scene_to_file(MENU)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		_salir()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST:
		_salir()
