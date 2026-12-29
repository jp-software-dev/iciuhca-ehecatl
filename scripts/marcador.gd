extends Control

# Marcador de todos los modos: estado arriba a la izquierda, datos a la derecha
# y velocidad con sus barras abajo al centro.
var titulo := ""            # grande, arriba a la izquierda
var subtitulo := ""
var filas: Array = []       # derecha: [nombre, texto] o [nombre, 0..1, color]
var lista: Array = []       # derecha, debajo: posiciones
var grande := ""            # abajo: velocidad o arma
var chico := ""             # abajo, encima de lo grande
var barras: Array = []      # abajo: [nombre, 0..1, color]
var compacto := false       # media pantalla: paneles más angostos

const FONDO := Color(0.03, 0.05, 0.11, 0.33)
const NARANJA := Color(1.0, 0.65, 0.1)
const GRIS := Color(0.72, 0.8, 0.92)

var _caja := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_caja.bg_color = FONDO
	_caja.set_corner_radius_all(14)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if titulo:
		var ancho := maxf(_medir(titulo, 46), _medir(subtitulo, 17)) + 32.0
		_panel(Rect2(14, 12, ancho, 90 if subtitulo else 66))
		_texto(Vector2(30, 60), titulo, 46, Color.WHITE)
		if subtitulo:
			_texto(Vector2(30, 88), subtitulo, 17, GRIS)
	if filas or lista:
		var ancho := 186.0 if compacto else 250.0
		var x := size.x - ancho - 14.0
		var y := 62.0    # debajo del botón de pausa o menú
		var alto := filas.size() * 26.0 + 16.0 + (lista.size() * 21.0 + 10.0 if lista else 0.0)
		_panel(Rect2(x, y, ancho, alto))
		y += 8.0
		for fila in filas:
			_texto(Vector2(x + 14, y + 19), fila[0], 15, GRIS)
			if fila.size() > 2:
				_barra(Rect2(x + ancho * 0.5, y + 9, ancho * 0.5 - 14, 10), fila[1], fila[2])
			else:
				var escrito := str(fila[1])
				_texto(Vector2(x + ancho - 14 - _medir(escrito, 17), y + 19), escrito, 17, Color.WHITE)
			y += 26.0
		if lista:
			y += 6.0
			draw_line(Vector2(x + 12, y), Vector2(x + ancho - 12, y), Color(1, 1, 1, 0.18), 1.0)
			for renglon: String in lista:
				y += 21.0
				_texto(Vector2(x + 14, y - 3), renglon, 15, NARANJA if renglon.ends_with("◄") else Color(1, 1, 1, 0.82))
	if grande or barras:
		var ancho := 250.0 if compacto else 300.0
		var alto := 58.0 + (20.0 if chico else 0.0) + barras.size() * 20.0
		var caja := Rect2((size.x - ancho) / 2.0, size.y - alto - 12.0, ancho, alto)
		_panel(caja)
		var y := caja.position.y
		if chico:
			y += 20.0
			_texto(Vector2(caja.get_center().x - _medir(chico, 14) / 2.0, y), chico, 14, NARANJA)
		y += 40.0
		_texto(Vector2(caja.get_center().x - _medir(grande, 34) / 2.0, y), grande, 34, Color.WHITE)
		y += 12.0
		for barra in barras:
			_texto(Vector2(caja.position.x + 16, y + 10), barra[0], 13, GRIS)
			_barra(Rect2(caja.position.x + 80, y + 1, ancho - 96, 11), barra[1], barra[2])
			y += 20.0


func _panel(donde: Rect2) -> void:
	draw_style_box(_caja, donde)
	draw_rect(Rect2(donde.position + Vector2(14, 0), Vector2(36, 3)), NARANJA)


func _barra(donde: Rect2, valor: float, color: Color) -> void:
	draw_rect(donde, Color(0, 0, 0, 0.55))
	draw_rect(Rect2(donde.position, Vector2(donde.size.x * clampf(valor, 0.0, 1.0), donde.size.y)), color)


func _medir(texto: String, tamano: int) -> float:
	return ThemeDB.fallback_font.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x


func _texto(donde: Vector2, texto: String, tamano: int, color: Color) -> void:
	var fuente := ThemeDB.fallback_font
	draw_string_outline(fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, 5, Color(0, 0, 0, 0.9))
	draw_string(fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, color)
