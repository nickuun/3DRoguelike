extends BaseEnemy
class_name SlimeRangedEnemy

@export var projectile_scene: PackedScene = preload("res://src/enemies/projectiles/slime_ball.tscn")
@export var muzzle_offset := Vector3(0, 0.6, 0.2)

var _preset := preload("res://src/enemies/stats/ranged_slime_stats.gd").new()


func define_stats() -> Dictionary:
	return _preset.get_stats()


func fire_projectile(dir: Vector3) -> void:
	if projectile_scene == null:
		return
	var proj := projectile_scene.instantiate()
	if proj == null:
		return

	var basis := Basis()
	basis.z = -dir
	basis.x = dir.cross(Vector3.UP).normalized()
	if basis.x.length() < 0.01:
		basis = Basis.looking_at(-dir, Vector3.UP)
	var xform := Transform3D(basis, global_position + muzzle_offset)

	proj.global_transform = xform
	proj.velocity = dir * float(stats.get("projectile_speed", 12.0))
	proj.damage = float(stats.get("projectile_damage", 3.0))
	proj.source = self

	get_tree().current_scene.add_child(proj)
