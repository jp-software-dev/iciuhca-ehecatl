extends Node3D

# El mismo cielo, luz y clima para todos los modos (recursos propios).
# Cielo con sol, nubes con volumen y estrellas; niebla que azulea lo lejano,
# resplandor, ajuste de color, lluvia y nieve.
const HORAS: Array[Dictionary] = [
	{"nombre": "Día", "arriba": Color(0.13, 0.36, 0.8), "horizonte": Color(0.66, 0.8, 0.95),
		"sol": Vector2(-52, 30), "color_sol": Color(1.0, 0.97, 0.9), "energia": 0.75, "ambiente": 0.45, "luz": Color(0.62, 0.7, 0.85), "noche": false},
	{"nombre": "Atardecer", "arriba": Color(0.2, 0.18, 0.45), "horizonte": Color(1.0, 0.45, 0.2),
		"sol": Vector2(-14, 70), "color_sol": Color(1.0, 0.55, 0.25), "energia": 1.05, "ambiente": 0.75, "luz": Color(0.6, 0.45, 0.62), "noche": false},
	{"nombre": "Noche", "arriba": Color(0.01, 0.015, 0.06), "horizonte": Color(0.08, 0.1, 0.22),
		"sol": Vector2(-48, -40), "color_sol": Color(0.55, 0.65, 1.0), "energia": 0.35, "ambiente": 1.15, "luz": Color(0.32, 0.4, 0.7), "noche": true},
	{"nombre": "Amanecer", "arriba": Color(0.22, 0.38, 0.7), "horizonte": Color(1.0, 0.68, 0.55),
		"sol": Vector2(-12, -60), "color_sol": Color(1.0, 0.72, 0.5), "energia": 0.95, "ambiente": 0.65, "luz": Color(0.7, 0.56, 0.66), "noche": false},
]
# nubes: cuánto cielo tapan; gris: qué tanto apagan el día.
const CLIMAS := {
	"despejado": {"nombre": "Despejado", "nubes": 0.38, "gris": 0.0, "niebla": 0.0011, "cae": ""},
	"nublado": {"nombre": "Nublado", "nubes": 0.72, "gris": 0.45, "niebla": 0.003, "cae": ""},
	"lluvia": {"nombre": "Lluvia", "nubes": 0.85, "gris": 0.7, "niebla": 0.006, "cae": "lluvia"},
	"nevada": {"nombre": "Nevada", "nubes": 0.8, "gris": 0.35, "niebla": 0.007, "cae": "nieve"},
}
const CIELO := "shader_type sky;
uniform vec3 arriba : source_color;
uniform vec3 horizonte : source_color;
uniform vec3 color_sol : source_color;
uniform float nubes;
uniform float gris;
uniform float noche;
uniform sampler2D ruido : filter_linear, repeat_enable;

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 c = mix(horizonte, arriba, pow(h, 0.5));
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += color_sol * (pow(s, 800.0) * 5.0 + pow(s, 8.0) * 0.22) * (1.0 - gris);
	// Rayos que salen del sol.
	vec3 t = normalize(cross(LIGHT0_DIRECTION, vec3(0.0, 1.0, 0.0)));
	float giro = atan(dot(d, cross(t, LIGHT0_DIRECTION)), dot(d, t));
	float rayo = texture(ruido, vec2(cos(giro), sin(giro)) * 0.55).r;
	c += color_sol * pow(s, 14.0) * smoothstep(0.48, 0.75, rayo) * 0.45 * (1.0 - gris) * (1.0 - noche);
	// Estrellas.
	vec2 e = floor(vec2(atan(d.x, d.z), d.y) * 160.0);
	float azar = fract(sin(dot(e, vec2(12.9898, 78.233))) * 43758.5453);
	c += vec3(step(0.996, azar)) * noche * smoothstep(0.05, 0.3, d.y);
	// Nubes altas y delgadas, alargadas por el viento.
	float cirro = texture(ruido, d.xz / (h + 0.08) * vec2(0.05, 0.2) + vec2(0.37)).r;
	cirro = smoothstep(0.52, 0.8, cirro) * smoothstep(0.03, 0.3, d.y) * 0.45 * (1.0 - gris);
	c = mix(c, mix(vec3(1.0), horizonte, 0.45) * mix(1.0, 0.2, noche), cirro);
	// Nubes: la diferencia hacia el sol les da volumen.
	vec2 p = d.xz / (h + 0.18) * 0.22;
	float n = texture(ruido, p).r * 0.72 + texture(ruido, p * 3.1).r * 0.28;
	float tapa = smoothstep(1.0 - nubes, 1.0 - nubes + 0.28, n) * smoothstep(0.01, 0.18, d.y);
	float hacia = texture(ruido, p + LIGHT0_DIRECTION.xz * 0.03).r * 0.72 + texture(ruido, p * 3.1).r * 0.28;
	float luz = clamp(0.75 + (n - hacia) * 4.0, 0.35, 1.25);
	vec3 nube = mix(vec3(0.92), horizonte, 0.35) * luz * (1.0 - gris * 0.45) * mix(1.0, 0.16, noche);
	nube *= 1.0 - 0.28 * smoothstep(1.0 - nubes + 0.2, 1.0 - nubes + 0.55, n);   // panza en sombra
	c = mix(c, nube, tapa);
	c = mix(c, vec3(dot(c, vec3(0.33))) * 0.85, gris * 0.6);
	if (d.y < 0.0) {
		c = mix(c, horizonte * 0.45, min(-d.y * 5.0, 1.0));
	}
	COLOR = c;
}"

var _cae: CPUParticles3D


# Prepara el entorno y el sol que se le pasan.
static func aplicar(entorno: WorldEnvironment, sol: DirectionalLight3D, hora: int, clima: String, niebla := 1.0) -> void:
	var h: Dictionary = HORAS[hora % HORAS.size()]
	var c: Dictionary = CLIMAS[clima]
	var sombreado := Shader.new()
	sombreado.code = CIELO
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.012
	ruido.fractal_octaves = 4
	var textura := NoiseTexture2D.new()
	textura.width = 512
	textura.height = 512
	textura.seamless = true
	textura.noise = ruido
	var material := ShaderMaterial.new()
	material.shader = sombreado
	for dato in [["arriba", h.arriba], ["horizonte", h.horizonte], ["color_sol", h.color_sol], ["ruido", textura],
			["nubes", c.nubes], ["gris", c.gris], ["noche", 1.0 if h.noche else 0.0]]:
		material.set_shader_parameter(dato[0], dato[1])
	var cielo := Sky.new()
	cielo.sky_material = material
	cielo.radiance_size = Sky.RADIANCE_SIZE_128

	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = h.luz
	e.ambient_light_energy = h.ambiente
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.02
	e.glow_hdr_threshold = 1.0
	e.fog_enabled = true
	e.fog_light_color = (h.horizonte as Color).lerp(Color(0.6, 0.63, 0.68), c.gris * (0.2 if h.noche else 0.8))
	e.fog_density = c.niebla * niebla
	e.fog_sky_affect = 0.0
	e.fog_aerial_perspective = 0.55   # lo lejano toma el color del cielo
	e.fog_sun_scatter = 0.25 * (1.0 - c.gris)
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.15 - c.gris * 0.25
	# En computadora: reflejos en el piso mojado, sombras de contacto y luz en el aire.
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		e.ssr_enabled = true
		e.ssr_max_steps = 48
		e.ssao_enabled = true
		e.ssao_intensity = 1.6
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = (0.004 + float(c.niebla)) * niebla
		e.volumetric_fog_albedo = (h.color_sol as Color).lerp(Color.WHITE, 0.5)
		e.volumetric_fog_anisotropy = 0.6
		e.volumetric_fog_length = 90.0
		e.volumetric_fog_sky_affect = 0.0
		sol.light_volumetric_fog_energy = 0.7
	entorno.environment = e

	sol.rotation_degrees = Vector3(h.sol.x, h.sol.y, 0)
	sol.light_color = h.color_sol
	sol.light_energy = h.energia * (1.0 - c.gris * 0.55)
	sol.shadow_enabled = true
	sol.shadow_blur = 1.5
	sol.directional_shadow_max_distance = 140.0
	sol.directional_shadow_blend_splits = true
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		sol.light_angular_distance = 0.7   # la orilla se suaviza con la distancia


# Lluvia o nieve que acompaña a la cámara.
func preparar_clima(clima: String) -> void:
	var tipo: String = CLIMAS[clima].cae
	if tipo == "":
		return
	var lluvia := tipo == "lluvia"
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.75, 0.82, 0.95, 0.45) if lluvia else Color(1, 1, 1, 0.9)
	var gota := BoxMesh.new()
	gota.size = Vector3(0.02, 0.9, 0.02) if lluvia else Vector3(0.09, 0.09, 0.09)
	gota.material = material
	_cae = CPUParticles3D.new()
	_cae.add_to_group("fx_clima")
	_cae.mesh = gota
	_cae.amount = 700 if lluvia else 500
	_cae.lifetime = 0.8 if lluvia else 4.0
	_cae.preprocess = _cae.lifetime
	_cae.local_coords = false
	_cae.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_cae.emission_box_extents = Vector3(24, 1, 24)
	_cae.direction = Vector3.DOWN
	_cae.spread = 3.0 if lluvia else 25.0
	_cae.gravity = Vector3(0, -8 if lluvia else -0.5, 0)
	_cae.initial_velocity_min = 24.0 if lluvia else 2.5
	_cae.initial_velocity_max = 30.0 if lluvia else 4.0
	_cae.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cae)


func _process(_delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if _cae and camara:
		_cae.global_position = camara.global_position + Vector3.UP * 12.0 - camara.global_basis.z * 14.0
