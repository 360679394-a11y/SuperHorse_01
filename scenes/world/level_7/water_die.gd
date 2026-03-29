extends Area2D

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(999)  # 直接秒杀
	if body.is_in_group("ghosts"):
		body.queue_free()
