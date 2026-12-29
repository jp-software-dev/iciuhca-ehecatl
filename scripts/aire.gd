extends "res://scripts/modo.gd"

# Modo aéreo (jets y helicópteros): tu escuadrón de cinco avanza hasta la base
# enemiga destruyendo cazas y artillería. Metralleta o misiles.
const Sonido := preload("res://scripts/sonido_aire.gd")
const Efectos := preload("res://scripts/efectos.gd")
const Mira := preload("res://scripts/mira.gd")
const VIDA_BASE := 1200     # en dificultad normal
# Daño de tus armas y de las de tu escuadrón.
const DANO_BALA := 12.0
const DANO_MISIL := 90.0
const DANO_ALIADO := 5.0
const VIDA_ALIADO := 70.0
const NUCLEO := Vector3(0, 48, 0)   # punto débil: la esfera roja de la antena
const COLOR_ALIADO := [Color(0.1, 0.45, 0.95), Color(0.1, 0.7, 0.75), Color(0.2, 0.65, 0.3), Color(0.85, 0.85, 0.9)]
const COLOR_ENEMIGO := Color(0.75, 0.1, 0.08)
const FORMACION: Array[Vector3] = [Vector3(-11, 0, -9), Vector3(11, 0, -9), Vector3(-22, 2, -18), Vector3(22, 2, -18)]


class Nave extends Node3D:
	var vida := 60.0
	var vida_maxima := 60.0
	var rumbo := 0.0
	var inclinacion := 0.0    # subir (+) o bajar (-)
	var rapidez := 0.0
	var recarga := 0.0
	var caida := 0.0          # segundos fuera (aliado derribado)
	var fase := 0.0
	var terrestre := false
	var cae_en := 0.0        # compañero: segundo en que lo derriban (0 = aguanta)
	var cayendo := 0.0       # lo que le falta de caída


var heli := false
var jugador: Nave
var aliados: Array[Nave] = []
var enemigos: Array[Nave] = []
var vida_base := VIDA_BASE
var vida_maxima := VIDA_BASE
var _dificultad := "Normal"
var _fuerza := 1.0
var _lado_canon := 1.0
var derribos := 0              # los tuyos
var derribos_equipo := 0
var misiles := 8
var _sonido: Node
var _cuadro: Control
var _blanco: Object = null    # nave o base que sigue el cuadro de puntería
var _fijado := 0.0            # 0 a 1
var _nucleo_nodo: MeshInstance3D
var _agotado := false
var _lugar := "montana"
var _vapor: MeshInstance3D
var _noche := false
var _salpica: CPUParticles3D
var _cintas: Array[CPUParticles3D] = []
var _rombos: Array[MeshInstance3D] = []
var _lineas: Control
var con_misiles := false
var base := Vector3.ZERO
var tiempo := -3.0
var _balas: Array = []         # [nodo, velocidad, vida, aliada, daño, blanco, mia]
var _base_nodo: Node3D
var _mira: Label
var _datos_nave := {}
var _tipo := "jet"
var _nitro := 1.0
var _recarga_torres := 2.0
var _recarga_misil := 6.0
var _siguiente_oleada := -150.0
var _cambio_antes := false


func _ready() -> void:
	Datos.cargar_progreso()
	heli = Datos.modo_aire == "helicoptero"
	base = Vector3(0, 0, -1600 if heli else -2800)
	_lugar = Datos.lugar_nuevo(LUGARES.keys())
	_sortear_dificultad()
	var hora := randi() % Datos.HORARIOS.size()
	_noche = Datos.HORARIOS[hora].noche
	_crear_mundo(hora, Datos.clima_para(_lugar), 1600.0, 0.3)
	_crear_paisaje()
	_crear_base()
	_crear_artilleria()

	var i: int = Datos.auto_de[Datos.modo_aire]
	_tipo = Datos.AUTOS[i].tipo
	_datos_nave = {"velocidad_maxima": 60.0, "agarre": 1.3, "vida": 100.0, "cadencia": 5.0,
		"gasto_nitro": 0.3, "recarga_nitro": 0.06, "misiles": 8.0, "recarga_misil": 6.0}
	for p in Datos.AUTOS[i].ajustes:
		_datos_nave[p] = Datos.AUTOS[i].ajustes[p]
	for m in Datos.mejoras_de(i):
		var mejora := Datos.MEJORAS[m]
		if _datos_nave.has(mejora.propiedad):
			_datos_nave[mejora.propiedad] += mejora.extra * Datos.nivel_mejora(i, m)
	misiles = int(_datos_nave.misiles)
	_sonido = Sonido.new(heli)
	add_child(_sonido)

	jugador = _crear_nave(_tipo, Datos.color_de(i), Datos.variante(i))
	jugador.position = Vector3(0, 30, 0)
	jugador.vida = _datos_nave.vida
	for k in FORMACION.size():
		var aliado := _crear_nave(_tipo, COLOR_ALIADO[k])
		aliado.position = jugador.position + FORMACION[k]
		aliado.vida = VIDA_ALIADO
		aliado.fase = k * 1.7
		aliados.append(aliado)
	_sortear_bajas()

	_crear_interfaz({"tactil_acelerar": "SUBIR", "tactil_frenar": "BAJAR", "tactil_drift": "FUEGO",
		"tactil_reiniciar": "ARMA"})
	_crear_efectos()
	_lineas = Efectos.velocidad(self)
	_cuadro = Mira.new()
	_capa.add_child(_cuadro)
	_mira = _letrero(34)
	_mira.text = "+"
	_avisar("NIVEL %d\n%s" % [_nivel() + 1, _dificultad], 3.0)
	_marcadores()
	_seguir(100.0)


# ---------- Construcción ----------
# [suelo, textura, monte, nieve arriba, árboles]
const Terreno := preload("res://scripts/terreno.gd")
const LUGARES := {
	"montana": [Color(0.24, 0.42, 0.24), "pasto", Color(0.27, 0.4, 0.24), true, 1100],
	"oaxaca": [Color(0.8, 0.68, 0.45), "arena", Color(0.2, 0.45, 0.22), false, 600],
	"sonora": [Color(0.76, 0.55, 0.32), "arena", Color(0.68, 0.36, 0.22), false, 150],
	"nevado": [Color(0.86, 0.9, 0.97), "nieve", Color(0.45, 0.5, 0.6), true, 700],
	"ciudad": [Color(0.3, 0.31, 0.33), "asfalto", Color(0.3, 0.38, 0.32), false, 0],
	"selva": [Color(0.13, 0.33, 0.14), "pasto", Color(0.1, 0.36, 0.16), false, 2200],
	"canon": [Color(0.66, 0.36, 0.2), "tierra", Color(0.72, 0.32, 0.18), false, 60],
	"volcan": [Color(0.15, 0.12, 0.12), "roca", Color(0.22, 0.16, 0.16), false, 0],
	"islas": [Color(0.8, 0.7, 0.5), "arena", Color(0.18, 0.44, 0.22), false, 0],
}


# Casi siempre regresan todos: a veces cae uno y muy rara vez dos.
func _sortear_bajas() -> void:
	var suerte := randf()
	var cuantos := 2 if suerte < 0.08 else (1 if suerte < 0.3 else 0)
	var orden := aliados.duplicate()
	orden.shuffle()
	for k in cuantos:
		orden[k].cae_en = randf_range(12.0, 35.0)


# Cae girando y echando humo hasta que explota.
func _derribar(aliado: Nave) -> void:
	aliado.vida = 0.0
	aliado.cayendo = 2.2
	_estallar(aliado.position, 8.0)
	_sonido.tocar("explosion")
	_avisar("¡Derribaron a un compañero!", 1.8)
	var humo := Efectos.nube(Color(0.12, 0.11, 0.1, 0.55), 0.8, 90, 1.4, 2.0, Vector3(0, 2, 0))
	aliado.add_child(humo)
	humo.emitting = true


func _caer(aliado: Nave, delta: float) -> void:
	aliado.cayendo -= delta
	aliado.position += (Vector3(0, -14.0 * (2.4 - aliado.cayendo), 0) - jugador.basis.z * jugador.rapidez * 0.75) * delta
	aliado.rotate_object_local(Vector3.BACK, 4.0 * delta)
	aliado.rotate_object_local(Vector3.RIGHT, -0.7 * delta)
	if aliado.cayendo <= 0.0 or aliado.position.y < 3.0:
		aliado.cayendo = 0.0
		_estallar(aliado.position, 14.0)
		_sonido.tocar("explosion")
		aliado.visible = false


# Cada misión sale con su dificultad; además sube con las que ya ganaste.
func _nivel() -> int:
	return Datos.nivel_heli if heli else Datos.nivel_aire


func _sortear_dificultad() -> void:
	var suerte := randf()
	var elegida: Array = ["Fácil", 0.7]
	if suerte > 0.92:
		elegida = ["Extrema", 1.65]
	elif suerte > 0.75:
		elegida = ["Difícil", 1.3]
	elif suerte > 0.25:
		elegida = ["Normal", 1.0]
	_dificultad = elegida[0]
	_fuerza = elegida[1] * (1.0 + mini(_nivel(), 30) * 0.035
		+ Datos.mejoras_totales(Datos.auto_de[Datos.modo_aire]) * 0.008)
	vida_maxima = roundi(VIDA_BASE * (0.6 + 0.4 * _fuerza))
	vida_base = vida_maxima


func _crear_paisaje() -> void:
	var datos: Array = LUGARES[_lugar]
	var largo := -base.z + 3400.0
	var piso := _bloque(self, Vector3(2600, 2, largo), Vector3(0, -1, base.z / 2.0 - 300.0), datos[0])
	piso.material_override = Materiales.suelo(datos[1], datos[0])
	if _lugar == "islas":
		add_child(Materiales.agua(2600.0, largo, Vector3(0.0, 0.7, base.z / 2.0 - 300.0)))
	var mar := _lugar == "oaxaca"
	if mar:
		add_child(Materiales.agua(1000.0, largo, Vector3(-640.0, 0.7, base.z / 2.0 - 300.0)))
	var azar := RandomNumberGenerator.new()
	azar.randomize()
	# Relieve hasta el horizonte; el valle del recorrido queda plano.
	add_child(Terreno.crear(base.z / 2.0, Vector2(500.0, base.z - 450.0), 230.0,
		90.0 if _lugar in ["ciudad", "sonora", "islas"] else 230.0, datos[0], datos[2], datos[3], mar))
	var arboles: Array[Transform3D] = []
	for i in int(datos[4]):
		var alto := azar.randf_range(4.0, 9.0)
		arboles.append(Transform3D(Basis().scaled(Vector3(alto * 0.7, alto, alto * 0.7)),
			Vector3(azar.randf_range(-130.0 if mar else -220.0, 220.0), alto / 2.0, azar.randf_range(base.z - 300.0, 200.0))))
	if _lugar in ["selva", "oaxaca", "islas"]:
		_plantar(Vegetacion.palmera(Color(0.14, 0.45, 0.18)), arboles)
	else:
		_plantar(Vegetacion.pino(Color(0.12, 0.34, 0.17), _lugar == "nevado"), arboles)
	if _lugar == "ciudad":
		_crear_manzanas(azar)
	elif _lugar == "canon":
		# Mesetas cerca del recorrido: se vuela entre paredes.
		var mesas: Array[Transform3D] = []
		for i in 70:
			var alto := azar.randf_range(25.0, 70.0)
			mesas.append(Transform3D(Basis().scaled(Vector3(alto * 1.3, alto, alto * 1.3)),
				Vector3(azar.randf_range(100.0, 220.0) * (1.0 if i % 2 == 0 else -1.0), alto / 2.0 - 4.0, azar.randf_range(base.z - 300.0, 100.0))))
		_montes(Materiales.montana(1, datos[2], false), mesas)
	elif _lugar == "volcan":
		var lava: Array[Transform3D] = []
		for i in 140:
			var r := azar.randf_range(8.0, 28.0)
			lava.append(Transform3D(Basis().scaled(Vector3(r, 0.4, r)),
				Vector3(azar.randf_range(-250.0, 250.0), 0.1, azar.randf_range(base.z - 300.0, 100.0))))
		_sembrar(cono(10, 0.8), lava, Color(1.0, 0.4, 0.04))
		(get_child(get_child_count() - 1) as MultiMeshInstance3D).material_override = material(Color(1.0, 0.45, 0.05), true)
	elif _lugar == "islas":
		var islas: Array[Transform3D] = []
		var palmas: Array[Transform3D] = []
		for i in 90:
			var r := azar.randf_range(20.0, 70.0)
			var p := Vector3(azar.randf_range(-280.0, 280.0), 0.8, azar.randf_range(base.z - 300.0, 150.0))
			islas.append(Transform3D(Basis().scaled(Vector3(r, 1.6, r)), p))
			for k in 6:
				var alto := azar.randf_range(4.0, 8.0)
				palmas.append(Transform3D(Basis().scaled(Vector3(alto * 0.8, alto, alto * 0.8)),
					p + Vector3(azar.randf_range(-r, r) * 0.25, alto / 2.0, azar.randf_range(-r, r) * 0.25)))
		_sembrar(cono(14, 0.6), islas, datos[0])
		_plantar(Vegetacion.palmera(Color(0.18, 0.48, 0.2)), palmas)


func _montes(malla: Mesh, lugares: Array[Transform3D]) -> void:
	var varias := MultiMesh.new()
	varias.transform_format = MultiMesh.TRANSFORM_3D
	varias.mesh = malla
	varias.instance_count = lugares.size()
	for i in lugares.size():
		varias.set_instance_transform(i, lugares[i])
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = varias
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)


# Edificios con un cuarto detrás de cada ventana.
func _crear_manzanas(azar: RandomNumberGenerator) -> void:
	var tonos: Array[Color] = [Color(0.6, 0.62, 0.68), Color(0.72, 0.55, 0.42), Color(0.45, 0.52, 0.62)]
	var bloques: Array = [[], [], []]
	var z := 100.0
	while z > base.z + 120.0:
		for x in range(-200, 201, 45):
			if azar.randf() < 0.35:
				continue
			# En medio son bajos para no tapar el vuelo.
			var alto := azar.randf_range(5.0, 14.0) if absi(x) < 60 else azar.randf_range(12.0, 46.0)
			var p := Vector3(x + azar.randf_range(-6, 6), alto / 2.0, z + azar.randf_range(-8, 8))
			bloques[azar.randi() % 3].append(Transform3D(Basis().scaled(Vector3(18, alto, 18)), p))
		z -= 55.0
	var fachada := Materiales.fachada(_noche)
	for k in 3:
		var varias := MultiMesh.new()
		varias.transform_format = MultiMesh.TRANSFORM_3D
		varias.use_colors = true
		varias.mesh = BoxMesh.new()
		varias.instance_count = bloques[k].size()
		for i in bloques[k].size():
			varias.set_instance_transform(i, bloques[k][i])
			varias.set_instance_color(i, tonos[k])
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = varias
		nodo.material_override = fachada
		add_child(nodo)


# Estelas, fuego del turbo y el polvo o agua que se levanta al volar bajo.
func _crear_efectos() -> void:
	var color: Color = LUGARES[_lugar][0].lightened(0.3)
	if _lugar == "oaxaca":
		color = Color(0.85, 0.94, 1.0)
	_salpica = Efectos.nube(Color(color, 0.45), 0.6, 70, 1.0, 9.0, Vector3(0, -5, 0))
	_salpica.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_salpica.emission_sphere_radius = 4.0
	_salpica.spread = 85.0
	if heli:   # el rotor lanza un anillo de agua o arena
		_salpica.amount = 220
		_salpica.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_salpica.emission_ring_axis = Vector3.UP
		_salpica.emission_ring_radius = 5.0
		_salpica.emission_ring_inner_radius = 2.5
		_salpica.emission_ring_height = 0.4
		_salpica.radial_accel_min = 8.0
		_salpica.radial_accel_max = 16.0
	add_child(_salpica)
	if heli:
		return
	for lado in [-2.5, 2.5]:
		var cinta := Efectos.nube(Color(1, 1, 1, 0.25), 0.11, 140, 0.45, 0.0)
		cinta.position = Vector3(lado, 0.0, 0.9)
		jugador.add_child(cinta)
		_cintas.append(cinta)
	# Diamantes de choque: rombos de fuego detrás de la tobera.
	var fuego := Efectos.nube(Color.WHITE, 0.1, 1, 1.0, 0.0).mesh.material.duplicate() as StandardMaterial3D
	fuego.albedo_color = Color(0.55, 0.75, 1.0)
	fuego.emission_enabled = true
	fuego.emission = Color(0.4, 0.65, 1.0)
	fuego.emission_energy_multiplier = 3.0
	for k in 4:
		var rombo := MeshInstance3D.new()
		var forma := SphereMesh.new()
		forma.radius = 0.28 - k * 0.05
		forma.height = 0.8 - k * 0.1
		forma.radial_segments = 4
		forma.rings = 1
		rombo.mesh = forma
		rombo.material_override = fuego
		rombo.position = Vector3(0, 0, 2.9 + k * 0.7)
		rombo.rotation.x = PI / 2.0
		rombo.visible = false
		jugador.add_child(rombo)
		_rombos.append(rombo)
	# Cono de vapor al acercarse a la velocidad máxima con turbo.
	var vapor := fuego.duplicate() as StandardMaterial3D
	vapor.albedo_color = Color(1, 1, 1, 0.055)
	vapor.emission_enabled = false
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vapor.cull_mode = BaseMaterial3D.CULL_DISABLED
	var campana := CylinderMesh.new()
	campana.top_radius = 0.5
	campana.bottom_radius = 1.9
	campana.height = 2.2
	campana.cap_top = false
	campana.cap_bottom = false
	_vapor = MeshInstance3D.new()
	_vapor.mesh = campana
	_vapor.material_override = vapor
	_vapor.rotation.x = -PI / 2.0
	_vapor.position.z = 0.6
	_vapor.visible = false
	jugador.add_child(_vapor)


func _efectos(delta: float, turbo: bool) -> void:
	_salpica.position = Vector3(jugador.position.x, 0.6, jugador.position.z)
	_salpica.emitting = jugador.position.y < 22.0
	for cinta in _cintas:
		cinta.emitting = turbo or absf(jugador.inclinacion) > 0.15
	for rombo in _rombos:
		rombo.visible = turbo
		rombo.scale = Vector3.ONE * randf_range(0.85, 1.15)
	if _vapor:
		_vapor.visible = turbo and jugador.rapidez > _datos_nave.velocidad_maxima * 1.25
		_vapor.scale = Vector3.ONE * randf_range(0.92, 1.08)
	_lineas.fuerza = move_toward(_lineas.fuerza, 1.0 if turbo else 0.0, delta * 4.0)


func _crear_base() -> void:
	_base_nodo = Node3D.new()
	_base_nodo.position = base
	add_child(_base_nodo)
	var gris := Color(0.35, 0.36, 0.4)
	_bloque(_base_nodo, Vector3(90, 4, 90), Vector3(0, 2, 0), gris)
	_bloque(_base_nodo, Vector3(34, 20, 34), Vector3(0, 14, 0), Color(0.28, 0.22, 0.22))
	_bloque(_base_nodo, Vector3(16, 8, 16), Vector3(0, 28, 0), Color(0.5, 0.1, 0.1))
	_bloque(_base_nodo, Vector3(2, 14, 2), Vector3(0, 39, 0), gris)
	_nucleo_nodo = _bloque(_base_nodo, Vector3(9, 9, 9), NUCLEO, Color(1.0, 0.2, 0.1), true)
	for x in [-36.0, 36.0]:
		for z in [-36.0, 36.0]:
			_bloque(_base_nodo, Vector3(9, 16, 9), Vector3(x, 12, z), gris)
			_bloque(_base_nodo, Vector3(3, 3, 8), Vector3(x, 22, z), Color(0.1, 0.1, 0.1))


# Tanques y cañones repartidos por el camino.
func _crear_artilleria() -> void:
	var z := -220.0
	var lado := 1.0
	while z > base.z + 150.0:
		var tanque := Nave.new()
		tanque.terrestre = true
		tanque.vida = 50.0 + 20.0 * _fuerza
		tanque.recarga = randf_range(1.0, 3.0)
		tanque.position = Vector3(lado * randf_range(15.0, 70.0), 2.0, z + randf_range(-40.0, 40.0))
		add_child(tanque)
		_bloque(tanque, Vector3(7, 3, 9), Vector3.ZERO, Color(0.35, 0.3, 0.18))
		_bloque(tanque, Vector3(4, 2.4, 4), Vector3(0, 2.6, 0), COLOR_ENEMIGO)
		_bloque(tanque, Vector3(0.8, 0.8, 6), Vector3(0, 3.4, 3.5), Color(0.1, 0.1, 0.1))
		tanque.vida_maxima = tanque.vida
		enemigos.append(tanque)
		z -= 110.0
		lado = -lado


func _crear_nave(tipo: String, color: Color, variante := 0) -> Nave:
	var nave := Nave.new()
	add_child(nave)
	Modelos.armar(nave, tipo, material(color), variante)
	if _noche:
		var ancho := 1.3 if heli else 2.7
		_bloque(nave, Vector3.ONE * 0.22, Vector3(-ancho, -0.1 if not heli else -0.35, 1.0), Color(1.0, 0.15, 0.1), true)
		_bloque(nave, Vector3.ONE * 0.22, Vector3(ancho, -0.1 if not heli else -0.35, 1.0), Color(0.15, 1.0, 0.3), true)
	return nave


func _oleada() -> void:
	var cazas := enemigos.filter(func(e: Nave): return not e.terrestre).size()
	for k in mini(roundi(1.6 + 1.4 * _fuerza), 9 - cazas):
		var caza := _crear_nave(_tipo, COLOR_ENEMIGO)
		caza.position = Vector3(randf_range(-90.0, 90.0), randf_range(20.0, 55.0), jugador.position.z - 330.0 - k * 30.0)
		caza.rumbo = PI
		caza.vida = (30.0 + 15.0 * _fuerza) * (1.6 if heli else 1.0)
		caza.rapidez = _datos_nave.velocidad_maxima * 0.45
		caza.recarga = randf_range(0.5, 2.0)
		caza.vida_maxima = caza.vida
		enemigos.append(caza)
	if cazas < 8:
		_avisar("¡Enemigos al frente!", 1.2)


# ---------- Vuelo ----------
func _physics_process(delta: float) -> void:
	tiempo += delta
	_girar_rotores(delta)
	if tiempo < 0.0 or terminado:
		return
	_apuntado(delta)
	_volar(delta)
	_nucleo_nodo.scale = Vector3.ONE * (1.0 + 0.15 * sin(tiempo * 6.0))
	if jugador.position.z < _siguiente_oleada and jugador.position.z > base.z + 350.0:
		_siguiente_oleada -= 260.0 if heli else 360.0
		_oleada()
	for aliado in aliados:
		_volar_aliado(aliado, delta)
	for enemigo in enemigos:
		_atacar(enemigo, delta)
	_torres(delta)
	_mover_balas(delta)
	_seguir(delta)
	_marcadores()


func _volar(delta: float) -> void:
	var lado := float(_pulsa([KEY_A, KEY_LEFT], "tactil_izquierda")) - float(_pulsa([KEY_D, KEY_RIGHT], "tactil_derecha"))
	var sube := float(_pulsa([KEY_W, KEY_UP], "tactil_acelerar")) - float(_pulsa([KEY_S, KEY_DOWN], "tactil_frenar"))
	if _nitro <= 0.0:
		_agotado = true
	var pide := _pulsa([KEY_SHIFT, KEY_N], "tactil_nitro")
	if _nitro >= 0.3 and not pide:
		_agotado = false
	var turbo := pide and not _agotado
	# El helicóptero puede frenar hasta quedar quieto.
	var frena := heli and Input.is_physical_key_pressed(KEY_X)

	jugador.rumbo += lado * _datos_nave.agarre * delta
	jugador.inclinacion = move_toward(jugador.inclinacion, sube * 0.5, 1.8 * delta)
	var meta: float = _datos_nave.velocidad_maxima * (1.4 if turbo else 1.0) * (0.0 if frena else 1.0)
	jugador.rapidez = move_toward(jugador.rapidez, meta, 30.0 * delta)
	_nitro = clampf(_nitro + (-_datos_nave.gasto_nitro if turbo else _datos_nave.recarga_nitro * 0.35) * delta, 0.0, 1.0)
	_avanzar(jugador, delta, lado)

	var cambia := _pulsa([KEY_Q, KEY_E], "tactil_reiniciar")
	if cambia and not _cambio_antes:
		con_misiles = not con_misiles
		_avisar("MISILES" if con_misiles else "METRALLETA", 0.8)
	_cambio_antes = cambia

	_efectos(delta, turbo)
	_sonido.motor(jugador.rapidez / _datos_nave.velocidad_maxima)
	if misiles < int(_datos_nave.misiles):
		_recarga_misil -= delta
		if _recarga_misil <= 0.0:
			_recarga_misil = _datos_nave.recarga_misil
			misiles += 1

	jugador.recarga -= delta
	var dispara := _pulsa([KEY_SPACE, KEY_J], "tactil_drift") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if dispara and jugador.recarga <= 0.0:
		if con_misiles:
			if misiles > 0:
				misiles -= 1
				jugador.recarga = 0.7
				var blanco: Object = _blanco if _blanco != null else _buscar(jugador, 450.0, 0.5)
				_bala(jugador.position - jugador.basis.z * 4.0, -jugador.basis.z * 150.0, true, DANO_MISIL, blanco, true, true)
				_sonido.tocar("misil")
		else:
			jugador.recarga = 1.0 / _datos_nave.cadencia
			# Con el blanco fijado las balas lo siguen un poco.
			_lado_canon = -_lado_canon
			var boca := jugador.position + jugador.basis * Vector3(1.6 * _lado_canon, -0.2, -2.5)
			var fijo := _fijado >= 1.0
			# Fijado: salen abiertas y se cierran sobre el blanco.
			var sale := -jugador.basis.z
			var cerca := _buscar(jugador, 320.0, 0.16)
			if cerca and not fijo:
				sale = (cerca.position - boca).normalized()
			if fijo:
				sale = (_apuntar() + jugador.basis.x * 0.12 * _lado_canon).normalized()
			_bala(boca, sale * 360.0, true, DANO_BALA, _blanco if fijo else cerca, true)
			_estallar(boca, 0.7)
			_sonido.tocar("disparo")


func _avanzar(nave: Nave, delta: float, lado: float) -> void:
	var frente := Basis(Vector3.UP, nave.rumbo) * Basis(Vector3.RIGHT, nave.inclinacion) * Vector3.FORWARD
	nave.position += frente * nave.rapidez * delta
	nave.position.x = clampf(nave.position.x, -320.0, 320.0)
	nave.position.y = clampf(nave.position.y, 10.0, 100.0)
	nave.position.z = clampf(nave.position.z, base.z - 350.0, 250.0)
	var banqueo := lado * (0.25 if heli else 0.8)
	var pico := nave.inclinacion - (nave.rapidez * 0.004 if heli else 0.0)
	nave.basis = Basis(Vector3.UP, nave.rumbo) * Basis(Vector3.RIGHT, pico) * Basis(Vector3.BACK, banqueo)


# Los compañeros vuelan en formación contigo y disparan a lo que tengan cerca.
func _volar_aliado(aliado: Nave, delta: float) -> void:
	var lugar := jugador.position + Basis(Vector3.UP, jugador.rumbo) * FORMACION[aliados.find(aliado)]
	if not aliado.visible:
		return
	if aliado.vida <= 0.0:
		_caer(aliado, delta)
		return
	if aliado.cae_en > 0.0 and tiempo >= aliado.cae_en:
		_derribar(aliado)
		return
	aliado.position = aliado.position.lerp(lugar + Vector3.UP * sin(tiempo * 1.4 + aliado.fase), 1.0 - exp(-2.0 * delta))
	aliado.basis = jugador.basis
	aliado.recarga -= delta
	if aliado.recarga <= 0.0:
		var blanco := _buscar(aliado, 220.0, 0.8)
		if blanco:
			aliado.recarga = randf_range(0.6, 1.1)
			_bala(aliado.position, (blanco.position - aliado.position).normalized() * 260.0, true, DANO_ALIADO, null, false)


func _atacar(enemigo: Nave, delta: float) -> void:
	var a_ti := jugador.position - enemigo.position
	var distancia := a_ti.length()
	enemigo.recarga -= delta
	if not enemigo.terrestre:
		# Te persiguen; de cerca pasan de largo y regresan.
		var antes := enemigo.rumbo
		if distancia > 70.0:
			enemigo.rumbo = rotate_toward(enemigo.rumbo, atan2(-a_ti.x, -a_ti.z), 0.7 * delta)
			enemigo.inclinacion = clampf(atan2(a_ti.y, Vector2(a_ti.x, a_ti.z).length()), -0.35, 0.35)
		_avanzar(enemigo, delta, clampf(wrapf(enemigo.rumbo - antes, -PI, PI) / delta, -1.0, 1.0))
	if enemigo.recarga > 0.0 or distancia > (210.0 if enemigo.terrestre else 180.0):
		return
	if not enemigo.terrestre and (-enemigo.basis.z).angle_to(a_ti) > 0.45:
		return
	enemigo.recarga = randf_range(1.0, 2.2)
	enemigo.recarga /= _fuerza * (1.8 if heli else 1.0)
	# Casi la mitad de las veces van por tus compañeros.
	var victima: Nave = jugador
	var vivos := aliados.filter(func(n: Nave): return n.visible and n.vida > 0.0)
	if vivos and randf() < (0.7 if heli else 0.55):
		victima = vivos.pick_random()
	var origen := enemigo.position + Vector3.UP * (4.0 if enemigo.terrestre else 0.0)
	var error := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (0.045 / _fuerza)
	var punto := victima.position
	if victima != jugador:
		# Calculan dónde estará: la formación avanza contigo.
		# Hacia donde avanzan (el morro del helicóptero apunta más abajo).
		var marcha := Basis(Vector3.UP, jugador.rumbo) * Basis(Vector3.RIGHT, jugador.inclinacion) * Vector3.FORWARD * jugador.rapidez
		punto += marcha * _alcance(punto - origen, marcha, 150.0)
		error *= 0.35
	_bala(origen, ((punto - origen).normalized() + error).normalized() * 150.0, false, 3.0 * _fuerza)


# Segundos que tarda una bala en alcanzar a algo que se mueve.
func _alcance(d: Vector3, v: Vector3, bala: float) -> float:
	var a := v.length_squared() - bala * bala
	var b := 2.0 * d.dot(v)
	var c := d.length_squared()
	var raiz := sqrt(maxf(b * b - 4.0 * a * c, 0.0))
	return maxf((-b - raiz) / (2.0 * a), 0.0)


func _torres(delta: float) -> void:
	_recarga_torres -= delta
	var a_ti := jugador.position - (base + Vector3.UP * 30.0)
	if vida_base > 0 and _recarga_torres <= 0.0 and a_ti.length() < 320.0:
		_recarga_torres = 0.45
		# Las torres adelantan el tiro a donde vas.
		var origen := base + Vector3.UP * 30.0
		var futuro := jugador.position - jugador.basis.z * jugador.rapidez * (a_ti.length() / 170.0)
		var error := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.04
		_bala(origen, ((futuro - origen).normalized() + error).normalized() * 170.0, false, 4.0 * _fuerza)


# El enemigo más centrado delante de la nave.
func _buscar(nave: Nave, alcance: float, angulo: float) -> Nave:
	var frente := -nave.basis.z
	var mejor: Nave = null
	for enemigo in enemigos:
		var hacia := enemigo.position - nave.position
		if hacia.length() < alcance and frente.angle_to(hacia) < angulo:
			angulo = frente.angle_to(hacia)
			mejor = enemigo
	return mejor


# Dónde está el blanco: una nave o la base (su punto débil).
func _donde(blanco: Object) -> Vector3:
	return base + NUCLEO if blanco == _base_nodo else blanco.position


func _sirve(blanco: Object) -> bool:
	if not is_instance_valid(blanco) or (blanco == _base_nodo and vida_base <= 0) or (blanco != _base_nodo and not blanco in enemigos):
		return false
	var hacia := _donde(blanco) - jugador.position
	return hacia.length() < 450.0 and (-jugador.basis.z).angle_to(hacia) < 0.6


# El cuadro elige lo más centrado, se cierra sobre él y lo fija.
func _apuntado(delta: float) -> void:
	if not _sirve(_blanco):
		_blanco = _buscar(jugador, 450.0, 0.5)
		if _blanco == null and _sirve(_base_nodo):
			_blanco = _base_nodo
		_fijado = 0.0
	if _blanco != null:
		var antes := _fijado
		_fijado = minf(_fijado + delta * 3.5, 1.0)
		if antes < 1.0 and _fijado >= 1.0:
			_sonido.tocar("mira")


# Con el blanco fijado el disparo se adelanta hacia donde va.
func _apuntar() -> Vector3:
	if _blanco == null or _fijado < 1.0:
		return -jugador.basis.z
	var punto := _donde(_blanco)
	if _blanco != _base_nodo and not _blanco.terrestre:
		var vuelo := punto.distance_to(jugador.position) / 360.0
		punto -= _blanco.basis.z * _blanco.rapidez * vuelo
	return (punto - jugador.position).normalized()


func _bala(donde: Vector3, velocidad: Vector3, aliada: bool, dano: float, blanco: Object = null, mia := false, misil := false) -> void:
	var color := Color(1.0, 0.9, 0.3) if aliada else Color(1.0, 0.25, 0.2)
	var forma := Vector3(1.0, 1.0, 4.0) if misil else Vector3(0.35, 0.35, 3.0)
	if blanco != null and not misil:
		forma = Vector3(0.45, 0.45, 7.0)   # trazadora
		color = Color(1.0, 0.75, 0.15)
	var nodo := _bloque(self, forma, donde, Color(1.0, 0.6, 0.1) if misil else color, true)
	nodo.look_at(donde + velocidad)
	_balas.append([nodo, velocidad, 3.0 if misil else 1.8, aliada, dano, blanco, mia])


func _mover_balas(delta: float) -> void:
	for i in range(_balas.size() - 1, -1, -1):
		var bala: Array = _balas[i]
		var nodo: MeshInstance3D = bala[0]
		# Los misiles (y las balas fijadas) persiguen a su blanco.
		if is_instance_valid(bala[5]) and (bala[5] == _base_nodo or bala[5] in enemigos):
			var rapidez: float = bala[1].length()
			bala[1] = bala[1].normalized().slerp((_donde(bala[5]) - nodo.position).normalized(), 1.0 - exp(-(16.0 if bala[4] < 50.0 else 6.0) * delta)) * rapidez
			nodo.look_at(nodo.position + bala[1])
		var antes := nodo.position
		nodo.position += bala[1] * delta
		bala[2] -= delta
		var choca := false
		if bala[3]:
			for enemigo in enemigos:
				if _toca(antes, nodo.position, enemigo.position, (8.0 if enemigo.terrestre else 6.0) if bala[6] else 4.5):
					choca = true
					if bala[6]:
						_estallar(nodo.position, 2.4)
						_cuadro.golpe = 0.15
					_herir(enemigo, bala[4], bala[6])
					break
			var d := nodo.position - base
			if not choca and vida_base > 0 and _toca(antes, nodo.position, base + NUCLEO, 7.0):
				# Punto débil: cuatro veces más daño.
				choca = true
				_danar_base(nodo.position, 320 if bala[4] > 50.0 else 40, bala[6])
				if bala[6]:
					_avisar("¡Punto débil!", 0.6)
			if not choca and absf(d.x) < 22.0 and absf(d.z) < 22.0 and nodo.position.y < 36.0:
				choca = true
				# Un misil pega mucho más fuerte que una bala.
				_danar_base(nodo.position, 80 if bala[4] > 50.0 else 10, bala[6])
		elif _toca(antes, nodo.position, jugador.position, 3.0):
			choca = true
			jugador.vida -= bala[4]
			_avisar("¡Te dieron!", 0.4)
			_sonido.tocar("golpe")
			if jugador.vida <= 0.0:
				_sonido.callar()
				_estallar(jugador.position, 10.0)
				jugador.visible = false
				_terminar("Misión fallida", "Te derribaron  ·  Derribos: %d" % derribos, derribos * 5)
		else:
			for aliado in aliados:
				if aliado.visible and aliado.vida > 0.0 and _toca(antes, nodo.position, aliado.position, 3.5):
					choca = true
					# Los disparos los dañan, pero solo cae quien salió sorteado.
					aliado.vida = maxf(aliado.vida - bala[4] * 1.5, VIDA_ALIADO * 0.12)
					break
		if choca or bala[2] <= 0.0 or nodo.position.y < 0.0:
			if choca and bala[4] > 50.0:
				_estallar(nodo.position, 9.0)
			nodo.queue_free()
			_balas.remove_at(i)


func _herir(enemigo: Nave, dano: float, mia: bool) -> void:
	enemigo.vida -= dano
	if enemigo.vida > 0.0:
		return
	_estallar(enemigo.position, 9.0)
	_sonido.tocar("explosion")
	if _blanco == enemigo:
		_blanco = null
	enemigos.erase(enemigo)
	enemigo.queue_free()
	derribos_equipo += 1
	if mia:
		derribos += 1
		_avisar("¡Destruido!", 0.8)


# ¿El tramo recorrido por la bala pasa cerca del punto?
func _toca(a: Vector3, b: Vector3, punto: Vector3, radio: float) -> bool:
	return Geometry3D.get_closest_point_to_segment(punto, a, b).distance_to(punto) < radio


func _danar_base(donde: Vector3, cuanto: int, _mia: bool) -> void:
	if vida_base <= 0:
		return
	vida_base = maxi(vida_base - cuanto, 0)
	_estallar(donde, 3.0)
	if vida_base == 0:
		_sonido.tocar("explosion")
		_sonido.callar()
		_cuadro.activa = false
		for i in 6:
			_estallar(base + Vector3(randf_range(-30, 30), randf_range(10, 35), randf_range(-30, 30)), 18.0)
		_base_nodo.scale.y = 0.35
		if heli:
			Datos.nivel_heli += 1
		else:
			Datos.nivel_aire += 1
		# El trofeo depende de cuánto destruiste tú.
		var lugar := 1 if derribos >= 15 else (2 if derribos >= 8 else 3)
		var premio := 150 + derribos * 8 + derribos_equipo * 2 + _nivel() * 10
		_terminar("¡Base destruida!", "Tus derribos: %d  ·  Del equipo: %d  ·  %d s" % [derribos, derribos_equipo, int(tiempo)], premio, lugar, "Nivel %d" % (_nivel() + 1), true)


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
	var naves: Array = [jugador] + aliados + enemigos
	for nave: Nave in naves:
		var rotor := nave.get_node_or_null("Modelo/Chasis/Rotor")
		if rotor:
			rotor.rotate_y(22.0 * delta)
		var cola := nave.get_node_or_null("Modelo/Chasis/RotorCola")
		if cola:
			cola.rotate_x(34.0 * delta)


func _seguir(delta: float) -> void:
	var atras := Basis(Vector3.UP, jugador.rumbo) * Vector3.BACK
	var meta := jugador.position + atras * 11.0 + Vector3.UP * 4.0
	camara.position = camara.position.lerp(meta, 1.0 - exp(-7.0 * delta))
	camara.look_at(jugador.position - atras * 14.0 + Vector3.UP * (jugador.inclinacion * 10.0))


func _marcadores() -> void:
	var hacia := base - jugador.position
	var distancia := Vector2(hacia.x, hacia.z).length()
	var desvio := wrapf(atan2(-hacia.x, -hacia.z) - jugador.rumbo, -PI, PI)
	var flecha := "▲" if absf(desvio) < 0.3 else ("◄" if desvio > 0.0 else "►")
	var rojo := Color(1.0, 0.35, 0.3)
	var verde := Color(0.35, 0.9, 0.45)
	var vida := clampf(jugador.vida / _datos_nave.vida, 0.0, 1.0)
	_marcador.titulo = "Nivel %d" % (_nivel() + 1)
	_marcador.subtitulo = "%s  ·  Base %s %d m" % [_dificultad, flecha, int(distancia)]
	_marcador.filas = [["Base enemiga", float(vida_base) / vida_maxima, rojo]]
	for k in aliados.size():
		_marcador.filas.append(["Compañero %d" % (k + 1), maxf(aliados[k].vida, 0.0) / VIDA_ALIADO, Color(0.3, 0.75, 1.0)])
	_marcador.filas.append(["Derribos", "%d  ·  equipo %d" % [derribos, derribos_equipo]])
	_marcador.grande = "%d km/h" % roundi(jugador.rapidez * 3.6)
	_marcador.chico = "Misiles %d" % misiles if con_misiles else "Metralleta"
	_marcador.barras = [["Vida", vida, verde if vida > 0.35 else rojo],
		["Nitro", _nitro, rojo if _agotado else Color(0.3, 0.75, 1.0)]]
	if not con_misiles:
		_marcador.barras.append(["Misiles", misiles / float(_datos_nave.misiles), Color(1.0, 0.65, 0.1)])
	# La mira queda donde apunta la nave.
	var punto := jugador.position - jugador.basis.z * 80.0
	_mira.visible = not camara.is_position_behind(punto)
	_mira.position = camara.unproject_position(punto) - _mira.size / 2.0
	_cuadro.activa = is_instance_valid(_blanco) and not terminado and not camara.is_position_behind(_donde(_blanco))
	if _cuadro.activa:
		_cuadro.centro = camara.unproject_position(_donde(_blanco))
		_cuadro.avance = _fijado
		_cuadro.texto = "%d m" % int(jugador.position.distance_to(_donde(_blanco)))
