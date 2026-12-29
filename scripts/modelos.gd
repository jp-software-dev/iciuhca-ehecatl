extends RefCounted

# Vehículos modelados en Blender (herramientas/blender/vehiculos.py, recurso propio)
# y sus adornos hechos por código. El frente es -Z.
# tipo: "calle", "pista", "todoterreno", "formula" o "moto". Misma caja de colisión.
# Quedan así: Modelo/Chasis (carrocería) y Modelo/Rueda... (para animarlas).


# variante 0 a 9: agrega franjas, alerones, parrilla o luces distintas.
static func armar(auto: Node3D, tipo: String, pintura: Material, variante := 0) -> void:
	for hijo in auto.get_children():
		if hijo is MeshInstance3D or hijo.name == "Modelo":
			auto.remove_child(hijo)
			hijo.queue_free()
	# Pintura con barniz, vidrio que refleja, goma mate y metal.
	if pintura is StandardMaterial3D:
		_acabado(pintura, 0.45, 0.22)
		pintura.clearcoat_enabled = true
		pintura.clearcoat_roughness = 0.08
		pintura.rim_enabled = true   # contorno brillante, como de salón
		pintura.rim = 0.25
		pintura.rim_tint = 0.5
	var materiales := {
		"pintura": pintura,
		"vidrio": _acabado(_color(Color(0.08, 0.13, 0.22)), 0.8, 0.06),
		"negro": _acabado(_color(Color(0.05, 0.05, 0.05)), 0.0, 0.6),
		"goma": _grano(_acabado(_color(Color(0.035, 0.035, 0.04)), 0.0, 0.92), 9.0),
		"metal": _acabado(_color(Color(0.8, 0.82, 0.86)), 0.85, 0.25),
		# Más brillantes que el blanco para que el glow los encienda.
		"luz": _color(Color(1.0, 0.95, 0.7) * 1.8, true),
		"freno": _color(Color(0.9, 0.05, 0.05), true),
	}
	auto.set_meta("freno", materiales.freno)
	var clave := tipo if ResourceLoader.exists("res://modelos/%s.glb" % tipo) else "calle"
	var escena: Node = (load("res://modelos/%s.glb" % clave) as PackedScene).instantiate()
	var modelo: Node3D = escena.get_node("Modelo")
	escena.remove_child(modelo)
	escena.free()
	modelo.owner = null
	modelo.set_meta("moto", tipo.begins_with("moto"))
	for nodo: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		for k in nodo.mesh.get_surface_count():
			var nombre: String = nodo.mesh.surface_get_material(k).resource_name
			nodo.set_surface_override_material(k, materiales.get(nombre, pintura))
	auto.add_child(modelo)
	var c: Node3D = modelo.get_node("Chasis")
	var rotor := c.get_node_or_null("Rotor")
	if rotor:   # disco tenue que simula las aspas en movimiento
		var estela := _color(Color(0.7, 0.75, 0.8, 0.16), true)
		estela.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var disco := CylinderMesh.new()
		disco.top_radius = 3.25
		disco.bottom_radius = 3.25
		disco.height = 0.02
		disco.radial_segments = 32
		disco.rings = 0
		_pieza(rotor, "Disco", disco, Transform3D(), estela)
	if variante > 0:
		_detalles(c, tipo, variante)


static func _acabado(m: StandardMaterial3D, metal: float, rugoso: float) -> StandardMaterial3D:
	m.metallic = metal
	m.roughness = rugoso
	return m


# Relieve de ruido para que el hule no se vea como plástico liso.
static var _relieve: NoiseTexture2D


static func _grano(m: StandardMaterial3D, repetir: float) -> StandardMaterial3D:
	if _relieve == null:
		var ruido := FastNoiseLite.new()
		ruido.frequency = 0.08
		_relieve = NoiseTexture2D.new()
		_relieve.width = 128
		_relieve.height = 128
		_relieve.seamless = true
		_relieve.as_normal_map = true
		_relieve.bump_strength = 6.0
		_relieve.noise = ruido
	m.normal_enabled = true
	m.normal_texture = _relieve
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * repetir
	return m


static func _detalles(c: Node3D, tipo: String, variante: int) -> void:
	var tono := _color([Color(0.95, 0.95, 0.95), Color(0.06, 0.06, 0.07), Color(1.0, 0.75, 0.1)][variante % 3])
	var luz := _color(Color(1.0, 0.95, 0.7), true)
	# Altura del lomo y medio ancho de cada tipo, para apoyar los adornos.
	var lomo: float = {"calle": 1.0, "pista": 0.72, "todoterreno": 1.54, "camion": 2.04, "formula": 0.24,
		"moto": 0.62, "moto_pista": 0.66, "jet": 0.36, "heli": 1.0}.get(tipo, 1.0)
	var lado: float = {"moto": 0.3, "moto_pista": 0.38, "formula": 0.75, "jet": 0.47, "heli": 0.87}.get(tipo, 1.05)
	var estilo := (variante - 1) % 5
	if estilo == 0 or variante >= 6:
		for x in [-lado, lado]:
			_caja(c, "Costado", Vector3(0.05, 0.14, 2.2), Vector3(x, 0.05, 0.2), tono)
	match estilo:
		1:   # alerón
			_caja(c, "Aleron2", Vector3(lado * 2.0 + 0.2, 0.1, 0.45), Vector3(0, lomo + 0.3, 1.8), tono)
			for x in [-lado * 0.6, lado * 0.6]:
				_caja(c, "Poste", Vector3(0.1, 0.35, 0.15), Vector3(x, lomo + 0.12, 1.8), tono)
		2:   # doble franja sobre el lomo
			for x in [-lado * 0.3, lado * 0.3]:
				_caja(c, "Raya", Vector3(0.12, 0.05, 1.6), Vector3(x, lomo, 0.3), tono)
		3:   # luces arriba
			for x in [-lado * 0.45, 0.0, lado * 0.45]:
				_caja(c, "Luz", Vector3(0.2, 0.16, 0.14), Vector3(x, lomo + 0.08, -0.2), luz)
		4:   # escapes o tubos traseros
			for x in [-lado * 0.7, lado * 0.7]:
				_caja(c, "Tubo", Vector3(0.18, 0.18, 1.0), Vector3(x, lomo - 0.25, 1.9), tono)


static func _color(color: Color, brilla := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if brilla:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func _caja(padre: Node3D, nombre: String, tamano: Vector3, lugar: Vector3, material: Material) -> void:
	# Cuánto se cierra arriba y al frente según la pieza.
	var arriba: float = {"Cabina": 0.3, "Carroceria": 0.07, "Parabrisas": 0.15}.get(nombre, 0.0)
	var frente: float = {"Nariz": 0.7, "Carroceria": 0.12, "Carenado": 0.35, "Fuselaje": 0.2}.get(nombre, 0.0)
	_pieza(padre, nombre, _redonda(tamano, arriba, frente), Transform3D(Basis(), lugar), material)


static var _mallas := {}


# Caja con orillas redondeadas, que puede cerrarse hacia arriba o hacia el frente.
static func _redonda(tamano: Vector3, arriba := 0.0, frente := 0.0) -> ArrayMesh:
	var clave := "%s_%s_%s" % [tamano, arriba, frente]
	if _mallas.has(clave):
		return _mallas[clave]
	var medio := tamano / 2.0
	var radio := minf(minf(medio.x, minf(medio.y, medio.z)) * 0.8, 0.3)
	var dentro := medio - Vector3.ONE * radio
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for eje in 3:
		for signo in [-1.0, 1.0]:
			var u := (eje + 1) % 3
			var v := (eje + 2) % 3
			# Pocos cortes: tres en las orillas curvas y uno en lo plano.
			var cortes_u := [-medio[u], -dentro[u] - radio * 0.6, -dentro[u], 0.0, dentro[u], dentro[u] + radio * 0.6, medio[u]]
			var cortes_v := [-medio[v], -dentro[v] - radio * 0.6, -dentro[v], 0.0, dentro[v], dentro[v] + radio * 0.6, medio[v]]
			for i in cortes_u.size() - 1:
				for k in cortes_v.size() - 1:
					var esquinas: Array = []
					for par in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
						var p := Vector3.ZERO
						p[eje] = signo * medio[eje]
						p[u] = cortes_u[par[0]]
						p[v] = cortes_v[par[1]]
						var centro := p.clamp(-dentro, dentro)
						var normal := (p - centro).normalized()
						var q := centro + normal * radio
						var alto := clampf(q.y / tamano.y + 0.5, 0.0, 1.0)
						var adelante := clampf(-q.z / tamano.z * 2.0, 0.0, 1.0)
						q.x *= (1.0 - arriba * alto) * (1.0 - frente * adelante * adelante)
						q.z *= 1.0 - arriba * alto
						q.y -= frente * adelante * adelante * maxf(q.y, 0.0)
						esquinas.append([q, normal])
					var orden := [0, 1, 2, 0, 2, 3] if signo < 0.0 else [0, 2, 1, 0, 3, 2]
					for n in orden:
						st.set_normal(esquinas[n][1])
						st.add_vertex(esquinas[n][0])
	_mallas[clave] = st.commit()
	return _mallas[clave]


static func _pieza(padre: Node3D, nombre: String, malla: Mesh, donde: Transform3D, material: Material) -> void:
	var nodo := MeshInstance3D.new()
	nodo.name = nombre
	nodo.mesh = malla
	nodo.material_override = material
	nodo.transform = donde
	padre.add_child(nodo, true)
