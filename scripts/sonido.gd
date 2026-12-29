extends Node

# Sonidos del auto, sintetizados por código (recurso propio, sin archivos externos).
# Va como hijo del auto.
@export_range(0.0, 1.0) var volumen_motor := 0.5
@export_range(0.0, 1.0) var volumen_derrape := 0.5
@export_range(0.0, 1.0) var volumen_choque := 0.9
@export var golpe_minimo := 4.0   # m/s perdidos de golpe para que suene

const FRECUENCIA := 22050
const Ajustes := preload("res://scripts/ajustes.gd")

@onready var auto: CharacterBody3D = get_parent()

var _motor: AudioStreamPlayer
var _derrape: AudioStreamPlayer
var _choque: AudioStreamPlayer
var _rapidez_antes := 0.0


func _ready() -> void:
	Ajustes.preparar()
	_motor = _reproductor(_onda_motor(), true)
	_derrape = _reproductor(_onda_derrape(), true)
	_choque = _reproductor(_onda_choque(), false)
	_derrape.volume_linear = 0.0
	_motor.bus = "Motor"
	_derrape.bus = "Efectos"
	_choque.bus = "Efectos"
	_motor.play()
	_derrape.play()


func _physics_process(delta: float) -> void:
	var rapidez := Vector2(auto.velocity.x, auto.velocity.z).length()

	# Motor: el tono sube con la velocidad y "cambia de marcha" 3 veces.
	var r := clampf(rapidez / auto.velocidad_maxima, 0.0, 1.0)
	var marcha := minf(floorf(r * 4.0), 3.0)
	var tono := 0.8 + r * 1.3 + (r * 4.0 - marcha) * 0.45
	_motor.pitch_scale = lerpf(_motor.pitch_scale, tono, 1.0 - exp(-10.0 * delta))
	_motor.volume_linear = volumen_motor * (0.55 + 0.45 * r)

	var meta := volumen_derrape if auto.derrapando else 0.0
	_derrape.volume_linear = move_toward(_derrape.volume_linear, meta, 4.0 * delta)

	var perdida := _rapidez_antes - rapidez
	if auto.is_on_wall() and perdida > golpe_minimo and not _choque.playing:
		_choque.volume_linear = volumen_choque * clampf(perdida / 15.0, 0.3, 1.0)
		_choque.play()
	_rapidez_antes = rapidez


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


# 1 segundo con frecuencias enteras: se repite sin cortes.
func _onda_motor() -> PackedFloat32Array:
	var m := PackedFloat32Array()
	m.resize(FRECUENCIA)
	for i in m.size():
		var t := float(i) / FRECUENCIA
		var v := 0.0
		for armonico in range(1, 7):
			v += sin(TAU * 55.0 * armonico * t) / armonico
		m[i] = v * 0.3 * (0.75 + 0.25 * sin(TAU * 28.0 * t))
	return m


# Chirrido: ruido suavizado más dos tonos agudos.
func _onda_derrape() -> PackedFloat32Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1
	var m := PackedFloat32Array()
	m.resize(FRECUENCIA)
	var suave := 0.0
	for i in m.size():
		var t := float(i) / FRECUENCIA
		suave = lerpf(suave, azar.randf_range(-1.0, 1.0), 0.45)
		var tono := sin(TAU * 910.0 * t + 2.0 * sin(TAU * 7.0 * t)) + 0.6 * sin(TAU * 1370.0 * t)
		m[i] = suave * 0.35 + tono * 0.12
	return m


# Golpe: ruido grave que se apaga rápido.
func _onda_choque() -> PackedFloat32Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = 2
	var m := PackedFloat32Array()
	m.resize(int(FRECUENCIA * 0.4))
	var suave := 0.0
	for i in m.size():
		var t := float(i) / FRECUENCIA
		suave = lerpf(suave, azar.randf_range(-1.0, 1.0), 0.2)
		m[i] = (suave * 1.2 + sin(TAU * 70.0 * t) * 0.6) * exp(-12.0 * t)
	return m
