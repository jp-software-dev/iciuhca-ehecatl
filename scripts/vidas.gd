extends Control

# Sobre cada enemigo: su vida, y el daño que le haces en cada impacto.
var camara: Camera3D
var naves: Array = []       # enemigos vivos (la misma lista del modo aéreo)
var _danos: Array = []      # [posición en el mundo, texto, segundos, color]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func dano(donde: Vector3, cuanto: int, fuerte := false) -> void:
	_danos.append([donde, "-%d" % cuanto, 0.8, Color(1.0, 0.55, 0.15) if fuerte else Color(1.0, 0.92, 0.4)])
	if _danos.size() > 30:
		_danos.pop_front()


func _process(delta: float) -> void:
	for d in _danos:
		d[2] -= delta
		d[0] += Vector3.UP * 5.0 * delta
	_danos = _danos.filter(func(d): return d[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	if camara == null:
		return
	var fuente := ThemeDB.fallback_font
	for nave in naves:
		if not is_instance_valid(nave):
			continue
		var punto: Vector3 = nave.position + Vector3.UP * (6.0 if nave.terrestre else 3.0)
		if camara.is_position_behind(punto) or camara.position.distance_to(punto) > 320.0:
			continue
		var p := camara.unproject_position(punto)
		var parte := clampf(nave.vida / nave.vida_maxima, 0.0, 1.0)
		draw_rect(Rect2(p - Vector2(22, 4), Vector2(44, 5)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(p - Vector2(22, 4), Vector2(44 * parte, 5)), Color(1.0, 0.3, 0.25))
		var escrito := str(ceili(nave.vida))
		draw_string_outline(fuente, p + Vector2(-10, -8), escrito, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.7))
		draw_string(fuente, p + Vector2(-10, -8), escrito, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	for d in _danos:
		if camara.is_position_behind(d[0]):
			continue
		var p := camara.unproject_position(d[0])
		draw_string_outline(fuente, p, d[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Color(0, 0, 0, d[2]))
		draw_string(fuente, p, d[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(d[3], minf(d[2] * 2.0, 1.0)))
