extends "res://scripts/menu.gd"

# Tienda y garaje: vehículos, mejoras, pinturas y estelas de nitro.
const MENU := "res://escenas/menu.tscn"
const SECCIONES := [["vehiculos", "Vehículos"], ["mejoras", "Mejoras"],
	["pinturas", "Pinturas"], ["estelas", "Estelas de nitro"]]

var _viendo := 0          # vehículo que se está mirando
var _contenido: Control
var _hecho := ""         # la última mejora comprada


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
	columna.add_theme_constant_override("separation", 12)
	_contenido.add_child(columna)
	columna.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	columna.offset_top = 76
	columna.offset_bottom = -12

	var clases := _fila(columna)
	var grupo_clase := ButtonGroup.new()
	for clase: String in CLASES:
		var pestana := _opcion(TITULO_CLASE[clase], Vector2(150, 34), clase == clase_tienda, grupo_clase)
		pestana.name = "Clase_" + clase
		pestana.add_theme_font_size_override("font_size", 17)
		pestana.pressed.connect(func():
			clase_tienda = clase
			_viendo = Datos.auto_de[clase]
			_dibujar.call_deferred())
		clases.add_child(pestana)

	# En medio: el vehículo grande a la izquierda y su tarjeta a la derecha.
	var centro := _fila(columna)
	centro.add_theme_constant_override("separation", 22)
	centro.size_flags_vertical = SIZE_EXPAND_FILL
	var escaparate := VBoxContainer.new()
	escaparate.alignment = BoxContainer.ALIGNMENT_CENTER
	escaparate.add_theme_constant_override("separation", 4)
	escaparate.add_child(_vista(_viendo, Vector2i(480, 270), angulo))
	escaparate.add_child(_texto(Datos.AUTOS[_viendo].nombre, 30, Color.WHITE))
	var puesto: bool = Datos.auto_de[clase_tienda] == _viendo
	var tuyo: bool = Datos.AUTOS[_viendo].id in Datos.comprados
	escaparate.add_child(_texto("✓ EQUIPADO" if puesto else ("Tuyo" if tuyo else "Sin desbloquear"), 15,
		Color(0.45, 1.0, 0.55) if puesto else CELESTE))
	_barras(escaparate)
	centro.add_child(escaparate)

	var tarjeta := PanelContainer.new()
	var estilo := _caja_estilo(Color(1, 1, 1, 0.04))
	estilo.set_content_margin_all(14)
	tarjeta.add_theme_stylebox_override("panel", estilo)
	tarjeta.custom_minimum_size = Vector2(580, 0)
	centro.add_child(tarjeta)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 10)
	tarjeta.add_child(dentro)
	var secciones := _fila(dentro)
	secciones.add_theme_constant_override("separation", 6)
	var grupo_seccion := ButtonGroup.new()
	for seccion in SECCIONES:
		var boton := _opcion(seccion[1], Vector2(132, 36), seccion[0] == seccion_tienda, grupo_seccion)
		boton.name = "Seccion_" + seccion[0]
		boton.add_theme_font_size_override("font_size", 16)
		boton.pressed.connect(func():
			seccion_tienda = seccion[0]
			_hecho = ""
			_dibujar.call_deferred())
		secciones.add_child(boton)
	dentro.add_child(HSeparator.new())
	var panel := VBoxContainer.new()
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 6)
	dentro.add_child(panel)

	var elegido := Datos.AUTOS[_viendo]
	if seccion_tienda == "estelas":
		_estelas(panel)
	elif not elegido.id in Datos.comprados:
		var comprar := _compra("Desbloquear %s  ·  %d" % [elegido.nombre, elegido.precio],
			elegido.precio, Vector2(420, 72), func(): Datos.comprar_auto(_viendo))
		comprar.name = "Comprar"
		panel.add_child(comprar)
		panel.add_child(_texto("Gana monedas en carreras, aire y motocross", 17, CELESTE))
	elif seccion_tienda == "mejoras":
		_mejoras(panel)
	elif seccion_tienda == "pinturas":
		_pinturas(panel)
	else:
		_ficha(panel)

	# Abajo: los vehículos se recorren con las flechas, la rueda o el dedo.
	var carrusel := _fila(columna)
	var antes := _boton("‹", Vector2(52, 60))
	antes.name = "Anterior"
	antes.pressed.connect(_pasar.bind(-1))
	carrusel.add_child(antes)
	var recorrido := ScrollContainer.new()
	recorrido.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	recorrido.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	recorrido.custom_minimum_size = Vector2(960, 66)
	carrusel.add_child(recorrido)
	var despues := _boton("›", Vector2(52, 60))
	despues.name = "Siguiente"
	despues.pressed.connect(_pasar.bind(1))
	carrusel.add_child(despues)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	recorrido.add_child(fila)
	var grupo_auto := ButtonGroup.new()
	for i in Datos.AUTOS.size():
		var auto := Datos.AUTOS[i]
		if auto.clase != clase_tienda:
			continue
		var estado := "%d monedas" % auto.precio
		if auto.id in Datos.comprados:
			estado = "✓ Equipado" if Datos.auto_de[clase_tienda] == i else "Tuyo"
		var boton := _opcion("%s\n%s" % [auto.nombre, estado], Vector2(184, 58), i == _viendo, grupo_auto)
		boton.add_theme_font_size_override("font_size", 16)
		boton.pressed.connect(func():
			_viendo = i
			_hecho = ""
			Datos.elegir_auto(i)
			_dibujar.call_deferred())
		fila.add_child(boton)
		if i == _viendo:
			_mostrar.call_deferred(recorrido, boton)


# Comparación rápida: cuánto da cada cosa frente a lo mejor del juego.
func _barras(padre: VBoxContainer) -> void:
	var datos := [["Velocidad", "velocidad_maxima", 30.0, 52.0]]
	if Datos.AUTOS[_viendo].clase in Datos.AEREAS:
		datos = [["Velocidad", "velocidad_maxima", 60.0, 100.0], ["Blindaje", "vida", 100.0, 240.0], ["Fuego", "cadencia", 5.0, 9.0]]
	else:
		datos.append_array([["Aceleración", "aceleracion", 18.0, 40.0], ["Agarre", "agarre", 8.0, 18.0]])
	for dato in datos:
		var fila := _fila(padre)
		var nombre := _texto(dato[0], 14, CELESTE)
		nombre.custom_minimum_size.x = 100
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		fila.add_child(nombre)
		var barra := ProgressBar.new()
		barra.show_percentage = false
		barra.max_value = dato[3]
		barra.value = _valor(dato[1], dato[2])
		barra.custom_minimum_size = Vector2(230, 8)
		barra.size_flags_vertical = SIZE_SHRINK_CENTER
		barra.add_theme_stylebox_override("background", _linea(Color(1, 1, 1, 0.1)))
		barra.add_theme_stylebox_override("fill", _linea(NARANJA))
		fila.add_child(barra)


func _linea(color: Color) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = color
	caja.set_corner_radius_all(4)
	return caja


# Lo que ofrece el vehículo y un botón para probarlo.
func _ficha(panel: VBoxContainer) -> void:
	var elegido := Datos.AUTOS[_viendo]
	# Valores con las mejoras ya puestas.
	panel.add_child(_texto("Velocidad máxima: %d km/h" % roundi(_valor("velocidad_maxima", 30.0) * 3.6), 20, Color.WHITE))
	if elegido.clase in Datos.AEREAS:
		panel.add_child(_texto("Blindaje: %d  ·  Metralleta: %.1f por segundo  ·  Misiles: %d" % [
			roundi(_valor("vida", 100.0)), _valor("cadencia", 5.0), roundi(_valor("misiles", 8.0))], 18, CELESTE))
	else:
		panel.add_child(_texto("Aceleración: %d  ·  Agarre: %d" % [
			roundi(_valor("aceleracion", 18.0)), roundi(_valor("agarre", 8.0))], 18, CELESTE))
	if not elegido.clase in Datos.AEREAS:
		var probar := _boton("Probar en pista", Vector2(260, 50))
		probar.name = "Probar"
		probar.pressed.connect(_probar)
		panel.add_child(probar)


func _valor(propiedad: String, base: float) -> float:
	return Datos.valor(_viendo, propiedad, base)


# Pasa al vehículo anterior o siguiente de la clase.
func _pasar(paso: int) -> void:
	var lista: Array = range(Datos.AUTOS.size()).filter(func(i): return Datos.AUTOS[i].clase == clase_tienda)
	_viendo = lista[posmod(lista.find(_viendo) + paso, lista.size())]
	Datos.elegir_auto(_viendo)
	_dibujar.call_deferred()


func _mostrar(recorrido: ScrollContainer, boton: Button) -> void:
	await get_tree().process_frame
	if is_instance_valid(recorrido) and is_instance_valid(boton):
		recorrido.scroll_horizontal = int(boton.position.x - (recorrido.size.x - boton.size.x) / 2.0)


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
	panel.add_child(_texto(_hecho if _hecho else "Cada mejora se aplica al momento en todos los modos", 16,
		Color(0.45, 1.0, 0.55) if _hecho else CELESTE))
	for i in Datos.mejoras_de(_viendo):
		var n := Datos.nivel_mejora(_viendo, i)
		var fila := _fila(panel)
		fila.add_theme_constant_override("separation", 10)
		var nombre := _texto(Datos.MEJORAS[i].nombre, 16, Color.WHITE)
		nombre.custom_minimum_size.x = 232
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fila.add_child(nombre)
		var nivel := _texto("■".repeat(n) + "□".repeat(Datos.COSTO_MEJORA.size() - n), 17, NARANJA)
		nivel.custom_minimum_size.x = 110
		fila.add_child(nivel)
		var boton: Button
		if n < Datos.COSTO_MEJORA.size():
			var precio: int = Datos.COSTO_MEJORA[n]
			boton = _compra("Mejorar  ·  %d" % precio, precio, Vector2(170, 30), _mejorar.bind(i))
		else:
			boton = _boton("Al máximo", Vector2(170, 30))
			boton.disabled = true
		boton.add_theme_font_size_override("font_size", 15)
		boton.name = "Mejora%d" % i
		fila.add_child(boton)


# Compra y deja escrito cuánto cambió.
func _mejorar(i: int) -> void:
	var mejora := Datos.MEJORAS[i]
	var propiedad: String = mejora.propiedad
	var antes := Datos.nivel_mejora(_viendo, i)
	Datos.comprar_mejora(_viendo, i)
	if Datos.nivel_mejora(_viendo, i) == antes:
		return
	_hecho = "✓ %s: nivel %d" % [mejora.nombre, antes + 1]
	if propiedad == "velocidad_maxima":
		_hecho += "  ·  %d → %d km/h" % [roundi((_valor(propiedad, 30.0) - mejora.extra) * 3.6), roundi(_valor(propiedad, 30.0) * 3.6)]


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
	boton.add_theme_font_size_override("font_size", 16)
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
