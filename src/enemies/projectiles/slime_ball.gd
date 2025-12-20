extends Area3D

@export var speed := 12.0
@export var lifetime := 5.0
@export var damage := 3.0
@export var gravity_accel := 0.0

var velocity: Vector3 = Vector3.ZERO
var source: Node = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(dt: float) -> void:
	if gravity_accel != 0.0:
		velocity.y -= gravity_accel * dt
	global_position += velocity * dt

	lifetime -= dt
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body == source:
		return

	if body.has_method("apply_damage"):
		body.apply_damage(damage)

	queue_free()
