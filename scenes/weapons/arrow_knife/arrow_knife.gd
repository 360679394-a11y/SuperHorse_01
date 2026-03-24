extends CharacterBody2D

var speed = 700.0  # 飞刀速度
var direction = 1  # 1 为右，-1 为左（由 Player 发射时设置）

func _physics_process(delta):
	# 1. 计算这一帧的位移
	# Vector2(x, y) 里，x 是水平速度，y 是垂直速度（0，因为直线飞）
	var velocity = Vector2(speed * direction * delta, 0)
	
	# 2. 执行移动并检测碰撞
	# move_and_collide 如果撞到东西会返回一个碰撞信息对象，没撞到返回 null
	var collision = move_and_collide(velocity)
	
	# 3. 如果撞到了东西
	if collision:
		# 获取被撞到的那个物体（比如 Grass 或 BladeMonster）
		var target = collision.get_collider()
		print("飞刀撞到了: ", target.name)
		
		# 检查这个物体是否在可以被摧毁的分组里
		if target.is_in_group("grass") or target.is_in_group("enemies"):
			# 如果目标有 take_damage 函数（比如刀怪），就调用它
			if target.has_method("take_damage"):
				target.take_damage("flying_knife")
			else:
				# 如果没有（比如草），直接让它消失
				target.queue_free()
		
		# 4. 重点：飞刀只要撞到任何东西（包括地板、墙壁），自己都要消失
		queue_free()
