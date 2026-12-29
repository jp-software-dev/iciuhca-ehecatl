extends RefCounted

# Volúmenes del juego. Cada tipo de sonido va por su propio canal de audio.
const CANALES := ["Musica", "Motor", "Efectos"]
const RUTA := "user://ajustes.cfg"

static var volumen := {"Musica": 0.6, "Motor": 0.8, "Efectos": 0.9}
static var activo := {"Musica": true, "Motor": true, "Efectos": true}
static var _listo := false


static func preparar() -> void:
	if not _listo:
		_listo = true
		var archivo := ConfigFile.new()
		if archivo.load(RUTA) == OK:
			for canal in CANALES:
				volumen[canal] = archivo.get_value("volumen", canal, volumen[canal])
				activo[canal] = archivo.get_value("activo", canal, true)
		for canal in CANALES:
			if AudioServer.get_bus_index(canal) < 0:
				AudioServer.add_bus()
				AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
	aplicar()


static func aplicar() -> void:
	for canal in CANALES:
		var i := AudioServer.get_bus_index(canal)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volumen[canal], 0.001)))
		AudioServer.set_bus_mute(i, not activo[canal] or volumen[canal] <= 0.0)


static func guardar() -> void:
	aplicar()
	var archivo := ConfigFile.new()
	for canal in CANALES:
		archivo.set_value("volumen", canal, volumen[canal])
		archivo.set_value("activo", canal, activo[canal])
	archivo.save(RUTA)
