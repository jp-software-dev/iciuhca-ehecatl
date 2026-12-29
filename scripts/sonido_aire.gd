extends Node

# Sonidos del modo aéreo, sintetizados por código (recurso propio): motor de
# jet o aspas de helicóptero, metralleta, misil, explosión y aviso de mira.
const FRECUENCIA := 22050
const Ajustes := preload("res://scripts/ajustes.gd")

var _motor: AudioStreamPlayer
var _sonidos := {}   # nombre -> reproductor
var _heli := false


func _init(heli := false) -> void:
	_heli = heli


func _ready() -> void:
	Ajustes.preparar()
	_motor = _reproductor(_onda_motor(), true)
	_motor.volume_linear = 0.35
	_motor.bus = "Motor"
	_motor.play()
	# [duración, suavizado del ruido, caída, tono, peso del tono, volumen]
	var recetas := {
		"disparo": [0.09, 0.7, 40.0, 180.0, 0.5, 0.35],
		"misil": [0.7, 0.25, 4.0, 90.0, 0.3, 0.8],
		"explosion": [0.9, 0.08, 4.5, 55.0, 0.7, 1.0],
		"golpe": [0.2, 0.3, 18.0, 120.0, 0.8, 0.7],
		"mira": [0.14, 0.0, 12.0, 1240.0, 1.0, 0.3],
	}
	for nombre in recetas:
		var r: Array = recetas[nombre]
		var sonido := _reproductor(_onda_golpe(r[0], r[1], r[2], r[3], r[4]), false)
		sonido.volume_linear = r[5]
		sonido.max_polyphony = 4
		sonido.bus = "Efectos"
		_sonidos[nombre] = sonido


func tocar(nombre: String) -> void:
	_sonidos[nombre].play()


# fuerza: 0 quieto, 1 a fondo, más con turbo.
func motor(fuerza: float) -> void:
	_motor.pitch_scale = 0.75 + 0.45 * fuerza


func callar() -> void:
	_motor.stop()


func _onda_motor() -> PackedFloat32Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	var m := PackedFloat32Array()
	m.resize(FRECUENCIA)
	var suave := 0.0
	for i in m.size():
		var t := float(i) / FRECUENCIA
		suave = lerpf(suave, azar.randf_range(-1.0, 1.0), 0.12 if _heli else 0.3)
		if _heli:
			# Aspas: golpes de aire 11 veces por segundo.
			var golpe := pow(0.5 + 0.5 * sin(TAU * 11.0 * t), 6.0)
			m[i] = (suave * 2.2 + sin(TAU * 62.0 * t) * 0.5) * golpe + sin(TAU * 310.0 * t) * 0.05
		else:
			m[i] = suave * 0.9 + sin(TAU * 98.0 * t) * 0.18 + sin(TAU * 1480.0 * t) * 0.05
	return m


func _onda_golpe(largo: float, suavizado: float, caida: float, tono: float, peso: float) -> PackedFloat32Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	var m := PackedFloat32Array()
	m.resize(int(FRECUENCIA * largo))
	var suave := 0.0
	for i in m.size():
		var t := float(i) / FRECUENCIA
		suave = lerpf(suave, azar.randf_range(-1.0, 1.0), suavizado)
		var ruido := suave * (1.6 if suavizado > 0.0 else 0.0)
		m[i] = (ruido + sin(TAU * tono * t) * peso) * exp(-caida * t)
	return m


func _reproductor(muestras: PackedFloat32Array, repetir: bool) -> AudioStreamPlayer:
	var datos := PackedByteArray()
	datos.resize(muestras.size() * 2)
	for i in muestras.size():
		datos.encode_s16(i * 2, int(clampf(muestras[i], -1.0, 1.0) * 32767.0))
	var onda := AudioStreamWAV.new()
	onda.format = AudioStreamWAV.FORMAT_16_BITS
	onda.mix_rate = FRECUENCIA
	onda.data = datos
	if repetir:
		onda.loop_mode = AudioStreamWAV.LOOP_FORWARD
		onda.loop_end = muestras.size()
	var reproductor := AudioStreamPlayer.new()
	reproductor.stream = onda
	add_child(reproductor)
	return reproductor
