extends Node3D

func _ready() -> void:
	$AnimationPlayer.play("Gallop")
	
func _process(delta: float) -> void:
	if not $AnimationPlayer.is_playing():
		$AnimationPlayer.play("Gallop")
