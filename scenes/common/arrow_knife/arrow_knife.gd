extends CharacterBody2D

@export var speed: float = 800.0
var direction: float = 1.0
var weapon_type: String = ""

# 影子飞刀的伤害权限
var ghost_damage_player: bool = false
var ghost_damage_enemy: bool = false

func _ready():
	z_index = 10
	set_collision_mask_value(6, true)  # 飞刀能被门挡住
	set_collision_mask_value(3, true)
	set_collision_mask_value(3, true)  # 飞刀能打到靶子
	top_level = true
	set_collision_mask_value(10, true)  # 飞刀能打到瀑布
	get_tree().create_timer(5.0).timeout.connect(queue_free)
	set_collision_mask_value(3, true)
	if ghost_damage_player:
		set_collision_mask_value(1, true)
		print("影子飞刀 mask 已开启 layer 1，当前 mask: ", collision_mask)
	else:
		set_collision_mask_value(1, false)
		print("普通飞刀 mask 已关闭 layer 1，当前 mask: ", collision_mask)
func setup_projectile(tex: Texture2D, flip: bool, p_scale: Vector2):
	if not is_node_ready(): await ready
	self.scale = p_scale
	if tex:
		$Sprite2D.texture = tex
	$Sprite2D.flip_h = flip
	set_collision_mask_value(3, true)
func _physics_process(delta):
	velocity = Vector2(speed * direction, 0)
	var collision = move_and_collide(velocity * delta)
	
	if collision:
		var target = collision.get_collider()
		_handle_impact(target)

func _handle_impact(target):
	if target.is_in_group("doors"):
		queue_free()
		return
	print("飞刀命中: ", target.name, " groups: ", target.get_groups())
	
	# 机关优先判断，玩家和影子飞刀都能触发
	if target.is_in_group("mechanism"):
		if target.has_method("take_damage"):
			target.take_damage(weapon_type)
		queue_free()
		return
	
	# 玩家
	if target.is_in_group("player"):
		if ghost_damage_player:
			if target.has_method("take_damage"):
				target.take_damage(weapon_type)
			queue_free()
		return
	
	# 敌人
	if target.is_in_group("enemies"):
		if not ghost_damage_player and not ghost_damage_enemy:
			if target.has_method("take_damage"):
				target.take_damage(weapon_type)
			else:
				target.queue_free()
			queue_free()
		elif ghost_damage_enemy:
			if target.has_method("take_damage"):
				target.take_damage(weapon_type)
			else:
				target.queue_free()
			queue_free()
		return
	
	# 草丛
	if target.is_in_group("grass"):
		target.queue_free()
		queue_free()
		return
	
	# 墙壁等
	queue_free()
