extends CharacterBody3D

signal reiniciado

# Ajusta estos valores en el Inspector para cambiar el manejo.
@export var aceleracion := 18.0
@export var frenado := 30.0
@export var velocidad_maxima := 30.0
@export var reversa_maxima := 10.0
@export var friccion := 6.0
@export var giro := 2.2
@export var agarre := 8.0
@export var agarre_derrape := 1.5
@export var giro_derrape := 1.4
@export var gasto_nitro := 0.4   # parte del tanque que se gasta por segundo
@export var recarga_nitro := 0.04
# 0: un solo jugador (WASD o flechas). En pantalla dividida: 1 = WASD, 2 = flechas.
@export var jugador := 0

var puntos_drift := 0.0
var derrapando := false
var nitro := 0.5            # de 0 a 1; se recarga solo y más rápido al derrapar
var usando_nitro := false
var agotado := false        # tanque vacío: espera a que se recupere
var _subida := 0.0          # velocidad vertical al ir subiendo una rampa
# Donde aparece el auto al presionar R.
var reaparicion := Transform3D(Basis(), Vector3(0, 1, 0))


func _physics_process(delta: float) -> void:
	var avanzar := _control(KEY_W, KEY_UP, "tactil_acelerar")
	var atras := _control(KEY_S, KEY_DOWN, "tactil_frenar")
	var volante := _control(KEY_A, KEY_LEFT, "tactil_izquierda") - _control(KEY_D, KEY_RIGHT, "tactil_derecha")
	var freno_mano := _tecla([KEY_SPACE], [KEY_ENTER, KEY_KP_ENTER]) or _tocando("tactil_drift")

	# Nitro: Shift o N (jugador 2: Ctrl derecho o punto).
	var pide_nitro := _tecla([KEY_SHIFT, KEY_N], [KEY_CTRL, KEY_PERIOD]) or _tocando("tactil_nitro")
	# Si el tanque se vacía hay que dejar que junte algo antes de usarlo otra vez.
	if nitro <= 0.0:
		agotado = true
	elif nitro >= 0.3 and not pide_nitro:   # hay que soltar el botón
		agotado = false
	usando_nitro = pide_nitro and avanzar > 0.0 and not agotado
	if usando_nitro:
		nitro -= gasto_nitro * delta
	else:
		nitro += (recarga_nitro * 0.35 + (0.07 if derrapando else 0.0)) * delta
	nitro = clampf(nitro, 0.0, 1.0)

	var frente := -global_transform.basis.z
	var rapidez := velocity.dot(frente)

	# Girar: solo si el auto se mueve, y al revés en reversa.
	var fuerza_giro := clampf(absf(rapidez) / 8.0, 0.0, 1.0)
	if freno_mano:
		fuerza_giro *= giro_derrape
	rotate_y(volante * giro * fuerza_giro * signf(rapidez) * delta)

	# Separar la velocidad en "hacia el frente" y "de lado".
	frente = -global_transform.basis.z
	var plana := Vector3(velocity.x, 0.0, velocity.z)
	var adelante := plana.dot(frente)
	var lateral := plana - frente * adelante

	# Las calaveras se encienden fuerte al frenar.
	var frenos: StandardMaterial3D = get_meta("freno", null)
	if frenos:
		var frenando := freno_mano or (atras > 0.0 and adelante > 0.5)
		frenos.albedo_color = Color(0.9, 0.05, 0.05) * (3.0 if frenando else 1.0)

	if avanzar > 0.0:
		var tope := velocidad_maxima * (1.35 if usando_nitro else 1.0)
		var empuje := aceleracion * (2.0 if usando_nitro else 1.0)
		adelante = move_toward(adelante, tope, empuje * delta)
	elif atras > 0.0:
		var tasa := frenado if adelante > 0.0 else aceleracion
		adelante = move_toward(adelante, -reversa_maxima, tasa * delta)
	else:
		adelante = move_toward(adelante, 0.0, friccion * delta)

	# Menos agarre = más derrape.
	var agarre_actual := agarre_derrape if freno_mano else agarre
	lateral = lateral.lerp(Vector3.ZERO, 1.0 - exp(-agarre_actual * delta))

	var nueva := frente * adelante + lateral
	velocity.x = nueva.x
	velocity.z = nueva.z
	if not is_on_floor():
		velocity += get_gravity() * 2.2 * delta   # caída rápida, estilo arcade

	move_and_slide()

	# Al salir de una rampa, el auto conserva el impulso hacia arriba.
	if is_on_floor():
		_subida = get_real_velocity().y if get_floor_normal().y < 0.995 else 0.0
	elif _subida > 1.0:
		velocity.y = minf(_subida * 1.2, 9.0)
		_subida = 0.0

	derrapando = lateral.length() > 4.0 and is_on_floor()
	if derrapando:
		puntos_drift += lateral.length() * delta * 10.0

	if Input.is_physical_key_pressed(KEY_R) or _tocando("tactil_reiniciar"):
		transform = reaparicion
		velocity = Vector3.ZERO
		puntos_drift = 0.0
		nitro = 0.5
		_subida = 0.0
		reiniciado.emit()


# 1.0 si se presiona alguna de las dos teclas o el botón táctil.
func _control(a: Key, b: Key, accion: String) -> float:
	return 1.0 if _tecla([a], [b]) or _tocando(accion) else 0.0


# Las teclas del primer grupo son del jugador 1 y las del segundo, del 2.
func _tecla(uno: Array, dos: Array) -> bool:
	var teclas := uno + dos if jugador == 0 else (uno if jugador == 1 else dos)
	return teclas.any(func(k: Key): return Input.is_physical_key_pressed(k))


# Las acciones táctiles las crea tactil.gd; sin ese nodo, solo hay teclado.
func _tocando(accion: String) -> bool:
	return InputMap.has_action(accion) and Input.is_action_pressed(accion)
