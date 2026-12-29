extends Control

# Trofeo dibujado por código: 1 oro, 2 plata, 3 bronce.
const COLORES: Array[Color] = [Color(1.0, 0.8, 0.2), Color(0.8, 0.83, 0.88), Color(0.8, 0.5, 0.25)]

var lugar := 1


func _init(puesto := 1) -> void:
	lugar = puesto
	custom_minimum_size = Vector2(90, 100)
	size_flags_horizontal = SIZE_SHRINK_CENTER


func _draw() -> void:
	var color := COLORES[clampi(lugar - 1, 0, 2)]
	var oscuro := color.darkened(0.25)
	# Asas, copa, tallo y base.
	draw_arc(Vector2(22, 28), 14, PI * 0.5, PI * 1.5, 16, oscuro, 6.0)
	draw_arc(Vector2(68, 28), 14, -PI * 0.5, PI * 0.5, 16, oscuro, 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(20, 8), Vector2(70, 8), Vector2(64, 40),
		Vector2(52, 56), Vector2(38, 56), Vector2(26, 40)]), color)
	draw_rect(Rect2(40, 56, 10, 20), oscuro)
	draw_rect(Rect2(28, 76, 34, 10), color)
	draw_rect(Rect2(22, 86, 46, 12), oscuro)
	draw_string(ThemeDB.fallback_font, Vector2(38, 36), str(lugar), HORIZONTAL_ALIGNMENT_CENTER, 14, 24, Color(0.15, 0.1, 0.05))
