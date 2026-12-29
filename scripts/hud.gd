extends Label

# Marcador de manejo: velocidad y nitro abajo al centro; tiempos arriba a la
# derecha. Posición y vueltas los pone competencia.gd arriba a la izquierda.
@export var auto: CharacterBody3D
@export var cronometro: Node   # opcional: la arena de pruebas no tiene

var _nitro: ProgressBar
var _drift: Label
var _tiempos: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	offset_left = -120
	offset_right = 120
	offset_top = -84
	offset_bottom = -34
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_vestir(self, 40)

	_nitro = ProgressBar.new()
	_nitro.show_percentage = false
	_nitro.max_value = 1.0
	_nitro.step = 0.0
	for parte in [["background", Color(0, 0, 0, 0.55)], ["fill", Color(0.3, 0.75, 1.0)]]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = parte[1]
		caja.set_corner_radius_all(6)
		_nitro.add_theme_stylebox_override(parte[0], caja)
	add_child(_nitro)
	_nitro.position = Vector2(20, 54)
	_nitro.size = Vector2(200, 12)

	_drift = Label.new()
	_vestir(_drift, 18)
	_drift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_drift)
	_drift.position = Vector2(0, -26)
	_drift.size = Vector2(240, 24)

	if cronometro:
		_tiempos = Label.new()
		_vestir(_tiempos, 17)
		_tiempos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		get_parent().add_child.call_deferred(_tiempos)
		_tiempos.set_anchors_and_offsets_preset.call_deferred(PRESET_TOP_RIGHT)
		_tiempos.set_deferred("offset_left", -220.0)
		_tiempos.set_deferred("offset_right", -16.0)
		_tiempos.set_deferred("offset_top", 58.0)


func _vestir(etiqueta: Label, tamano: int) -> void:
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 6)


func _process(_delta: float) -> void:
	text = "%d km/h" % int(Vector2(auto.velocity.x, auto.velocity.z).length() * 3.6)
	_nitro.value = auto.nitro
	_nitro.modulate = Color(1.0, 0.35, 0.3) if auto.agotado else Color.WHITE
	_drift.text = "Drift %d" % int(auto.puntos_drift) if auto.derrapando else ""
	if _tiempos:
		_tiempos.text = "Tiempo  %s\nÚltima  %s\nMejor  %s" % [
			_formato(cronometro.tiempo) if cronometro.corriendo else "--",
			_formato(cronometro.ultimo) if cronometro.ultimo > 0.0 else "--",
			_formato(cronometro.mejor) if cronometro.mejor > 0.0 else "--",
		]


# minutos:segundos.centésimas
func _formato(segundos: float) -> String:
	var c := roundi(segundos * 100.0)
	return "%d:%02d.%02d" % [c / 6000, (c / 100) % 60, c % 100]
