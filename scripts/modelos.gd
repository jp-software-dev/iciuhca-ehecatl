extends RefCounted

# Carrocerías low poly hechas por código (recurso propio). El frente es -Z.
# tipo: "calle", "pista" o "todoterreno". Todas usan la misma caja de colisión.


static func armar(auto: Node3D, tipo: String, pintura: Material) -> void:
	for hijo in auto.get_children():
		if hijo is MeshInstance3D:
			auto.remove_child(hijo)
			hijo.queue_free()

	var vidrio := _color(Color(0.1, 0.15, 0.25))
	var negro := _color(Color(0.05, 0.05, 0.05))
	var blanco := _color(Color(0.92, 0.92, 0.92))
	match tipo:
		"pista":
			_caja(auto, "Carroceria", Vector3(2.1, 0.4, 4.2), Vector3(0, -0.05, 0), pintura)
			_caja(auto, "Franja", Vector3(0.45, 0.42, 4.22), Vector3(0, -0.04, 0), blanco)
			_caja(auto, "Cabina", Vector3(1.4, 0.42, 1.5), Vector3(0, 0.36, 0.3), vidrio)
			_caja(auto, "Aleron", Vector3(2.3, 0.1, 0.55), Vector3(0, 0.72, 1.9), pintura)
			for x in [-0.8, 0.8]:
				_caja(auto, "Soporte", Vector3(0.12, 0.55, 0.2), Vector3(x, 0.4, 1.9), negro)
			_caja(auto, "Difusor", Vector3(2.3, 0.1, 0.4), Vector3(0, -0.25, -2.15), negro)
			_ruedas(auto, 0.45, 0.5, 1.1, -0.05, negro)
		"todoterreno":
			_caja(auto, "Carroceria", Vector3(2.1, 0.75, 3.9), Vector3(0, 0.3, 0), pintura)
			_caja(auto, "Cabina", Vector3(1.9, 0.7, 2.0), Vector3(0, 1.0, 0.3), vidrio)
			_caja(auto, "Techo", Vector3(2.0, 0.15, 2.1), Vector3(0, 1.42, 0.3), pintura)
			for x in [-0.6, 0.0, 0.6]:
				_caja(auto, "Faro", Vector3(0.3, 0.22, 0.2), Vector3(x, 1.6, -0.6), _color(Color(1, 0.85, 0.3)))
			_caja(auto, "Defensa", Vector3(2.3, 0.35, 0.3), Vector3(0, 0.1, -2.05), negro)
			_ruedas(auto, 0.65, 0.55, 1.18, 0.15, negro)
		_:
			_caja(auto, "Carroceria", Vector3(2.0, 0.6, 4.0), Vector3.ZERO, pintura)
			_caja(auto, "Cabina", Vector3(1.7, 0.6, 1.8), Vector3(0, 0.6, 0.4), vidrio)
			_ruedas(auto, 0.45, 0.4, 1.05, -0.05, negro)


static func _color(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


static func _caja(padre: Node3D, nombre: String, tamano: Vector3, lugar: Vector3, material: Material) -> void:
	var caja := BoxMesh.new()
	caja.size = tamano
	_pieza(padre, nombre, caja, Transform3D(Basis(), lugar), material)


static func _ruedas(padre: Node3D, radio: float, ancho: float, x: float, y: float, material: Material) -> void:
	var rueda := CylinderMesh.new()
	rueda.top_radius = radio
	rueda.bottom_radius = radio
	rueda.height = ancho
	rueda.radial_segments = 10
	rueda.rings = 0
	for lado in [-x, x]:
		for z in [-1.35, 1.35]:
			_pieza(padre, "Rueda", rueda, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(lado, y, z)), material)


static func _pieza(padre: Node3D, nombre: String, malla: Mesh, donde: Transform3D, material: Material) -> void:
	var nodo := MeshInstance3D.new()
	nodo.name = nombre
	nodo.mesh = malla
	nodo.material_override = material
	nodo.transform = donde
	padre.add_child(nodo, true)
