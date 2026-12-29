extends "res://scripts/menu.gd"

# Antes de la pantalla dividida: cada jugador elige su vehículo entre todos los
# de tierra (deportivos, camionetas, fórmulas y motos).
signal listo(elegidos: Array)

var _opciones: Array[int] = []
var _puestos := [0, 1]     # posición de cada jugador en la lista
var _cajas: Array[VBoxContainer] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _tema()
	_fondo(self)
	for i in Datos.AUTOS.size():
		# Solo los que ya tienes.
		if not Datos.AUTOS[i].clase in Datos.AEREAS and Datos.AUTOS[i].id in Datos.comprados:
			_opciones.append(i)
	_puestos = [maxi(_opciones.find(Datos.puesto), 0), maxi(_opciones.find(Datos.puesto), 0) + 1]
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 16)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(columna)
	columna.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	columna.add_child(_texto("Elijan su vehículo", 36, NARANJA))
	var fila := _fila(columna)
	fila.add_theme_constant_override("separation", 28)
	for j in 2:
		var caja := VBoxContainer.new()
		caja.add_theme_constant_override("separation", 8)
		fila.add_child(caja)
		_cajas.append(caja)
		_mostrar_jugador(j)
	var hueco := Control.new()
	hueco.custom_minimum_size.y = 46
	columna.add_child(hueco)
	var empezar := _boton("EMPEZAR  (Enter)", Vector2(420, 72))
	empezar.name = "Empezar"
	_pintar(empezar, Color(0.93, 0.45, 0.04))
	empezar.pressed.connect(_empezar)
	columna.add_child(empezar)
	# Regresar, arriba a la izquierda.
	var volver := _boton("‹  Menú", Vector2(160, 50))
	volver.name = "Volver"
	volver.pressed.connect(func(): get_tree().change_scene_to_file("res://escenas/menu.tscn"))
	add_child(volver)
	volver.position = Vector2(18, 14)
	empezar.grab_focus.call_deferred()


func _mostrar_jugador(j: int) -> void:
	var caja := _cajas[j]
	for hijo in caja.get_children():
		caja.remove_child(hijo)
		hijo.queue_free()
	_puestos[j] = posmod(_puestos[j], _opciones.size())
	var i := _opciones[_puestos[j]]
	caja.add_child(_texto("Jugador %d" % (j + 1), 24, Color.WHITE))
	caja.add_child(_vista(i, Vector2i(460, 260), 0.7))
	_giratorio = null
	var fila := _fila(caja)
	for paso: int in [-1, 1]:
		var flecha := _boton("‹" if paso < 0 else "›", Vector2(56, 56))
		flecha.focus_mode = FOCUS_NONE
		flecha.pressed.connect(func():
			_puestos[j] += paso
			_mostrar_jugador.call_deferred(j))
		fila.add_child(flecha)
		if paso < 0:
			var nombre := _texto("%s\n%s" % [Datos.AUTOS[i].nombre, TITULO_CLASE[Datos.AUTOS[i].clase]], 20, Color.WHITE)
			nombre.custom_minimum_size.x = 260
			fila.add_child(nombre)


func _empezar() -> void:
	listo.emit([_opciones[posmod(_puestos[0], _opciones.size())], _opciones[posmod(_puestos[1], _opciones.size())]])


func _unhandled_key_input(evento: InputEvent) -> void:
	if not evento.pressed or evento.echo:
		return
	var teclas := {KEY_A: [0, -1], KEY_D: [0, 1], KEY_LEFT: [1, -1], KEY_RIGHT: [1, 1]}
	if teclas.has(evento.physical_keycode):
		var dato: Array = teclas[evento.physical_keycode]
		_puestos[dato[0]] += dato[1]
		_mostrar_jugador.call_deferred(dato[0])
		get_viewport().set_input_as_handled()
	elif evento.physical_keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://escenas/menu.tscn")
