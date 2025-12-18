extends Node
class_name EnemyState

# Base class for enemy states. Keeps the interface small so we can add more states later.
func enter(_enemy: BaseEnemy) -> void:
	pass


func exit(_enemy: BaseEnemy) -> void:
	pass


func physics_update(_enemy: BaseEnemy, _dt: float) -> void:
	pass


func get_state_name() -> String:
	return name
