extends CharacterBody3D

@export var move_speed := 6.0
@export var accel := 18.0
@export var mouse_sens := 0.002
@export var controller_look_sens := 2.4

@export var pitch_min := deg_to_rad(-55.0)
@export var pitch_max := deg_to_rad(35.0)

@onready var camera_pivot: Node3D = $CameraPivot
@onready var visual: Node3D = $Visual

@export var jump_velocity := 6.5

@export var dash_speed := 14.0
@export var dash_duration := 0.18
@export var dash_cooldown := 0.6
@export var max_hp := 10.0

@export var visual_yaw_offset_degrees := 180.0 # set to 0 if your model is correct

var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_dir := Vector3.ZERO
var current_hp := 0.0

var yaw := 0.0
var pitch := 0.0

var gravity := 0.0

@export var visual_turn_speed := 14.0 # higher = snappier, lower = smoother

# Animation names (match your list)
@export var anim_idle := "Idle"
@export var anim_move := "Gallop"        # use Gallop instead of Walk
@export var anim_jump := "Gallop_Jump"   # jump up
@export var anim_sit := "Idle_2_HeadLow" # "sit" / long idle
@export var anim_dash := "Attack"        # dash press

# Animation tuning
@export var idle_sit_delay := 6.0        # seconds before sitting
@export var jump_anim_speed := 2.8       # faster jump anim
@export var dash_anim_speed := 1.2       # tweak if needed

@onready var wolf: AnimationPlayer = $Visual/Wolf/AnimationPlayer

var was_on_floor := true
var anim_lock_left := 0.0
var idle_time := 0.0

func _anim_len(name: String) -> float:
	if wolf != null and wolf.has_animation(name):
		return wolf.get_animation(name).length
	return 0.2

func _play_wolf(name: String, speed: float = 1.0, force_restart: bool = false) -> void:
	if wolf == null:
		return

	if force_restart:
		wolf.play(name, -1.0, speed)
		return

	# Do not restart the same anim every frame
	if wolf.current_animation != name:
		wolf.play(name, -1.0, speed)


func _get_axis_strength(negative_actions: Array[StringName], positive_actions: Array[StringName]) -> float:
	# Merge keyboard and controller inputs by taking the strongest signal on each side
	var negative := 0.0
	var positive := 0.0
	for action in negative_actions:
		if InputMap.has_action(action):
			negative = max(negative, Input.get_action_strength(action))
	for action in positive_actions:
		if InputMap.has_action(action):
			positive = max(positive, Input.get_action_strength(action))
	return positive - negative

func _get_move_input() -> Vector2:
	var x := _get_axis_strength([&"move_left", &"controller_move_left"], [&"move_right", &"controller_move_right"])
	var y := _get_axis_strength([&"move_back", &"controller_move_back"], [&"move_forward", &"controller_move_forward"])
	return Vector2(x, y)

func _get_look_input() -> Vector2:
	var x := _get_axis_strength([&"controller_look_left"], [&"controller_look_right"])
	var y := _get_axis_strength([&"controller_look_up"], [&"controller_look_down"])
	return Vector2(x, y)

func _just_pressed(actions: Array[StringName]) -> bool:
	for action in actions:
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			return true
	return false

func _ready() -> void:
	gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	yaw = camera_pivot.rotation.y
	pitch = camera_pivot.rotation.x
	camera_pivot.rotation = Vector3(pitch, yaw, 0.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	current_hp = max_hp

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * mouse_sens
		pitch = clamp(pitch - e.relative.y * mouse_sens, pitch_min, pitch_max)
		camera_pivot.rotation = Vector3(pitch, yaw, 0.0)

	if e.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(dt: float) -> void:
	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * dt
	elif velocity.y < 0.0:
		velocity.y = 0.0

	# Input (supports keyboard/mouse and controller)
	var input_vec := _get_move_input().limit_length(1.0)

	# Camera-relative movement using the pivot orientation
	var cam_basis := camera_pivot.global_transform.basis
	var cam_forward := -cam_basis.z
	cam_forward.y = 0.0
	cam_forward = cam_forward.normalized()
	var cam_right := cam_basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()
	var desired_dir := (cam_right * input_vec.x + cam_forward * input_vec.y).normalized()

	# Controller look (right stick)
	var look_input := _get_look_input()
	if look_input.length() > 0.01:
		yaw -= look_input.x * controller_look_sens * dt
		pitch = clamp(pitch - look_input.y * controller_look_sens * dt, pitch_min, pitch_max)
		camera_pivot.rotation = Vector3(pitch, yaw, 0.0)

	# Jump (space) - play jump anim immediately, fast, once
	if _just_pressed([&"jump", &"controller_jump"]) and is_on_floor():
		velocity.y = jump_velocity

		_play_wolf(anim_jump, jump_anim_speed, true)
		anim_lock_left = _anim_len(anim_jump) / maxf(0.001, jump_anim_speed)

	# Dash cooldown timer
	if dash_cooldown_left > 0.0:
		dash_cooldown_left = maxf(0.0, dash_cooldown_left - dt)

	# Start dash (shift) - press style anim once
	if _just_pressed([&"dash", &"controller_dash"]) and dash_cooldown_left <= 0.0 and dash_time_left <= 0.0:
		dash_dir = desired_dir
		if dash_dir.length() < 0.01:
			dash_dir = cam_forward

		dash_time_left = dash_duration
		dash_cooldown_left = dash_cooldown

		_play_wolf(anim_dash, dash_anim_speed, true)
		anim_lock_left = maxf(anim_lock_left, _anim_len(anim_dash) / maxf(0.001, dash_anim_speed))


	# Apply dash or normal movement to velocity
	if dash_time_left > 0.0:
		dash_time_left = maxf(0.0, dash_time_left - dt)
		velocity.x = dash_dir.x * dash_speed
		velocity.z = dash_dir.z * dash_speed
	else:
		var desired_vel := desired_dir * move_speed
		velocity.x = move_toward(velocity.x, desired_vel.x, accel * dt)
		velocity.z = move_toward(velocity.z, desired_vel.z, accel * dt)

	move_and_slide()


	# Smoothly turn visuals toward movement direction (no instant flips)
	if desired_dir.length() > 0.01:
		var target_yaw := atan2(-desired_dir.x, -desired_dir.z) + deg_to_rad(visual_yaw_offset_degrees)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clamp(visual_turn_speed * dt, 0.0, 1.0))

	# Animation lock timer (prevents state changes while a "one-shot" anim plays)
	if anim_lock_left > 0.0:
		anim_lock_left = maxf(0.0, anim_lock_left - dt)

	# Idle timer for sitting
	var moving := desired_dir.length() > 0.01
	if is_on_floor() and not moving and anim_lock_left <= 0.0 and dash_time_left <= 0.0:
		idle_time += dt
	else:
		idle_time = 0.0

	# Decide base locomotion anims only if not locked
	if anim_lock_left <= 0.0:
		if not is_on_floor():
			# Do nothing here: jump anim is triggered on the press (or falling off ledges below)
			pass
		elif moving:
			_play_wolf(anim_move)
		else:
			if idle_time >= idle_sit_delay:
				_play_wolf(anim_sit)
			else:
				_play_wolf(anim_idle)

	# If you walk off a ledge (not a jump press), trigger jump anim once as a "fall" anim
	var on_floor_now := is_on_floor()
	if was_on_floor and not on_floor_now and anim_lock_left <= 0.0:
		_play_wolf(anim_jump, jump_anim_speed, true)
		anim_lock_left = _anim_len(anim_jump) / maxf(0.001, jump_anim_speed)
	was_on_floor = on_floor_now


func apply_damage(amount: float) -> void:
	current_hp = maxf(0.0, current_hp - amount)
	# TODO: hook up UI/FX later.
	if current_hp <= 0.0:
		print("Player defeated")
	else:
		print("Player took ", amount, " damage. HP: ", current_hp, "/", max_hp)
