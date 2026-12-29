extends Label

@export var auto: CharacterBody3D
@export var cronometro: Node   # opcional: la arena de pruebas no tiene


func _process(_delta: float) -> void:
	var kmh := int(Vector2(auto.velocity.x, auto.velocity.z).length() * 3.6)
	text = "%d km/h\nNitro: %d%%\nDrift: %d" % [kmh, roundi(auto.nitro * 100.0), int(auto.puntos_drift)]
	if cronometro:
		text += "\nTiempo: %s\nÚltima: %s\nMejor: %s" % [
			_formato(cronometro.tiempo) if cronometro.corriendo else "--",
			_formato(cronometro.ultimo) if cronometro.ultimo > 0.0 else "--",
			_formato(cronometro.mejor) if cronometro.mejor > 0.0 else "--",
		]


# minutos:segundos.centésimas
func _formato(segundos: float) -> String:
	var c := roundi(segundos * 100.0)
	return "%d:%02d.%02d" % [c / 6000, (c / 100) % 60, c % 100]
