@tool
extends RefCounted

# Inventa circuitos: junta celdas de una cuadrícula al azar y la pista es su
# contorno (curvas de 90°, sin cruces). Misma semilla = misma pista.
# La salida queda en (0, 0) rumbo a -Z, sobre una recta larga.
const COLUMNAS := 6
const FILAS := 6
# nombre, separación de las calles, radio de las curvas y cuántas celdas.
const ESTILOS: Array[Dictionary] = [
	{"nombre": "Mixta", "linea": Vector2(35.0, 46.0), "radio": Vector2(10.0, 16.0), "celdas": 1.0},
	{"nombre": "Veloz", "linea": Vector2(48.0, 62.0), "radio": Vector2(17.0, 23.0), "celdas": 0.7},
	{"nombre": "Técnica", "linea": Vector2(31.0, 36.0), "radio": Vector2(8.0, 11.0), "celdas": 1.35},
]
const VECINOS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


# Regresa {esquinas, radios, atajo, limites}. "celdas" decide qué tan larga es.
static func generar(semilla: int, celdas: int) -> Dictionary:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var estilo: Dictionary = ESTILOS[azar.randi() % ESTILOS.size()]
	celdas = clampi(roundi(celdas * estilo.celdas), 4, 16)
	var xs := _lineas(azar, COLUMNAS, estilo.linea)
	var zs := _lineas(azar, FILAS, estilo.linea)

	# Columna de salida: tres celdas, nada crece a su izquierda.
	var inicio := azar.randi_range(0, FILAS - 3)
	var llenas := {}
	for f in 3:
		llenas[Vector2i(0, inicio + f)] = true
	while llenas.size() < celdas:
		var opciones: Array[Vector2i] = []
		for celda: Vector2i in llenas:
			for v in VECINOS:
				var nueva: Vector2i = celda + v
				if llenas.has(nueva) or nueva.x < 0 or nueva.y < 0 or nueva.x >= COLUMNAS or nueva.y >= FILAS:
					continue
				if not _valida(llenas, nueva):
					continue
				# Las que sobresalen salen más seguido: más curvas.
				var pegadas := VECINOS.filter(func(w): return llenas.has(nueva + w)).size()
				for veces in (4 if pegadas == 1 else 1):
					opciones.append(nueva)
		if opciones.is_empty():
			break
		llenas[opciones[azar.randi() % opciones.size()]] = true

	var vertices := _contorno(llenas)
	# La primera esquina es la de arriba de la recta de salida.
	var primera := 0
	for i in vertices.size():
		var a: Vector2i = vertices[i]
		var b: Vector2i = vertices[(i + 1) % vertices.size()]
		if a.x == 0 and b.x == 0 and a.y >= inicio + 3 and b.y <= inicio:
			primera = (i + 1) % vertices.size()
	var salida := Vector2(xs[0], (zs[inicio] + zs[inicio + 3]) / 2.0)
	var esquinas: Array[Vector2] = []
	for i in vertices.size():
		var v: Vector2i = vertices[(primera + i) % vertices.size()]
		esquinas.append(Vector2(xs[v.x], zs[v.y]) - salida)

	var radios: Array[float] = []
	var limites := Rect2(esquinas[0], Vector2.ZERO)
	for e in esquinas:
		radios.append(azar.randf_range(estilo.radio.x, estilo.radio.y))
		limites = limites.expand(e)
	return {"esquinas": esquinas, "radios": radios, "limites": limites, "atajo": _atajo(azar, esquinas),
		"estilo": estilo.nombre}


# Separación desigual: rectas de distinto largo.
static func _lineas(azar: RandomNumberGenerator, cuantas: int, paso: Vector2) -> Array[float]:
	var lineas: Array[float] = [0.0]
	for i in cuantas:
		lineas.append(lineas[i] + azar.randf_range(paso.x, paso.y))
	return lineas


# Sin huecos adentro ni celdas que solo se toquen de esquina.
static func _valida(llenas: Dictionary, nueva: Vector2i) -> bool:
	var prueba := llenas.duplicate()
	prueba[nueva] = true
	for x in range(-1, COLUMNAS):
		for y in range(-1, FILAS):
			var a: bool = prueba.has(Vector2i(x, y))
			var b: bool = prueba.has(Vector2i(x + 1, y))
			var c: bool = prueba.has(Vector2i(x, y + 1))
			var d: bool = prueba.has(Vector2i(x + 1, y + 1))
			if a == d and b == c and a != b:
				return false
	var afuera := {Vector2i(-1, -1): true}
	var pendientes: Array[Vector2i] = [Vector2i(-1, -1)]
	while not pendientes.is_empty():
		var p: Vector2i = pendientes.pop_back()
		for v in VECINOS:
			var q := p + v
			if q.x < -1 or q.y < -1 or q.x > COLUMNAS or q.y > FILAS or afuera.has(q) or prueba.has(q):
				continue
			afuera[q] = true
			pendientes.append(q)
	return afuera.size() + prueba.size() == (COLUMNAS + 2) * (FILAS + 2)


# Vértices de la orilla en orden (se avanza hacia -Z por el lado izquierdo).
static func _contorno(llenas: Dictionary) -> Array[Vector2i]:
	var sigue := {}
	for c: Vector2i in llenas:
		if not llenas.has(c + Vector2i.UP):
			sigue[c] = c + Vector2i(1, 0)
		if not llenas.has(c + Vector2i.RIGHT):
			sigue[c + Vector2i(1, 0)] = c + Vector2i(1, 1)
		if not llenas.has(c + Vector2i.DOWN):
			sigue[c + Vector2i(1, 1)] = c + Vector2i(0, 1)
		if not llenas.has(c + Vector2i.LEFT):
			sigue[c + Vector2i(0, 1)] = c
	var todos: Array[Vector2i] = []
	var actual: Vector2i = sigue.keys()[0]
	for i in sigue.size():
		todos.append(actual)
		actual = sigue[actual]
	# Solo las esquinas.
	var esquinas: Array[Vector2i] = []
	for i in todos.size():
		var antes: Vector2i = todos[i] - todos[i - 1]
		var despues: Vector2i = todos[(i + 1) % todos.size()] - todos[i]
		if antes != despues:
			esquinas.append(todos[i])
	return esquinas


# Camino recto por dentro que ahorra un buen tramo sin saltarse la salida.
static func _atajo(azar: RandomNumberGenerator, esquinas: Array[Vector2]) -> Array:
	var n := esquinas.size()
	var metros: Array[float] = [0.0]
	for i in n:
		metros.append(metros[i] + esquinas[i].distance_to(esquinas[(i + 1) % n]))
	var total: float = metros[n]
	# Metros desde la salida, que está en la recta que llega a la primera esquina.
	var salida: float = metros[n - 1] + esquinas[n - 1].distance_to(Vector2.ZERO)
	var opciones := []
	for i in n:
		var a := esquinas[i]
		var b := esquinas[(i + 1) % n]
		var d := (b - a).normalized()
		var adentro := -d.orthogonal()
		var avance := 22.0
		while avance <= a.distance_to(b) - 22.0:
			var p := a + d * avance
			var lejos := INF
			var otro := -1
			var hasta := 0.0
			for j in n:
				var c := esquinas[j]
				var e := esquinas[(j + 1) % n]
				var dj := (e - c).normalized()
				if j == i or absf(dj.dot(d)) < 0.5:
					continue
				var t := (c - p).dot(adentro)
				var sobre := (p + adentro * t - c).dot(dj)
				if t > 1.0 and t < lejos and sobre >= 0.0 and sobre <= c.distance_to(e):
					lejos = t
					otro = j
					hasta = sobre
			if otro >= 0 and lejos >= 30.0 and hasta >= 22.0 \
					and hasta <= esquinas[otro].distance_to(esquinas[(otro + 1) % n]) - 22.0:
				var entra := fposmod(metros[i] + avance - salida, total)
				var sale := fposmod(metros[otro] + hasta - salida, total)
				var ahorro := sale - entra - lejos
				if entra > 30.0 and ahorro > maxf(lejos, 50.0) and sale - entra < total * 0.45 \
						and _despejado(esquinas, p, adentro, lejos):
					opciones.append([p, p + adentro * lejos])
			avance += 9.0
	return [] if opciones.is_empty() else opciones[azar.randi() % opciones.size()]


static func _despejado(esquinas: Array[Vector2], desde: Vector2, direccion: Vector2, largo: float) -> bool:
	var u := 15.0
	while u <= largo - 15.0:
		var p := desde + direccion * u
		for i in esquinas.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, esquinas[i], esquinas[(i + 1) % esquinas.size()])) < 14.0:
				return false
		u += 3.0
	return true
