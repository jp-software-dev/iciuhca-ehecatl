extends Control

# Pantalla dividida para dos jugadores en la misma computadora.
# J1: WASD, Espacio (derrape), Shift (nitro). J2: flechas, Enter, Ctrl derecho.
const Datos := preload("res://scripts/datos.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Marcador := preload("res://scripts/marcador.gd")
const Pausa := preload("res://scripts/pausa.gd")
const Animacion := preload("res://scripts/animacion.gd")
const Trazado := preload("res://scripts/trazado.gd")
const Camara := preload("res://scripts/camara.gd")
const Sonido := preload("res://scripts/sonido.gd")
const VUELTAS := 3
const Elegir := preload("res://scripts/elegir.gd")

static var elegidos: Array = []   # vehículo de cada jugador

var autos: Array[CharacterBody3D] = []
var _llamas: Array[MeshInstance3D] = []   # fuego del nitro del jugador 2
var _trazado: RefCounted
var _avance := [0.0, 0.0]     # metros recorridos desde la salida
var _anterior := [0.0, 0.0]
var _letreros: Array[Control] = []
var _centro: Label
var _mitades: Array[SubViewportContainer] = []
var _pausa: CanvasLayer
var tiempo := -3.0
var ganador := -1


func _ready() -> void:
	Datos.cargar_progreso()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if elegidos.is_empty():
		set_physics_process(false)
		var selector := Elegir.new()
		selector.listo.connect(func(los_dos: Array):
			elegidos = los_dos
			get_tree().reload_current_scene())
		add_child(selector)
		return
	Datos.preparar_contrarreloj()
	Datos.auto = elegidos[0]
	var mitades := HBoxContainer.new()
	mitades.add_theme_constant_override("separation", 6)
	add_child(mitades)
	mitades.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var mundos: Array[SubViewport] = []
	for i in 2:
		var caja := SubViewportContainer.new()
		caja.stretch = true
		caja.size_flags_horizontal = SIZE_EXPAND_FILL
		mitades.add_child(caja)
		var mundo := SubViewport.new()
		mundo.audio_listener_enable_3d = i == 0
		caja.add_child(mundo)
		mundos.append(mundo)
		_mitades.append(caja)

	# La pista vive en la primera mitad; la segunda mira el mismo mundo.
	var pista: Node3D = load("res://escenas/pista.tscn").instantiate()
	pista.get_node("Cronometro").ruta_guardado = "user://dividido_records.cfg"
	mundos[0].add_child(pista)
	mundos[1].world_3d = mundos[0].find_world_3d()
	for capa in pista.find_children("*", "CanvasLayer", true, false):
		capa.visible = false
	pista.process_mode = Node.PROCESS_MODE_PAUSABLE
	# La pausa es una sola, la de esta pantalla.
	for hijo in pista.get_children():
		if hijo.get_script() == Pausa:
			pista.remove_child(hijo)
			hijo.free()
	_trazado = Trazado.new(pista.get_node("Ciudad").linea_central())

	var uno: CharacterBody3D = pista.get_node("Auto")
	var dos: CharacterBody3D = uno.duplicate(Node.DUPLICATE_SCRIPTS)
	for hijo in dos.get_children():
		if not hijo is CollisionShape3D:
			dos.remove_child(hijo)
			hijo.free()
	pista.add_child(dos)
	# El jugador 2 usa su vehículo, con las mejoras que tenga.
	var otro: int = elegidos[1]
	var de_fabrica: CharacterBody3D = uno.get_script().new()
	for propiedad in ["velocidad_maxima", "aceleracion", "frenado", "giro", "agarre", "agarre_derrape",
			"giro_derrape", "gasto_nitro", "recarga_nitro"]:
		dos.set(propiedad, Datos.valor(otro, propiedad, de_fabrica.get(propiedad)))
	de_fabrica.free()
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Color(0.1, 0.45, 0.95) if Datos.color_de(Datos.auto).b < 0.6 else Color(0.95, 0.6, 0.05)
	Modelos.armar(dos, Datos.AUTOS[otro].tipo, pintura, Datos.variante(otro))
	dos.add_child(Animacion.new())
	# El jugador 2 lleva su motor, sus llamas y sus faros, igual que el 1.
	dos.add_child(Sonido.new())
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.albedo_color = Datos.color_estela()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.3, 0.3, 1.2)
	for x in [-0.55, 0.55]:
		var llama := MeshInstance3D.new()
		llama.mesh = caja
		llama.material_override = fuego
		llama.position = Vector3(x, 0.0, 2.6)
		llama.visible = false
		dos.add_child(llama)
		_llamas.append(llama)
	if Datos.HORARIOS[Datos.horario].noche:
		for hijo in uno.get_children():
			if hijo is SpotLight3D:
				dos.add_child(hijo.duplicate())

	autos = [uno, dos]
	for i in 2:
		autos[i].jugador = i + 1
		autos[i].position = Vector3(-3.5 if i == 0 else 3.5, 1.0, 6.0)
		autos[i].reaparicion = autos[i].transform
		autos[i].set_physics_process(false)
		_anterior[i] = _trazado.s_de(Vector2(autos[i].position.x, autos[i].position.z))
		_avance[i] = _anterior[i] - _trazado.largo if _anterior[i] > _trazado.largo / 2.0 else _anterior[i]

	var segunda := Camara.new()
	segunda.objetivo = dos
	segunda.near = 0.5
	segunda.position = dos.position + Vector3(0, 3, 7)
	mundos[1].add_child(segunda)
	segunda.make_current()
	_crear_letreros()


# Cada mitad lleva el mismo marcador que las carreras.
func _crear_letreros() -> void:
	for i in 2:
		var m := Marcador.new()
		m.compacto = true
		_mitades[i].add_child(m)
		_letreros.append(m)
	_centro = _letrero(60)
	_centro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_centro.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_centro.offset_top = 150
	_pausa = Pausa.new()
	_pausa.boton_al_centro = true
	_pausa.reiniciar_texto = "Reiniciar carrera"
	add_child(_pausa)
	var cambiar: Button = _pausa.boton("Cambiar vehículos", func():
		elegidos = []
		get_tree().paused = false
		get_tree().reload_current_scene())
	_pausa.columna.move_child(cambiar, 2)   # después de continuar y reiniciar


func _letrero(tamano: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	return l


func _physics_process(delta: float) -> void:
	for llama in _llamas:
		llama.visible = autos[1].usando_nitro
	tiempo += delta
	if tiempo < 0.0:
		_centro.text = str(ceili(-tiempo))
		return
	if ganador < 0:
		_centro.text = "¡YA!" if tiempo < 1.0 else ""
	for i in 2:
		var auto := autos[i]
		if ganador < 0 and not auto.is_physics_processing():
			auto.set_physics_process(true)
		var s: float = _trazado.s_de(Vector2(auto.position.x, auto.position.z))
		_avance[i] += wrapf(s - _anterior[i], -_trazado.largo / 2.0, _trazado.largo / 2.0)
		_anterior[i] = s
		if ganador < 0 and _avance[i] >= _trazado.largo * VUELTAS:
			_ganar(i)
	for i in 2:
		var vuelta := clampi(int(_avance[i] / _trazado.largo) + 1, 1, VUELTAS)
		var lugar := 1 if _avance[i] >= _avance[1 - i] else 2
		var primero := 0 if _avance[0] >= _avance[1] else 1
		var m: Control = _letreros[i]
		m.titulo = "%d.°" % lugar
		m.subtitulo = "Jugador %d" % (i + 1)
		m.filas = [["Vuelta", "%d/%d" % [vuelta, VUELTAS]], ["Tiempo", "%.1f s" % maxf(tiempo, 0.0)],
			["Ventaja", "%+d m" % roundi(_avance[i] - _avance[1 - i])]]
		m.lista = ["1.  Jugador %d%s" % [primero + 1, "  ◄" if primero == i else ""],
			"2.  Jugador %d%s" % [2 - primero, "  ◄" if primero != i else ""]]
		m.grande = "%d km/h" % roundi(Vector2(autos[i].velocity.x, autos[i].velocity.z).length() * 3.6)
		m.barras = [["Nitro", autos[i].nitro, Color(1.0, 0.35, 0.3) if autos[i].agotado else Color(0.3, 0.75, 1.0)]]


func _ganar(i: int) -> void:
	ganador = i
	_centro.text = "¡Gana el jugador %d!\nEnter: otra vez" % (i + 1)
	for auto in autos:
		auto.set_physics_process(false)
		auto.velocity = Vector3.ZERO


func _unhandled_input(evento: InputEvent) -> void:
	if ganador >= 0 and evento.is_action_pressed("ui_accept"):
		get_tree().reload_current_scene()
