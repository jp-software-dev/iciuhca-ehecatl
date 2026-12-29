extends RefCounted

# Vehículos de curvas suaves hechos por código (recurso propio). El frente es -Z.
# tipo: "calle", "pista", "todoterreno", "formula" o "moto". Misma caja de colisión.
# Quedan así: Modelo/Chasis (carrocería) y Modelo/Rueda... (para animarlas).


# variante 0 a 9: agrega franjas, alerones, parrilla o luces distintas.
static func armar(auto: Node3D, tipo: String, pintura: Material, variante := 0) -> void:
	for hijo in auto.get_children():
		if hijo is MeshInstance3D or hijo.name == "Modelo":
			auto.remove_child(hijo)
			hijo.queue_free()
	var modelo := Node3D.new()
	modelo.name = "Modelo"
	modelo.set_meta("moto", tipo.begins_with("moto"))
	auto.add_child(modelo)
	var c := Node3D.new()
	c.name = "Chasis"
	modelo.add_child(c)

	# Pintura con barniz, vidrio que refleja, goma mate y rines de metal.
	if pintura is StandardMaterial3D:
		_acabado(pintura, 0.45, 0.22)
		pintura.clearcoat_enabled = true
		pintura.clearcoat_roughness = 0.08
	var vidrio := _acabado(_color(Color(0.08, 0.13, 0.22)), 0.8, 0.06)
	var negro := _acabado(_color(Color(0.05, 0.05, 0.05)), 0.0, 0.75)
	var blanco := _acabado(_color(Color(0.9, 0.9, 0.92)), 0.6, 0.3)
	var luz := _color(Color(1.0, 0.95, 0.7), true)
	var freno := _color(Color(0.9, 0.05, 0.05), true)
	match tipo:
		"pista":
			_caja(c, "Carroceria", Vector3(2.1, 0.4, 4.2), Vector3(0, -0.05, 0), pintura)
			_caja(c, "Franja", Vector3(0.45, 0.42, 4.22), Vector3(0, -0.04, 0), blanco)
			_caja(c, "Cabina", Vector3(1.4, 0.42, 1.5), Vector3(0, 0.36, 0.3), vidrio)
			_caja(c, "Aleron", Vector3(2.3, 0.1, 0.55), Vector3(0, 0.72, 1.9), pintura)
			for x in [-0.8, 0.8]:
				_caja(c, "Soporte", Vector3(0.12, 0.55, 0.2), Vector3(x, 0.4, 1.9), negro)
			_caja(c, "Difusor", Vector3(2.3, 0.1, 0.4), Vector3(0, -0.25, -2.15), negro)
			_luces(c, 0.75, 0.0, -2.11, 2.11, luz, freno)
			_ruedas(modelo, 0.45, 0.5, 1.1, -0.05, negro, blanco)
		"todoterreno":
			_caja(c, "Carroceria", Vector3(2.1, 0.75, 3.9), Vector3(0, 0.3, 0), pintura)
			_caja(c, "Cabina", Vector3(1.9, 0.7, 2.0), Vector3(0, 1.0, 0.3), vidrio)
			_caja(c, "Techo", Vector3(2.0, 0.15, 2.1), Vector3(0, 1.42, 0.3), pintura)
			for x in [-0.6, 0.0, 0.6]:
				_caja(c, "Faro", Vector3(0.3, 0.22, 0.2), Vector3(x, 1.6, -0.6), luz)
			_caja(c, "Defensa", Vector3(2.3, 0.35, 0.3), Vector3(0, 0.1, -2.05), negro)
			_luces(c, 0.75, 0.4, -1.96, 1.96, luz, freno)
			_ruedas(modelo, 0.65, 0.55, 1.18, 0.15, negro, blanco)
		"formula":
			_caja(c, "Carroceria", Vector3(0.9, 0.42, 3.4), Vector3(0, -0.05, 0.2), pintura)
			_caja(c, "Nariz", Vector3(0.45, 0.25, 1.3), Vector3(0, -0.1, -2.0), pintura)
			for x in [-0.75, 0.75]:
				_caja(c, "Ponton", Vector3(0.55, 0.35, 1.5), Vector3(x, -0.12, 0.4), pintura)
			_caja(c, "AlaDelantera", Vector3(2.4, 0.09, 0.45), Vector3(0, -0.28, -2.45), blanco)
			_caja(c, "AlaTrasera", Vector3(1.8, 0.12, 0.55), Vector3(0, 0.7, 2.0), negro)
			_caja(c, "Soporte", Vector3(0.15, 0.6, 0.25), Vector3(0, 0.4, 2.0), negro)
			_esfera(c, 0.3, Vector3(0, 0.38, 0.2), blanco)
			_caja(c, "Visor", Vector3(0.4, 0.14, 0.15), Vector3(0, 0.4, -0.05), vidrio)
			_ruedas(modelo, 0.48, 0.55, 1.15, -0.02, negro, _color(Color(0.95, 0.8, 0.1)))
		"moto":
			_caja(c, "Carroceria", Vector3(0.5, 0.45, 1.6), Vector3(0, 0.15, 0.0), pintura)
			_caja(c, "Carenado", Vector3(0.55, 0.55, 0.5), Vector3(0, 0.35, -0.85), pintura)
			_caja(c, "Parabrisas", Vector3(0.45, 0.3, 0.08), Vector3(0, 0.75, -1.0), vidrio)
			_caja(c, "Manubrio", Vector3(1.1, 0.08, 0.08), Vector3(0, 0.7, -0.75), negro)
			_caja(c, "Torso", Vector3(0.55, 0.75, 0.4), Vector3(0, 0.85, 0.15), negro)
			_caja(c, "Piernas", Vector3(0.65, 0.3, 0.8), Vector3(0, 0.42, 0.1), negro)
			_esfera(c, 0.3, Vector3(0, 1.45, -0.05), pintura)
			_luces(c, 0.0, 0.4, -1.12, 0.82, luz, freno)
			var goma := _rueda_malla(0.55, 0.3)
			for z in [-1.15, 1.05]:
				_poner_rueda(modelo, goma, Vector3(0, 0.05, z), 0.55, 0.3, negro, blanco)
		"camion":
			_caja(c, "Carroceria", Vector3(2.3, 0.8, 4.3), Vector3(0, 0.55, 0), pintura)
			_caja(c, "Cabina", Vector3(2.2, 1.0, 1.6), Vector3(0, 1.45, -0.5), pintura)
			_caja(c, "Parabrisas", Vector3(2.0, 0.55, 0.1), Vector3(0, 1.6, -1.32), vidrio)
			_caja(c, "Caja", Vector3(2.35, 0.5, 1.9), Vector3(0, 1.15, 1.2), negro)
			for x in [-1.0, 1.0]:
				_caja(c, "Escape", Vector3(0.18, 1.5, 0.18), Vector3(x, 1.7, 0.45), blanco)
			_caja(c, "Defensa", Vector3(2.5, 0.45, 0.3), Vector3(0, 0.35, -2.25), blanco)
			_luces(c, 0.85, 0.65, -2.16, 2.16, luz, freno)
			_ruedas(modelo, 0.85, 0.65, 1.3, 0.35, negro, blanco)
		"moto_pista":
			_caja(c, "Carroceria", Vector3(0.6, 0.5, 2.0), Vector3(0, 0.15, 0.0), pintura)
			_caja(c, "Carenado", Vector3(0.75, 0.75, 0.9), Vector3(0, 0.3, -0.8), pintura)
			_caja(c, "Franja", Vector3(0.77, 0.14, 0.92), Vector3(0, 0.35, -0.8), blanco)
			_caja(c, "Parabrisas", Vector3(0.5, 0.35, 0.08), Vector3(0, 0.82, -1.1), vidrio)
			_caja(c, "Cola", Vector3(0.45, 0.25, 0.7), Vector3(0, 0.55, 1.0), pintura)
			_caja(c, "Torso", Vector3(0.55, 0.5, 0.85), Vector3(0, 0.8, 0.1), pintura)
			_caja(c, "Piernas", Vector3(0.7, 0.3, 0.8), Vector3(0, 0.42, 0.3), negro)
			_esfera(c, 0.3, Vector3(0, 1.1, -0.45), blanco)
			_luces(c, 0.0, 0.4, -1.27, 1.37, luz, freno)
			var llanta := _rueda_malla(0.6, 0.38)
			for z in [-1.3, 1.25]:
				_poner_rueda(modelo, llanta, Vector3(0, 0.1, z), 0.6, 0.38, negro, pintura)
		"jet":
			_caja(c, "Fuselaje", Vector3(0.9, 0.7, 4.6), Vector3.ZERO, pintura)
			_caja(c, "Nariz", Vector3(0.5, 0.4, 1.3), Vector3(0, 0, -2.85), pintura)
			_caja(c, "Cabina", Vector3(0.6, 0.35, 1.2), Vector3(0, 0.45, -1.2), vidrio)
			for x in [-1.0, 1.0]:
				_caja_girada(c, Vector3(2.4, 0.12, 1.2), Vector3(x * 1.35, -0.05, 0.6), -x * 0.45, pintura)
				_caja_girada(c, Vector3(1.0, 0.1, 0.6), Vector3(x * 0.75, 0.0, 2.1), -x * 0.4, pintura)
				_caja(c, "Misil", Vector3(0.18, 0.18, 1.3), Vector3(x * 1.7, -0.25, 0.7), blanco)
			_caja(c, "Timon", Vector3(0.1, 1.2, 0.9), Vector3(0, 0.8, 1.9), pintura)
			_caja(c, "Tobera", Vector3(0.6, 0.5, 0.2), Vector3(0, 0, 2.4), freno)
		"heli":
			_caja(c, "Cabina", Vector3(1.7, 1.4, 2.4), Vector3.ZERO, pintura)
			_caja(c, "Cristal", Vector3(1.5, 0.8, 0.15), Vector3(0, 0.2, -1.22), vidrio)
			_caja(c, "Cola", Vector3(0.45, 0.45, 2.8), Vector3(0, 0.2, 2.5), pintura)
			_caja(c, "Aleta", Vector3(0.12, 1.1, 0.6), Vector3(0, 0.7, 3.8), pintura)
			_caja(c, "Mastil", Vector3(0.2, 0.5, 0.2), Vector3(0, 0.9, 0), negro)
			for x in [-0.8, 0.8]:
				_caja(c, "Patin", Vector3(0.14, 0.14, 2.6), Vector3(x, -1.15, 0), negro)
				_caja(c, "Arma", Vector3(0.25, 0.25, 1.2), Vector3(x * 1.3, -0.5, -0.4), negro)
			var rotor := Node3D.new()
			rotor.name = "Rotor"
			rotor.position = Vector3(0, 1.2, 0)
			c.add_child(rotor)
			_caja(rotor, "Aspa", Vector3(6.4, 0.06, 0.3), Vector3.ZERO, negro)
			_caja(rotor, "Aspa2", Vector3(0.3, 0.06, 6.4), Vector3.ZERO, negro)
			var estela := _color(Color(0.7, 0.75, 0.8, 0.16), true)
			estela.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var disco := CylinderMesh.new()
			disco.top_radius = 3.25
			disco.bottom_radius = 3.25
			disco.height = 0.02
			disco.radial_segments = 32
			disco.rings = 0
			_pieza(rotor, "Disco", disco, Transform3D(), estela)
		_:
			_caja(c, "Carroceria", Vector3(2.0, 0.6, 4.0), Vector3.ZERO, pintura)
			_caja(c, "Cabina", Vector3(1.7, 0.6, 1.8), Vector3(0, 0.6, 0.4), vidrio)
			_caja(c, "Techo", Vector3(1.75, 0.1, 1.5), Vector3(0, 0.93, 0.45), pintura)
			_luces(c, 0.65, 0.05, -2.01, 2.01, luz, freno)
			_ruedas(modelo, 0.45, 0.4, 1.05, -0.05, negro, blanco)
	# Espejos y escapes en los coches.
	if tipo in ["calle", "pista", "todoterreno", "camion"]:
		var alto: float = {"calle": 0.45, "pista": 0.3, "todoterreno": 0.85, "camion": 1.45}[tipo]
		for x in [-1.15, 1.15]:
			_caja(c, "Espejo", Vector3(0.28, 0.18, 0.2), Vector3(x, alto, -0.55), pintura)
		for x in [-0.55, 0.55]:
			_caja(c, "Tubo", Vector3(0.22, 0.16, 0.3), Vector3(x, -0.12, 2.05), blanco)
	if variante > 0:
		_detalles(c, tipo, variante)


static func _acabado(m: StandardMaterial3D, metal: float, rugoso: float) -> StandardMaterial3D:
	m.metallic = metal
	m.roughness = rugoso
	return m


static func _detalles(c: Node3D, tipo: String, variante: int) -> void:
	var tono := _color([Color(0.95, 0.95, 0.95), Color(0.06, 0.06, 0.07), Color(1.0, 0.75, 0.1)][variante % 3])
	var luz := _color(Color(1.0, 0.95, 0.7), true)
	# Altura del lomo y medio ancho de cada tipo, para apoyar los adornos.
	var lomo: float = {"calle": 1.0, "pista": 0.62, "todoterreno": 1.54, "camion": 2.0, "formula": 0.2,
		"moto": 0.42, "moto_pista": 0.45, "jet": 0.38, "heli": 0.74}.get(tipo, 1.0)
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


static func _caja_girada(padre: Node3D, tamano: Vector3, lugar: Vector3, giro: float, material: Material) -> void:
	_pieza(padre, "Ala", _redonda(tamano), Transform3D(Basis(Vector3.UP, giro), lugar), material)


static func _esfera(padre: Node3D, radio: float, lugar: Vector3, material: Material) -> void:
	var bola := SphereMesh.new()
	bola.radius = radio
	bola.height = radio * 2.0
	bola.radial_segments = 20
	bola.rings = 10
	_pieza(padre, "Casco", bola, Transform3D(Basis(), lugar), material)


static func _luces(padre: Node3D, x: float, y: float, frente: float, atras: float, luz: Material, freno: Material) -> void:
	for lado in ([0.0] if x == 0.0 else [-x, x]):
		_caja(padre, "Faro", Vector3(0.3, 0.15, 0.05), Vector3(lado, y, frente), luz)
		_caja(padre, "Calavera", Vector3(0.3, 0.15, 0.05), Vector3(lado, y, atras), freno)


static func _ruedas(padre: Node3D, radio: float, ancho: float, x: float, y: float, goma: Material, rin: Material) -> void:
	var malla := _rueda_malla(radio, ancho)
	for lado in [-x, x]:
		for z in [-1.35, 1.35]:
			_poner_rueda(padre, malla, Vector3(lado, y, z), radio, ancho, goma, rin)


static func _rueda_malla(radio: float, ancho: float) -> CylinderMesh:
	var rueda := CylinderMesh.new()
	rueda.top_radius = radio
	rueda.bottom_radius = radio
	rueda.height = ancho
	rueda.radial_segments = 24
	rueda.rings = 0
	return rueda


# Cada rueda es un nodo con la llanta y un rin en cruz, para que se vea girar.
static func _poner_rueda(padre: Node3D, malla: Mesh, lugar: Vector3, radio: float, ancho: float, goma: Material, rin: Material) -> void:
	var rueda := Node3D.new()
	rueda.name = "Rueda"
	rueda.position = lugar
	padre.add_child(rueda, true)
	_pieza(rueda, "Llanta", malla, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), goma)
	var aro := CylinderMesh.new()
	aro.top_radius = radio * 0.62
	aro.bottom_radius = radio * 0.62
	aro.height = ancho + 0.02
	aro.radial_segments = 20
	aro.rings = 0
	_pieza(rueda, "Aro", aro, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), rin)
	# Rayos oscuros sobre el rin para que se note el giro.
	var sombra := _acabado(_color(Color(0.12, 0.12, 0.14)), 0.5, 0.4)
	for k in 3:
		_pieza(rueda, "Rayo", _redonda(Vector3(ancho + 0.05, radio * 1.1, radio * 0.14)),
			Transform3D(Basis(Vector3.RIGHT, k * PI / 3.0), Vector3.ZERO), sombra)


static func _pieza(padre: Node3D, nombre: String, malla: Mesh, donde: Transform3D, material: Material) -> void:
	var nodo := MeshInstance3D.new()
	nodo.name = nombre
	nodo.mesh = malla
	nodo.material_override = material
	nodo.transform = donde
	padre.add_child(nodo, true)
