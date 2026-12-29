extends Node

# Carrera contra rivales: parrilla, cuenta regresiva, posiciones y premio.
const Datos := preload("res://scripts/datos.gd")
const Trazado := preload("res://scripts/trazado.gd")
const Animacion := preload("res://scripts/animacion.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Rival := preload("res://scripts/rival.gd")
const Efectos := preload("res://scripts/efectos.gd")
const Huellas := preload("res://scripts/huellas.gd")

const COLORES: Array[Color] = [
	Color(0.1, 0.6, 0.25), Color(0.55, 0.2, 0.7), Color(0.95, 0.95, 0.95),
	Color(0.05, 0.75, 0.8), Color(0.95, 0.4, 0.6),
]
const NOMBRES: Array[String] = ["Ráfaga", "Granizo", "Sombra", "Lince", "Nahual"]
# Parrilla (x, z). El jugador sale al final.
const PARRILLA: Array[Vector2] = [
	Vector2(-3.5, 0), Vector2(3.5, 0), Vector2(-3.5, 7), Vector2(3.5, 7), Vector2(-3.5, 14),
]
const SALIDA_JUGADOR := Vector3(3.5, 1, 14)

signal termino(lugar: int, premio: int, copa: String)

var vueltas := 2
var rivales: Array = []
var lugar := 1
var tiempo := -3.0   # negativo = cuenta regresiva
var acabada := false

var _auto: CharacterBody3D
var _trazado
var _circuito: Node3D
var _s_jugador := 0.0
var _anterior := 0.0
var _cartel: Label
var _detalle: Label
var _tabla: Label
var _aviso: Label
var _numero := ""
var _huellas: MultiMeshInstance3D   # solo cuando hay nieve


func preparar(pista: Node3D) -> void:
	_auto = pista.get_node("Auto")
	_circuito = pista.get_node("Ciudad")
	_trazado = Trazado.new(_circuito.linea_central())
	vueltas = 2 if Datos.nivel_actual < 20 else 3

	_auto.position = SALIDA_JUGADOR
	_auto.set_physics_process(false)
	_anterior = _trazado.s_de(Vector2(_auto.position.x, _auto.position.z))
	_s_jugador = _anterior - _trazado.largo if _anterior > _trazado.largo / 2.0 else _anterior

	# Los rivales se miden contra tu vehículo con sus mejoras.
	var tuya := Datos.valor(Datos.auto, "velocidad_maxima", 30.0)
	var factores := Datos.factores_rivales(PARRILLA.size(), clampf(Datos.nivel_actual / 40.0, 0.0, 1.0))
	for i in PARRILLA.size():
		var rival := _crear_rival(Datos.AUTOS[Datos.auto].tipo, COLORES[i])   # mismo tipo que el tuyo
		rival.nombre = NOMBRES[i]
		rival.fuerte = factores[i][1]
		rival.habilidad = 1.0 if rival.fuerte else clampf(randf_range(0.2, 0.7) + Datos.nivel_actual * 0.008, 0.0, 0.9)
		rival.velocidad_maxima = tuya * factores[i][0]
		# Cada quien se anima distinto a usar el atajo.
		rival.probabilidad_atajo = 0.45 if rival.fuerte else randf_range(0.08, 0.3)
		if Datos.HORARIOS[Datos.horario].noche:
			Efectos.haces(rival)
		pista.add_child(rival)
		rival.atajo = Datos.pista.atajo
		rival.iniciar(PARRILLA[i])
		rivales.append(rival)
	_crear_letreros()
	if Datos.clima == "nevada" or Datos.PAISAJES[Datos.paisaje].id == "nevado":
		_huellas = Huellas.new(Color(0.95, 0.97, 1.0, 0.4))
		pista.add_child(_huellas)


func _crear_rival(tipo: String, color: Color) -> AnimatableBody3D:
	var rival: AnimatableBody3D = Rival.new()
	rival.trazado = _trazado
	rival.circuito = _circuito
	rival.sync_to_physics = false
	# Sin choque sólido: el jugador nunca se atora detrás de un rival.
	rival.collision_layer = 0
	rival.collision_mask = 0
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = color
	for parte in _auto.get_children():
		if parte is CollisionShape3D:
			rival.add_child(parte.duplicate())
	Modelos.armar(rival, tipo, pintura)
	rival.add_child(Animacion.new())
	return rival


func _physics_process(delta: float) -> void:
	tiempo += delta
	_aviso.text = str(ceili(-tiempo)) if tiempo < 0.0 else ("¡YA!" if tiempo < 1.0 else "")
	if _aviso.text != _numero:
		_numero = _aviso.text
		_aviso.pivot_offset = _aviso.size / 2.0
		_aviso.scale = Vector2(1.8, 1.8)
		create_tween().tween_property(_aviso, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK)
	if tiempo < 0.0:
		return
	if not acabada:
		_auto.set_physics_process(true)

	var actual: float = _trazado.s_de(Vector2(_auto.position.x, _auto.position.z))
	_s_jugador += wrapf(actual - _anterior, -_trazado.largo / 2.0, _trazado.largo / 2.0)
	_anterior = actual

	# R devuelve el auto a la calle donde va, no a la salida.
	var p: Vector2 = _trazado.punto(_s_jugador)
	var d: Vector2 = _trazado.tangente(_s_jugador)
	_auto.reaparicion = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(p.x, 1, p.y))

	var lado := (Vector2(_auto.position.x, _auto.position.z) - p).dot(d.orthogonal())
	var rapidez_jugador := Vector2(_auto.velocity.x, _auto.velocity.z).length()
	var todos := [[_s_jugador, lado, rapidez_jugador]]
	for rival in rivales:
		# En el atajo no estorba a los de la calle.
		todos.append([rival.s, 99.0 if rival.en_atajo else rival.carril, rival.rapidez])

	var meta: float = vueltas * _trazado.largo
	lugar = 1
	for i in rivales.size():
		var rival = rivales[i]
		var otros := todos.duplicate()
		otros.remove_at(i + 1)
		rival.ventaja = rival.s - _s_jugador
		rival.avanzar(delta, otros)
		_rozar(rival, delta)
		if rival.terminado == 0.0 and rival.s >= meta:
			rival.terminado = tiempo
		if rival.terminado > 0.0 or rival.s > _s_jugador:
			lugar += 1

	var vuelta := clampi(int(_s_jugador / _trazado.largo) + 1, 1, vueltas)
	_cartel.text = "%d.°" % lugar
	_detalle.text = "Vuelta %d/%d  ·  Nivel %d" % [vuelta, vueltas, Datos.nivel_actual + 1]

	_tabla.text = tabla()

	if _huellas:
		for auto: Node3D in [_auto] + rivales:
			_huellas.marcar(auto, 0.0, 0.95)

	if not acabada and _s_jugador >= meta:
		_terminar()


# Empujón suave: los dos se separan de lado y el jugador no pierde velocidad.
func _rozar(rival: Node3D, delta: float) -> void:
	# Se compara la posición real, así funciona también dentro del atajo.
	var entre := Vector2(rival.position.x - _auto.position.x, rival.position.z - _auto.position.z)
	var tangente: Vector2 = _trazado.tangente(_s_jugador)
	var adelante := entre.dot(tangente)
	var separacion := entre.dot(tangente.orthogonal())
	if absf(adelante) > 4.2 or absf(separacion) > 2.4 or absf(_auto.position.y - rival.position.y) > 1.0:
		return
	var direccion := 1.0 if separacion >= 0.0 else -1.0
	rival.apartar(direccion, delta)
	var normal := tangente.orthogonal() * -direccion
	_auto.move_and_collide(Vector3(normal.x, 0, normal.y) * 4.0 * delta)


# Posiciones de todos, del primero al último.
func tabla() -> String:
	var corredores := []
	for rival in rivales:
		corredores.append([rival.nombre, rival.s, rival.terminado])
	corredores.append([Datos.nombre if Datos.nombre else "TÚ", _s_jugador, tiempo if acabada else 0.0])
	corredores.sort_custom(func(a, b):
		if (a[2] > 0.0) != (b[2] > 0.0):
			return a[2] > 0.0
		return a[2] < b[2] if a[2] > 0.0 else a[1] > b[1])
	var texto := ""
	for i in corredores.size():
		texto += "%d.  %s\n" % [i + 1, corredores[i][0]]
	return texto.strip_edges()


func _terminar() -> void:
	acabada = true
	var premio: int = Datos.PREMIOS[lugar - 1]
	Datos.monedas += premio
	if lugar <= 3:
		Datos.trofeos[lugar - 1] += 1
	# Para avanzar hay que quedar entre los 3 primeros.
	var copa := ""
	if lugar <= 3 and Datos.nivel_actual == Datos.nivel:
		copa = Datos.avanzar_nivel(lugar)
	Datos.guardar_progreso()
	termino.emit(lugar, premio, copa)


func _crear_letreros() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_cartel = _letrero(capa, 52)
	_cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cartel.position = Vector2(20, 8)
	_detalle = _letrero(capa, 18)
	_detalle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_detalle.position = Vector2(22, 74)
	# La lista va chica y tenue bajo los tiempos, para no tapar la pista.
	_tabla = _letrero(capa, 15)
	_tabla.modulate.a = 0.8
	_tabla.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tabla.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tabla.offset_left = -200
	_tabla.offset_right = -16
	_tabla.offset_top = 140
	_tabla.offset_bottom = 300
	_aviso = _letrero(capa, 110)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _letrero(padre: Node, tamano: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 8)
	padre.add_child(etiqueta)
	return etiqueta
