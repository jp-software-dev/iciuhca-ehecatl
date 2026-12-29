extends Node

# Cronómetro por vuelta y mejor tiempo guardado.
# Mide el avance sobre el centro de la calle: solo cuenta una vuelta recorrida completa.
@export var auto: CharacterBody3D
@export var ciudad: Node3D
@export var ruta_guardado := "user://records.cfg"

const Datos := preload("res://scripts/datos.gd")
const SALIDA := Vector2(0, -5.5)   # centro de la línea de cuadros

var tiempo := 0.0
var ultimo := 0.0      # 0 = todavía no hay
var mejor := 0.0       # 0 = todavía no hay
var corriendo := false

var _linea := PackedVector2Array()
var _largo := 0.0
var _salida := 0.0     # metros sobre la línea central donde está la salida
var _anterior := 0.0
var _recorrido := 0.0  # metros netos desde la salida


func _ready() -> void:
	_linea = ciudad.linea_central()
	for i in _linea.size():
		_largo += _linea[i].distance_to(_linea[(i + 1) % _linea.size()])
	_salida = _metros(SALIDA)
	_cargar()
	auto.reiniciado.connect(anular_vuelta)
	anular_vuelta()


func anular_vuelta() -> void:
	corriendo = false
	tiempo = 0.0
	_recorrido = 0.0
	_anterior = _posicion()


func _physics_process(delta: float) -> void:
	if corriendo:
		tiempo += delta

	var actual := _posicion()
	var avance := wrapf(actual - _anterior, -_largo / 2.0, _largo / 2.0)
	_recorrido += avance
	# Cruzó la salida hacia adelante: el contador pasa del final al principio.
	if avance > 0.0 and actual < _anterior:
		_cruzar_salida(actual)
	_anterior = actual


func _cruzar_salida(sobrante: float) -> void:
	if not corriendo:
		corriendo = true
	elif _recorrido >= _largo * 0.9:
		ultimo = tiempo
		if mejor == 0.0 or ultimo < mejor:
			mejor = ultimo
			_guardar()
	else:
		return   # reversa y volvió a cruzar: la vuelta sigue
	tiempo = 0.0
	_recorrido = sobrante


# Metros desde la salida hasta donde va el auto.
func _posicion() -> float:
	return fposmod(_metros(Vector2(auto.position.x, auto.position.z)) - _salida, _largo)


# Metros sobre la línea central del punto más cercano a p.
func _metros(p: Vector2) -> float:
	var minima := INF
	var resultado := 0.0
	var acumulado := 0.0
	for i in _linea.size():
		var a := _linea[i]
		var b := _linea[(i + 1) % _linea.size()]
		var cerca := Geometry2D.get_closest_point_to_segment(p, a, b)
		var distancia := p.distance_squared_to(cerca)
		if distancia < minima:
			minima = distancia
			resultado = acumulado + a.distance_to(cerca)
		acumulado += a.distance_to(b)
	return resultado


# Un récord por pista y auto. El primer auto conserva la clave original.
func _clave() -> String:
	var clave: String = "%s_%d" % [Datos.PAISAJES[Datos.paisaje].id, Datos.semilla_pista]
	if Datos.auto > 0:
		clave += "_" + Datos.AUTOS[Datos.auto].id
	return clave


func _cargar() -> void:
	var archivo := ConfigFile.new()
	if archivo.load(ruta_guardado) == OK:
		mejor = archivo.get_value("mejor", _clave(), 0.0)


func _guardar() -> void:
	var archivo := ConfigFile.new()
	archivo.load(ruta_guardado)   # conserva otros récords
	archivo.set_value("mejor", _clave(), mejor)
	var error := archivo.save(ruta_guardado)
	if error != OK:
		push_warning("No se pudo guardar el récord: %s" % error_string(error))
