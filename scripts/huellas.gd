extends MultiMeshInstance3D

# Marcas de llantas en nieve, arena y tierra. Las más viejas se van reusando.
const TOTAL := 700
const PASO := 0.9        # metros entre una marca y la siguiente

var _siguiente := 0
var _ultima := {}        # vehículo -> lugar de su última marca


func _init(color := Color(0.1, 0.08, 0.07, 0.45)) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var marca := PlaneMesh.new()
	marca.size = Vector2(0.38, PASO)
	marca.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = marca
	multimesh.instance_count = TOTAL
	multimesh.visible_instance_count = 0
	cast_shadow = SHADOW_CASTING_SETTING_OFF


# "suelo" es la altura del piso bajo el vehículo; "ancho", la separación de ruedas.
func marcar(auto: Node3D, suelo: float, ancho: float) -> void:
	var antes: Vector3 = _ultima.get(auto, Vector3.INF)
	if antes.distance_to(auto.position) < PASO:
		return
	_ultima[auto] = auto.position
	for lado in ([0.0] if ancho == 0.0 else [-ancho, ancho]):
		var p: Vector3 = auto.position + auto.basis.x * float(lado) + auto.basis.z * 1.2
		multimesh.set_instance_transform(_siguiente, Transform3D(Basis(Vector3.UP, auto.rotation.y), Vector3(p.x, suelo + 0.07, p.z)))
		_siguiente = (_siguiente + 1) % TOTAL
		multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _siguiente if _siguiente > 0 else TOTAL)
