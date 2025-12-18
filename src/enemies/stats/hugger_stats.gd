extends EnemyStatsPreset

func get_stats() -> Dictionary:
	return {
		"max_hp": 8,
		"move_speed": 4.5,
		"accel": 14.0,
		"aggro_range": 12.0,
		"lose_aggro_range": 16.0,
		"hug_distance": 1.0
	}
