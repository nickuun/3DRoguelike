extends EnemyState

@export var state_name := "chase"
@export var keep_repath_time := 0.35

var _repath_left := 0.0


func enter(enemy: BaseEnemy) -> void:
	_repath_left = 0.0
	enemy.ensure_target()
	enemy.push_path_request(true)


func physics_update(enemy: BaseEnemy, dt: float) -> void:
	enemy.ensure_target()
	enemy.update_nav_target()

	# If we lost the target, drift to idle.
	if enemy.has_lost_target():
		enemy.change_state("idle")
		return

	_repath_left -= dt
	if _repath_left <= 0.0:
		enemy.push_path_request()
		_repath_left = keep_repath_time

	enemy.apply_gravity(dt)

	var next_point := enemy.get_next_nav_point()
	var dir := enemy.global_position.direction_to(next_point)
	dir.y = 0.0

	if dir.length() > 0.05 and not enemy.is_hugging_target():
		dir = dir.normalized()
		var separation := enemy.separation_push()
		if separation.length() > 0.001:
			dir = (dir + separation).normalized()
		enemy.move_horizontally(dir, dt)
		enemy.face_direction(dir, dt)
	else:
		enemy.brake_horizontal(dt)

	enemy.move_and_slide()

	# Drop back to idle if we drift outside chase range.
	if enemy.has_lost_target():
		enemy.change_state("idle")


func get_state_name() -> String:
	return state_name
