extends EnemyState

@export var state_name := "ranged"

var _cooldown_left := 0.0


func enter(enemy: BaseEnemy) -> void:
	_cooldown_left = 0.0
	enemy.ensure_target()
	enemy.update_nav_target()


func physics_update(enemy: BaseEnemy, dt: float) -> void:
	enemy.ensure_target()
	enemy.update_nav_target()

	if enemy.has_lost_target():
		enemy.change_state("idle")
		return

	var target_pos := enemy.target.global_position
	var dist := enemy.global_position.distance_to(target_pos)
	var shoot_range := float(enemy.stats.get("shoot_range", 10.0))
	var min_range := float(enemy.stats.get("min_range", 2.5))

	var next_point := enemy.get_next_nav_point()
	var dir := enemy.global_position.direction_to(next_point)
	dir.y = 0.0

	var has_los := enemy.has_line_of_sight(target_pos)

	# Movement: close distance if too far or no LOS, otherwise hold/strafe a bit.
	if dist > shoot_range or not has_los:
		if dir.length() > 0.05:
			dir = dir.normalized()
			var separation := enemy.separation_push()
			if separation.length() > 0.001:
				dir = (dir + separation).normalized()
			enemy.move_horizontally(dir, dt)
			enemy.face_direction(dir, dt)
		else:
			enemy.brake_horizontal(dt)
	elif dist < min_range:
		# Back up slightly to maintain space
		var back := (enemy.global_position - target_pos)
		back.y = 0.0
		if back.length() > 0.05:
			back = back.normalized()
			enemy.move_horizontally(back, dt)
			enemy.face_direction(-back, dt)
	else:
		enemy.brake_horizontal(dt)
		var face_dir := (target_pos - enemy.global_position)
		face_dir.y = 0.0
		if face_dir.length() > 0.01:
			enemy.face_direction(face_dir.normalized(), dt)

	enemy.apply_gravity(dt)
	enemy.move_and_slide()

	# Shooting
	_cooldown_left = maxf(0.0, _cooldown_left - dt)
	var cooldown := float(enemy.stats.get("shoot_cooldown", 1.5))
	if dist <= shoot_range and has_los and _cooldown_left <= 0.0:
		var shoot_dir := (target_pos - enemy.global_position)
		shoot_dir.y = 0.0
		if shoot_dir.length() > 0.01 and enemy.has_method("fire_projectile"):
			enemy.fire_projectile(shoot_dir.normalized())
			_cooldown_left = cooldown


func get_state_name() -> String:
	return state_name
