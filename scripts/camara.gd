extends Camera3D

@export var objetivo: Node3D
@export var distancia := 7.0
@export var altura := 3.0
@export var suavizado := 5.0


func _ready() -> void:
	near = 0.5   # más precisión de profundidad: evita parpadeos a lo lejos


func _physics_process(delta: float) -> void:
	if objetivo == null:
		return
	var atras := objetivo.global_transform.basis.z
	var destino := objetivo.global_position + atras * distancia + Vector3.UP * altura
	global_position = global_position.lerp(destino, 1.0 - exp(-suavizado * delta))
	look_at(objetivo.global_position + Vector3.UP)
