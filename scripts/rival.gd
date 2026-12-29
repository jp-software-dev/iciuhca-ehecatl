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

var _carril_meta := 0.0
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
	_colocar()


# "otros" es una lista de [s, carril, rapidez] de los demás autos.
func avanzar(delta: float, otros: Array) -> void:
	if en_atajo:
		_por_atajo(delta)
		return
	# ¿Viene curva? Compara la dirección de aquí con la de más adelante.
	var giro := absf(trazado.tangente(s).angle_to(trazado.tangente(s + rapidez * 0.6 + 6.0)))
	var meta := velocidad_maxima * (0.62 if giro > 0.25 else 1.0)

	for otro in otros:
		var delante := wrapf(otro[0] - s, -trazado.largo / 2.0, trazado.largo / 2.0)
		if delante > 0.0 and delante < 10.0 and absf(otro[1] - carril) < 2.6:
			_carril_meta = otro[1] - 3.6 if otro[1] > 0.0 else otro[1] + 3.6
			if delante < 5.5:
				meta = minf(meta, otro[2])

	rapidez = move_toward(rapidez, meta, (12.0 if meta > rapidez else 26.0) * delta)
	carril = move_toward(carril, clampf(_carril_meta, -4.5, 4.5), 5.0 * delta)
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
