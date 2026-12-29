@tool
extends RefCounted

# Texturas hechas con ruido (recurso propio): suelos con grano y relieve,
# agua con olas y montañas erosionadas.

# [frecuencia del ruido, metros que cubre, rugosidad, relieve]
const SUPERFICIES := {
	"asfalto": [0.22, 7.0, 0.82, 0.5],
	"pasto": [0.09, 9.0, 0.95, 1.2],
	"arena": [0.16, 10.0, 0.9, 0.9],
	"nieve": [0.035, 16.0, 0.55, 0.8],
	"tierra": [0.08, 9.0, 0.95, 1.4],
	"roca": [0.04, 14.0, 0.85, 2.0],
}
const AGUA := "shader_type spatial;
render_mode cull_disabled;
uniform float orilla;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 mundo;

// Tres trenes de olas; se suman la altura y la pendiente.
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = mundo.xz;
	float a = p.x * 0.17 + TIME * 1.3;
	float b = p.x * 0.06 + p.y * 0.12 + TIME * 0.9;
	float c = p.x * 0.55 + p.y * 0.4 + TIME * 2.2;
	VERTEX.y += sin(a) * 0.32 + sin(b) * 0.24 + sin(c) * 0.07;
	NORMAL = normalize(vec3(-(cos(a) * 0.054 + cos(b) * 0.014 + cos(c) * 0.04), 1.0, -(cos(b) * 0.029 + cos(c) * 0.028)));
}

void fragment() {
	vec2 p = mundo.xz;
	float lejos = orilla - mundo.x;   // metros mar adentro
	float fondo = smoothstep(0.0, 55.0, lejos);
	vec3 color = mix(vec3(0.12, 0.62, 0.62), vec3(0.01, 0.16, 0.34), fondo);
	// Destellos de luz en el fondo poco profundo.
	float u = texture(ruido, p * 0.022 + TIME * 0.012).r;
	float v = texture(ruido, p * 0.031 - TIME * 0.009).r;
	color += pow(1.0 - abs(u - v), 14.0) * 0.22 * (1.0 - fondo);
	// Espuma que rompe en la orilla.
	float borde = 5.0 + sin(TIME * 1.3 + p.y * 0.08) * 3.0;
	float espuma = (1.0 - smoothstep(0.0, borde, lejos)) * step(0.45, texture(ruido, p * 0.09 + TIME * 0.03).r + 0.1);
	ALBEDO = mix(color, vec3(0.95), espuma);
	ROUGHNESS = mix(0.07, 0.9, espuma);
	METALLIC = 0.35 * (1.0 - espuma);
}"

static var _ruidos := {}
static var _montanas := {}


static func _textura(frecuencia: float, normal: bool, relieve := 1.0) -> NoiseTexture2D:
	var clave := "%s_%s_%s" % [frecuencia, normal, relieve]
	if not _ruidos.has(clave):
		var ruido := FastNoiseLite.new()
		ruido.frequency = frecuencia
		ruido.fractal_octaves = 4
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = ruido
		t.as_normal_map = normal
		t.bump_strength = relieve * 4.0
		if not normal:
			# Variación suave de tono, sin manchas negras.
			var rampa := Gradient.new()
			rampa.colors = PackedColorArray([Color(0.72, 0.72, 0.72), Color(1.0, 1.0, 1.0)])
			rampa.offsets = PackedFloat32Array([0.25, 0.75])
			t.color_ramp = rampa
		_ruidos[clave] = t
	return _ruidos[clave]


# Material con grano y relieve. Mojado: oscuro y brillante, refleja el cielo.
static func suelo(tipo: String, color: Color, mojado := false) -> StandardMaterial3D:
	var s: Array = SUPERFICIES[tipo]
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.3) if mojado else color.lightened(0.08)
	m.albedo_texture = _textura(s[0], false)
	m.normal_enabled = true
	m.normal_texture = _textura(s[0], true, s[3])
	m.normal_scale = 0.35 if mojado else 0.8
	m.roughness = 0.12 if mojado else s[2]
	m.metallic = 0.45 if mojado else 0.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / s[1]
	return m


# Mar de "ancho" x "largo" cuya orilla queda del lado +X.
static func agua(ancho: float, largo: float, centro: Vector3) -> MeshInstance3D:
	var plano := PlaneMesh.new()
	plano.size = Vector2(ancho, largo)
	plano.subdivide_width = 70
	plano.subdivide_depth = 120
	var sombreado := Shader.new()
	sombreado.code = AGUA
	var m := ShaderMaterial.new()
	m.shader = sombreado
	m.set_shader_parameter("orilla", centro.x + ancho / 2.0)
	m.set_shader_parameter("ruido", _textura(0.03, false))
	var nodo := MeshInstance3D.new()
	nodo.mesh = plano
	nodo.material_override = m
	nodo.position = centro
	return nodo


# Montaña de 1 x 1 con barrancos; se escala al usarla. El color sale de la
# altura y la pendiente: hierba abajo, roca en lo empinado y nieve arriba.
static func montana(semilla: int, base: Color, nieve: bool) -> ArrayMesh:
	var clave := "%d_%s_%s" % [semilla, base, nieve]
	if _montanas.has(clave):
		return _montanas[clave]
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 2.3
	ruido.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ruido.fractal_octaves = 4
	var anillos := 14
	var lados := 30
	var punto := func(i: int, k: int) -> Vector3:
		var u := float(i) / anillos        # 0 cima, 1 falda
		var a := TAU * (k % lados) / lados
		var dir := Vector2(cos(a), sin(a))
		var surco := ruido.get_noise_2d(dir.x * u, dir.y * u)
		var radio := u * 0.5 * (1.0 + 0.35 * ruido.get_noise_2d(dir.x * 0.7, dir.y * 0.7))
		var y := pow(1.0 - u, 1.35) + surco * 0.2 * sin(u * PI)
		return Vector3(dir.x * radio, y - 0.5, dir.y * radio)
	var color := func(p: Vector3, n: Vector3) -> Color:
		var alto := p.y + 0.5
		var c := base
		if n.y < 0.62:
			c = Color(0.34, 0.3, 0.28)   # pared de roca
		if nieve and alto + (n.y - 0.6) * 0.3 > 0.55:
			c = Color(0.95, 0.96, 1.0)
		return c.darkened(clampf(0.25 - alto * 0.4, 0.0, 0.25))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anillos:
		for k in lados:
			var a: Vector3 = punto.call(i, k)
			var b: Vector3 = punto.call(i, k + 1)
			var c: Vector3 = punto.call(i + 1, k + 1)
			var d: Vector3 = punto.call(i + 1, k)
			for tri in ([[a, c, d]] if i == 0 else [[a, b, c], [a, c, d]]):
				var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
				for v: Vector3 in tri:
					st.set_normal(n)
					st.set_color(color.call(v, n))
					st.add_vertex(v)
	var malla := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	malla.surface_set_material(0, m)
	_montanas[clave] = malla
	return malla
