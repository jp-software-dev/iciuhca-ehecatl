extends Control

# Efectos compartidos por todos los modos: partículas y líneas de velocidad.
var fuerza := 0.0        # 0 sin líneas, 1 a todo turbo
var _azar := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _process(_delta: float) -> void:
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
