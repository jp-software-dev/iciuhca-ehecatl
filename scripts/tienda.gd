extends "res://scripts/menu.gd"

# Tienda y garaje: vehículos, mejoras, pinturas y estelas de nitro.
const MENU := "res://escenas/menu.tscn"
const SECCIONES := [["vehiculos", "Vehículos"], ["mejoras", "Mejoras"],
	["pinturas", "Pinturas"], ["estelas", "Estelas de nitro"]]

var _viendo := 0          # vehículo que se está mirando
var _contenido: Control


func _ready() -> void:
	Datos.cargar_progreso()
	_viendo = Datos.auto_de[clase_tienda]
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _tema()
	_fondo(self)
	_dibujar()


# Se vuelve a armar después de cada compra.
func _dibujar() -> void:
	var angulo := _giratorio.rotation.y if is_instance_valid(_giratorio) else 0.6
	if _contenido:
		_contenido.queue_free()
	_contenido = Control.new()
	add_child(_contenido)
	_contenido.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var barra := _barra(_contenido)
	var volver := _boton("‹  Volver", Vector2(170, 52))
	volver.name = "Volver"
	volver.pressed.connect(_salir)
	barra.add_child(volver)
	var titulo := _texto("GARAJE" if seccion_tienda == "mejoras" else "TIENDA", 30, NARANJA)
	titulo.size_flags_horizontal = SIZE_EXPAND_FILL
	barra.add_child(titulo)
	var monedas := _texto("Monedas: %d" % Datos.monedas, 22, Color.WHITE)
	monedas.custom_minimum_size.x = 170
	barra.add_child(monedas)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	_contenido.add_child(columna)
	columna.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	columna.offset_top = 76

	var secciones := _fila(columna)
	var grupo_seccion := ButtonGroup.new()
	for s in SECCIONES:
		var boton := _opcion(s[1], Vector2(190, 40), s[0] == seccion_tienda, grupo_seccion)
		boton.name = "Seccion_" + s[0]
		boton.add_theme_font_size_override("font_size", 19)
		boton.pressed.connect(func():
			seccion_tienda = s[0]
			_dibujar.call_deferred())
		secciones.add_child(boton)

	var clases := _fila(columna)
	var grupo_clase := ButtonGroup.new()
	for clase: String in CLASES:
		var pestana := _opcion(TITULO_CLASE[clase], Vector2(150, 36), clase == clase_tienda, grupo_clase)
		pestana.name = "Clase_" + clase
		pestana.add_theme_font_size_override("font_size", 17)
		pestana.pressed.connect(func():
			clase_tienda = clase
			_viendo = Datos.auto_de[clase]
			_dibujar.call_deferred())
		clases.add_child(pestana)

	var fila := GridContainer.new()
	fila.columns = 5
	fila.size_flags_horizontal = SIZE_SHRINK_CENTER
	fila.add_theme_constant_override("h_separation", 10)
	fila.add_theme_constant_override("v_separation", 8)
	columna.add_child(fila)
	var grupo_auto := ButtonGroup.new()
	for i in Datos.AUTOS.size():
		var auto := Datos.AUTOS[i]
		if auto.clase != clase_tienda:
			continue
		var precio := "" if auto.id in Datos.comprados else "  ·  %d" % auto.precio
		var boton := _opcion("%s%s\n%s" % [auto.nombre, precio, auto.detalle], Vector2(200, 46),
			i == _viendo, grupo_auto)
		boton.add_theme_font_size_override("font_size", 14)
		boton.pressed.connect(func():
			_viendo = i
			Datos.elegir_auto(i)
			_dibujar.call_deferred())
		fila.add_child(boton)

	var centro := _fila(columna)
	centro.add_theme_constant_override("separation", 30)
	centro.add_child(_vista(_viendo, Vector2i(380, 270), angulo))
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(560, 270)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 6)
	centro.add_child(panel)

	var elegido := Datos.AUTOS[_viendo]
	if seccion_tienda == "estelas":
		_estelas(panel)
	elif not elegido.id in Datos.comprados:
		var comprar := _compra("Desbloquear %s  ·  %d" % [elegido.nombre, elegido.precio],
			elegido.precio, Vector2(420, 72), func(): Datos.comprar_auto(_viendo))
		comprar.name = "Comprar"
		panel.add_child(comprar)
		panel.add_child(_texto("Gana monedas en carreras, aire y motocross", 19, CELESTE))
	elif seccion_tienda == "mejoras":
		_mejoras(panel)
	elif seccion_tienda == "pinturas":
		_pinturas(panel)
	else:
		_ficha(panel)


# Lo que ofrece el vehículo y un botón para probarlo.
func _ficha(panel: VBoxContainer) -> void:
	var elegido := Datos.AUTOS[_viendo]
	panel.add_child(_texto(elegido.nombre, 34, Color.WHITE))
	panel.add_child(_texto(elegido.detalle, 20, CELESTE))
	var maxima: float = elegido.ajustes.get("velocidad_maxima", 30.0)
	panel.add_child(_texto("Velocidad máxima: %d km/h" % roundi(maxima * 3.6), 20, Color.WHITE))
	if not elegido.clase in Datos.AEREAS:
		var probar := _boton("Probar en pista", Vector2(260, 50))
		probar.name = "Probar"
		probar.pressed.connect(_probar)
		panel.add_child(probar)


# Contrarreloj de práctica con este vehículo, en un paisaje que lo admita.
func _probar() -> void:
	Datos.preparar_contrarreloj()
	var validos: Array[int] = []
	for p in Datos.PAISAJES.size():
		if Datos.AUTOS[_viendo].clase in Datos.PAISAJES[p].clases:
			validos.append(p)
	Datos.paisaje = validos.pick_random()
	Datos.auto = _viendo
	get_tree().change_scene_to_file(PISTA)


func _mejoras(panel: VBoxContainer) -> void:
	for i in Datos.mejoras_de(_viendo):
		var n := Datos.nivel_mejora(_viendo, i)
		var fila := _fila(panel)
		fila.add_theme_constant_override("separation", 14)
		var nombre := _texto("%s   %s" % [Datos.MEJORAS[i].nombre, "■".repeat(n) + "□".repeat(Datos.COSTO_MEJORA.size() - n)],
			18, Color.WHITE)
		nombre.custom_minimum_size.x = 330
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fila.add_child(nombre)
		var boton: Button
		if n < Datos.COSTO_MEJORA.size():
			var precio: int = Datos.COSTO_MEJORA[n]
			boton = _compra("Mejorar  ·  %d" % precio, precio, Vector2(190, 34),
				func(): Datos.comprar_mejora(_viendo, i))
		else:
			boton = _boton("Al máximo", Vector2(190, 34))
			boton.disabled = true
		boton.add_theme_font_size_override("font_size", 14)
		boton.name = "Mejora%d" % i
		fila.add_child(boton)


func _pinturas(panel: VBoxContainer) -> void:
	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.size_flags_horizontal = SIZE_SHRINK_CENTER
	panel.add_child(rejilla)
	var puesta: String = Datos.pintura_de.get(Datos.AUTOS[_viendo].id, "original")
	for i in Datos.PINTURAS.size():
		var pintura := Datos.PINTURAS[i]
		var tuya: bool = pintura.id in Datos.pinturas
		var estado := "Puesta" if pintura.id == puesta else ("Usar" if tuya else str(pintura.precio))
		var color: Color = Datos.AUTOS[_viendo].color if pintura.id == "original" else pintura.color
		var boton := _muestra("%s\n%s" % [pintura.nombre, estado], 0 if tuya else pintura.precio, color,
			func(): Datos.usar_pintura(_viendo, i))
		boton.name = "Pintura%d" % i
		rejilla.add_child(boton)


func _estelas(panel: VBoxContainer) -> void:
	panel.add_child(_texto("Color del fuego del nitro, para todos tus vehículos", 18, CELESTE))
	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.size_flags_horizontal = SIZE_SHRINK_CENTER
	panel.add_child(rejilla)
	for i in Datos.ESTELAS.size():
		var e := Datos.ESTELAS[i]
		var tuya: bool = e.id in Datos.estelas
		var estado := "Puesta" if e.id == Datos.estela else ("Usar" if tuya else str(e.precio))
		var boton := _muestra("%s\n%s" % [e.nombre, estado], 0 if tuya else e.precio, e.color,
			func(): Datos.usar_estela(i))
		boton.name = "Estela%d" % i
		rejilla.add_child(boton)


# Botón de compra con una franja de color.
func _muestra(texto: String, precio: int, color: Color, accion: Callable) -> Button:
	var boton := _compra(texto, precio, Vector2(170, 80), accion)
	boton.add_theme_font_size_override("font_size", 14)
	var franja := ColorRect.new()
	franja.color = color
	franja.mouse_filter = MOUSE_FILTER_IGNORE
	franja.position = Vector2(20, 6)
	franja.size = Vector2(130, 8)
	boton.add_child(franja)
	return boton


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
