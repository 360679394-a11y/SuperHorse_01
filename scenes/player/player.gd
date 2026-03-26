extends CharacterBody2D

var action_history = []  
var is_recording = false 

# 预加载资源
var arrow_knife_scene = preload("res://scenes/weapons/arrow_knife/arrow_knife.tscn")
var pickup_scene = preload("res://scenes/items/Knife_pickup.tscn")

var current_weapon = "" 
const SPEED = 300.0        
const JUMP_VELOCITY = -500.0 
var gravity = 1500         

func _physics_process(delta):
	# --- 1. 物理移动逻辑 ---
	if not is_on_floor():
		velocity.y += gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var direction = Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * SPEED
		$Sprite2D.flip_h = direction < 0
		$AttackArea.scale.x = direction
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()

	# --- 2. 录制逻辑 ---
	var attacking = Input.is_action_just_pressed("attack")
	if not is_recording:
		if is_on_floor() and (abs(velocity.x) > 0.1 or attacking):
			is_recording = true
	
	if is_recording:
		var frame_data = {
			"pos": global_position,
			"scale": self.scale,      # 记录大小，防止影子马巨大化
			"flip": $Sprite2D.flip_h,
			"shoot": attacking,
			"weapon": current_weapon
		}
		action_history.append(frame_data)
	
	# --- 3. 战斗与交互触发 ---
	if attacking:
		perform_attack()

	if Input.is_action_just_pressed("pickup"):
		if not check_pickup():
			check_portal()

# --- 战斗相关函数 ---

func perform_attack():
	if current_weapon == "flying_knife":
		fire_projectile()
	else:
		var targets = $AttackArea.get_overlapping_bodies()
		for target in targets:
			if target.is_in_group("enemies"):
				# 怪物死后掉落飞刀
				spawn_monster_drop(target.global_position)
				if target.has_method("take_damage"):
					target.take_damage(current_weapon)
				else:
					target.queue_free()
			elif target.is_in_group("grass"):
				target.queue_free()

func spawn_monster_drop(drop_pos):
	var drop = pickup_scene.instantiate()
	get_parent().add_child(drop)
	drop.global_position = drop_pos
	if "weapon_name" in drop:
		drop.weapon_name = "flying_knife"

func fire_projectile():
	var knife = arrow_knife_scene.instantiate()
	var offset_x = 30 
	var offset_y = -50 # 【发射高度】这里调高了飞刀的生成位置
	
	var spawn_x = -offset_x if $Sprite2D.flip_h else offset_x
	knife.global_position = global_position + Vector2(spawn_x, offset_y)
	knife.direction = -1.0 if $Sprite2D.flip_h else 1.0
	
	get_parent().add_child(knife)
	
	if knife.has_node("Sprite2D"):
		knife.get_node("Sprite2D").flip_h = $Sprite2D.flip_h

# --- 拾取与传送函数 ---

func check_pickup() -> bool:
	var areas = $AttackArea.get_overlapping_areas()
	for a in areas:
		if a.is_in_group("pickups") and "weapon_name" in a:
			
			# 【修复1：逻辑】如果手里的武器和地上的不同，才扔掉旧的；相同则直接吃掉
			if current_weapon != "" and current_weapon != a.weapon_name:
				spawn_dropped_weapon(current_weapon)
			
			current_weapon = a.weapon_name
			update_hud(current_weapon)
			
			# 【修复2：彻底删除】防幽灵残留
			# 尝试寻找这个拾取物的顶级父节点并彻底销毁
			if a.owner != null and a.owner != get_tree().current_scene:
				a.owner.queue_free()
			elif a.get_parent() is RigidBody2D or a.get_parent() is CharacterBody2D:
				a.get_parent().queue_free()
			else:
				# 否则连自己带子节点直接删掉
				a.queue_free()
				
			return true
	return false
func spawn_dropped_weapon(old_weapon_name):
	var drop = pickup_scene.instantiate()
	get_parent().add_child(drop)
	var dir_offset = -150 if $Sprite2D.flip_h else 150
	drop.global_position = global_position + Vector2(dir_offset, 0) 
	drop.weapon_name = old_weapon_name

func check_portal():
	var areas = $AttackArea.get_overlapping_areas()
	for a in areas:
		if a.is_in_group("portals"):
			spawn_ghost()
			global_position = Vector2(100, 500)
			break

func spawn_ghost():
	var ghost_scene = load("res://scenes/ghostplayer/ghost_player.tscn")
	get_tree().call_group("ghosts", "queue_free") 
	
	if ghost_scene and action_history.size() > 0:
		var ghost = ghost_scene.instantiate()
		ghost.recorded_actions = action_history.duplicate()
		get_parent().add_child(ghost)
		
	action_history.clear()
	is_recording = false

func update_hud(_weapon_name):
	var hud = get_parent().get_node_or_null("HUD")
	if hud:
		var path = "res://scenes/weapons/arrow_knife/arrow_knife.png"
		if FileAccess.file_exists(path) and hud.has_method("update_weapon_icon"):
			hud.update_weapon_icon(path)
