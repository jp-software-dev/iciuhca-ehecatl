extends "res://scripts/modo.gd"

# Motocross y montaña 4x4: terracería de punta a punta con lomas y saltos.
# La posición se mide sobre la pista: s (avance) y x (lado, desde el centro).
const Sonido := preload("res://scripts/sonido.gd")
const LARGO := 1100.0
const MEDIO_ANCHO := 8.0
const GRAVEDAD := 22.0
# Cuánto despega cada uno al salir de una rampa.
const SALTO_MOTO := 1.3
const SALTO_4X4 := 0.7
const PREMIOS := [110, 75, 50, 25]
const NOMBRES: Array[String] = ["Ráfaga", "Granizo", "Sombra"]


# Cuerpo sin choques; así el sonido del motor funciona igual que en la pista.
const Efectos := preload("res://scripts/efectos.gd")
const Huellas := preload("res://scripts/huellas.gd")
# [pista, campo, árboles] de cada paisaje.
const SUELOS := {
	"bosque": [Color(0.5, 0.33, 0.18), Color(0.3, 0.52, 0.22), Color(0.11, 0.36, 0.17)],
	"sonora": [Color(0.62, 0.4, 0.22), Color(0.82, 0.63, 0.38), Color(0.25, 0.45, 0.22)],
	"nevado": [Color(0.55, 0.5, 0.48), Color(0.88, 0.92, 1.0), Color(0.16, 0.32, 0.27)],
	"montana": [Color(0.44, 0.3, 0.2), Color(0.45, 0.42, 0.33), Color(0.13, 0.3, 0.2)],
	"canon": [Color(0.55, 0.27, 0.15), Color(0.72, 0.4, 0.22), Color(0.3, 0.42, 0.2)],
	"volcan": [Color(0.27, 0.22, 0.2), Color(0.17, 0.14, 0.14), Color(0.16, 0.2, 0.16)],
	"selva": [Color(0.42, 0.28, 0.16), Color(0.14, 0.38, 0.15), Color(0.07, 0.3, 0.12)],
}


class Vehiculo extends CharacterBody3D:
	var velocidad_maxima := 30.0
	var derrapando := false
	var s := 0.0
	var x := 0.0
	var altura := 0.0
	var vy := 0.0
	var rapidez := 0.0
	var cabeceo := 0.0
	var en_aire := false
	var tiempo_aire := 0.0
	var vuelta := 0.0       # giro acumulado en el aire
	var caido := 0.0
	var nitro := 1.0
	var agotado := false
	var turbo := false       # nitro encendido en este momento
	var salto_nitro := false # despegó con nitro
	var alto := 0.0          # máxima altura del salto
	var llegada := 0.0
	var fuerte := false      # el rival que en esta carrera sí puede ganarte
	var usa_nitro := false
	var nombre := ""
	var ruedas: Array = []
	var hundido := 0.0       # suspensión
	var rebote := 0.0


var moto := true
var _nivel_salida := 0
var _fase := 0.0          # cambia las curvas y lomas en cada partida
var _salto := 65.0       # metros entre rampas
var _llamas: Array[MeshInstance3D] = []
var jugador: Vehiculo
var rivales: Array[Vehiculo] = []
var puntos := 0
var tiempo := -3.0
var aceleracion := 18.0
var manejo := 2.2
var gasto_nitro := 0.3
var _lugar := "bosque"
var _hora := 0
var _polvo: CPUParticles3D
var _huellas: MultiMeshInstance3D
var _lineas: Control
var _piedras: Array[Vector2] = []   # (avance, lado) de las rocas en el camino
var _lodo: Array[float] = []       # donde empieza cada charco
var frenado := 30.0
var recarga := 0.05
var giro_derrape := 1.4


func _ready() -> void:
	Datos.cargar_progreso()
	moto = Datos.modo_cross == "moto"
	_nivel_salida = _nivel()
	_fase = randf() * TAU
	_salto = randf_range(55.0, 80.0) - mini(_nivel(), 15)
	_lugar = Datos.lugar_nuevo(SUELOS.keys())
	_hora = randi() % Datos.HORARIOS.size()
	var clima := Datos.clima_para(_lugar)
	_crear_mundo(_hora, clima, 450.0, 0.7)
	_crear_terreno()
	var color: Color = SUELOS[_lugar][0]
	_polvo = Efectos.nube(Color(color.lightened(0.25), 0.35), 0.2, 40, 0.7, 4.0, Vector3(0, -3, 0))
	add_child(_polvo)
	_huellas = Huellas.new()
	add_child(_huellas)
	_crear_adornos()
	_crear_horizonte()
	if not moto:
		_crear_dificultades()

	var i: int = Datos.auto_de[Datos.modo_cross]
	var ajustes := {"velocidad_maxima": 30.0, "aceleracion": 18.0, "giro": 2.2, "gasto_nitro": 0.3,
		"agarre": 8.0, "frenado": 30.0, "recarga_nitro": 0.05, "giro_derrape": 1.4}
	for p in Datos.AUTOS[i].ajustes:
		ajustes[p] = Datos.AUTOS[i].ajustes[p]
	for m in Datos.mejoras_de(i):
		var mejora := Datos.MEJORAS[m]
		if ajustes.has(mejora.propiedad):
			ajustes[mejora.propiedad] += mejora.extra * Datos.nivel_mejora(i, m)
	aceleracion = ajustes.aceleracion
	# Las llantas ayudan a moverse de lado.
	manejo = ajustes.giro + (ajustes.agarre - 8.0) * 0.06
	frenado = ajustes.frenado
	recarga = ajustes.recarga_nitro
	giro_derrape = ajustes.giro_derrape
	gasto_nitro = ajustes.gasto_nitro * 0.75

	jugador = _crear_vehiculo(Datos.AUTOS[i].tipo, Datos.color_de(i), -2.0, Datos.variante(i))
	jugador.velocidad_maxima = ajustes.velocidad_maxima
	jugador.nombre = "TÚ"
	jugador.add_child(Sonido.new())
	var colores := [Color(0.1, 0.45, 0.95), Color(0.95, 0.4, 0.05), Color(0.6, 0.15, 0.75)]
	var tuya: float = ajustes.velocidad_maxima
	var factores := Datos.factores_rivales(3, clampf(_nivel() / 25.0, 0.0, 1.0))
	for k in 3:
		var rival := _crear_vehiculo(Datos.AUTOS[i].tipo, colores[k], [2.0, -5.0, 5.0][k])
		# Se miden contra tu vehículo con mejoras; a veces uno sale fuerte.
		rival.velocidad_maxima = tuya * factores[k][0]   # sube con tus mejoras
		rival.fuerte = factores[k][1]
		rival.usa_nitro = rival.fuerte or randf() < 0.3
		rival.nombre = NOMBRES[k]
		if Datos.HORARIOS[_hora].noche:
			Efectos.haces(rival, -1.4, 0.0 if moto else 0.65)
		rivales.append(rival)

	var letreros := {"tactil_drift": "PIRUETA" if moto else "FRENO\nMANO"}
	if Datos.HORARIOS[_hora].noche:
		for lado in [-0.5, 0.5]:
			var faro := SpotLight3D.new()
			faro.position = Vector3(lado, 0.8, -1.6)
			faro.rotation_degrees = Vector3(-10, 0, 0)
			faro.light_color = Color(1.0, 0.95, 0.8)
			faro.light_energy = 12.0
			faro.spot_attenuation = 0.5
			faro.spot_range = 45.0
			faro.spot_angle = 34.0
			jugador.add_child(faro)
	_crear_interfaz(letreros)
	_lineas = Efectos.velocidad(self)
	for x in ([0.0] if moto else [-0.6, 0.6]):
		var llama := _bloque(jugador, Vector3(0.3, 0.3, 1.4), Vector3(x, 0.15, 2.3), Datos.color_estela(), true)
		llama.visible = false
		_llamas.append(llama)
	_avisar("NIVEL %d" % (_nivel() + 1), 1.0)
	_seguir(100.0)


# ---------- La pista ----------
func _nivel() -> int:
	return Datos.nivel_moto if moto else Datos.nivel_4x4


func centro(s: float) -> float:
	var curva := sin(s * 0.011 + _fase) * 16.0 + sin(s * 0.029 + _fase * 2.0) * 7.0
	return curva * clampf((s - 30.0) / 60.0, 0.0, 1.0)


func suelo(s: float) -> float:
	var suave := clampf((s - 25.0) / 50.0, 0.0, 1.0) * clampf((LARGO - s) / 50.0, 0.0, 1.0)
	var h := 0.0
	if moto:
		h = sin(s * 0.022 + _fase) * 2.0 + sin(s * 0.19) * 0.22
	else:
		# Montaña: subidas largas, bajadas y piedras.
		h = sin(s * 0.019 + _fase) * 5.0 + sin(s * 0.051 + _fase * 3.0) * 2.0 + sin(s * 0.23) * 0.35
	if not moto:
		# Lavadero (bordos seguidos) y zanjas que hay que cruzar.
		var tramo := fposmod(s + 30.0, 95.0)
		if tramo < 18.0:
			h += absf(sin(tramo * PI / 3.0)) * 0.55
		elif tramo > 60.0 and tramo < 70.0:
			h -= 1.5 * sin(PI * (tramo - 60.0) / 10.0)
	return (h + _obstaculo(s) * (1.0 if moto else 0.8)) * suave


# Cada tramo trae algo distinto, revuelto en cada partida.
func _obstaculo(s: float) -> float:
	var t := fposmod(s, _salto)
	var h := 0.0
	# Montañita corta al empezar el tramo.
	if t > 4.0 and t < 16.0:
		h += 1.6 * pow(sin(PI * (t - 4.0) / 12.0), 2.0)
	match absi(hash([floori(s / _salto), int(_fase * 1000.0)])) % 4:
		0:   # rampa grande
			if t > 36.0 and t < 48.0:
				h += (t - 36.0) / 12.0 * 3.4
			elif t >= 48.0 and t < 51.0:
				h += (51.0 - t) / 3.0 * 3.4
		1:   # cerro redondo
			if t > 22.0 and t < 52.0:
				h += 4.6 * pow(sin(PI * (t - 22.0) / 30.0), 2.0)
		2:   # dos saltos seguidos
			for inicio: float in [22.0, 40.0]:
				if t > inicio and t < inicio + 8.0:
					h += (t - inicio) / 8.0 * 2.4
				elif t >= inicio + 8.0 and t < inicio + 10.0:
					h += (inicio + 10.0 - t) / 2.0 * 2.4
		3:   # seguidilla de lomitas
			if t > 22.0 and t < 53.0:
				h += 1.3 * absf(sin((t - 22.0) * PI / 7.75))
	return h


func _mundo(s: float, x: float, y: float) -> Vector3:
	return Vector3(centro(s) + x, y, -s)


func _crear_terreno() -> void:
	# Franjas a lo ancho: ladera, pista y ladera.
	var lados := [-70.0, -30.0, -12.0, -MEDIO_ANCHO, -MEDIO_ANCHO / 2.0, 0.0, MEDIO_ANCHO / 2.0, MEDIO_ANCHO, 12.0, 30.0, 70.0]
	var tierra: Color = SUELOS[_lugar][0]
	var campo: Color = SUELOS[_lugar][1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var punto := func(s: float, x: float) -> Vector3:
		var fuera := maxf(absf(x) - MEDIO_ANCHO - 1.0, 0.0)
		var relieve := fuera * (0.12 if moto else 0.45) * (0.6 + 0.4 * sin(s * 0.043 + x * 0.21))
		return _mundo(s, x, suelo(s) + relieve)
	var paso := 1.25
	var s := -20.0
	while s < LARGO + 60.0:
		for i in lados.size() - 1:
			var a: float = lados[i]
			var b: float = lados[i + 1]
			var en_pista := absf((a + b) / 2.0) < MEDIO_ANCHO
			var color := tierra if en_pista else campo
			color = color.darkened(0.08 if int(floorf(s / 5.0)) % 2 == 0 else 0.0)
			st.set_color(color)
			for v in [punto.call(s, a), punto.call(s + paso, a), punto.call(s + paso, b),
					punto.call(s, a), punto.call(s + paso, b), punto.call(s, b)]:
				st.add_vertex(v)
		s += paso
	st.generate_normals()
	var nodo := MeshInstance3D.new()
	nodo.mesh = st.commit()
	var m := Materiales.suelo("nieve" if _lugar == "nevado" else "tierra", Color.WHITE)
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	nodo.material_override = m
	add_child(nodo)


# Cordillera a los lados y al final, para que haya horizonte.
func _crear_horizonte() -> void:
	var azar := RandomNumberGenerator.new()
	azar.randomize()
	var roca: Color = Color(0.68, 0.36, 0.22) if _lugar in ["sonora", "canon"] else SUELOS[_lugar][2]
	var nevada := _lugar in ["nevado", "montana"]
	for i in 26:
		var alto := azar.randf_range(50.0, 120.0)
		var s := LARGO * float(i) / 20.0
		var x := azar.randf_range(190.0, 300.0) * (1.0 if i % 2 == 0 else -1.0)
		if i >= 20:   # detrás de la meta
			s = LARGO + azar.randf_range(350.0, 500.0)
			x = (i - 22.5) * 110.0
		var monte := MeshInstance3D.new()
		monte.mesh = Materiales.montana(i % 3, roca, nevada)
		monte.scale = Vector3(alto * 2.2, alto, alto * 2.2)
		monte.position = _mundo(s, x, suelo(minf(s, LARGO)) + alto / 2.0 - 8.0)
		monte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(monte)


func _crear_adornos() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5 if moto else 9
	var arboles: Array[Transform3D] = []
	var rocas: Array[Transform3D] = []
	var rojas: Array[Transform3D] = []
	var blancas: Array[Transform3D] = []
	var s := 0.0
	while s < LARGO + 40.0:
		for lado in [-1.0, 1.0]:
			var lejos := azar.randf_range(12.0, 34.0)
			var x: float = lado * lejos
			var y := suelo(s) + (lejos - 9.0) * (0.06 if moto else 0.25)
			var alto := azar.randf_range(3.0, 7.0)
			arboles.append(Transform3D(Basis().scaled(Vector3(alto * 0.6, alto, alto * 0.6)), _mundo(s, x, y + alto / 2.0)))
			if not moto:
				rocas.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(2.5, 1.6, 2.0) * azar.randf_range(0.5, 1.4)),
					_mundo(s + 4.0, lado * azar.randf_range(9.5, 13.0), suelo(s + 4.0) + 0.6)))
			# Estacas que marcan las orillas.
			var estaca := Transform3D(Basis().scaled(Vector3(0.3, 1.2, 0.3)), _mundo(s, lado * (MEDIO_ANCHO + 0.6), suelo(s) + 0.6))
			if int(s / 8.0) % 2 == 0:
				rojas.append(estaca)
			else:
				blancas.append(estaca)
		s += 8.0
	_plantar(Vegetacion.palmera(SUELOS[_lugar][2].lightened(0.1)) if _lugar == "selva" else Vegetacion.pino(SUELOS[_lugar][2], _lugar == "nevado"), arboles)
	_sembrar(cono(5, 0.5), rocas, Color(0.45, 0.42, 0.4))
	_sembrar(BoxMesh.new(), rojas, Color(0.9, 0.12, 0.1))
	_sembrar(BoxMesh.new(), blancas, Color(0.95, 0.95, 0.92))
	# Arcos de salida y meta.
	for donde: float in [6.0, LARGO]:
		var base := suelo(donde)
		for lado in [-1.0, 1.0]:
			_bloque(self, Vector3(0.6, 6.0, 0.6), _mundo(donde, lado * (MEDIO_ANCHO + 0.5), base + 3.0), Color(0.15, 0.15, 0.18))
		_bloque(self, Vector3(MEDIO_ANCHO * 2.0 + 1.6, 1.2, 0.5), _mundo(donde, 0.0, base + 6.2), Color(1.0, 0.65, 0.1))


# Solo 4x4: rocas que hay que esquivar y charcos de lodo que frenan.
func _crear_dificultades() -> void:
	var s := 90.0
	var rocas: Array[Transform3D] = []
	while s < LARGO - 60.0:
		var x := randf_range(-MEDIO_ANCHO + 1.5, MEDIO_ANCHO - 1.5)
		_piedras.append(Vector2(s, x))
		rocas.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(1.9, 1.2, 1.7)), _mundo(s, x, suelo(s) + 0.45)))
		s += randf_range(32.0, 60.0)
	_sembrar(cono(5, 0.45), rocas, Color(0.34, 0.3, 0.28))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	s = 140.0
	while s < LARGO - 80.0:
		_lodo.append(s)
		var k := 0.0
		while k < 16.0:
			for tramo in 8:
				var puntos: Array[Vector3] = []
				for esquina in [[k, tramo], [k, tramo + 1], [k + 1.0, tramo + 1], [k + 1.0, tramo]]:
					var avance: float = s + esquina[0]
					var lado: float = lerpf(-MEDIO_ANCHO, MEDIO_ANCHO, esquina[1] / 8.0)
					puntos.append(_mundo(avance, lado, suelo(avance) + 0.05))
				# La mancha se adelgaza en las puntas y deja huecos en la orilla.
				var dentro := 1.0 - pow(absf(k - 7.5) / 8.5, 2.0) - pow(absf(tramo - 3.5) / 4.5, 4.0)
				if dentro + randf_range(-0.25, 0.25) > 0.15:
					for n in [0, 1, 2, 0, 2, 3]:
						st.set_normal(Vector3.UP)
						st.add_vertex(puntos[n])
			k += 1.0
		s += randf_range(230.0, 320.0)
	var nodo := MeshInstance3D.new()
	nodo.mesh = st.commit()
	var barro := Materiales.suelo("tierra", Color(0.24, 0.15, 0.08))
	barro.roughness = 0.6
	barro.cull_mode = BaseMaterial3D.CULL_DISABLED
	nodo.material_override = barro
	add_child(nodo)


func _crear_vehiculo(tipo: String, color: Color, x: float, variante := 0) -> Vehiculo:
	var v := Vehiculo.new()
	v.collision_layer = 0
	v.collision_mask = 0
	v.x = x
	add_child(v)
	Modelos.armar(v, tipo, material(color), variante)
	var modelo := v.get_node("Modelo")
	for hijo in modelo.get_children():
		if hijo.name != "Chasis":
			v.ruedas.append(hijo)
	v.position = _mundo(0.0, x, 0.5)
	return v


# ---------- Manejo ----------
func _physics_process(delta: float) -> void:
	tiempo += delta
	if tiempo < 0.0:
		_aviso.text = str(ceili(-tiempo))
		_quita_aviso = 0.2
		return
	if not terminado:
		var lado := float(_pulsa([KEY_D, KEY_RIGHT], "tactil_derecha")) - float(_pulsa([KEY_A, KEY_LEFT], "tactil_izquierda"))
		_mover(jugador, delta, _pulsa([KEY_W, KEY_UP], "tactil_acelerar"), _pulsa([KEY_S, KEY_DOWN], "tactil_frenar"),
			lado, _pulsa([KEY_SPACE], "tactil_drift"), _pulsa([KEY_SHIFT, KEY_N], "tactil_nitro"), true)
		if _pulsa([KEY_R], "tactil_reiniciar"):
			jugador.x = 0.0
	for k in rivales.size():
		var r := rivales[k]
		# Si va muy adelante afloja un poco; si va atrás, aprieta.
		var meta := sin(tiempo * 0.6 + k * 2.0) * 4.0
		for piedra in _piedras:
			if piedra.x > r.s and piedra.x - r.s < 22.0 and absf(piedra.y - meta) < 2.5:
				meta = piedra.y + (-3.0 if piedra.y > 0.0 else 3.0)
		var quiere := r.rapidez < r.velocidad_maxima * clampf(1.0 - (r.s - jugador.s) * 0.0015, 0.99 if r.fuerte else 0.94, 1.04)
		# Algunos sueltan ráfagas de nitro en tramos sueltos.
		var rafaga := r.usa_nitro and fposmod(tiempo + k * 3.7, 11.0) < (2.0 if r.fuerte else 1.2)
		_mover(r, delta, quiere or rafaga, false, clampf(meta - r.x, -1.0, 1.0), false, rafaga, false)

	_seguir(delta)
	for v in [jugador] + rivales:
		if not v.en_aire and v.rapidez > 3.0:
			_huellas.marcar(v, v.altura, 0.0 if moto else 1.0)
	var turbo := jugador.turbo and not terminado
	_lineas.fuerza = move_toward(_lineas.fuerza, 1.0 if turbo else 0.0, delta * 4.0)
	_polvo.position = jugador.position - jugador.global_basis.z * -1.4
	_polvo.emitting = not jugador.en_aire and jugador.rapidez > 8.0
	for llama in _llamas:
		llama.visible = turbo
		llama.scale.z = randf_range(0.7, 1.3)
	camara.fov = lerpf(camara.fov, 90.0 if turbo else 75.0, 1.0 - exp(-6.0 * delta))
	var lugar := 1
	for r in rivales:
		if (r.llegada > 0.0 and (jugador.llegada == 0.0 or r.llegada < jugador.llegada)) or (r.llegada == 0.0 and jugador.llegada == 0.0 and r.s > jugador.s):
			lugar += 1
	_marcador.titulo = "%d.°" % lugar
	_marcador.subtitulo = "Nivel %d" % (_nivel_salida + 1)
	_marcador.filas = [["Meta", "%d m" % maxi(0, int(LARGO - jugador.s))], ["Tiempo", "%.1f s" % maxf(tiempo, 0.0)],
		["Puntos", str(puntos)], ["Recorrido", jugador.s / LARGO, Color(1.0, 0.65, 0.1)]]
	_marcador.lista = _posiciones()
	_marcador.grande = "%d km/h" % roundi(jugador.rapidez * 3.6)
	_marcador.barras = [["Nitro", jugador.nitro, Color(1.0, 0.35, 0.3) if jugador.agotado else Color(0.3, 0.75, 1.0)]]
	if jugador.llegada > 0.0 and not terminado:
		# Entre los dos primeros se pasa de nivel.
		var pasa := lugar <= 2
		if pasa:
			if moto:
				Datos.nivel_moto += 1
			else:
				Datos.nivel_4x4 += 1
		_terminar("%d.° lugar" % lugar, "Puntos de saltos: %d%s" % [puntos, "" if pasa else "\nQueda entre los 2 primeros para subir de nivel"],
			PREMIOS[lugar - 1] + _nivel_salida * 4 + mini(puntos / 100, 80), lugar, "Siguiente nivel" if pasa else "Reintentar", pasa)


# La misma lista de posiciones que en las carreras.
func _posiciones() -> Array:
	var todos: Array = [jugador] + rivales
	todos.sort_custom(func(a, b):
		if (a.llegada > 0.0) != (b.llegada > 0.0):
			return a.llegada > 0.0
		return a.llegada < b.llegada if a.llegada > 0.0 else a.s > b.s)
	var lista := []
	for i in todos.size():
		var nombre: String = todos[i].nombre
		if todos[i] == jugador:
			nombre = (Datos.nombre if Datos.nombre else "TÚ") + "  ◄"
		lista.append("%d.  %s" % [i + 1, nombre])
	return lista


func _mover(v: Vehiculo, delta: float, gas: bool, freno: bool, lado: float, pirueta: bool, turbo: bool, es_jugador: bool) -> void:
	v.caido = maxf(v.caido - delta, 0.0)
	if v.caido > 0.0:
		gas = false
		lado = 0.0
	var pendiente := (suelo(v.s + 0.5) - suelo(v.s - 0.5))
	var tope := v.velocidad_maxima
	if v.nitro <= 0.0:
		v.agotado = true
	elif v.nitro >= 0.3 and not turbo:
		v.agotado = false
	v.turbo = turbo and gas and not v.agotado
	if v.turbo:
		tope *= 1.35
		v.nitro = maxf(v.nitro - gasto_nitro * delta, 0.0)
	else:
		v.nitro = minf(v.nitro + recarga * 0.35 * delta, 1.0)
	if not v.en_aire:
		var empuje := aceleracion * (1.8 if v.turbo else 1.0)
		if gas:
			v.rapidez = move_toward(v.rapidez, tope, empuje * delta)
		elif freno:
			v.rapidez = move_toward(v.rapidez, 0.0, frenado * delta)
		else:
			v.rapidez = move_toward(v.rapidez, 0.0, 6.0 * delta)
		# Cuesta arriba frena, cuesta abajo empuja (menos en 4x4).
		v.rapidez = clampf(v.rapidez - pendiente * (9.0 if moto else 6.0) * delta, 0.0, tope * 1.15)
		v.derrapando = pirueta and not moto and v.rapidez > 10.0
		if v.derrapando:
			v.rapidez = move_toward(v.rapidez, 0.0, 12.0 * delta)
	var giro := manejo * (giro_derrape + 0.2 if v.derrapando else 1.0)
	v.x += lado * giro * 4.5 * clampf(v.rapidez / 12.0, 0.0, 1.0) * delta * (0.4 if v.en_aire else 1.0)
	if absf(v.x) > MEDIO_ANCHO - 1.0:
		v.x = clampf(v.x, -(MEDIO_ANCHO - 1.0), MEDIO_ANCHO - 1.0)
		v.rapidez *= 1.0 - 0.8 * delta   # la orilla frena

	if not v.en_aire:
		for charco in _lodo:
			if v.s > charco and v.s < charco + 16.0:
				v.rapidez = move_toward(v.rapidez, tope * 0.7, 30.0 * delta) if v.rapidez > tope * 0.7 else v.rapidez
		for piedra in _piedras:
			if absf(v.s - piedra.x) < 1.2 and absf(v.x - piedra.y) < 1.7 and v.rapidez > 9.0:
				v.rapidez *= 0.55
				if es_jugador:
					_avisar("¡Roca!", 0.6)

	var antes := suelo(v.s)
	v.s += v.rapidez * delta
	var piso := suelo(v.s)
	var vy := v.vy - GRAVEDAD * delta
	var altura := v.altura + vy * delta
	if altura > piso + 0.06:
		# En el aire.
		if not v.en_aire:
			# La moto sale volando; la camioneta pesa y se queda más abajo.
			if v.vy > 0.0:
				vy = v.vy * (SALTO_MOTO if moto else SALTO_4X4) - GRAVEDAD * delta
				altura = v.altura + vy * delta
			v.en_aire = true
			v.tiempo_aire = 0.0
			v.vuelta = 0.0
			v.alto = 0.0
			v.salto_nitro = v.turbo
		v.alto = maxf(v.alto, altura - piso)
		v.tiempo_aire += delta
		v.altura = altura
		v.vy = vy
		if pirueta and moto:
			v.cabeceo += 6.5 * delta
			v.vuelta += 6.5 * delta
		else:
			var camino := atan2(v.vy, maxf(v.rapidez, 8.0)) * 0.6
			v.cabeceo = lerp_angle(v.cabeceo, camino, 1.0 - exp(-5.0 * delta))
	else:
		if v.en_aire:
			_aterrizar(v, atan(pendiente), es_jugador)
		v.altura = piso
		v.vy = (piso - antes) / delta
		v.cabeceo = lerp_angle(v.cabeceo, atan(pendiente), 1.0 - exp(-14.0 * delta))

	if v.llegada == 0.0 and v.s >= LARGO:
		v.llegada = tiempo

	var rumbo := -atan(centro(v.s + 1.0) - centro(v.s)) - lado * 0.25
	v.position = _mundo(v.s, v.x, v.altura + 0.5)
	v.rotation = Vector3.ZERO
	v.basis = Basis(Vector3.UP, rumbo) * Basis(Vector3.RIGHT, v.cabeceo)
	if moto:
		v.basis = v.basis * Basis(Vector3.BACK, -lado * 0.35)
	elif not v.en_aire:
		v.basis = v.basis * Basis(Vector3.BACK, sin(v.s * 0.55 + v.x) * 0.07 * clampf(v.rapidez / 15.0, 0.0, 1.0))
	if v.caido > 0.0:
		v.basis = v.basis * Basis(Vector3.BACK, 1.2)
	v.velocity = Vector3(0, 0, -v.rapidez)
	# La carrocería rebota sobre las ruedas al caer; con nitro la moto levanta el morro.
	v.rebote += (-v.hundido * 150.0 - v.rebote * 10.0) * delta
	v.hundido = clampf(v.hundido + v.rebote * delta, -0.28, 0.16)
	var chasis := v.get_node("Modelo/Chasis") as Node3D
	chasis.position.y = v.hundido
	if moto:
		var modelo := v.get_node("Modelo") as Node3D
		modelo.rotation.x = lerp_angle(modelo.rotation.x, 0.22 if v.turbo and not v.en_aire else 0.0, 1.0 - exp(-6.0 * delta))
	for rueda in v.ruedas:
		rueda.rotate_x(-v.rapidez * 1.8 * delta)


func _aterrizar(v: Vehiculo, angulo: float, es_jugador: bool) -> void:
	v.en_aire = false
	v.rebote = -minf(-v.vy * 0.22, 2.6)
	var desvio := absf(wrapf(v.cabeceo - angulo, -PI, PI))
	if moto and desvio > 1.0:
		v.caido = 1.3
		v.rapidez *= 0.25
		if es_jugador:
			_avisar("¡Caída!")
	elif es_jugador and v.tiempo_aire > 0.45:
		var giros := roundi(v.vuelta / TAU)
		# Más largo y más alto vale más; con nitro, el doble.
		var ganados := int((v.tiempo_aire * 100.0 + v.alto * 30.0) * (2.0 if v.salto_nitro else 1.0)) + giros * 500
		puntos += ganados
		var nombre := "¡Salto con nitro x2!" if v.salto_nitro else ("¡Gran salto!" if v.alto > 2.5 else "¡Salto!")
		if giros > 0:
			nombre = "¡%d vuelta%s!" % [giros, "" if giros == 1 else "s"]
		_avisar("%s  +%d" % [nombre, ganados], 1.2)
	v.cabeceo = angulo


func _seguir(delta: float) -> void:
	var atras := 8.5 if moto else 11.0
	var meta := _mundo(jugador.s - atras, jugador.x * 0.7, maxf(jugador.altura, suelo(jugador.s - atras)) + 4.0)
	camara.position = camara.position.lerp(meta, 1.0 - exp(-8.0 * delta))
	camara.look_at(_mundo(jugador.s + 6.0, jugador.x * 0.8, jugador.altura + 1.0))
