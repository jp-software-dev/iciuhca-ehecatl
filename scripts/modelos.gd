extends RefCounted

# Vehículos low poly hechos por código (recurso propio). El frente es -Z.
# tipo: "calle", "pista", "todoterreno", "formula" o "moto". Misma caja de colisión.
# Quedan así: Modelo/Chasis (carrocería) y Modelo/Rueda... (para animarlas).


static func armar(auto: Node3D, tipo: String, pintura: Material) -> void:
	for hijo in auto.get_children():
		if hijo is MeshInstance3D or hijo.name == "Modelo":
			auto.remove_child(hijo)
			hijo.queue_free()
	var modelo := Node3D.new()
	modelo.name = "Modelo"
	modelo.set_meta("moto", tipo == "moto")
	auto.add_child(modelo)
	var c := Node3D.new()
	c.name = "Chasis"
	modelo.add_child(c)

	var vidrio := _color(Color(0.1, 0.15, 0.25))
	var negro := _color(Color(0.05, 0.05, 0.05))
	var blanco := _color(Color(0.92, 0.92, 0.92))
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
		_:
			_caja(c, "Carroceria", Vector3(2.0, 0.6, 4.0), Vector3.ZERO, pintura)
			_caja(c, "Cabina", Vector3(1.7, 0.6, 1.8), Vector3(0, 0.6, 0.4), vidrio)
			_caja(c, "Techo", Vector3(1.75, 0.1, 1.5), Vector3(0, 0.93, 0.45), pintura)
			_luces(c, 0.65, 0.05, -2.01, 2.01, luz, freno)
			_ruedas(modelo, 0.45, 0.4, 1.05, -0.05, negro, blanco)


static func _color(color: Color, brilla := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if brilla:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func _caja(padre: Node3D, nombre: String, tamano: Vector3, lugar: Vector3, material: Material) -> void:
	var caja := BoxMesh.new()
	caja.size = tamano
	_pieza(padre, nombre, caja, Transform3D(Basis(), lugar), material)


static func _esfera(padre: Node3D, radio: float, lugar: Vector3, material: Material) -> void:
	var bola := SphereMesh.new()
	bola.radius = radio
	bola.height = radio * 2.0
	bola.radial_segments = 10
	bola.rings = 5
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
	rueda.radial_segments = 12
	rueda.rings = 0
	return rueda


# Cada rueda es un nodo con la llanta y un rin en cruz, para que se vea girar.
static func _poner_rueda(padre: Node3D, malla: Mesh, lugar: Vector3, radio: float, ancho: float, goma: Material, rin: Material) -> void:
	var rueda := Node3D.new()
	rueda.name = "Rueda"
	rueda.position = lugar
	padre.add_child(rueda, true)
	_pieza(rueda, "Llanta", malla, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), goma)
	_caja(rueda, "Rin", Vector3(ancho + 0.04, radio * 1.1, radio * 0.22), Vector3.ZERO, rin)
	_caja(rueda, "Rin2", Vector3(ancho + 0.04, radio * 0.22, radio * 1.1), Vector3.ZERO, rin)


static func _pieza(padre: Node3D, nombre: String, malla: Mesh, donde: Transform3D, material: Material) -> void:
	var nodo := MeshInstance3D.new()
	nodo.name = nombre
	nodo.mesh = malla
	nodo.material_override = material
	nodo.transform = donde
	padre.add_child(nodo, true)
