extends "res://scripts/menu.gd"

# Tienda: autos, mejoras y pinturas. Reutiliza los botones del menú.
const MENU := "res://escenas/menu.tscn"

var _viendo := 0          # auto que se está mirando
var _contenido: Control


func _ready() -> void:
	Datos.cargar_progreso()
	_viendo = Datos.auto
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dibujar()


# Se vuelve a armar después de cada compra.
func _dibujar() -> void:
	if _contenido:
		_contenido.queue_free()
	_contenido = ColorRect.new()
	_contenido.color = Color(0.07, 0.1, 0.16)
	_contenido.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_contenido)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_contenido.add_child(centro)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	centro.add_child(columna)

	columna.add_child(_texto("TIENDA", 44, Color(1, 0.65, 0.1)))
	columna.add_child(_texto("Monedas: %d" % Datos.monedas, 26, Color.WHITE))

	var nombres: Array[String] = []
	for auto in Datos.AUTOS:
		nombres.append("%s\n%s" % [auto.nombre, auto.detalle])
	_filas_autos(columna, nombres, _viendo, [], func(i: int):
		_viendo = i
		if Datos.AUTOS[i].id in Datos.comprados:
			Datos.auto = i
			Datos.guardar_progreso()
		_dibujar.call_deferred())

	var elegido := Datos.AUTOS[_viendo]
	if elegido.id in Datos.comprados:
		_mejoras(columna)
		_pinturas(columna)
	else:
		var comprar := _compra("Desbloquear %s  ·  %d" % [elegido.nombre, elegido.precio],
			elegido.precio, Vector2(520, 72), func(): Datos.comprar_auto(_viendo))
		columna.add_child(comprar)
		columna.add_child(_texto("Gana monedas en el modo Carrera", 20, Color(0.6, 0.75, 0.9)))

	var volver := _boton("Volver", Vector2(320, 56))
	volver.name = "Volver"
	volver.pressed.connect(_salir)
	columna.add_child(volver)
	volver.grab_focus.call_deferred()


func _mejoras(columna: VBoxContainer) -> void:
	for i in Datos.MEJORAS.size():
		var n := Datos.nivel_mejora(_viendo, i)
		var fila := HBoxContainer.new()
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		fila.add_theme_constant_override("separation", 14)
		var nombre := _texto("%s   %d/3" % [Datos.MEJORAS[i].nombre, n], 22, Color.WHITE)
		nombre.custom_minimum_size.x = 320
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fila.add_child(nombre)
		var boton: Button
		if n < Datos.COSTO_MEJORA.size():
			var precio: int = Datos.COSTO_MEJORA[n]
			boton = _compra("Mejorar  ·  %d" % precio, precio, Vector2(220, 48),
				func(): Datos.comprar_mejora(_viendo, i))
		else:
			boton = _boton("Al máximo", Vector2(220, 48))
			boton.disabled = true
		boton.name = "Mejora%d" % i
		fila.add_child(boton)
		columna.add_child(fila)


func _pinturas(columna: VBoxContainer) -> void:
	columna.add_child(_texto("Pintura", 22, Color(0.6, 0.75, 0.9)))
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 8)
	columna.add_child(fila)
	var puesta: String = Datos.pintura_de.get(Datos.AUTOS[_viendo].id, "original")
	for i in Datos.PINTURAS.size():
		var pintura := Datos.PINTURAS[i]
		var tuya: bool = pintura.id in Datos.pinturas
		var estado := "Puesta" if pintura.id == puesta else ("Usar" if tuya else str(pintura.precio))
		var boton := _compra("%s\n%s" % [pintura.nombre, estado], 0 if tuya else pintura.precio,
			Vector2(150, 84), func(): Datos.usar_pintura(_viendo, i))
		boton.name = "Pintura%d" % i
		boton.add_theme_font_size_override("font_size", 17)
		# Franja con el color de la pintura.
		var muestra := ColorRect.new()
		muestra.color = Datos.AUTOS[_viendo].color if pintura.id == "original" else pintura.color
		muestra.mouse_filter = MOUSE_FILTER_IGNORE
		muestra.position = Vector2(10, 6)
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
