extends RefCounted

# Medidas sobre el centro de la calle. "s" = metros desde la línea de salida.
const SALIDA := Vector2(0, -5.5)

var largo := 0.0
var _puntos: PackedVector2Array
var _metros := PackedFloat32Array()   # metros acumulados hasta cada punto
var _inicio := 0.0


func _init(linea: PackedVector2Array) -> void:
	_puntos = linea
	for i in linea.size():
		_metros.append(largo)
		largo += linea[i].distance_to(linea[(i + 1) % linea.size()])
	_inicio = _cercano(SALIDA)


# Posición de un punto del mapa, entre 0 y el largo de la pista.
func s_de(p: Vector2) -> float:
	return fposmod(_cercano(p) - _inicio, largo)


func punto(s: float) -> Vector2:
	var m := fposmod(s + _inicio, largo)
	var i := _metros.bsearch(m, false) - 1
	var a := _puntos[i]
	var b := _puntos[(i + 1) % _puntos.size()]
	var tramo := a.distance_to(b)
	return a.lerp(b, (m - _metros[i]) / tramo) if tramo > 0.001 else a


func tangente(s: float) -> Vector2:
	return (punto(s + 0.75) - punto(s - 0.75)).normalized()


func _cercano(p: Vector2) -> float:
	var minima := INF
	var resultado := 0.0
	for i in _puntos.size():
		var a := _puntos[i]
		var cerca := Geometry2D.get_closest_point_to_segment(p, a, _puntos[(i + 1) % _puntos.size()])
		var distancia := p.distance_squared_to(cerca)
		if distancia < minima:
			minima = distancia
			resultado = _metros[i] + a.distance_to(cerca)
	return resultado
