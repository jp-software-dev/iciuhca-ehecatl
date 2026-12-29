extends AnimatableBody3D

# Auto rival: sigue la calle, frena en las curvas y rebasa por un lado.
# Lo mueve competencia.gd.
var trazado
var circuito: Node3D
var s := 0.0          # metros recorridos desde la salida (crece cada vuelta)
var carril := 0.0     # metros hacia un lado del centro
var rapidez := 0.0
var velocidad_maxima := 22.0
var terminado := 0.0  # tiempo en que llegó a la meta; 0 = sigue corriendo
var atajo: Array = []          # [entrada, salida]
var probabilidad_atajo := 0.08 # cada vez que pasa por la entrada
var en_atajo := false
# Personalidad: la pone competencia.gd.
var nombre := ""
var habilidad := 0.5     # 0 a 1: frena más tarde y traza mejor las curvas
var ventaja := 0.0       # metros por delante del jugador (negativo = detrás)
var nitro := 0.5
var usando_nitro := false
var derrapando := false

var _carril_meta := 0.0
var _carril_casa := 0.0
var _y := 0.0    # altura sobre el piso (rampas)
var _vy := 0.0
var _recorrido_atajo := 0.0
var _s_entrada := 0.0
var _desde_entrada := -1.0     # metros desde la entrada en el cuadro anterior
var _desfase := Vector2.ZERO   # suaviza la entrada y la salida del atajo


func iniciar(donde: Vector2) -> void:
	s = trazado.s_de(donde)
	if s > trazado.largo / 2.0:
		s -= trazado.largo   # detrás de la línea
	carril = (donde - trazado.punto(s)).dot(trazado.tangente(s).orthogonal())
	_carril_meta = carril
	_carril_casa = carril * 0.6
	_colocar()


# "otros" es una lista de [s, carril, rapidez] de los demás autos.
func avanzar(delta: float, otros: Array) -> void:
	if en_atajo:
		_por_atajo(delta)
		return
	# Lee la pista por delante: frena justo a tiempo para cada curva.
	# Si va muy adelante afloja un poco y si va atrás aprieta (carreras cerradas).
	var tope := velocidad_maxima * clampf(1.0 - ventaja * 0.0012, 0.94, 1.07)
	var meta := tope
	var curva := 0.0   # hacia qué lado gira la próxima curva
	for lejos: float in [4.0, 12.0, 22.0, 34.0]:
		var antes: Vector2 = trazado.tangente(s + lejos - 4.0)
		var despues: Vector2 = trazado.tangente(s + lejos + 4.0)
		if absf(antes.angle_to(despues)) > 0.2:
			var en_curva := tope * (0.6 + 0.2 * habilidad)
			meta = minf(meta, sqrt(en_curva * en_curva + 2.0 * 20.0 * maxf(lejos - 6.0, 0.0)))
			if curva == 0.0:
				curva = signf((despues - antes).dot(antes.orthogonal()))

	# Trazada: se pega al lado de adentro de la curva; en recta vuelve a su carril.
	_carril_meta = curva * 3.6 * habilidad if curva != 0.0 else _carril_casa

	# Nitro solo en rectas.
	usando_nitro = curva == 0.0 and nitro > (0.0 if usando_nitro else 0.6)
	if usando_nitro:
		nitro = maxf(nitro - 0.4 * delta, 0.0)
		meta *= 1.18
	else:
		nitro = minf(nitro + (0.03 + 0.05 * habilidad) * delta, 1.0)

	# Rebasa: si tiene a alguien delante en su carril, busca el hueco.
	for otro in otros:
		var delante := wrapf(otro[0] - s, -trazado.largo / 2.0, trazado.largo / 2.0)
		if delante > 0.0 and delante < 12.0 and absf(otro[1] - carril) < 2.6:
			_carril_meta = otro[1] - 3.6 if otro[1] > 0.0 else otro[1] + 3.6
			if delante < 5.0:
				meta = minf(meta, otro[2] + 1.0)

	derrapando = curva != 0.0 and rapidez > velocidad_maxima * 0.72 and habilidad > 0.55
	rapidez = move_toward(rapidez, meta, (14.0 if meta > rapidez else 28.0) * delta)
	carril = move_toward(carril, clampf(_carril_meta, -4.6, 4.6), (4.0 + 3.0 * habilidad) * delta)
	s += rapidez * delta
	_decidir_atajo()
	_subir_y_colocar(delta)


func _por_atajo(delta: float) -> void:
	var largo: float = atajo[0].distance_to(atajo[1])
	# Metros de pista que se ahorra.
	var salto := fposmod(trazado.s_de(atajo[1]) - trazado.s_de(atajo[0]), trazado.largo)
	rapidez = move_toward(rapidez, velocidad_maxima * 0.85, 12.0 * delta)
	carril = move_toward(carril, 0.0, 4.0 * delta)
	_carril_meta = carril
	_recorrido_atajo = minf(_recorrido_atajo + rapidez * delta, largo)
	s = _s_entrada + salto * _recorrido_atajo / largo   # avance para las posiciones
	if _recorrido_atajo >= largo:
		var antes := _punto_en_mapa()
		en_atajo = false
		_desde_entrada = -1.0
		_desfase += antes - _punto_en_mapa()
	_subir_y_colocar(delta)


# Al pasar por la entrada, a veces toma el atajo.
func _decidir_atajo() -> void:
	if atajo.is_empty():
		return
	var entrada: float = trazado.s_de(atajo[0])
	var desde := fposmod(s - entrada, trazado.largo)
	var acaba_de_pasar: bool = _desde_entrada > trazado.largo / 2.0 and desde < trazado.largo / 2.0
	_desde_entrada = desde
	if not acaba_de_pasar or s < 0.0 or randf() >= probabilidad_atajo:
		return
	var antes := _punto_en_mapa()
	en_atajo = true
	_s_entrada = s - desde
	_recorrido_atajo = desde
	_desfase += antes - _punto_en_mapa()


# Lugar sobre la calle o sobre el atajo, sin suavizado.
func _punto_en_mapa() -> Vector2:
	if en_atajo:
		var d: Vector2 = (atajo[1] - atajo[0]).normalized()
		return atajo[0] + d * _recorrido_atajo + d.orthogonal() * clampf(carril, -2.5, 2.5)
	return trazado.punto(s) + trazado.tangente(s).orthogonal() * carril


func _subir_y_colocar(delta: float) -> void:
	_desfase = _desfase.move_toward(Vector2.ZERO, 12.0 * delta)

	# Sube las rampas y salta al terminar.
	var p := _punto_en_mapa()
	var suelo: float = circuito.altura(p)
	if suelo >= _y:
		_vy = minf((suelo - _y) / delta, 8.0)
		_y = suelo
	else:
		_vy -= 21.6 * delta
		_y = maxf(suelo, _y + _vy * delta)
	_colocar()


# Se hace a un lado cuando el jugador lo alcanza.
func apartar(direccion: float, delta: float) -> void:
	carril = clampf(carril + direccion * 8.0 * delta, -5.2, 5.2)
	_carril_meta = carril


func _colocar() -> void:
	var direccion: Vector2 = (atajo[1] - atajo[0]).normalized() if en_atajo else trazado.tangente(s)
	var p: Vector2 = _punto_en_mapa() + _desfase
	transform = Transform3D(Basis(Vector3.UP, atan2(-direccion.x, -direccion.y)), Vector3(p.x, 0.5 + _y, p.y))
