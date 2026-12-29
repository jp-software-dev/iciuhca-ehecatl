extends Node3D

# Raíz de la pista: pone el auto elegido y maneja la pausa.
const Datos := preload("res://scripts/datos.gd")
const Competencia := preload("res://scripts/competencia.gd")
const Animacion := preload("res://scripts/animacion.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Trofeo := preload("res://scripts/trofeo.gd")
const Efectos := preload("res://scripts/efectos.gd")
const Ambiente := preload("res://scripts/ambiente.gd")
const Configuracion := preload("res://scripts/configuracion.gd")
const MENU := "res://escenas/menu.tscn"

var _pausa: Control
var _continuar: Button
var _columna: VBoxContainer
var _terminada := false
var _llamas: Array[MeshInstance3D] = []
var _lineas: Control


func _ready() -> void:
	_poner_auto()
	_poner_horario()
	_crear_llamas()
	_crear_pausa()
	_lineas = Efectos.velocidad(self)
	if Datos.carrera:
		var competencia := Competencia.new()
		add_child(competencia)
		competencia.preparar(self)
		competencia.termino.connect(_mostrar_resultado)


func _poner_auto() -> void:
	var elegido := Datos.AUTOS[Datos.auto]
	for propiedad in elegido.ajustes:
		$Auto.set(propiedad, elegido.ajustes[propiedad])
	for i in Datos.mejoras_de(Datos.auto):
		var mejora := Datos.MEJORAS[i]
		$Auto.set(mejora.propiedad, $Auto.get(mejora.propiedad) + mejora.extra * Datos.nivel_mejora(Datos.auto, i))
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Datos.color_de(Datos.auto)
	Modelos.armar($Auto, elegido.tipo, pintura, Datos.variante(Datos.auto))
	$Auto.add_child(Animacion.new())


# Fuego de los escapes mientras se usa el nitro.
func _crear_llamas() -> void:
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.albedo_color = Datos.color_estela()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.3, 0.3, 1.2)
	for x in [-0.55, 0.55]:
		var llama := MeshInstance3D.new()
		llama.mesh = caja
		llama.material_override = fuego
		llama.position = Vector3(x, 0.0, 2.6)
		llama.visible = false
		$Auto.add_child(llama)
		_llamas.append(llama)


func _process(delta: float) -> void:
	for llama in _llamas:
		llama.visible = $Auto.usando_nitro
		llama.scale.z = randf_range(0.7, 1.3)
	var vista := 90.0 if $Auto.usando_nitro else 75.0
	_lineas.fuerza = move_toward(_lineas.fuerza, 1.0 if $Auto.usando_nitro else 0.0, delta * 4.0)
	$Camara.fov = lerpf($Camara.fov, vista, 1.0 - exp(-6.0 * delta))


func _poner_horario() -> void:
	Ambiente.aplicar($Ambiente, $Sol, Datos.horario, Datos.clima)
	var tiempo := Ambiente.new()
	add_child(tiempo)
	tiempo.preparar_clima(Datos.clima)
	$Camara.far = 1500.0
	if Datos.HORARIOS[Datos.horario].noche:
		_poner_faros()


func _poner_faros() -> void:
	for lado in [-0.7, 0.7]:
		var faro := SpotLight3D.new()
		faro.position = Vector3(lado, 0.3, -2.1)
		faro.rotation_degrees = Vector3(-8, 0, 0)
		faro.light_color = Color(1.0, 0.95, 0.8)
		faro.light_energy = 14.0
		faro.spot_attenuation = 0.5
		faro.spot_range = 45.0
		faro.spot_angle = 30.0
		$Auto.add_child(faro)


func _crear_pausa() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	capa.process_mode = Node.PROCESS_MODE_ALWAYS   # sigue activa en pausa
	add_child(capa)

	var abrir := Button.new()
	abrir.text = "II"
	abrir.focus_mode = Control.FOCUS_NONE   # que Espacio no lo presione
	abrir.custom_minimum_size = Vector2(52, 40)
	abrir.add_theme_font_size_override("font_size", 20)
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_ESCAPE
	var atajo := Shortcut.new()
	atajo.events = [tecla]
	abrir.shortcut = atajo   # Esc también pausa y continúa
	abrir.shortcut_in_tooltip = false
	abrir.pressed.connect(func(): pausar(not get_tree().paused))
	capa.add_child(abrir)
	abrir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)

	_pausa = ColorRect.new()
	_pausa.color = Color(0, 0, 0, 0.65)
	_pausa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pausa.visible = false
	capa.add_child(_pausa)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pausa.add_child(centro)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	centro.add_child(columna)

	_columna = columna
	_continuar = _boton(columna, "Continuar", func(): pausar(false))
	_boton(columna, "Reiniciar carrera", func():
		pausar(false)
		get_tree().reload_current_scene())
	_boton(columna, "Configuración", func(): _pausa.add_child(Configuracion.new()))
	_boton(columna, "Menú principal", func():
		pausar(false)
		get_tree().change_scene_to_file(MENU))


func _boton(padre: Node, texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size = Vector2(320, 64)
	boton.add_theme_font_size_override("font_size", 24)
	boton.pressed.connect(accion)
	padre.add_child(boton)
	return boton


# Al cruzar la meta: se detiene todo y se muestra el resultado.
func _mostrar_resultado(lugar: int, premio: int, copa: String) -> void:
	_terminada = true
	get_tree().paused = true
	for hijo in _columna.get_children():
		hijo.queue_free()
	var texto := Label.new()
	if lugar <= 3:
		_columna.add_child(Trofeo.new(lugar))
	texto.text = "%d.° lugar\n+%d monedas" % [lugar, premio]
	if lugar > 3:
		texto.text += "\nQueda entre los 3 primeros para avanzar"
	if copa != "":
		texto.text += "\n" + copa
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.add_theme_font_size_override("font_size", 36)
	_columna.add_child(texto)
	var orden := Label.new()
	for hijo in get_children():
		if hijo is Competencia:
			orden.text = hijo.tabla().replace("\n", "    ")
	orden.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orden.add_theme_font_size_override("font_size", 20)
	_columna.add_child(orden)
	var seguir := "Siguiente nivel" if lugar <= 3 else "Reintentar"
	var boton := _boton(_columna, seguir, func():
		Datos.preparar_carrera()
		get_tree().paused = false
		get_tree().reload_current_scene())
	_boton(_columna, "Menú principal", func():
		get_tree().paused = false
		get_tree().change_scene_to_file(MENU))
	_pausa.visible = true
	boton.grab_focus.call_deferred()


func pausar(si: bool) -> void:
	if _terminada:
		return
	get_tree().paused = si
	_pausa.visible = si
	if si:
		_continuar.grab_focus()


# Botón "atrás" de Android.
func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST and _pausa:
		pausar(not get_tree().paused)
