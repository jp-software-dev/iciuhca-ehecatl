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

var _carril_meta := 0.0
var _y := 0.0    # altura sobre el piso (rampas)
var _vy := 0.0


func iniciar(donde: Vector2) -> void:
	s = trazado.s_de(donde)
	if s > trazado.largo / 2.0:
		s -= trazado.largo   # detrás de la línea
	carril = (donde - trazado.punto(s)).dot(trazado.tangente(s).orthogonal())
	_carril_meta = carril
	_colocar()


# "otros" es una lista de [s, carril, rapidez] de los demás autos.
func avanzar(delta: float, otros: Array) -> void:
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

	# Sube las rampas y salta al terminar.
	var p: Vector2 = trazado.punto(s) + trazado.tangente(s).orthogonal() * carril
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
	var direccion: Vector2 = trazado.tangente(s)
	var p: Vector2 = trazado.punto(s) + direccion.orthogonal() * carril
	transform = Transform3D(Basis(Vector3.UP, atan2(-direccion.x, -direccion.y)), Vector3(p.x, 0.5 + _y, p.y))
