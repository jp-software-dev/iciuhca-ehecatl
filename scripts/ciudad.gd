@tool
extends Node3D

# Circuito cerrado y su paisaje (aunque se llame "ciudad", los arma todos).
# Todo se genera por código (recurso propio). Los trazados están en datos.gd.
const Datos := preload("res://scripts/datos.gd")
const Materiales := preload("res://scripts/materiales.gd")
const Trazado := preload("res://scripts/trazado.gd")
const MEDIO_ATAJO := 4.5
const MEDIO_ANCHO := 7.0     # la calle mide el doble
const TRAMO := 4.0           # largo de cada pieza de barrera

const COLORES_FACHADA: Array[Color] = [
	Color(0.86, 0.33, 0.45), Color(0.93, 0.62, 0.18), Color(0.18, 0.55, 0.62),
	Color(0.62, 0.3, 0.55), Color(0.85, 0.78, 0.62), Color(0.72, 0.36, 0.24),
]

var _centro := PackedVector2Array()
var _paisaje: Dictionary
var _pista: Dictionary
var _edificios: Array[Transform3D] = []


func _ready() -> void:
	_paisaje = Datos.PAISAJES[0 if Engine.is_editor_hint() else Datos.paisaje]
	_pista = _datos_pista()
	_centro = linea_central()
	_pintar_suelo()
	_crear_asfalto()
	_crear_barreras()
	_crear_lineas()
	_crear_atajo()
	if not Engine.is_editor_hint():
		_crear_postes()
	match _paisaje.id:
		"ciudad": _crear_edificios()
		"nevado": _crear_nevado()
		"sonora": _crear_desierto()
		"oaxaca": _crear_costa()
		"bosque": _crear_bosque()
		"montana": _crear_montana()
		"selva": _crear_selva()
		"canon": _crear_canon()
		"volcan": _crear_volcan()
		"autodromo": _crear_autodromo()


static func _datos_pista() -> Dictionary:
	if Engine.is_editor_hint() or Datos.pista.is_empty():
		Datos.generar_pista(1, 8)
	return Datos.pista


# Puntos del centro de la calle, en orden. La usa también el cronómetro.
func linea_central() -> PackedVector2Array:
	var pista := _datos_pista()
	var esquinas: Array = pista.esquinas
	var puntos := PackedVector2Array()
	var n := esquinas.size()
	for i in n:
		var radio: float = pista.radios[i]
		var v: Vector2 = esquinas[i]
		var entra: Vector2 = (v - esquinas[(i - 1 + n) % n]).normalized()
		var sale: Vector2 = (esquinas[(i + 1) % n] - v).normalized()
		var centro: Vector2 = v - entra * radio + sale * radio
		var desde: Vector2 = (v - entra * radio) - centro
		var angulo: float = desde.angle_to((v + sale * radio) - centro)
		for p in 9:
			puntos.append(centro + desde.rotated(angulo * p / 8.0))
	return puntos


# Divide cada segmento de una línea cerrada en piezas cortas [inicio, fin].
func _piezas(linea: PackedVector2Array) -> Array:
	var piezas := []
	for i in linea.size():
		var a := linea[i]
		var b := linea[(i + 1) % linea.size()]
		var partes := maxi(1, ceili(a.distance_to(b) / TRAMO))
		if a.distance_to(b) < 0.05:
			continue
		for p in partes:
			piezas.append([a.lerp(b, float(p) / partes), a.lerp(b, float(p + 1) / partes)])
	return piezas


# Línea paralela al centro; lado = 1 o -1.
func _orilla(lado: float) -> PackedVector2Array:
	var orilla := PackedVector2Array()
	var n := _centro.size()
	for i in n:
		var direccion := (_centro[(i + 1) % n] - _centro[(i - 1 + n) % n]).normalized()
		orilla.append(_centro[i] + direccion.orthogonal() * lado * (MEDIO_ANCHO + 0.5))
	return orilla


func _crear_asfalto() -> void:
	var izq := _orilla(1.0)
	var der := _orilla(-1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in _centro.size():
		var j := (i + 1) % _centro.size()
		for punto in [izq[i], izq[j], der[i], der[i], izq[j], der[j]]:
			st.add_vertex(Vector3(punto.x, 0.04, punto.y))
	# Con lluvia el asfalto refleja el cielo como espejo.
	var material := Materiales.suelo("asfalto", _paisaje.asfalto, Datos.clima == "lluvia")
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var malla := MeshInstance3D.new()
	malla.mesh = st.commit()
	malla.material_override = material
	add_child(malla)


# Las barreras forman el contorno de la calle más el atajo, sin huecos:
# cada pieza se recorta justo donde empieza el otro camino.
func _crear_barreras() -> void:
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	for lado in [1.0, -1.0]:
		_franjas(cuerpo, cajas, colores, _orilla(lado), true, _paisaje.barreras, 1.2, 0.8,
			func(p: Vector2): return not _en_atajo(p))
	_crear_cajas(cajas, colores)


# Franjas de 3 m de dos colores. Cada color tiene alto y grosor un poco
# distintos para que las caras no se encimen (eso hacía parpadear).
func _franjas(cuerpo: StaticBody3D, cajas: Array[Transform3D], colores: Array[Color],
		linea: PackedVector2Array, cerrada: bool, paleta: Array, alto: float, grosor: float, fuera: Callable) -> void:
	var total := linea.size() if cerrada else linea.size() - 1
	var largo := 0.0
	for i in total:
		largo += linea[i].distance_to(linea[(i + 1) % linea.size()])
	var franjas := maxi(1, roundi(largo / 6.0)) * 2
	var paso := largo / (franjas * 2)   # dos piezas por franja, para las curvas
	var puntos := PackedVector2Array([linea[0]])
	var recorrido := 0.0
	for i in total:
		var a := linea[i]
		var b := linea[(i + 1) % linea.size()]
		var tramo := a.distance_to(b)
		while tramo > 0.0 and puntos.size() * paso <= recorrido + tramo + 0.001:
			puntos.append(a.lerp(b, clampf((puntos.size() * paso - recorrido) / tramo, 0.0, 1.0)))
		recorrido += tramo
	for i in puntos.size() - 1:
		var pieza := _recortar(puntos[i], puntos[i + 1], fuera)
		if pieza.is_empty() or pieza[0].distance_to(pieza[1]) < 0.05:
			continue
		@warning_ignore("integer_division")
		var tono := (i / 2) % 2
		var t := _caja_entre(pieza[0], pieza[1], alto + tono * 0.05, grosor + tono * 0.06, 0.06)
		cajas.append(t)
		colores.append(paleta[tono])
		_chocable(cuerpo, t)


# Parte del segmento a-b que cumple "fuera" (busca el borde por mitades).
func _recortar(a: Vector2, b: Vector2, fuera: Callable) -> Array:
	var va: bool = fuera.call(a)
	var vb: bool = fuera.call(b)
	if va and vb:
		return [a, b]
	if not va and not vb:
		return []
	var si := a if va else b
	var no := b if va else a
	for i in 8:
		var medio := (si + no) / 2.0
		if fuera.call(medio):
			si = medio
		else:
			no = medio
	return [a, si] if va else [si, b]


func _en_atajo(p: Vector2) -> bool:
	if _pista.atajo.is_empty():
		return false
	var a: Vector2 = _pista.atajo[0]
	var b: Vector2 = _pista.atajo[1]
	var direccion := (b - a).normalized()
	var avance := (p - a).dot(direccion)
	return avance >= 0.0 and avance <= a.distance_to(b) and absf((p - a).dot(direccion.orthogonal())) < MEDIO_ATAJO + 0.4


func _crear_lineas() -> void:
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	var i := 0
	for pieza in _piezas(_centro):
		if i % 2 == 0:
			var t := _caja_entre(pieza[0], pieza[1], 0.07, 0.25)
			cajas.append(t)
			colores.append(Color(0.95, 0.8, 0.2))
		i += 1
	# Línea de salida, en cuadros, justo delante del auto.
	for x in 14:
		for z in 2:
			var posicion := Vector3(x - 6.5, 0.05, -5.0 - z)
			cajas.append(Transform3D(Basis.from_scale(Vector3(1, 0.04, 1)), posicion))
			colores.append(Color.WHITE if (x + z) % 2 == 0 else Color.BLACK)
	_crear_cajas(cajas, colores)


func _crear_edificios() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 2026   # misma ciudad en cada partida
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	var zona: Rect2 = _pista.limites.grow(50.0)
	for gx in range(floori(zona.position.x / 12.0), ceili(zona.end.x / 12.0) + 1):
		for gz in range(floori(zona.position.y / 12.0), ceili(zona.end.y / 12.0) + 1):
			var ancho := azar.randf_range(7.0, 10.0)
			var alto := azar.randf_range(4.0, 16.0)
			var color := COLORES_FACHADA[azar.randi() % COLORES_FACHADA.size()]
			var lugar := Vector2(gx * 12.0 + 5.0, gz * 12.0)
			# Lejos de la calle para que no tapen la cámara.
			if _distancia_a_calle(lugar) < MEDIO_ANCHO + ancho * 0.71 + 4.0:
				continue
			var escala := Basis.from_scale(Vector3(ancho, alto, ancho))
			cajas.append(Transform3D(escala, Vector3(lugar.x, alto / 2.0, lugar.y)))
			colores.append(color)
	_crear_cajas(cajas, colores)
	_edificios = cajas


# Ventanas que brillan de noche (no son luces reales: casi no pesan).
func encender_ventanas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	for edificio in _edificios:
		var medida := edificio.basis.get_scale()
		var base := Vector3(edificio.origin.x, 0.0, edificio.origin.z)
		for cara in 4:
			var giro := Basis(Vector3.UP, cara * PI / 2.0)
			for piso in int((medida.y - 1.0) / 2.5):
				for columna in [-1, 0, 1]:
					if azar.randf() > 0.35:
						continue
					var lugar := Vector3(columna * medida.x * 0.28, 2.0 + piso * 2.5, medida.x / 2.0)
					var tamano := Basis.from_scale(Vector3(1.1, 1.2, 0.1))
					cajas.append(Transform3D(giro * tamano, base + giro * lugar))
					colores.append(Color(1.0, 0.85, 0.45))
	_crear_cajas(cajas, colores, true)


func _distancia_a_calle(p: Vector2) -> float:
	var minima := INF
	for i in _centro.size():
		var cerca := Geometry2D.get_closest_point_to_segment(p, _centro[i], _centro[(i + 1) % _centro.size()])
		minima = minf(minima, p.distance_to(cerca))
	return minf(minima, _distancia_a_atajo(p))


func _distancia_a_atajo(p: Vector2) -> float:
	var atajo: Array = _pista.atajo
	if atajo.is_empty():
		return INF
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, atajo[0], atajo[1]))


func _chocable(cuerpo: StaticBody3D, t: Transform3D) -> void:
	var forma := BoxShape3D.new()
	forma.size = t.basis.get_scale()
	var colision := CollisionShape3D.new()
	colision.shape = forma
	colision.transform = Transform3D(t.basis.orthonormalized(), t.origin)
	cuerpo.add_child(colision)


# Camino de tierra que corta por dentro, con sus propias barreras.
# El piso va por debajo del asfalto, así las uniones no dejan huecos.
func _crear_atajo() -> void:
	if _pista.atajo.is_empty():
		return
	var a: Vector2 = _pista.atajo[0]
	var b: Vector2 = _pista.atajo[1]
	var lado := (b - a).normalized().orthogonal() * (MEDIO_ATAJO + 0.4)
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	var cajas: Array[Transform3D] = [_caja_entre(a, b, 0.02, MEDIO_ATAJO * 2.0)]
	var colores: Array[Color] = [Color(0.5, 0.33, 0.18)]
	for s in [-1.0, 1.0]:
		_franjas(cuerpo, cajas, colores, PackedVector2Array([a + lado * s, b + lado * s]), false,
			[Color(0.95, 0.55, 0.05), Color(0.2, 0.2, 0.22)], 1.12, 0.7,
			func(p: Vector2): return _distancia_al_centro(p) >= MEDIO_ANCHO + 0.45)
	_crear_cajas(cajas, colores)


func _distancia_al_centro(p: Vector2) -> float:
	var minima := INF
	for i in _centro.size():
		var cerca := Geometry2D.get_closest_point_to_segment(p, _centro[i], _centro[(i + 1) % _centro.size()])
		minima = minf(minima, p.distance_to(cerca))
	return minima


# Caja apoyada en el suelo que va del punto a al punto b.
func _caja_entre(a: Vector2, b: Vector2, alto: float, grosor: float, extra := 0.2) -> Transform3D:
	var direccion := b - a
	var giro := atan2(direccion.x, direccion.y)
	var base := Basis(Vector3.UP, giro) * Basis.from_scale(Vector3(grosor, alto, direccion.length() + extra))
	var medio := (a + b) / 2.0
	return Transform3D(base, Vector3(medio.x, alto / 2.0, medio.y))


# Dibuja muchas cajas de colores de una sola vez (rápido en celular).
func _crear_cajas(cajas: Array[Transform3D], colores: Array[Color], brillan := false, forma: PrimitiveMesh = null) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	if brillan:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cubo: PrimitiveMesh = forma if forma else BoxMesh.new()
	cubo.material = material

	var varias := MultiMesh.new()
	varias.transform_format = MultiMesh.TRANSFORM_3D
	varias.use_colors = true
	varias.mesh = cubo
	varias.instance_count = cajas.size()
	for i in cajas.size():
		varias.set_instance_transform(i, cajas[i])
		varias.set_instance_color(i, colores[i])

	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = varias
	add_child(nodo)


const TERRENOS := {"ciudad": "asfalto", "nevado": "nieve", "sonora": "arena", "oaxaca": "arena",
	"canon": "tierra", "volcan": "roca", "montana": "tierra"}


func _pintar_suelo() -> void:
	var color: Color = _paisaje.suelo
	if Datos.clima == "nevada":
		color = color.lerp(Color(0.85, 0.88, 0.95), 0.6)
	var material := Materiales.suelo(TERRENOS.get(_paisaje.id, "pasto"), color)
	get_node("../Suelo/Malla").material_override = material


# ---------- Piezas low poly para los paisajes ----------

# Lugares al azar (siempre los mismos) que no estorban la calle.
func _lugares(separacion: float, probabilidad: float, margen: float, semilla: int) -> Array[Vector2]:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var lugares: Array[Vector2] = []
	var zona: Rect2 = _pista.limites.grow(45.0)
	var x := zona.position.x
	while x <= zona.end.x:
		var z := zona.position.y
		while z <= zona.end.y:
			var p := Vector2(x, z) + Vector2(azar.randf_range(-3, 3), azar.randf_range(-3, 3))
			if azar.randf() < probabilidad and _distancia_a_calle(p) > MEDIO_ANCHO + margen:
				lugares.append(p)
			z += separacion
		x += separacion
	return lugares


func _cono(lados := 7, punta := 0.0) -> CylinderMesh:
	var cono := CylinderMesh.new()
	cono.top_radius = punta
	cono.bottom_radius = 0.5
	cono.height = 1.0
	cono.radial_segments = lados
	cono.rings = 0
	return cono


func _pieza(centro: Vector3, tamano: Vector3, giro := Basis()) -> Transform3D:
	return Transform3D(giro * Basis.from_scale(tamano), centro)


# Árboles de dos conos. Con nieve, la punta es blanca.
func _arboles(lugares: Array[Vector2], verde: Color, nieve: bool) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	var troncos: Array[Transform3D] = []
	var color_tronco: Array[Color] = []
	var copas: Array[Transform3D] = []
	var color_copa: Array[Color] = []
	for p in lugares:
		var e := azar.randf_range(0.8, 1.5)
		troncos.append(_pieza(Vector3(p.x, e, p.y), Vector3(0.7, 2.0 * e, 0.7)))
		color_tronco.append(Color(0.35, 0.22, 0.12))
		copas.append(_pieza(Vector3(p.x, 3.2 * e, p.y), Vector3(4.2, 3.5, 4.2) * e))
		color_copa.append(verde.darkened(azar.randf() * 0.25))
		copas.append(_pieza(Vector3(p.x, 5.0 * e, p.y), Vector3(3.0, 3.0, 3.0) * e))
		color_copa.append(Color(0.94, 0.96, 1.0) if nieve else verde)
	_crear_cajas(troncos, color_tronco)
	_crear_cajas(copas, color_copa, false, _cono())


func _rocas(lugares: Array[Vector2], color: Color) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	for p in lugares:
		var t := Vector3(azar.randf_range(1, 4), azar.randf_range(0.6, 2.2), azar.randf_range(1, 4))
		cajas.append(_pieza(Vector3(p.x, t.y * 0.4, p.y), t, Basis(Vector3.UP, azar.randf() * TAU)))
		colores.append(color.darkened(azar.randf() * 0.2))
	_crear_cajas(cajas, colores)


# Montañas lejanas con barrancos, roca y nieve.
func _montana(centro: Vector2, ancho: float, alto: float, color: Color, nieve: bool) -> void:
	centro += Vector2(_pista.limites.get_center().x, _pista.limites.position.y + 85.0)
	var nodo := MeshInstance3D.new()
	nodo.mesh = Materiales.montana(int(ancho) % 7, color, nieve)
	nodo.scale = Vector3(ancho * 1.15, alto, ancho * 1.15)
	nodo.position = Vector3(centro.x, alto / 2.0 - 1.0, centro.y)
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)


# Postes con foco que se ven encendidos de noche o con mal tiempo.
func _crear_postes() -> void:
	var postes: Array[Transform3D] = []
	var color_poste: Array[Color] = []
	var focos: Array[Transform3D] = []
	var color_foco: Array[Color] = []
	var orilla := _orilla(1.0)
	var recorrido := 0.0
	for i in orilla.size():
		recorrido += orilla[i].distance_to(orilla[i - 1])
		if recorrido < 28.0:
			continue
		var fuera := (orilla[i] - _centro[i]).normalized()
		var p := orilla[i] + fuera * 1.6
		if _distancia_a_atajo(p) < 6.0:
			continue
		recorrido = 0.0
		postes.append(_pieza(Vector3(p.x, 3.0, p.y), Vector3(0.25, 6.0, 0.25)))
		color_poste.append(Color(0.2, 0.21, 0.24))
		var q := p - fuera * 0.7
		focos.append(_pieza(Vector3(q.x, 6.0, q.y), Vector3(0.7, 0.3, 0.7)))
		color_foco.append(Color(1.0, 0.82, 0.45))
	_crear_cajas(postes, color_poste)
	_crear_cajas(focos, color_foco, Datos.HORARIOS[Datos.horario].noche or Datos.clima != "despejado")


func _crear_nevado() -> void:
	_arboles(_lugares(11.0, 0.55, 5.0, 21), Color(0.13, 0.32, 0.24), true)
	_rocas(_lugares(17.0, 0.4, 4.0, 22), Color(0.5, 0.52, 0.56))
	_montana(Vector2(-60, -300), 320, 110, Color(0.36, 0.4, 0.5), true)
	_montana(Vector2(190, -260), 200, 65, Color(0.42, 0.46, 0.56), true)


func _crear_desierto() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 31
	var tallos: Array[Transform3D] = []
	var color_tallo: Array[Color] = []
	var brazos: Array[Transform3D] = []
	var color_brazo: Array[Color] = []
	var verde := Color(0.2, 0.46, 0.24)
	for p in _lugares(15.0, 0.55, 4.0, 32):
		var alto := azar.randf_range(3.5, 7.0)
		tallos.append(_pieza(Vector3(p.x, alto / 2.0, p.y), Vector3(1.1, alto, 1.1)))
		color_tallo.append(verde)
		var giro := Basis(Vector3.UP, azar.randf() * TAU)
		for lado in [-1.0, 1.0]:
			var y := alto * azar.randf_range(0.4, 0.6)
			brazos.append(_pieza(Vector3(p.x, y, p.y) + giro.x * lado * 0.9, Vector3(1.3, 0.55, 0.55), giro))
			color_brazo.append(verde)
			brazos.append(_pieza(Vector3(p.x, y + 0.9, p.y) + giro.x * lado * 1.35, Vector3(0.55, 1.9, 0.55), giro))
			color_brazo.append(verde)
	_crear_cajas(tallos, color_tallo, false, _cono(8, 0.45))
	_crear_cajas(brazos, color_brazo)
	_rocas(_lugares(13.0, 0.4, 4.0, 33), Color(0.66, 0.38, 0.22))
	_montana(Vector2(-240, -200), 190, 45, Color(0.68, 0.35, 0.22), false)
	_montana(Vector2(120, -300), 260, 55, Color(0.6, 0.3, 0.24), false)


func _crear_costa() -> void:
	# Mar al oeste de la pista.
	add_child(Materiales.agua(310.0, 700.0, Vector3(_pista.limites.position.x - 195.0, 0.7, _pista.limites.get_center().y)))

	_palmas(_lugares(14.0, 0.6, 4.0, 42).filter(func(p): return p.x > _pista.limites.position.x - 36.0))
	_rocas(_lugares(19.0, 0.35, 4.0, 43).filter(func(p): return p.x > _pista.limites.position.x - 36.0), Color(0.55, 0.5, 0.45))
	_montana(Vector2(-280, -100), 250, 60, Color(0.2, 0.42, 0.25), false)


# Cabañas de troncos con techo de dos aguas.
func _cabanas(lugares: Array[Vector2]) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 55
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	var techos: Array[Transform3D] = []
	var color_techo: Array[Color] = []
	var ventanas: Array[Transform3D] = []
	var color_ventana: Array[Color] = []
	for p in lugares:
		var giro := Basis(Vector3.UP, azar.randf() * TAU)
		var base := Vector3(p.x, 0, p.y)
		cajas.append(_pieza(base + Vector3.UP * 1.7, Vector3(6.0, 3.4, 4.6), giro))
		colores.append(Color(0.48, 0.3, 0.16).darkened(azar.randf() * 0.2))
		techos.append(_pieza(base + Vector3.UP * 4.5, Vector3(6.8, 2.2, 5.6), giro))
		color_techo.append(Color(0.55, 0.14, 0.1))
		cajas.append(_pieza(base + Vector3(0, 1.1, 0) + giro.z * 2.33, Vector3(1.2, 2.2, 0.1), giro))
		colores.append(Color(0.22, 0.13, 0.07))
		cajas.append(_pieza(base + Vector3(0, 4.8, 0) + giro.x * 1.9, Vector3(0.7, 2.0, 0.7), giro))
		colores.append(Color(0.35, 0.34, 0.33))
		for lado in [-1.9, 1.9]:
			ventanas.append(_pieza(base + Vector3(0, 1.9, 0) + giro.z * 2.33 + giro.x * lado, Vector3(1.0, 1.0, 0.1), giro))
			color_ventana.append(Color(1.0, 0.85, 0.45))
	_crear_cajas(cajas, colores)
	_crear_cajas(techos, color_techo, false, PrismMesh.new())
	_crear_cajas(ventanas, color_ventana, true)


func _crear_bosque() -> void:
	_cabanas(_lugares(34.0, 0.5, 9.0, 53))
	_arboles(_lugares(8.0, 0.75, 4.0, 51), Color(0.12, 0.4, 0.16), false)
	_rocas(_lugares(23.0, 0.35, 4.0, 52), Color(0.45, 0.44, 0.4))
	_montana(Vector2(100, -310), 300, 75, Color(0.14, 0.3, 0.22), false)


func _palmas(lugares: Array) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 41
	var troncos: Array[Transform3D] = []
	var color_tronco: Array[Color] = []
	var hojas: Array[Transform3D] = []
	var color_hoja: Array[Color] = []
	for p: Vector2 in lugares:
		var alto := azar.randf_range(5.0, 8.0)
		troncos.append(_pieza(Vector3(p.x, alto / 2.0, p.y), Vector3(0.8, alto, 0.8)))
		color_tronco.append(Color(0.55, 0.38, 0.2))
		for k in 6:
			var giro := Basis(Vector3.UP, k * TAU / 6.0) * Basis(Vector3.BACK, -0.3)
			hojas.append(_pieza(Vector3(p.x, alto, p.y) + giro.x * 1.6, Vector3(3.4, 0.15, 1.0), giro))
			color_hoja.append(Color(0.14, 0.55, 0.25))
	_crear_cajas(troncos, color_tronco, false, _cono(6, 0.3))
	_crear_cajas(hojas, color_hoja)


func _crear_montana() -> void:
	_arboles(_lugares(12.0, 0.45, 4.0, 61), Color(0.14, 0.34, 0.2), false)
	_rocas(_lugares(9.0, 0.45, 4.0, 62), Color(0.5, 0.48, 0.45))
	for x in [-280, -110, 90, 260]:
		_montana(Vector2(x, -290), 230, 90 + absi(x) % 70, Color(0.34, 0.33, 0.36), true)


func _crear_selva() -> void:
	_arboles(_lugares(10.0, 0.7, 4.0, 71), Color(0.07, 0.36, 0.14), false)
	_palmas(_lugares(13.0, 0.55, 4.0, 72))
	_rocas(_lugares(21.0, 0.4, 4.0, 73), Color(0.36, 0.42, 0.3))
	_montana(Vector2(-90, -300), 280, 70, Color(0.08, 0.24, 0.12), false)


# Paredes de roca roja en capas.
func _crear_canon() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 81
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	for p in _lugares(13.0, 0.6, 9.0, 82):
		var y := 0.0
		var ancho := azar.randf_range(7.0, 11.0)
		for capa in azar.randi_range(2, 4):
			var alto := azar.randf_range(2.0, 4.0)
			cajas.append(_pieza(Vector3(p.x, y + alto / 2.0, p.y), Vector3(ancho, alto, ancho)))
			colores.append(Color(0.72, 0.34, 0.18) if capa % 2 == 0 else Color(0.85, 0.52, 0.28))
			y += alto
			ancho *= 0.8
	_crear_cajas(cajas, colores)
	_rocas(_lugares(12.0, 0.3, 4.0, 83), Color(0.6, 0.3, 0.18))


func _crear_volcan() -> void:
	_rocas(_lugares(8.0, 0.55, 4.0, 91), Color(0.24, 0.2, 0.2))
	# Charcos de lava que brillan.
	var lava: Array[Transform3D] = []
	var color_lava: Array[Color] = []
	for p in _lugares(22.0, 0.6, 7.0, 92):
		lava.append(_pieza(Vector3(p.x, 0.03, p.y), Vector3(7.0, 0.05, 7.0)))
		color_lava.append(Color(1.0, 0.38, 0.03))
	_crear_cajas(lava, color_lava, true, _cono(9, 0.45))
	_montana(Vector2(60, -300), 300, 120, Color(0.17, 0.13, 0.13), false)
	var boca := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 9.0
	esfera.height = 10.0
	boca.mesh = esfera
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.albedo_color = Color(1.0, 0.42, 0.04)
	fuego.disable_fog = true
	boca.material_override = fuego
	boca.position = Vector3(60 + _pista.limites.get_center().x, 116.0, -300 + _pista.limites.position.y + 85.0)
	add_child(boca)


# Gradas con público y torres de luz.
func _crear_autodromo() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 101
	var cajas: Array[Transform3D] = []
	var colores: Array[Color] = []
	for p in _lugares(17.0, 0.5, 9.0, 102):
		for fila in 3:
			var z := p.y + fila * 1.6
			cajas.append(_pieza(Vector3(p.x, 0.6 + fila * 0.6, z), Vector3(11.0, 1.2 + fila * 1.2, 1.6)))
			colores.append(Color(0.6, 0.62, 0.66))
			for lugar in 8:
				cajas.append(_pieza(Vector3(p.x - 4.6 + lugar * 1.3, 1.7 + fila * 1.2, z), Vector3(0.6, 0.9, 0.6)))
				colores.append(COLORES_FACHADA[azar.randi() % COLORES_FACHADA.size()])
	for p in _lugares(34.0, 0.7, 4.0, 103):
		cajas.append(_pieza(Vector3(p.x, 6.0, p.y), Vector3(0.4, 12.0, 0.4)))
		colores.append(Color(0.3, 0.3, 0.32))
		cajas.append(_pieza(Vector3(p.x, 12.3, p.y), Vector3(2.4, 0.8, 0.8)))
		colores.append(Color(1.0, 0.95, 0.75))
	_crear_cajas(cajas, colores)


# Ya no hay rampas: el piso es plano.
func altura(_p: Vector2) -> float:
	return 0.0
