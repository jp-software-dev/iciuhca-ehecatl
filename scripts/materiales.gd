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

// Olas de Gerstner: cada tren empuja el agua hacia su cresta y la afila.
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 suma = vec3(0.0);
	vec3 normal = vec3(0.0, 1.0, 0.0);
	// x, y: dirección; z: número de onda; w: altura.
	vec4 olas[3] = {vec4(1.0, 0.0, 0.17, 0.34), vec4(0.45, 0.89, 0.13, 0.24), vec4(0.81, 0.59, 0.68, 0.07)};
	for (int i = 0; i < 3; i++) {
		vec2 d = olas[i].xy;
		float k = olas[i].z;
		float a = olas[i].w;
		float fase = dot(d, mundo.xz) * k + TIME * sqrt(9.8 * k);
		suma.y += a * sin(fase);
		suma.xz += d * a * 0.8 * cos(fase);
		normal.xz -= d * k * a * cos(fase);
		normal.y -= 0.8 * k * a * sin(fase);
	}
	VERTEX += suma;
	NORMAL = normalize(normal);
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
	// Transparente en lo bajo: se ve la arena del fondo.
	ALPHA = clamp(mix(0.5, 0.97, fondo) + espuma, 0.0, 1.0);
}"

# Fachada con ventanas que dejan ver un cuarto detrás (mapeo de interiores).
const FACHADA := "shader_type spatial;
render_mode cull_back;
uniform float noche;
varying vec3 pos;
varying vec3 ojo;
varying vec3 nor;
varying flat vec3 medida;
varying flat float semilla;

void vertex() {
	medida = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	pos = VERTEX * medida;
	vec3 camara = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * medida;
	ojo = pos - camara;
	nor = NORMAL;
	semilla = MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 7.7;
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 muro = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = muro;
	ROUGHNESS = 0.85;
	if (abs(nor.y) < 0.5) {
		bool lado = abs(nor.x) > 0.5;
		vec2 p = vec2(lado ? pos.z : pos.x, pos.y + medida.y * 0.5);
		vec3 rayo = normalize(ojo);
		vec3 r = vec3(lado ? rayo.z : rayo.x, rayo.y, abs(lado ? rayo.x : rayo.z));
		vec2 cuarto = vec2(2.6, 2.8);
		vec2 celda = floor(p / cuarto);
		vec2 f = fract(p / cuarto);
		if (f.x > 0.18 && f.x < 0.82 && f.y > 0.25 && f.y < 0.8 && p.y < medida.y - 1.0 && p.y > 1.0) {
			// El rayo entra por la ventana y pega en una pared, el piso o el fondo.
			vec3 o = vec3(f * cuarto, 0.0);
			vec3 caja = vec3(cuarto, 2.4);
			vec3 t = abs((step(vec3(0.0), r) * caja - o) / r);
			float d = min(t.x, min(t.y, t.z));
			vec3 q = (o + r * d) / caja;
			float tono = azar(celda + semilla + (lado ? 17.0 : 0.0));
			vec3 pintura = mix(vec3(0.8, 0.66, 0.45), vec3(0.45, 0.6, 0.75), azar(celda.yx + semilla));
			vec3 interior = pintura * (d == t.z ? 1.0 : (d == t.x ? 0.7 : (r.y < 0.0 ? 0.4 : 0.9)));
			if (d == t.z && q.x > 0.2 && q.x < 0.65 && q.y < 0.4) {
				interior *= 0.35;   // un mueble al fondo
			}
			float encendida = step(tono, noche > 0.5 ? 0.45 : 0.1);
			ALBEDO = interior * 0.12 * (1.0 - noche * 0.8);
			EMISSION = interior * encendida * (noche > 0.5 ? 1.1 : 0.35);
			ROUGHNESS = 0.06;
			METALLIC = 0.6 * (1.0 - encendida);
		}
	}
}"


static func fachada(noche: bool) -> ShaderMaterial:
	var sombreado := Shader.new()
	sombreado.code = FACHADA
	var m := ShaderMaterial.new()
	m.shader = sombreado
	m.set_shader_parameter("noche", 1.0 if noche else 0.0)
	return m


# Hoja de palmera de 1 m a lo largo de +X: dentada y caída en la punta.
static func hoja() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nervio := func(u: float) -> Vector3:
		return Vector3(u, 0.28 * sin(u * PI * 0.8) - 0.3 * u * u, 0.0)
	var tramos := 9
	for i in tramos:
		var u := float(i) / tramos
		var a: Vector3 = nervio.call(u)
		var b: Vector3 = nervio.call(u + 1.0 / tramos)
		var ancho := 0.17 * sin(PI * minf(u * 0.9 + 0.12, 1.0))
		for lado in [-1.0, 1.0]:
			var punta := a + Vector3(0.11, -ancho * 0.45, lado * ancho)
			for v: Vector3 in [a, punta, b]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var malla := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	malla.surface_set_material(0, m)
	return malla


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
	if tipo == "nieve":   # brillo de hielo y luz que se cuela en la nieve
		m.clearcoat_enabled = true
		m.clearcoat = 0.6
		m.clearcoat_roughness = 0.15
		m.backlight_enabled = true
		m.backlight = Color(0.35, 0.45, 0.65)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / s[1]
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = _manchas()
	m.uv2_triplanar = true
	m.uv2_world_triplanar = true
	m.uv2_scale = Vector3.ONE / (s[1] * 7.0)
	return m


static func _manchas() -> NoiseTexture2D:
	if not _ruidos.has("manchas"):
		var ruido := FastNoiseLite.new()
		ruido.seed = 5
		ruido.frequency = 0.018
		ruido.fractal_octaves = 4
		var tonos := Gradient.new()
		tonos.set_color(0, Color(0.68, 0.68, 0.68))
		tonos.set_color(1, Color(1.0, 1.0, 1.0))
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = ruido
		t.color_ramp = tonos
		_ruidos["manchas"] = t
	return _ruidos["manchas"]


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
		# Vetas de roca a distintas alturas.
		c = c.darkened(clampf(0.25 - alto * 0.4, 0.0, 0.25))
		return c.darkened(0.14 * maxf(sin(alto * 38.0 + p.x * 9.0), 0.0))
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
	m.albedo_texture = _textura(0.045, false)
	m.normal_enabled = true
	m.normal_texture = _textura(0.045, true, 2.0)
	m.normal_scale = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 26.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	malla.surface_set_material(0, m)
	_montanas[clave] = malla
	return malla
