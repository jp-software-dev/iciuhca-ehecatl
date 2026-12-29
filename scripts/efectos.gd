extends Control

# Efectos compartidos por todos los modos: partículas y líneas de velocidad.
var fuerza := 0.0        # 0 sin líneas, 1 a todo turbo
var _azar := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


var _desenfoque: ColorRect


# Crea el efecto en su propia capa, debajo de los marcadores.
static func velocidad(padre: Node) -> Control:
	var capa := CanvasLayer.new()
	capa.layer = -1
	padre.add_child(capa)
	var efecto: Control = load("res://scripts/efectos.gd").new()
	capa.add_child(efecto)
	return efecto


# Desenfoque de movimiento: la orilla se barre hacia afuera.
func _ready() -> void:
	add_to_group("fx_velocidad")
	var sombreado := Shader.new()
	sombreado.code = "shader_type canvas_item;
uniform sampler2D pantalla : hint_screen_texture, filter_linear;
uniform float fuerza;
void fragment() {
	vec2 d = SCREEN_UV - vec2(0.5);
	float borde = smoothstep(0.12, 0.6, length(d));
	vec3 suma = vec3(0.0);
	for (int i = 0; i < 7; i++) {
		suma += texture(pantalla, SCREEN_UV - d * float(i) * 0.011 * fuerza * borde).rgb;
	}
	COLOR = vec4(suma / 7.0, 1.0);
}"
	var material_propio := ShaderMaterial.new()
	material_propio.shader = sombreado
	_desenfoque = ColorRect.new()
	_desenfoque.material = material_propio
	_desenfoque.mouse_filter = MOUSE_FILTER_IGNORE
	_desenfoque.show_behind_parent = true
	_desenfoque.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_desenfoque)


func _process(_delta: float) -> void:
	_desenfoque.visible = fuerza > 0.01
	(_desenfoque.material as ShaderMaterial).set_shader_parameter("fuerza", fuerza)
	queue_redraw()


# Rayas que salen del centro: dan la sensación de ir muy rápido.
func _draw() -> void:
	if fuerza <= 0.0:
		return
	var centro := size / 2.0
	for i in 34:
		var direccion := Vector2.from_angle(_azar.randf() * TAU)
		var desde := _azar.randf_range(0.34, 0.5) * size.x
		var largo := _azar.randf_range(50.0, 170.0) * fuerza
		draw_line(centro + direccion * desde, centro + direccion * (desde + largo), Color(1, 1, 1, 0.22 * fuerza), 2.0)


# Nube de partículas que se queda en el mundo al avanzar.
static func nube(color: Color, tamano: float, cantidad: int, vida: float, rapidez: float,
		gravedad := Vector3.ZERO, brilla := false) -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if brilla:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.0
	var bola := SphereMesh.new()
	bola.radius = tamano
	bola.height = tamano * 2.0
	bola.radial_segments = 6
	bola.rings = 3
	bola.material = material
	var p := CPUParticles3D.new()
	p.mesh = bola
	p.amount = cantidad
	p.lifetime = vida
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 60.0
	p.gravity = gravedad
	p.initial_velocity_min = rapidez * 0.5
	p.initial_velocity_max = rapidez
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# Haces de luz de los faros (sin luces reales: no pesan en el celular).
static func haces(nodo: Node3D, frente := -2.0, separacion := 0.65) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(1.0, 0.93, 0.7, 0.07)
	var cono := CylinderMesh.new()
	cono.top_radius = 0.12
	cono.bottom_radius = 1.5
	cono.height = 9.0
	cono.radial_segments = 12
	cono.rings = 0
	cono.cap_top = false
	cono.cap_bottom = false
	for lado in [-separacion, separacion]:
		var haz := MeshInstance3D.new()
		haz.add_to_group("fx_haces")
		haz.mesh = cono
		haz.material_override = material
		haz.position = Vector3(lado, -0.15, frente - 4.4)
		haz.rotation_degrees = Vector3(86, 0, 0)
		haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(haz)
