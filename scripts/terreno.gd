extends RefCounted

# Relieve hasta el horizonte (recurso propio): montañas de ruido talladas con
# erosión hidráulica, con pasto, roca y nieve según la altura y la pendiente.
# La malla es fina cerca del recorrido y gruesa a lo lejos.
const LADO := 161
const MEDIO := 2600.0        # metros desde el centro hasta el borde
const GOTAS := 22000

const SOMBREADO := "shader_type spatial;
render_mode cull_disabled;
uniform vec3 suelo : source_color;
uniform vec3 verde : source_color;
uniform vec3 roca : source_color;
uniform float nieve;
uniform sampler2D grano : filter_linear_mipmap, repeat_enable;
varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Relieve fino: se inclina la normal según el grano.
	float paso = 2.5;
	float aqui = texture(grano, mundo.xz * 0.012).r;
	float este = texture(grano, (mundo.xz + vec2(paso, 0.0)) * 0.012).r;
	float sur = texture(grano, (mundo.xz + vec2(0.0, paso)) * 0.012).r;
	vec3 n = normalize(normal_mundo + vec3(aqui - este, 0.0, aqui - sur) * 2.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fino = texture(grano, mundo.xz * 0.03).r;
	float ancho = texture(grano, mundo.xz * 0.004).r;
	float pendiente = 1.0 - abs(normal_mundo.y);
	float alto = mundo.y + (ancho - 0.5) * 60.0;
	vec3 c = mix(suelo, verde, smoothstep(3.0, 30.0, alto));
	c = mix(c, roca, max(smoothstep(0.22, 0.42, pendiente), smoothstep(110.0, 170.0, alto) * 0.7));
	c = mix(c, vec3(0.94, 0.96, 1.0), nieve * smoothstep(120.0, 160.0, alto) * (1.0 - smoothstep(0.45, 0.65, pendiente)));
	// Vetas en la roca y sombras de nubes que pasan.
	c *= 1.0 - 0.18 * smoothstep(0.2, 0.45, pendiente) * step(0.55, fract(mundo.y * 0.07 + fino));
	float nube = smoothstep(0.45, 0.65, texture(grano, mundo.xz * 0.0011 + TIME * 0.004).r);
	ALBEDO = c * (0.82 + fino * 0.36) * (1.0 - 0.3 * nube) * COLOR.r;
	ROUGHNESS = 0.93;
}"

static var _alturas := PackedFloat32Array()   # 0..1, se talla una sola vez


# Montañas con crestas y valles labrados gota por gota.
static func _tallar() -> PackedFloat32Array:
	if _alturas.size() > 0:
		return _alturas
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.022
	ruido.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ruido.fractal_octaves = 5
	var h := PackedFloat32Array()
	h.resize(LADO * LADO)
	for j in LADO:
		for i in LADO:
			h[j * LADO + i] = clampf(ruido.get_noise_2d(i, j) * 0.5 + 0.5, 0.0, 1.0)
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	for gota in GOTAS:
		var x := azar.randf_range(1.0, LADO - 2.0)
		var y := azar.randf_range(1.0, LADO - 2.0)
		var dx := 0.0
		var dy := 0.0
		var carga := 0.0
		for paso in 24:
			var i := int(x)
			var j := int(y)
			var u := x - i
			var v := y - j
			var k := j * LADO + i
			var a := h[k]
			var b := h[k + 1]
			var c := h[k + LADO]
			var d := h[k + LADO + 1]
			dx = dx * 0.4 - ((b - a) * (1.0 - v) + (d - c) * v)
			dy = dy * 0.4 - ((c - a) * (1.0 - u) + (d - b) * u)
			var largo := sqrt(dx * dx + dy * dy)
			if largo < 0.00001:
				break
			x += dx / largo
			y += dy / largo
			if x < 1.0 or y < 1.0 or x >= LADO - 2.0 or y >= LADO - 2.0:
				break
			var nuevo := h[int(y) * LADO + int(x)]
			var baja := a - nuevo
			var cabe := maxf(baja, 0.01) * 4.0
			# Deja sedimento si va llena o sube; si no, arranca.
			var cambio := minf((cabe - carga) * 0.3, baja)
			if baja < 0.0:
				cambio = -minf(carga, -baja)
			elif carga > cabe:
				cambio = -(carga - cabe) * 0.3
			carga += cambio
			h[k] = a - cambio * (1.0 - u) * (1.0 - v)
			h[k + 1] = b - cambio * u * (1.0 - v)
			h[k + LADO] = c - cambio * (1.0 - u) * v
			h[k + LADO + 1] = d - cambio * u * v
	for k in h.size():
		h[k] = clampf(h[k], 0.0, 1.0)
	_alturas = h
	return h


# "valle" es la mitad del ancho que queda plano para jugar; "largo" (z inicial,
# z final) del recorrido. Con "mar" no hay montañas del lado izquierdo.
static func crear(centro_z: float, largo: Vector2, valle: float, alto: float,
		suelo: Color, verde: Color, nieve: bool, mar := false) -> MeshInstance3D:
	var h := _tallar()
	var puntos := PackedVector3Array()
	puntos.resize(LADO * LADO)
	for j in LADO:
		for i in LADO:
			var u := float(i) / (LADO - 1) * 2.0 - 1.0
			var v := float(j) / (LADO - 1) * 2.0 - 1.0
			var x := signf(u) * pow(absf(u), 1.5) * MEDIO
			var z := centro_z + signf(v) * pow(absf(v), 1.35) * MEDIO
			var fuera := maxf(absf(x) - valle, maxf(z - largo.x, largo.y - z))
			var sube := smoothstep(0.0, 320.0, fuera)
			if mar and x < 0.0:
				sube = 0.0
			var y := -2.0 + sube * pow(h[j * LADO + i], 2.2) * alto * (1.0 + smoothstep(500.0, 1500.0, fuera) * 0.8)
			puntos[j * LADO + i] = Vector3(x, y, z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in LADO:
		for i in LADO:
			# Los pliegues (más bajos que sus vecinos) reciben menos luz.
			var k := j * LADO + i
			var alrededor := (puntos[j * LADO + maxi(i - 2, 0)].y + puntos[j * LADO + mini(i + 2, LADO - 1)].y
				+ puntos[maxi(j - 2, 0) * LADO + i].y + puntos[mini(j + 2, LADO - 1) * LADO + i].y) / 4.0
			var luz := clampf(1.0 - (alrededor - puntos[k].y) * 0.02, 0.55, 1.12)
			st.set_color(Color(luz, luz, luz))
			st.add_vertex(puntos[k])
	for j in LADO - 1:
		for i in LADO - 1:
			var k := j * LADO + i
			for n: int in [k, k + 1, k + LADO + 1, k, k + LADO + 1, k + LADO]:
				st.add_index(n)
	st.generate_normals()
	var material := ShaderMaterial.new()
	var sombreado := Shader.new()
	sombreado.code = SOMBREADO
	material.shader = sombreado
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.03
	ruido.fractal_octaves = 4
	var grano := NoiseTexture2D.new()
	grano.seamless = true
	grano.noise = ruido
	for dato in [["suelo", suelo], ["verde", verde], ["roca", verde.lerp(Color(0.34, 0.31, 0.29), 0.7)],
			["nieve", 1.0 if nieve else 0.0], ["grano", grano]]:
		material.set_shader_parameter(dato[0], dato[1])
	var nodo := MeshInstance3D.new()
	nodo.mesh = st.commit()
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return nodo
