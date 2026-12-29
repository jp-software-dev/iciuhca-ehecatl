extends Node3D

# Base de los modos especiales (aire y motocross): cielo, marcadores,
# controles táctiles, resultado y regreso al menú.
const Datos := preload("res://scripts/datos.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Tactil := preload("res://scripts/tactil.gd")
const Trofeo := preload("res://scripts/trofeo.gd")
const MENU := "res://escenas/menu.tscn"

var terminado := false
var camara: Camera3D
var _info: Label
var _aviso: Label
var _capa: CanvasLayer
var _quita_aviso := 0.0


# ---------- Mundo ----------
func _crear_mundo(cielo: Color, luz: Color, horizonte := 700.0) -> void:
	var ambiente := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = luz
	e.ambient_light_energy = 0.7
	e.fog_enabled = true
	e.fog_light_color = cielo
	e.fog_density = 0.0016
	ambiente.environment = e
	add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 35, 0)
	add_child(sol)
	camara = Camera3D.new()
	camara.near = 0.5
	camara.far = horizonte * 2.0
	add_child(camara)
	camara.make_current()


static func material(color: Color, brilla := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if brilla:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _bloque(padre: Node3D, tamano: Vector3, lugar: Vector3, color: Color, brilla := false) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = tamano
	nodo.mesh = caja
	nodo.material_override = material(color, brilla)
	nodo.position = lugar
	padre.add_child(nodo)
	return nodo


# Muchas copias de una misma figura en un solo dibujo.
func _sembrar(malla: Mesh, lugares: Array[Transform3D], color: Color) -> void:
	var varias := MultiMesh.new()
	varias.transform_format = MultiMesh.TRANSFORM_3D
	varias.mesh = malla
	varias.instance_count = lugares.size()
	for i in lugares.size():
		varias.set_instance_transform(i, lugares[i])
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = varias
	nodo.material_override = material(color)
	add_child(nodo)


static func cono(lados: int, punta := 0.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = 0.5
	m.top_radius = punta * 0.5
	m.height = 1.0
	m.radial_segments = lados
	m.rings = 0
	return m


# ---------- Interfaz ----------
func _crear_interfaz(letreros: Dictionary) -> void:
	_capa = CanvasLayer.new()
	add_child(_capa)
	_info = _letrero(22)
	_info.position = Vector2(20, 14)
	_aviso = _letrero(54)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_aviso.offset_top = 120
	_aviso.offset_bottom = 200

	var salir := Button.new()
	salir.text = "Menú (Esc)"
	salir.focus_mode = Control.FOCUS_NONE
	salir.pressed.connect(_salir)
	_capa.add_child(salir)
	salir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)

	var tactil := Tactil.new()
	tactil.textos = letreros
	add_child(tactil)


func _letrero(tamano: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)
	_capa.add_child(l)
	return l


func _avisar(texto: String, segundos := 1.5) -> void:
	_aviso.text = texto
	_quita_aviso = segundos


func _process(delta: float) -> void:
	if _quita_aviso > 0.0:
		_quita_aviso -= delta
		if _quita_aviso <= 0.0:
			_aviso.text = ""


func _pulsa(teclas: Array, accion: String) -> bool:
	if InputMap.has_action(accion) and Input.is_action_pressed(accion):
		return true
	return teclas.any(func(k: Key): return Input.is_physical_key_pressed(k))


# Pantalla final: paga las monedas y ofrece repetir.
func _terminar(titulo: String, detalle: String, premio: int, lugar := 0) -> void:
	if terminado:
		return
	terminado = true
	_aviso.text = ""
	Datos.monedas += premio
	if lugar >= 1 and lugar <= 3:
		Datos.trofeos[lugar - 1] += 1
	Datos.guardar_progreso()
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
	_capa.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	fondo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	centro.add_child(columna)
	if lugar >= 1 and lugar <= 3:
		columna.add_child(Trofeo.new(lugar))
	var texto := Label.new()
	texto.text = "%s\n%s\n+%d monedas" % [titulo, detalle, premio]
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.add_theme_font_size_override("font_size", 34)
	columna.add_child(texto)
	for opcion in [["Otra vez", func(): get_tree().reload_current_scene()], ["Menú principal", _salir]]:
		var boton := Button.new()
		boton.text = opcion[0]
		boton.custom_minimum_size = Vector2(320, 60)
		boton.pressed.connect(opcion[1])
		columna.add_child(boton)
		if opcion[0] == "Otra vez":
			boton.grab_focus.call_deferred()


func _salir() -> void:
	get_tree().change_scene_to_file(MENU)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		_salir()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST:
		_salir()
