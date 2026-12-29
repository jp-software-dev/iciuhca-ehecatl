extends Label

# Marcador de manejo: junta posición, tiempos, velocidad y nitro.
const Marcador := preload("res://scripts/marcador.gd")
const NITRO := Color(0.3, 0.75, 1.0)
const SIN_NITRO := Color(1.0, 0.35, 0.3)

@export var auto: CharacterBody3D
@export var cronometro: Node   # opcional: la arena de pruebas no tiene

var _marcador: Control


func _ready() -> void:
	_marcador = Marcador.new()
	get_parent().add_child.call_deferred(_marcador)


func _process(_delta: float) -> void:
	_marcador.grande = "%d km/h" % int(Vector2(auto.velocity.x, auto.velocity.z).length() * 3.6)
	_marcador.chico = "Drift %d" % int(auto.puntos_drift) if auto.derrapando else ""
	_marcador.barras = [["Nitro", auto.nitro, SIN_NITRO if auto.agotado else NITRO]]
	var filas: Array = []
	if cronometro:
		filas = [
			["Tiempo", _formato(cronometro.tiempo) if cronometro.corriendo else "--"],
			["Última", _formato(cronometro.ultimo) if cronometro.ultimo > 0.0 else "--"],
			["Mejor", _formato(cronometro.mejor) if cronometro.mejor > 0.0 else "--"],
		]
	var carrera := get_tree().get_first_node_in_group("competencia")
	if carrera:
		_marcador.titulo = "%d.°" % carrera.lugar
		_marcador.subtitulo = carrera.detalle
		_marcador.lista = carrera.tabla().split("\n")
		filas.append(["Pista", preload("res://scripts/datos.gd").pista.get("estilo", "")])
	_marcador.filas = filas


# minutos:segundos.centésimas
func _formato(segundos: float) -> String:
	var c := roundi(segundos * 100.0)
	return "%d:%02d.%02d" % [c / 6000, (c / 100) % 60, c % 100]
