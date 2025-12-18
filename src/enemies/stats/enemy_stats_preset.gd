extends Object
class_name EnemyStatsPreset

func get_stats() -> Dictionary:
	return {
		"max_hp": 10,
		"move_speed": 3.5,
		"accel": 10.0,
		"aggro_range": 10.0,
		"lose_aggro_range": 14.0,
		"hug_distance": 1.2
	}
