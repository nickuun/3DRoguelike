extends EnemyState

@export var state_name := "idle"
@export var linger_time := 0.25
@export var next_state := "chase"

var _elapsed := 0.0


func enter(enemy: BaseEnemy) -> void:
	_elapsed = 0.0
	enemy.brake_horizontal()


func physics_update(enemy: BaseEnemy, dt: float) -> void:
	_elapsed += dt
	enemy.apply_gravity(dt)
	enemy.brake_horizontal(dt)
	enemy.move_and_slide()

	# Immediately swap to chase if the target enters aggro range.
	if _elapsed >= linger_time and enemy.is_target_in_aggro():
		enemy.change_state(next_state)


func get_state_name() -> String:
	return state_name
