extends EnemyStatsPreset

func get_stats() -> Dictionary:
	return {
		"max_hp": 8,
		"move_speed": 4.0,
		"accel": 12.0,
		"aggro_range": 18.0,
		"lose_aggro_range": 22.0,
		"hug_distance": 0.8, # not used much for ranged, but keeps close-stop logic sane
		"shoot_range": 12.0,
		"min_range": 3.0,
		"shoot_cooldown": 1.2,
		"projectile_speed": 16.0,
		"projectile_damage": 3.0
	}
