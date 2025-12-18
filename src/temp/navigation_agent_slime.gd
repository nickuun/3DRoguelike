extends CharacterBody3D

@export var movement_speed: float = 2.0

var player: Node3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D


func _ready():
	player = get_tree().get_first_node_in_group("player") as Node3D
	print(player)

	navigation_agent.path_desired_distance = 0.5
	navigation_agent.target_desired_distance = 0.5

	actor_setup.call_deferred()


func actor_setup():
	await get_tree().physics_frame
	# No fixed target anymore. We chase in _physics_process.


func _physics_process(delta):
	if player == null:
		velocity = Vector3.ZERO
		move_and_slide()
		return

	# Update target continuously (you can throttle this if needed)
	navigation_agent.set_target_position(player.global_position)

	# If we are close enough, stop (but keep updating target every frame)
	if navigation_agent.is_navigation_finished():
		velocity = Vector3.ZERO
		move_and_slide()
		return

	var current_agent_position: Vector3 = global_position
	var next_path_position: Vector3 = navigation_agent.get_next_path_position()

	velocity = current_agent_position.direction_to(next_path_position) * movement_speed
	move_and_slide()
