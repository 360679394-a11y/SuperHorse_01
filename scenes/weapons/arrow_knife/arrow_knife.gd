extends CharacterBody2D

# 使用 @export 方便在编辑器右侧面板调整速度
@export var speed: float = 700.0

# 这是一个数字：1.0 代表向右，-1.0 代表向左
var direction: float = 1.0
var is_ghost_projectile: bool = false 

func _physics_process(delta: float) -> void:
	# 1. 核心修复：直接用数字相乘，不要写 .x 也不要写 float()
	# 因为 direction 已经是数字了
	velocity = Vector2(speed * direction, 0.0)
	
	# 2. 执行移动
	# 在 Godot 4 中，move_and_collide 需要位移向量（速度 * 时间）
	var collision = move_and_collide(velocity * delta)
	
	# 3. 碰撞处理
	if collision:
		var target = collision.get_collider()
		
		# 只有撞到特定组才处理
		if target.is_in_group("grass") or target.is_in_group("enemies"):
			if target.has_method("take_damage"):
				target.take_damage("flying_knife")
			else:
				target.queue_free()
			
			# 撞击后销毁飞刀自己
			queue_free()
