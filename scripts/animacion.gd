extends Node

const Datos := preload("res://scripts/datos.gd")
const Efectos := preload("res://scripts/efectos.gd")

# Da vida al vehículo: ruedas que giran y viran, carrocería que se inclina y humo.
# Va como hijo del auto del jugador o de un rival.

var _auto: Node3D
var _chasis: Node3D
var _modelo: Node3D
var _moto := false
var _ruedas: Array = []       # [nodo, va_delante]
var _humo: CPUParticles3D
var _rastro: CPUParticles3D   # agua, nieve o polvo
var _chispas: CPUParticles3D
var _giro := 0.0
var _rodado := 0.0
var _rumbo_antes := 0.0
var _rapidez_antes := 0.0
var _alto_antes := 0.0
var _caida_antes := 0.0
var _resorte := 0.0       # cuánto está hundida la suspensión
var _empuje := 0.0


func _ready() -> void:
	_auto = get_parent()
	_modelo = _auto.get_node_or_null("Modelo")
	if _modelo == null:
		set_physics_process(false)
		return
	_chasis = _modelo.get_node("Chasis")
	_moto = _modelo.get_meta("moto", false)
	for hijo in _modelo.get_children():
		if hijo != _chasis:
			_ruedas.append([hijo, hijo.position.z < 0.0])
	_rumbo_antes = _auto.rotation.y
	_humo = _crear_humo()
	_auto.add_child.call_deferred(_humo)   # el rival aún se está armando
	var lugar: String = Datos.PAISAJES[Datos.paisaje].id
	var color := Color(0, 0, 0, 0)
	if Datos.clima == "lluvia":
		color = Color(0.8, 0.86, 0.95, 0.4)
	elif Datos.clima == "nevada" or lugar == "nevado":
		color = Color(1, 1, 1, 0.55)
	elif lugar in ["sonora", "canon", "oaxaca"]:
		color = Color(0.82, 0.66, 0.45, 0.4)
	if color.a > 0.0:
		_rastro = Efectos.nube(color, 0.22, 30, 0.6, 3.5, Vector3(0, -3, 0))
		_rastro.position = Vector3(0, -0.4, 2.0)
		_rastro.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_rastro.emission_box_extents = Vector3(1.0, 0.1, 0.1)
		_auto.add_child.call_deferred(_rastro)
	_chispas = Efectos.nube(Color(1.0, 0.65, 0.15), 0.05, 30, 0.35, 9.0, Vector3(0, -14, 0), true)
	_chispas.position = Vector3(0, -0.1, -1.0)
	_auto.add_child.call_deferred(_chispas)


func _physics_process(delta: float) -> void:
	var rapidez := 0.0
	if _auto is CharacterBody3D:
		rapidez = (-_auto.global_transform.basis.z).dot(_auto.velocity)   # el frente es -Z
	else:
		rapidez = _auto.rapidez
	var viraje := wrapf(_auto.rotation.y - _rumbo_antes, -PI, PI) / delta   # rad/s
	_rumbo_antes = _auto.rotation.y
	var tiron := (rapidez - _rapidez_antes) / delta
	_rapidez_antes = rapidez

	var suave := 1.0 - exp(-8.0 * delta)
	_giro = lerpf(_giro, clampf(viraje * 0.3, -0.5, 0.5), suave)
	_rodado = wrapf(_rodado + rapidez / 0.5 * delta, 0.0, TAU)
	for rueda in _ruedas:
		var rumbo := Basis(Vector3.UP, _giro if rueda[1] else 0.0)
		rueda[0].basis = rumbo * Basis(Vector3.RIGHT, -_rodado)

	var inclinacion := clampf(viraje * rapidez * 0.0022, -0.11, 0.11)
	var cabeceo := clampf(tiron * 0.0016, -0.05, 0.05)
	if _moto:
		# La moto se acuesta completa hacia dentro de la curva.
		_modelo.rotation.z = lerpf(_modelo.rotation.z, clampf(viraje * rapidez * 0.011, -0.6, 0.6), suave)
	else:
		_chasis.rotation.z = lerpf(_chasis.rotation.z, -inclinacion, suave)
	_chasis.rotation.x = lerpf(_chasis.rotation.x, cabeceo, suave)

	# Suspensión: al aterrizar se hunde y rebota; en marcha vibra apenas.
	var caida: float = (_auto.position.y - _alto_antes) / delta
	_alto_antes = _auto.position.y
	if _caida_antes < -4.0 and caida > _caida_antes + 3.0:
		_empuje -= minf(-_caida_antes * 0.09, 1.2)
	_caida_antes = caida
	_empuje += (-_resorte * 160.0 - _empuje * 11.0) * delta
	_resorte = clampf(_resorte + _empuje * delta, -0.2, 0.12)
	_chasis.position.y = _resorte + sin(_rodado * 3.0) * 0.006

	if _humo.is_inside_tree():
		_humo.emitting = _auto.derrapando
	if _rastro and _rastro.is_inside_tree():
		_rastro.emitting = absf(rapidez) > 10.0
	if _chispas.is_inside_tree():
		_chispas.emitting = absf(rapidez) > 9.0 and _auto is CharacterBody3D and _auto.is_on_wall()


func _crear_humo() -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.85, 0.85, 0.88, 0.35)
	var bola := SphereMesh.new()
	bola.radius = 0.35
	bola.height = 0.7
	bola.radial_segments = 6
	bola.rings = 3
	bola.material = material
	var humo := CPUParticles3D.new()
	humo.mesh = bola
	humo.amount = 24
	humo.lifetime = 0.7
	humo.emitting = false
	humo.local_coords = false
	humo.position = Vector3(0, -0.3, 1.7)
	humo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	humo.emission_box_extents = Vector3(1.0, 0.1, 0.2)
	humo.direction = Vector3.UP
	humo.gravity = Vector3(0, 1.5, 0)
	humo.initial_velocity_min = 0.5
	humo.initial_velocity_max = 2.0
	humo.scale_amount_min = 0.6
	humo.scale_amount_max = 1.6
	return humo
