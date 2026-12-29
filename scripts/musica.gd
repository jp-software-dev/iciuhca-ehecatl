extends Node

# Música de fondo (autoload): tranquila en los menús y movida al correr.
const Ajustes := preload("res://scripts/ajustes.gd")
const MENUS := ["res://escenas/menu.tscn", "res://escenas/tienda.tscn"]

var _reproductor: AudioStreamPlayer
var _pistas := {}
var _actual := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Ajustes.preparar()
	for nombre in ["menu", "carrera"]:
		var onda: AudioStreamWAV = load("res://musica/%s.wav" % nombre)
		onda.loop_mode = AudioStreamWAV.LOOP_FORWARD
		onda.loop_end = int(onda.get_length() * onda.mix_rate)
		_pistas[nombre] = onda
	_reproductor = AudioStreamPlayer.new()
	_reproductor.bus = "Musica"
	add_child(_reproductor)
	_reproductor.finished.connect(_reproductor.play)


func _process(_delta: float) -> void:
	var escena := get_tree().current_scene
	if escena == null:
		return
	var toca := "menu" if escena.scene_file_path in MENUS else "carrera"
	if toca != _actual:
		_actual = toca
		_reproductor.stream = _pistas[toca]
		# Corriendo va más bajita para que se oigan los motores.
		_reproductor.volume_linear = 0.7 if toca == "menu" else 0.45
		_reproductor.play()
