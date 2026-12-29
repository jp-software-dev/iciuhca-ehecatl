extends Control

# Iconos dibujados por código (recurso propio): tuerca, cerrar, pausa, moneda,
# trofeo y copa.
var tipo := "tuerca"
var color := Color.WHITE


func _init(cual := "tuerca", tono := Color.WHITE, lado := 26.0) -> void:
	tipo = cual
	color = tono
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(lado, lado)
	size = custom_minimum_size


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	match tipo:
		"tuerca":
			var puntos := PackedVector2Array()
			for i in 32:
				var lejos := r if i % 4 < 2 else r * 0.74
				puntos.append(c + Vector2.from_angle(TAU * (i + 0.5) / 32.0) * lejos)
			draw_colored_polygon(puntos, color)
			draw_circle(c, r * 0.32, Color(0.05, 0.08, 0.16))
		"cerrar":
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(c - d * r * 0.6, c + d * r * 0.6, color, r * 0.26, true)
		"pausa":
			for x in [-0.4, 0.4]:
				draw_rect(Rect2(c.x + x * r - r * 0.17, c.y - r * 0.65, r * 0.34, r * 1.3), color)
		"moneda":
			draw_circle(c, r, Color(0.85, 0.6, 0.1))
			draw_circle(c, r * 0.72, Color(1.0, 0.83, 0.25))
			draw_rect(Rect2(c.x - r * 0.1, c.y - r * 0.42, r * 0.2, r * 0.84), Color(0.75, 0.52, 0.08))
		"trofeo", "copa":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.62, -0.85) * r, c + Vector2(0.62, -0.85) * r,
				c + Vector2(0.38, 0.05) * r, c + Vector2(0, 0.28) * r, c + Vector2(-0.38, 0.05) * r]), color)
			for lado in [-1.0, 1.0]:
				draw_arc(c + Vector2(lado * 0.56, -0.5) * r, r * 0.28, 0.0, TAU, 12, color, r * 0.13)
			draw_rect(Rect2(c.x - r * 0.1, c.y + r * 0.2, r * 0.2, r * 0.45), color)
			draw_rect(Rect2(c.x - r * 0.45, c.y + r * 0.62, r * 0.9, r * 0.24), color)
