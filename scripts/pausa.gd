extends CanvasLayer

# Pausa de todos los modos: continuar, reiniciar, configuración y menú.
const Icono := preload("res://scripts/icono.gd")
const Configuracion := preload("res://scripts/configuracion.gd")
const MENU := "res://escenas/menu.tscn"

var terminada := false          # ya hay resultado: no se puede pausar
var fondo: ColorRect
var columna: VBoxContainer
var reiniciar_texto := "Reiniciar"
var boton_al_centro := false    # en pantalla dividida va en la línea de en medio
var _continuar: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS   # sigue activa en pausa

	var abrir := Button.new()
	abrir.name = "Pausa"
	abrir.focus_mode = Control.FOCUS_NONE   # que Espacio no lo presione
	abrir.custom_minimum_size = Vector2(48, 44)
	abrir.tooltip_text = "Pausa (Esc)"
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(0.03, 0.05, 0.11, 0.25)
	caja.set_corner_radius_all(12)
	for estado in ["normal", "hover", "pressed"]:
		abrir.add_theme_stylebox_override(estado, caja)
	var dibujo := Icono.new("pausa", Color.WHITE, 22.0)
	dibujo.position = Vector2(13, 11)
	abrir.add_child(dibujo)
	abrir.pressed.connect(func(): pausar(not get_tree().paused))
	add_child(abrir)
	abrir.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if boton_al_centro else Control.PRESET_TOP_RIGHT,
		Control.PRESET_MODE_MINSIZE, 10)

	fondo = ColorRect.new()
	fondo.color = Color(0.02, 0.03, 0.08, 0.6)
	fondo.visible = false
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	fondo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna = VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	centro.add_child(columna)

	_continuar = boton("Continuar", func(): pausar(false))
	boton(reiniciar_texto, func():
		get_tree().paused = false
		get_tree().reload_current_scene())
	boton("Configuración", func(): fondo.add_child(Configuracion.new()))
	boton("Menú principal", salir_al_menu)


func boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.name = texto.replace(" ", "_")
	b.text = texto
	b.custom_minimum_size = Vector2(320, 60)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(accion)
	columna.add_child(b)
	return b


func pausar(si: bool) -> void:
	if terminada:
		return
	get_tree().paused = si
	fondo.visible = si
	if si:
		_continuar.grab_focus()


func salir_al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		pausar(not get_tree().paused)


# Botón "atrás" de Android.
func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST and fondo:
		pausar(not get_tree().paused)
