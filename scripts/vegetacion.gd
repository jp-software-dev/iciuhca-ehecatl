extends RefCounted

# Árboles hechos por código (recurso propio): tronco, copa con orilla dentada y
# textura de hojas. Miden 1 m, centrados, para escalarlos al sembrarlos.
static var _hechos := {}


# Pino: cuatro pisos de ramas; más oscuro abajo y adentro.
static func pino(verde: Color, nieve := false) -> ArrayMesh:
	var clave := "pino_%s_%s" % [verde, nieve]
	if _hechos.has(clave):
		return _hechos[clave]
	var malla := ArrayMesh.new()
	_tronco(malla, -0.5, -0.22, 0.075, 0.05)
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piso in 4:
		var base := -0.34 + piso * 0.19
		var radio := 0.5 - piso * 0.095
		var punta := Vector3(0, base + 0.36 - piso * 0.02, 0)
		var orilla: Array[Vector3] = []
		for k in 14:
			var a := TAU * (k + piso * 0.4) / 14.0
			var r := radio * (1.0 if k % 2 == 0 else 0.68) * azar.randf_range(0.88, 1.12)
			orilla.append(Vector3(cos(a) * r, base - (0.05 if k % 2 == 0 else 0.0), sin(a) * r))
		var claro := verde.lightened(piso * 0.07)
		if nieve and piso > 0:
			claro = claro.lerp(Color(0.94, 0.96, 1.0), 0.25 + piso * 0.2)
		for k in 14:
			var a := orilla[k]
			var b := orilla[(k + 1) % 14]
			var normal := (b - punta).cross(a - punta).normalized()
			for dato in [[punta, claro.lightened(0.1)], [b, claro.darkened(0.12)], [a, claro.darkened(0.12)]]:
				st.set_normal(normal)
				st.set_color(dato[1])
				st.add_vertex(dato[0])
			# Cara de abajo, en sombra.
			for dato in [[Vector3(0, base + 0.04, 0), claro], [a, claro], [b, claro]]:
				st.set_normal(Vector3.DOWN)
				st.set_color((dato[1] as Color).darkened(0.5))
				st.add_vertex(dato[0])
	st.commit(malla)
	malla.surface_set_material(1, _hojas())
	_hechos[clave] = malla
	return malla


# Palmera: tronco curvo y nueve hojas que caen.
static func palmera(verde: Color) -> ArrayMesh:
	var clave := "palma_%s" % verde
	if _hechos.has(clave):
		return _hechos[clave]
	var malla := ArrayMesh.new()
	_tronco(malla, -0.5, 0.3, 0.05, 0.03)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var giro := Basis(Vector3.UP, k * TAU / 9.0)
		var nervio := func(u: float) -> Vector3:
			return giro * Vector3(u * 0.55, 0.3 + 0.2 * sin(u * PI * 0.8) - 0.22 * u * u, 0.0)
		var lado := giro * Vector3.BACK
		for i in 6:
			var u := i / 6.0
			var a: Vector3 = nervio.call(u)
			var b: Vector3 = nervio.call(u + 1.0 / 6.0)
			var ancho := 0.1 * sin(PI * minf(u * 0.85 + 0.15, 1.0))
			for s in [-1.0, 1.0]:
				for v: Vector3 in [a, a + lado * s * ancho + Vector3.DOWN * 0.03, b]:
					st.set_normal(Vector3.UP)
					st.set_color(verde.darkened(0.25 - u * 0.3))
					st.add_vertex(v)
	st.commit(malla)
	malla.surface_set_material(1, _hojas())
	_hechos[clave] = malla
	return malla


static func _tronco(malla: ArrayMesh, desde: float, hasta: float, abajo: float, arriba: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a := Vector3(cos(TAU * k / 7.0), 0, sin(TAU * k / 7.0))
		var b := Vector3(cos(TAU * (k + 1) / 7.0), 0, sin(TAU * (k + 1) / 7.0))
		var p := [a * abajo + Vector3.UP * desde, b * abajo + Vector3.UP * desde,
			b * arriba + Vector3.UP * hasta, a * arriba + Vector3.UP * hasta]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal((a + b).normalized())
			st.set_color(Color(0.34, 0.23, 0.14).darkened(0.2 if k % 2 == 0 else 0.0))
			st.add_vertex(p[i])
	st.commit(malla)
	malla.surface_set_material(malla.get_surface_count() - 1, _hojas(true))


# Hojas con grano y un poco de luz que las atraviesa; la corteza, sin ella.
static func _hojas(corteza := false) -> StandardMaterial3D:
	var clave := "material_%s" % corteza
	if _hechos.has(clave):
		return _hechos[clave]
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.09 if corteza else 0.14
	ruido.fractal_octaves = 3
	var tonos := Gradient.new()
	tonos.set_color(0, Color(0.55, 0.55, 0.55))
	tonos.set_color(1, Color(1.25, 1.25, 1.2))
	var textura := NoiseTexture2D.new()
	textura.width = 128
	textura.height = 128
	textura.seamless = true
	textura.noise = ruido
	textura.color_ramp = tonos
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = textura
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * (3.0 if corteza else 2.2)
	m.roughness = 0.92
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not corteza:
		m.backlight_enabled = true
		m.backlight = Color(0.25, 0.35, 0.1)
	_hechos[clave] = m
	return m
