extends Node3D

# Fondo de la portada: tu vehículo corriendo a toda velocidad por una carretera.
const Datos := preload("res://scripts/datos.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Ambiente := preload("res://scripts/ambiente.gd")
const Materiales := preload("res://scripts/materiales.gd")
const Efectos := preload("res://scripts/efectos.gd")
const RAPIDEZ := 42.0
const LARGO := 160.0     # lo que se repite hacia el fondo

var _auto: Node3D
var _ruedas: Array = []
var _rotor: Node3D
var _cola: Node3D
var _moviles: Array[Node3D] = []   # lo que pasa de largo
var _camara: Camera3D
var _vuela := false
var _tiempo := 0.0
var _visto := -1
var _cambio := 6.0      # segundos para enseñar otro de tus vehículos


func _ready() -> void:
	var hora: int = [0, 1, 3, 1].pick_random()
	var entorno := WorldEnvironment.new()
	var sol := DirectionalLight3D.new()
	add_child(entorno)
	add_child(sol)
	Ambiente.aplicar(entorno, sol, hora, "despejado", 1.4)
	sol.rotation_degrees.y = -35.0

	_caja(Vector3(500, 1, 500), Vector3(0, -0.6, -150), Materiales.suelo("pasto", Color(0.27, 0.46, 0.24)))
	_caja(Vector3(12, 1, 500), Vector3(0, -0.55, -150), Materiales.suelo("asfalto", Color(0.2, 0.2, 0.23)))
	for lado in [-5.7, 5.7]:
		_caja(Vector3(0.2, 1, 500), Vector3(lado, -0.52, -150), _liso(Color(0.95, 0.95, 0.9)))
	var azar := RandomNumberGenerator.new()
	azar.randomize()
	for i in 14:
		var z := -LARGO + i * LARGO / 14.0 + 10.0
		_moviles.append(_caja(Vector3(0.25, 1, 4.0), Vector3(0, -0.5, z), _liso(Color(1.0, 0.75, 0.1))))
		for lado in [-1.0, 1.0]:
			_moviles.append(_caja(Vector3(0.6, 0.9, LARGO / 28.0), Vector3(lado * 6.8, 0.0, z),
				_liso(Color(0.85, 0.1, 0.1) if i % 2 == 0 else Color(0.95, 0.95, 0.93))))
			var arbol := _arbol(azar)
			arbol.position = Vector3(lado * azar.randf_range(11.0, 26.0), 0, z + azar.randf_range(-4, 4))
			_moviles.append(arbol)
	for i in 14:
		var monte := MeshInstance3D.new()
		monte.mesh = Materiales.montana(i % 3, Color(0.3, 0.4, 0.3), true)
		var alto := azar.randf_range(30.0, 75.0)
		monte.scale = Vector3(alto * 2.2, alto, alto * 2.2)
		monte.position = Vector3((i - 6.5) * 55.0, alto / 2.0 - 3.0, -280.0 - azar.randf_range(0.0, 60.0))
		add_child(monte)

	_camara = Camera3D.new()
	_camara.fov = 62.0
	add_child(_camara)
	_camara.make_current()
	_otro()
	Efectos.velocidad(self).fuerza = 0.5


# Uno de tus vehículos al azar, distinto del que se estaba viendo.
func _otro() -> void:
	var propios: Array[int] = []
	for i in Datos.AUTOS.size():
		if Datos.AUTOS[i].id in Datos.comprados and i != _visto:
			propios.append(i)
	if propios:
		mostrar(propios.pick_random())


func mostrar(i: int) -> void:
	_visto = i
	if _auto:
		_auto.queue_free()
	var elegido := Datos.AUTOS[i]
	_auto = Node3D.new()
	add_child(_auto)
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Datos.color_de(i)
	Modelos.armar(_auto, elegido.tipo, pintura, Datos.variante(i))
	var modelo := _auto.get_node("Modelo")
	_ruedas = modelo.get_children().filter(func(n): return n.name != "Chasis")
	_rotor = modelo.get_node_or_null("Chasis/Rotor")
	_cola = modelo.get_node_or_null("Chasis/RotorCola")
	_vuela = elegido.clase in Datos.AEREAS


func _process(delta: float) -> void:
	_tiempo += delta
	_cambio -= delta
	if _cambio <= 0.0:
		_cambio = 6.0
		_otro()
	for nodo in _moviles:
		nodo.position.z += RAPIDEZ * delta
		if nodo.position.z > 12.0:
			nodo.position.z -= LARGO
	for rueda in _ruedas:
		rueda.rotate_x(-RAPIDEZ * 1.6 * delta)
	if _rotor:
		_rotor.rotate_y(22.0 * delta)
	if _cola:
		_cola.rotate_x(34.0 * delta)
	var alto := 3.2 + sin(_tiempo * 1.3) * 0.4 if _vuela else 0.52 + sin(_tiempo * 9.0) * 0.015
	_auto.position = Vector3(sin(_tiempo * 0.6) * 0.8, alto, 0)
	_auto.rotation.z = sin(_tiempo * 0.6 + 1.6) * (0.15 if _vuela else 0.02)
	_auto.rotation.y = -cos(_tiempo * 0.6) * 0.06
	var lejos := 1.35 if _vuela else 1.12
	_camara.position = Vector3(-5.0 * lejos, 2.3 + (2.0 if _vuela else 0.0), 6.4 * lejos)
	_camara.look_at(Vector3(0.0, alto + 0.25, -0.6))


func _liso(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m


func _caja(tamano: Vector3, lugar: Vector3, material: Material) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = tamano
	nodo.mesh = caja
	nodo.material_override = material
	nodo.position = lugar
	add_child(nodo)
	return nodo


func _arbol(azar: RandomNumberGenerator) -> Node3D:
	var arbol := Node3D.new()
	add_child(arbol)
	var alto := azar.randf_range(3.0, 6.5)
	for k in 2:
		var copa := MeshInstance3D.new()
		var cono := CylinderMesh.new()
		cono.top_radius = 0.0
		cono.bottom_radius = alto * (0.3 - k * 0.07)
		cono.height = alto * 0.65
		cono.radial_segments = 9
		copa.mesh = cono
		copa.material_override = _liso(Color(0.1, 0.34, 0.17))
		copa.position.y = alto * (0.4 + k * 0.3)
		arbol.add_child(copa)
	return arbol
