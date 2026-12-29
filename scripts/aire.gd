extends "res://scripts/modo.gd"

# Modo aéreo (jets y helicópteros): carrera hasta la base enemiga, combate
# con otros cazas y asalto a la base. Arcade: siempre se ve desde atrás.
const VIDA_BASE := 70
const COLOR_RIVAL := [Color(0.8, 0.15, 0.1), Color(0.85, 0.5, 0.05), Color(0.55, 0.1, 0.6), Color(0.1, 0.1, 0.12)]


class Nave extends Node3D:
	var vida := 60.0
	var rumbo := 0.0
	var inclinacion := 0.0    # subir (+) o bajar (-)
	var rapidez := 0.0
	var recarga := 0.0
	var caida := 0.0          # segundos derribado
	var llego := false
	var carril := 0.0
	var fase := 0.0


var heli := false
var jugador: Nave
var rivales: Array[Nave] = []
var vida_base := VIDA_BASE
var derribos := 0
var base := Vector3.ZERO
var tiempo := -2.0
var _balas: Array = []         # [nodo, velocidad, vida, del_jugador]
var _base_nodo: Node3D
var _mira: Label
var _datos_nave := {}
var _nitro := 1.0
var _recarga_torres := 2.0
var _rumbo_antes := 0.0
var _llegaron := 0             # rivales que llegaron antes que tú
var _ya_llegue := false


func _ready() -> void:
	Datos.cargar_progreso()
	heli = Datos.modo_aire == "helicoptero"
	base = Vector3(0, 0, -900 if heli else -1700)
	var horario: Dictionary = Datos.HORARIOS[randi() % Datos.HORARIOS.size()]
	_crear_mundo(horario.cielo, horario.ambiente, 900.0)
	_crear_paisaje()
	_crear_base()

	var i: int = Datos.auto_de[Datos.modo_aire]
	_datos_nave = {"velocidad_maxima": 60.0, "agarre": 1.3, "vida": 100.0, "cadencia": 5.0,
		"gasto_nitro": 0.3, "recarga_nitro": 0.06}
	for p in Datos.AUTOS[i].ajustes:
		_datos_nave[p] = Datos.AUTOS[i].ajustes[p]
	for m in Datos.mejoras_de(i):
		var mejora := Datos.MEJORAS[m]
		if _datos_nave.has(mejora.propiedad):
			# En el aire la maniobra sube menos que el agarre en tierra.
			var extra: float = mejora.extra * (0.1 if mejora.propiedad == "agarre" else 1.0)
			_datos_nave[mejora.propiedad] += extra * Datos.nivel_mejora(i, m)

	jugador = _crear_nave(Datos.AUTOS[i].tipo, Datos.color_de(i))
	jugador.position = Vector3(0, 30, 0)
	jugador.vida = _datos_nave.vida
	for k in 4:
		var rival := _crear_nave(Datos.AUTOS[i].tipo, COLOR_RIVAL[k])
		rival.carril = [-30.0, 30.0, -60.0, 60.0][k]
		rival.position = Vector3(rival.carril * 0.5, 30.0 + k * 3.0, -40.0 - k * 12.0)
		rival.rapidez = _datos_nave.velocidad_maxima * (0.86 - k * 0.03)
		rival.fase = k * 1.7
		rivales.append(rival)

	_crear_interfaz({"tactil_acelerar": "SUBIR", "tactil_frenar": "BAJAR", "tactil_drift": "FUEGO"})
	_mira = _letrero(34)
	_mira.text = "+"
	_avisar("Destruye la base enemiga", 3.0)
	_seguir(100.0)


# ---------- Construcción ----------
func _crear_paisaje() -> void:
	_bloque(self, Vector3(2400, 2, 3400), Vector3(0, -1, -800), Color(0.24, 0.42, 0.24))
	var azar := RandomNumberGenerator.new()
	azar.seed = 31
	var montanas: Array[Transform3D] = []
	var nieve: Array[Transform3D] = []
	var arboles: Array[Transform3D] = []
	var nubes: Array[Transform3D] = []
	for i in 90:
		var x := azar.randf_range(130.0, 700.0) * (1.0 if i % 2 == 0 else -1.0)
		var z := azar.randf_range(-2300.0, 300.0)
		var alto := azar.randf_range(30.0, 120.0)
		montanas.append(Transform3D(Basis().scaled(Vector3(alto * 1.7, alto, alto * 1.7)), Vector3(x, alto / 2.0, z)))
		if alto > 75.0:
			nieve.append(Transform3D(Basis().scaled(Vector3(alto * 0.45, alto * 0.27, alto * 0.45)), Vector3(x, alto * 0.87, z)))
	for i in 700:
		var alto := azar.randf_range(4.0, 9.0)
		arboles.append(Transform3D(Basis().scaled(Vector3(alto * 0.7, alto, alto * 0.7)),
			Vector3(azar.randf_range(-200.0, 200.0), alto / 2.0, azar.randf_range(base.z - 300.0, 200.0))))
	for i in 70:
		var t := Vector3(azar.randf_range(20.0, 50.0), azar.randf_range(5.0, 10.0), azar.randf_range(15.0, 30.0))
		nubes.append(Transform3D(Basis().scaled(t),
			Vector3(azar.randf_range(-400.0, 400.0), azar.randf_range(110.0, 170.0), azar.randf_range(-2300.0, 200.0))))
	_sembrar(cono(7), montanas, Color(0.33, 0.36, 0.34))
	_sembrar(cono(7), nieve, Color(0.94, 0.95, 0.98))
	_sembrar(cono(6), arboles, Color(0.1, 0.32, 0.15))
	_sembrar(BoxMesh.new(), nubes, Color(0.96, 0.97, 1.0))


func _crear_base() -> void:
	_base_nodo = Node3D.new()
	_base_nodo.position = base
	add_child(_base_nodo)
	var gris := Color(0.35, 0.36, 0.4)
	_bloque(_base_nodo, Vector3(90, 4, 90), Vector3(0, 2, 0), gris)
	_bloque(_base_nodo, Vector3(34, 20, 34), Vector3(0, 14, 0), Color(0.28, 0.22, 0.22))
	_bloque(_base_nodo, Vector3(16, 8, 16), Vector3(0, 28, 0), Color(0.5, 0.1, 0.1))
	_bloque(_base_nodo, Vector3(2, 14, 2), Vector3(0, 39, 0), gris)
	_bloque(_base_nodo, Vector3(5, 5, 5), Vector3(0, 48, 0), Color(1.0, 0.2, 0.1), true)
	for x in [-36.0, 36.0]:
		for z in [-36.0, 36.0]:
			_bloque(_base_nodo, Vector3(9, 16, 9), Vector3(x, 12, z), gris)
			_bloque(_base_nodo, Vector3(3, 3, 8), Vector3(x, 22, z), Color(0.1, 0.1, 0.1))


func _crear_nave(tipo: String, color: Color) -> Nave:
	var nave := Nave.new()
	add_child(nave)
	Modelos.armar(nave, tipo, material(color))
	return nave


# ---------- Vuelo ----------
func _physics_process(delta: float) -> void:
	tiempo += delta
	_girar_rotores(delta)
	if tiempo < 0.0 or terminado:
		return
	_volar(delta)
	for rival in rivales:
		_volar_rival(rival, delta)
	_torres(delta)
	_mover_balas(delta)
	_seguir(delta)
	_marcadores()


func _volar(delta: float) -> void:
	var lado := float(_pulsa([KEY_A, KEY_LEFT], "tactil_izquierda")) - float(_pulsa([KEY_D, KEY_RIGHT], "tactil_derecha"))
	var sube := float(_pulsa([KEY_W, KEY_UP], "tactil_acelerar")) - float(_pulsa([KEY_S, KEY_DOWN], "tactil_frenar"))
	var turbo := _pulsa([KEY_SHIFT, KEY_N], "tactil_nitro") and _nitro > 0.0
	# El helicóptero puede frenar hasta quedar quieto.
	var frena := heli and Input.is_physical_key_pressed(KEY_X)

	jugador.rumbo += lado * _datos_nave.agarre * delta
	jugador.inclinacion = move_toward(jugador.inclinacion, sube * 0.5, 1.8 * delta)
	var meta: float = _datos_nave.velocidad_maxima * (1.4 if turbo else 1.0) * (0.0 if frena else 1.0)
	jugador.rapidez = move_toward(jugador.rapidez, meta, 30.0 * delta)
	_nitro = clampf(_nitro + (-_datos_nave.gasto_nitro if turbo else _datos_nave.recarga_nitro) * delta, 0.0, 1.0)
	_avanzar(jugador, delta, lado)

	jugador.recarga -= delta
	if _pulsa([KEY_SPACE, KEY_J], "tactil_drift") and jugador.recarga <= 0.0:
		jugador.recarga = 1.0 / _datos_nave.cadencia
		_disparar(jugador, _apuntar(), true)


func _avanzar(nave: Nave, delta: float, lado: float) -> void:
	var frente := Basis(Vector3.UP, nave.rumbo) * Basis(Vector3.RIGHT, nave.inclinacion) * Vector3.FORWARD
	nave.position += frente * nave.rapidez * delta
	nave.position.x = clampf(nave.position.x, -320.0, 320.0)
	nave.position.y = clampf(nave.position.y, 8.0, 100.0)
	nave.position.z = clampf(nave.position.z, base.z - 350.0, 250.0)
	var banqueo := lado * (0.25 if heli else 0.8)
	var pico := nave.inclinacion - (nave.rapidez * 0.004 if heli else 0.0)
	nave.basis = Basis(Vector3.UP, nave.rumbo) * Basis(Vector3.RIGHT, pico) * Basis(Vector3.BACK, banqueo)


func _volar_rival(rival: Nave, delta: float) -> void:
	if rival.caida > 0.0:
		rival.caida -= delta
		if rival.caida <= 0.0:
			rival.visible = true
			rival.vida = 60.0
			rival.position = jugador.position + Vector3(rival.carril, 8, 130)
		return
	# Van a la base; al llegar la rodean.
	var meta := base + Vector3(rival.carril, 36, 0)
	if rival.llego:
		var a := tiempo * 0.45 + rival.fase
		meta = base + Vector3(cos(a), 0, sin(a)) * 110.0 + Vector3.UP * 40.0
	else:
		meta.x += sin(tiempo * 0.7 + rival.fase) * 25.0
		if rival.position.z - base.z < 130.0:
			rival.llego = true
			if not _ya_llegue:
				_llegaron += 1
	var hacia := meta - rival.position
	var deseado := atan2(-hacia.x, -hacia.z)
	var antes := rival.rumbo
	rival.rumbo = rotate_toward(rival.rumbo, deseado, 0.9 * delta)
	rival.inclinacion = clampf(atan2(hacia.y, Vector2(hacia.x, hacia.z).length()), -0.4, 0.4)
	_avanzar(rival, delta, clampf(wrapf(rival.rumbo - antes, -PI, PI) / delta, -1.0, 1.0))

	# Te disparan cuando te tienen al frente.
	rival.recarga -= delta
	var a_ti := jugador.position - rival.position
	if rival.recarga <= 0.0 and a_ti.length() < 190.0 and (-rival.basis.z).angle_to(a_ti) < 0.45:
		rival.recarga = randf_range(0.9, 1.8)
		var error := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.035
		_disparar(rival, (a_ti.normalized() + error).normalized(), false)


func _torres(delta: float) -> void:
	_recarga_torres -= delta
	var a_ti := jugador.position - (base + Vector3.UP * 30.0)
	if _recarga_torres <= 0.0 and a_ti.length() < 320.0:
		_recarga_torres = 0.45
		# Las torres adelantan el tiro a donde vas.
		var origen := base + Vector3.UP * 30.0
		var futuro := jugador.position - jugador.basis.z * jugador.rapidez * (a_ti.length() / 170.0)
		var error := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.04
		_bala(origen, ((futuro - origen).normalized() + error).normalized() * 170.0, false)


# Ayuda de puntería: si hay un blanco casi al frente, el disparo va hacia él.
func _apuntar() -> Vector3:
	var frente := -jugador.basis.z
	var mejor := frente
	var angulo := 0.22
	var blancos: Array[Vector3] = [base + Vector3.UP * 20.0]
	for rival in rivales:
		if rival.visible:
			blancos.append(rival.position)
	for blanco in blancos:
		var hacia := blanco - jugador.position
		if hacia.length() < 420.0 and frente.angle_to(hacia) < angulo:
			angulo = frente.angle_to(hacia)
			mejor = hacia.normalized()
	return mejor


func _disparar(nave: Nave, direccion: Vector3, mio: bool) -> void:
	_bala(nave.position + direccion * 3.0, direccion * (320.0 if mio else 150.0), mio)


func _bala(donde: Vector3, velocidad: Vector3, mio: bool) -> void:
	var nodo := _bloque(self, Vector3(0.35, 0.35, 3.0), donde,
		Color(1.0, 0.9, 0.3) if mio else Color(1.0, 0.25, 0.2), true)
	nodo.look_at(donde + velocidad)
	_balas.append([nodo, velocidad, 1.8, mio])


func _mover_balas(delta: float) -> void:
	for i in range(_balas.size() - 1, -1, -1):
		var bala: Array = _balas[i]
		var nodo: MeshInstance3D = bala[0]
		var antes := nodo.position
		nodo.position += bala[1] * delta
		bala[2] -= delta
		var choca := false
		if bala[3]:
			for rival in rivales:
				if rival.visible and _toca(antes, nodo.position, rival.position, 4.5):
					choca = true
					rival.vida -= 12.0
					if rival.vida <= 0.0:
						_estallar(rival.position, 8.0)
						rival.visible = false
						rival.caida = 6.0
						derribos += 1
						_avisar("¡Derribado!")
					break
			var d := nodo.position - base
			if not choca and absf(d.x) < 22.0 and absf(d.z) < 22.0 and nodo.position.y < 36.0:
				choca = true
				_danar_base(nodo.position)
		elif _toca(antes, nodo.position, jugador.position, 3.0):
			choca = true
			jugador.vida -= 6.0
			_avisar("¡Te dieron!", 0.4)
			if jugador.vida <= 0.0:
				_estallar(jugador.position, 10.0)
				jugador.visible = false
				_terminar("Misión fallida", "Te derribaron  ·  Derribos: %d" % derribos, derribos * 25)
		if choca or bala[2] <= 0.0 or nodo.position.y < 0.0:
			nodo.queue_free()
			_balas.remove_at(i)


# ¿El tramo recorrido por la bala pasa cerca del punto?
func _toca(a: Vector3, b: Vector3, punto: Vector3, radio: float) -> bool:
	return Geometry3D.get_closest_point_to_segment(punto, a, b).distance_to(punto) < radio


func _danar_base(donde: Vector3) -> void:
	if vida_base <= 0:
		return
	vida_base -= 1
	_estallar(donde, 3.0)
	if vida_base == 0:
		for i in 6:
			_estallar(base + Vector3(randf_range(-30, 30), randf_range(10, 35), randf_range(-30, 30)), 18.0)
		_base_nodo.scale.y = 0.35
		var lugar := _llegaron + 1
		var premio := 200 + derribos * 40 + (150 if lugar == 1 else 0)
		_terminar("¡Base destruida!", "Llegaste %d.°  ·  Derribos: %d  ·  %d s" % [lugar, derribos, int(tiempo)], premio)


func _estallar(donde: Vector3, tamano: float) -> void:
	var bola := _bloque(self, Vector3.ONE, donde, Color(1.0, 0.55, 0.1), true)
	bola.rotation = Vector3(randf(), randf(), randf()) * TAU
	var t := bola.create_tween()
	t.tween_property(bola, "scale", Vector3.ONE * tamano, 0.25)
	t.tween_property(bola, "scale", Vector3.ONE * 0.1, 0.25)
	t.tween_callback(bola.queue_free)


func _girar_rotores(delta: float) -> void:
	if not heli:
		return
	for nave: Nave in [jugador] + rivales:
		var rotor := nave.get_node_or_null("Modelo/Chasis/Rotor")
		if rotor:
			rotor.rotate_y(22.0 * delta)


func _seguir(delta: float) -> void:
	var atras := Basis(Vector3.UP, jugador.rumbo) * Vector3.BACK
	var meta := jugador.position + atras * 15.0 + Vector3.UP * 5.0
	camara.position = camara.position.lerp(meta, 1.0 - exp(-7.0 * delta))
	camara.look_at(jugador.position - atras * 14.0 + Vector3.UP * (jugador.inclinacion * 10.0))


func _marcadores() -> void:
	var hacia := base - jugador.position
	var distancia := Vector2(hacia.x, hacia.z).length()
	if distancia < 130.0 and not _ya_llegue:
		_ya_llegue = true
	var desvio := wrapf(atan2(-hacia.x, -hacia.z) - jugador.rumbo, -PI, PI)
	var flecha := "▲" if absf(desvio) < 0.3 else ("◄" if desvio > 0.0 else "►")
	_info.text = "Vida: %d\nNitro: %d%%\nBase %s  %d m\nBase enemiga: %d%%\nDerribos: %d%s" % [
		maxi(0, int(jugador.vida)), int(_nitro * 100.0), flecha, int(distancia),
		ceili(vida_base * 100.0 / VIDA_BASE), derribos, "\nX: frenar" if heli else ""]
	# La mira queda donde apunta la nave.
	var punto := jugador.position - jugador.basis.z * 80.0
	_mira.visible = not camara.is_position_behind(punto)
	_mira.position = camara.unproject_position(punto) - _mira.size / 2.0
