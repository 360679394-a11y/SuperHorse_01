extends CharacterBody2D
# 预加载飞刀子弹场景，以便随时实例化
var arrow_knife_scene = preload("res://scenes/weapons/arrow_knife/arrow_knife.tscn")
var inventory = ["base_knife"] # 玩家拥有的武器列表 [cite: 7]
var current_weapon_index = 0   # 当前选中的武器索引
var weapon_cooldown = false    # 飞刀冷却状态 [cite: 8]
# --- 物理参数 ---
const SPEED = 300.0        # 左右移动的速度
const JUMP_VELOCITY = -600.0 # 跳跃的力度（向上为负数）
var gravity = 1500         # 重力强度 

# --- 战斗与资源 ---
var current_weapon = "base_knife" # 初始默认持有草刀 

func _physics_process(delta):
	# 1. 重力逻辑：如果马不在地板上，就每帧增加向下的速度
	if not is_on_floor():
		velocity.y += gravity * delta

	# 2. 跳跃逻辑：当按下 W 或 Space 且在地面上时 
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# 3. 移动逻辑：获取 A/D 键的左右输入状态 
	var direction = Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * SPEED
		# 自动转向：根据移动方向翻转图片
		$Sprite2D.flip_h = direction < 0
		# 让攻击范围（AttackArea）也跟着转向
		$AttackArea.scale.x = direction
	else:
		# 没按键时，速度逐渐归零（摩擦力效果）
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# 4. 执行移动：这是 CharacterBody2D 核心函数，处理碰撞和滑动
	move_and_slide()

	# 5. 攻击触发：按下 J 键时执行攻击函数 
	if Input.is_action_just_pressed("attack"):
		perform_attack()
	# 按 E 拾取
	if Input.is_action_just_pressed("interact"):
		check_pickup()

# 按 Q 切换
	if Input.is_action_just_pressed("switch_weapon"):
		switch_weapon()
# 攻击的具体行为
func perform_attack():
	# 打印调试信息，确认当前使用的是什么
	print("马发起了攻击，使用的是: ", current_weapon)

	# --- 核心逻辑：判断武器类型 ---

	if current_weapon == "flying_knife":
		# 如果是飞刀，执行远程射击
		fire_projectile()
	else:
		# 如果是草刀（base_knife），执行原本的近战割草逻辑
		var targets = $AttackArea.get_overlapping_bodies()
		for target in targets:
			if target.is_in_group("grass"):
				target.queue_free() # 割草
			elif target.is_in_group("enemies"):
				if target.has_method("take_damage"):
					target.take_damage(current_weapon) # 击败小怪
# 拾取武器的逻辑
func check_pickup():
	# 获取马头感应区内所有的 Area2D 节点
	var areas = $AttackArea.get_overlapping_areas() 
	
	for a in areas:
		# 安全检查：必须在 pickups 组，且必须有名为 weapon_name 的变量
		if a.is_in_group("pickups") and "weapon_name" in a:
			var name = a.weapon_name # 这行现在安全了
			
			if not inventory.has(name):
				inventory.append(name)
				print("捡到了新武器: ", name)
			
			# 捡起后销毁地上的掉落物
			a.queue_free()
# 切换武器的逻辑
func switch_weapon():
	if inventory.size() > 1:
		# 在武器列表里轮换：0 -> 1 -> 0
		current_weapon_index = (current_weapon_index + 1) % inventory.size()
		current_weapon = inventory[current_weapon_index]
		print("当前切换至: ", current_weapon)
		
		# 这里可以根据武器名字，改变马的颜色或者显示的图片（视觉反馈）
		if current_weapon == "flying_knife":
			$Sprite2D.modulate = Color(0.5, 0.8, 1) # 变成蓝色代表飞刀
		else:
			$Sprite2D.modulate = Color(1, 1, 1) # 变回白色代表普通刀
# 武器进化接口：由怪物死后调用
func change_weapon(new_weapon):
	current_weapon = new_weapon
	print("进化完成！当前刀种: ", current_weapon)
# 发射远程飞刀
func fire_projectile():
	var knife = arrow_knife_scene.instantiate()
	
	var offset = 30 
	if $Sprite2D.flip_h:
		knife.global_position = $AttackArea.global_position + Vector2(-offset, 0)
		knife.direction = -1
		# --- 新增：让飞刀的图片也向左翻转 ---
		knife.get_node("Sprite2D").flip_h = true 
	else:
		knife.global_position = $AttackArea.global_position + Vector2(offset, 0)
		knife.direction = 1
		# --- 新增：确保向右时图片是不翻转的 ---
		knife.get_node("Sprite2D").flip_h = false
		
	get_parent().add_child(knife)
