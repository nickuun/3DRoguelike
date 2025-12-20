extends CharacterBody3D
class_name BaseEnemy

@export var visual_turn_speed := 8.0
@export var floor_snap_len := 0.45
@export var nav_desired_distance := 0.3
@export var nav_target_distance := 0.9
@export var gravity_scale := 1.0
@export var flip_180 := false
@export var separation_radius := 1.25
@export var separation_strength := 2.2

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var visual: Node3D = $Visual
@onready var states_root: Node = $States

var stats: Dictionary = {}
var current_hp: float = 0.0
var target: Node3D = null
var gravity: float = 9.8

var _states: Dictionary[String, EnemyState] = {}
var _state: EnemyState = null
var _ray_params: PhysicsRayQueryParameters3D


func define_stats() -> Dictionary:
	# Override in a child script or use a preset class to change stats without resources.
	return {
		"max_hp": 10,
		"move_speed": 3.5,
		"accel": 10.0,
		"aggro_range": 10.0,
		"lose_aggro_range": 14.0,
		"hug_distance": 1.1
	}


func _ready() -> void:
	gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity")) * gravity_scale
	stats = define_stats()
	current_hp = stats.get("max_hp", 10)
	floor_snap_length = floor_snap_len
	_ray_params = PhysicsRayQueryParameters3D.new()

	_cache_states()
	_setup_nav()

	target = find_target()
	change_state("idle")


func _physics_process(dt: float) -> void:
	if _state:
		_state.physics_update(self, dt)
	else:
		apply_gravity(dt)
		move_and_slide()


func _cache_states() -> void:
	if states_root == null:
		return

	for child in states_root.get_children():
		if child is EnemyState:
			var name: String = child.get_state_name()
			if name.is_empty():
				name = child.name.to_lower()
			_states[name] = child


func change_state(name: String) -> void:
	if not _states.has(name):
		return

	if _state:
		_state.exit(self)

	_state = _states[name]
	_state.enter(self)


func find_target() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func ensure_target() -> void:
	if target == null or not is_instance_valid(target):
		target = find_target()


func is_target_in_aggro() -> bool:
	ensure_target()
	if target == null:
		return false
	return global_position.distance_to(target.global_position) <= stats.get("aggro_range", 0.0)


func has_lost_target() -> bool:
	if target == null:
		return true
	return global_position.distance_to(target.global_position) > stats.get("lose_aggro_range", stats.get("aggro_range", 0.0))


func is_hugging_target() -> bool:
	ensure_target()
	if target == null:
		return false
	return global_position.distance_to(target.global_position) <= stats.get("hug_distance", 1.0)


func has_line_of_sight(to_pos: Vector3) -> bool:
	if get_world_3d() == null:
		return true
	var space_state := get_world_3d().direct_space_state
	if space_state == null:
		return true

	var from: Vector3 = global_position + Vector3.UP * 0.3
	var to: Vector3 = to_pos + Vector3.UP * 0.3
	_ray_params.from = from
	_ray_params.to = to
	_ray_params.exclude = [self]
	var result := space_state.intersect_ray(_ray_params)
	if result.is_empty():
		return true
	if result.has("collider") and result.collider == target:
		return true
	return false


func apply_gravity(dt: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * dt
	elif velocity.y < 0.0:
		velocity.y = 0.0


func move_horizontally(dir: Vector3, dt: float) -> void:
	var speed: float = float(stats.get("move_speed", 3.5))
	var accel: float = float(stats.get("accel", 10.0))
	var desired: Vector3 = dir * speed
	velocity.x = move_toward(velocity.x, desired.x, accel * dt)
	velocity.z = move_toward(velocity.z, desired.z, accel * dt)


func brake_horizontal(dt: float = 0.0) -> void:
	var accel: float = float(stats.get("accel", 10.0))
	if dt > 0.0:
		accel *= dt
	velocity.x = move_toward(velocity.x, 0.0, accel)
	velocity.z = move_toward(velocity.z, 0.0, accel)


func face_direction(dir: Vector3, dt: float) -> void:
	if visual == null or dir.length() <= 0.01:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	if flip_180:
		target_yaw += PI
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clamp(visual_turn_speed * dt, 0.0, 1.0))


func separation_push() -> Vector3:
	if separation_radius <= 0.0 or separation_strength <= 0.0:
		return Vector3.ZERO

	var push: Vector3 = Vector3.ZERO
	for node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not (node is Node3D):
			continue
		var delta: Vector3 = global_position - node.global_position
		var dist: float = delta.length()
		if dist <= 0.01 or dist > separation_radius:
			continue
		var weight: float = 1.0 - (dist / separation_radius)
		push += delta.normalized() * weight

	return push * separation_strength


func _setup_nav() -> void:
	if nav_agent == null:
		return
	# Bind to the current world's navigation map; use setter to avoid type errors.
	if nav_agent.has_method("set_navigation_map"):
		nav_agent.set_navigation_map(get_world_3d().navigation_map)
	nav_agent.path_desired_distance = nav_desired_distance
	nav_agent.target_desired_distance = nav_target_distance
	nav_agent.avoidance_enabled = true
	# Wait one physics frame so nav is fully registered before we start pathing.
	call_deferred("_nav_post_setup")


func _nav_post_setup() -> void:
	await get_tree().physics_frame
	push_path_request(true)


func push_path_request(force: bool = false) -> void:
	ensure_target()
	if nav_agent == null or target == null:
		return

	nav_agent.target_position = target.global_transform.origin


func update_nav_target() -> void:
	ensure_target()
	if nav_agent == null or target == null:
		return
	nav_agent.target_position = target.global_position


func get_next_nav_point() -> Vector3:
	if nav_agent == null:
		return target.global_position if target != null else global_position

	if nav_agent.is_navigation_finished():
		return target.global_position if target != null else global_position

	var next: Vector3 = nav_agent.get_next_path_position()
	if next.is_finite():
		return next
	return target.global_position if target != null else global_position
