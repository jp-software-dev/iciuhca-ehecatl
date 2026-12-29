extends Control

# Pantalla de inicio. La interfaz se arma por código.
const Datos := preload("res://scripts/datos.gd")
const PISTA := "res://escenas/pista.tscn"


func _ready() -> void:
	Datos.cargar_progreso()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.1, 0.16)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(centro)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	centro.add_child(columna)

	columna.add_child(_texto("ICIUHCA EHÉCATL", 52, Color(1, 0.65, 0.1)))
	columna.add_child(_texto("Viento Veloz  ·  Monedas: %d  ·  Copas: %d oro, %d plata, %d bronce" % [
		Datos.monedas, Datos.copas[0], Datos.copas[1], Datos.copas[2]], 22, Color.WHITE))

	var autos: Array[String] = []
	var sin_comprar: Array[int] = []
	for k in Datos.AUTOS.size():
		var auto := Datos.AUTOS[k]
		if auto.id in Datos.comprados:
			autos.append("%s\n%s" % [auto.nombre, auto.detalle])
		else:
			autos.append("%s\nEn la tienda" % auto.nombre)
			sin_comprar.append(k)
	columna.add_child(_texto("Elige tu deportivo y tu camioneta", 22, Color(0.6, 0.75, 0.9)))
	_filas_autos(columna, autos, [Datos.auto_de.deportivo, Datos.auto_de.todoterreno], sin_comprar,
		Datos.elegir_auto)

	# La pista, el horario y la clase de vehículo los pone el juego.
	var n := Datos.nivel
	var carrera := _boton("CARRERA  ·  Nivel %d  ·  Copa %d\n%s  ·  Solo %s" % [
		n + 1, Datos.copa_de(n), Datos.PAISAJES[Datos.paisaje_de(n)].nombre,
		Datos.NOMBRE_CLASE[Datos.clase_de(n)]], Vector2(520, 72))
	carrera.name = "Carrera"
	carrera.pressed.connect(func():
		Datos.preparar_carrera()
		get_tree().change_scene_to_file(PISTA))
	columna.add_child(carrera)
	carrera.grab_focus.call_deferred()

	var final := HBoxContainer.new()
	final.alignment = BoxContainer.ALIGNMENT_CENTER
	final.add_theme_constant_override("separation", 10)
	columna.add_child(final)

	var tienda := _boton("Tienda", Vector2(200, 56))
	tienda.name = "Tienda"
	tienda.pressed.connect(func(): get_tree().change_scene_to_file("res://escenas/tienda.tscn"))
	final.add_child(tienda)

	# En navegador y iPhone las apps no se cierran desde un botón.
	if not (OS.has_feature("web") or OS.has_feature("ios")):
		var salir := _boton("Salir", Vector2(160, 56))
		salir.pressed.connect(func(): get_tree().quit())
		final.add_child(salir)


	# La práctica va aparte: no da monedas ni avanza niveles.
	columna.add_child(_texto("Solo para practicar", 18, Color(0.55, 0.62, 0.72)))
	var practica := _boton("Práctica contrarreloj", Vector2(260, 40))
	practica.add_theme_font_size_override("font_size", 18)
	practica.name = "Practica"
	practica.pressed.connect(func():
		Datos.preparar_contrarreloj()
		get_tree().change_scene_to_file(PISTA))
	columna.add_child(practica)

func _texto(contenido: String, tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	return etiqueta


func _boton(contenido: String, tamano: Vector2) -> Button:
	var boton := Button.new()
	boton.text = contenido
	boton.custom_minimum_size = tamano
	boton.size_flags_horizontal = SIZE_SHRINK_CENTER
	boton.add_theme_font_size_override("font_size", 22)
	return boton


# Fila de botones donde solo uno queda marcado.
func _opciones(textos: Array[String], elegida: int, bloqueadas: Array, al_elegir: Callable,
		grupo := ButtonGroup.new()) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 10)
	for i in textos.size():
		var boton := _boton(textos[i], Vector2(200, 52))
		boton.add_theme_font_size_override("font_size", 18)
		boton.toggle_mode = true
		boton.button_group = grupo
		boton.disabled = i in bloqueadas
		var marcado := StyleBoxFlat.new()
		marcado.bg_color = Color(1, 0.65, 0.1)
		marcado.set_corner_radius_all(4)
		boton.add_theme_stylebox_override("pressed", marcado)
		boton.add_theme_stylebox_override("hover_pressed", marcado)
		boton.add_theme_color_override("font_pressed_color", Color.BLACK)
		boton.add_theme_color_override("font_hover_pressed_color", Color.BLACK)
		boton.button_pressed = i == elegida
		boton.pressed.connect(al_elegir.bind(i))
		fila.add_child(boton)
	return fila


# Deportivos arriba; camionetas y jets abajo. "elegidos" trae uno por fila.
# Con un_grupo, solo queda marcado uno entre las dos filas (tienda).
func _filas_autos(columna: VBoxContainer, textos: Array[String], elegidos: Array, bloqueados: Array,
		al_elegir: Callable, un_grupo := false) -> void:
	var comun := ButtonGroup.new()
	for fila in 2:
		var clase: String = ["deportivo", "todoterreno"][fila]
		var indices: Array[int] = []
		for i in Datos.AUTOS.size():
			if Datos.AUTOS[i].clase == clase:
				indices.append(i)
		var nombres: Array[String] = []
		var apagados: Array[int] = []
		for k in indices.size():
			nombres.append(textos[indices[k]])
			if indices[k] in bloqueados:
				apagados.append(k)
		if clase == "todoterreno":
			apagados.append(nombres.size())
			nombres.append("Jets\nPróximamente")
		columna.add_child(_opciones(nombres, indices.find(elegidos[fila]), apagados,
			func(k: int): al_elegir.call(indices[k]), comun if un_grupo else ButtonGroup.new()))
