extends BaseEnemy
class_name SlimeEnemy

var _preset := preload("res://src/enemies/stats/hugger_stats.gd").new()


func define_stats() -> Dictionary:
	return _preset.get_stats()
