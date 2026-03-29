extends CharacterBody2D
@export var record_on_key: bool = false  # true = 按键触发录制，false = 移动触发
var record_key_pressed: bool = false
@export var time_limit: float = 60.0  # 倒计时秒数，0表示不启用
var time_remaining: float = 0.0
var timer_active: bool = false
@export var death_hints: Array[Texture2D] = []  # 死亡后依次显示的图片
# ---------------------------------------------------------
# 【导出变量】在编辑器 Inspector 里配置
# ---------------------------------------------------------
@export var starting_weapon: String = ""
@export var tex_player_white: Texture2D
@export var tex_player_red: Texture2D
@export var tex_player_yellow: Texture2D
@export var tex_player_blue: Texture2D
@export var tex_arrow_white: Texture2D
@export var tex_arrow_red: Texture2D
@export var tex_arrow_yellow: Texture2D
@export var tex_arrow_blue: Texture2D
@export var spawn_points: Array[NodePath] = []
@export var spawn_point_textures: Array[Texture2D] = []
@export_file("*.tscn") var next_scene_path: String = ""
@export var max_health: int = 3
@export var ghost_damage_player: bool = false
@export var ghost_damage_enemy: bool = false
@export var lock_after_first_portal: bool = false

# ---------------------------------------------------------
# 【预加载贴图，确保导出时打包】
# ---------------------------------------------------------
var _preload_textures = [
	preload("res://scenes/weapons/arrow_white.png"),
	preload("res://scenes/weapons/arrow_red.png"),
	preload("res://scenes/weapons/arrow_yellow.png"),
	preload("res://scenes/weapons/arrow_blue.png"),
	preload("res://scenes/player/player_weapon/player_white.png"),
	preload("res://scenes/player/player_weapon/player_red.png"),
	preload("res://scenes/player/player_weapon/player_yellow.png"),
	preload("res://scenes/player/player_weapon/player_blue.png"),
]

# ---------------------------------------------------------
# 【内部状态变量】
# ---------------------------------------------------------
var spawn_index: int = 0
var current_health: int = 3
var movement_locked: bool = false
var has_used_portal: bool = false
var action_history = []
var is_recording = false
var current_weapon = ""
var last_weapon = ""
var pending_texture_path: String = ""
var portal_round: int = 0  # 轮回次数，由 portal.gd 累加

# ---------------------------------------------------------
# 【常量】
# ---------------------------------------------------------
const SPEED = 310.0
const JUMP_VELOCITY = -630.0
var gravity = 1450

# ---------------------------------------------------------
# 【预加载场景】
# ---------------------------------------------------------
var arrow_knife_scene = preload("res://scenes/common/arrow_knife/ArrowKnife.tscn")
var pickup_scene = preload("res://scenes/common/pickup/knife_pickup.tscn")

# ---------------------------------------------------------
# 【武器配置】
# ---------------------------------------------------------
var weapon_config: Dictionary = {
	"": {
		"path": "",
		"icon_path": "",
		"damage": 5,
		"projectile_texture": "",
		"scale": Vector2(7.4, 7.4),
		"projectile_scale": Vector2(1.7, 1.7),
		"mirrored": true
	},
	"white_knife": {
		"damage": 10,
		"path": "res://scenes/player/player_weapon/player_white.png",
		"icon_path": "res://scenes/weapons/arrow_white.png",
		"projectile_texture": "res://scenes/weapons/arrow_white.png",
		"scale": Vector2(7.4, 7.4),
		"projectile_scale": Vector2(1.7, 1.7),
		"mirrored": true
	},
	"red_knife": {
		"damage": 10,
		"path": "res://scenes/player/player_weapon/player_red.png",
		"icon_path": "res://scenes/weapons/arrow_red.png",
		"projectile_texture": "res://scenes/weapons/arrow_red.png",
		"scale": Vector2(7.4, 7.4),
		"projectile_scale": Vector2(1.7, 1.7),
		"mirrored": true
	},
	"yellow_knife": {
		"damage": 10,
		"path": "res://scenes/player/player_weapon/player_yellow.png",
		"icon_path": "res://scenes/weapons/arrow_yellow.png",
		"projectile_texture": "res://scenes/weapons/arrow_yellow.png",
		"scale": Vector2(7.4, 7.4),
		"projectile_scale": Vector2(1.7, 1.7),
		"mirrored": true
	},
	"melee": {
		"damage": 5,
		"path": "",
		"mirrored": true
	},
	"blue_knife": {
		"damage": 20,
		"path": "res://scenes/player/player_weapon/player_blue.png",
		"icon_path": "res://scenes/weapons/arrow_blue.png",
		"projectile_texture": "res://scenes/weapons/arrow_blue.png",
		"scale": Vector2(7.4, 7.4),
		"projectile_scale": Vector2(1.7, 1.7),
		"mirrored": true
	}
}

# ---------------------------------------------------------
# 【初始化】
# ---------------------------------------------------------
func _ready():
	current_health = max_health
	spawn_index = 0
	portal_round = 0
	if time_limit > 0 and not record_on_key:
		time_remaining = time_limit
		timer_active = true

	# 注入贴图到 weapon_config
	weapon_config[""]["path_tex"] = tex_player_white
	weapon_config[""]["proj_tex"] = tex_arrow_white
	weapon_config["white_knife"]["path_tex"] = tex_player_white
	weapon_config["white_knife"]["proj_tex"] = tex_arrow_white
	weapon_config["red_knife"]["path_tex"] = tex_player_red
	weapon_config["red_knife"]["proj_tex"] = tex_arrow_red
	weapon_config["yellow_knife"]["path_tex"] = tex_player_yellow
	weapon_config["yellow_knife"]["proj_tex"] = tex_arrow_yellow
	weapon_config["blue_knife"]["path_tex"] = tex_player_blue
	weapon_config["blue_knife"]["proj_tex"] = tex_arrow_blue

	_apply_spawn_point()

	if starting_weapon != "":
		current_weapon = starting_weapon
		last_weapon = starting_weapon
		update_player_texture(current_weapon)
		update_hud(current_weapon)

# ---------------------------------------------------------
# 【主循环】
# ---------------------------------------------------------
func _physics_process(delta):
	
	if timer_active:
		time_remaining -= delta
		var hud_nodes = get_tree().get_nodes_in_group("hud_system")
		if hud_nodes.size() > 0 and hud_nodes[0].has_method("update_timer"):
			hud_nodes[0].update_timer(time_remaining, time_limit)  # ✅ 同时传当前时间和总时间
		if time_remaining <= 0:
			timer_active = false
			die()
	# 重力
	if not is_on_floor():
		velocity.y += gravity * delta


	# 跳跃
	elif Input.is_action_just_pressed("jump") and is_on_floor() and not movement_locked:
		velocity.y = JUMP_VELOCITY

	# 移动
	var direction = Input.get_axis("move_left", "move_right")
	if direction and not movement_locked:
		velocity.x = direction * SPEED

		var needs_mirror = false
		if weapon_config.has(current_weapon):
			needs_mirror = weapon_config[current_weapon].get("mirrored", false)

		if needs_mirror:
			$Sprite2D.flip_h = direction > 0
		else:
			$Sprite2D.flip_h = direction < 0

		$AttackArea.scale.x = direction
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()

	# 攻击输入
	var attacking = false
	if not movement_locked:
		attacking = Input.is_action_just_pressed("attack")

	# 录制逻辑
	if not is_recording:
		if record_on_key:
			if Input.is_action_just_pressed("jump") or \
		   	Input.is_action_just_pressed("attack") or \
		   	Input.is_action_just_pressed("move_left") or \
		   	Input.is_action_just_pressed("move_right"):
				is_recording = true
				if time_limit > 0:
					time_remaining = time_limit
					timer_active = true
				# ✅ 重置所有影子重新播放
				for g in get_tree().get_nodes_in_group("ghosts"):
					if g.has_method("reset_and_play"):
						g.reset_and_play()
				print("按键触发录制和倒计时开始，影子重新播放")
		else:
			if is_on_floor() and (abs(velocity.x) > 0.1 or attacking):
				is_recording = true
				# ✅ 移动触发时也重置影子
				for g in get_tree().get_nodes_in_group("ghosts"):
					if g.has_method("reset_and_play"):
						g.reset_and_play()
	if is_recording:
		var frame_data = {
			"pos": global_position,
			"scale": self.scale,
			"flip": $Sprite2D.flip_h,
			"shoot": attacking,
			"weapon": current_weapon,
			"proj_spawn_pos": global_position + Vector2(80 * (1.0 if $Sprite2D.flip_h else -1.0), -8),
			"proj_dir": 1.0 if $Sprite2D.flip_h else -1.0,
			"proj_tex": weapon_config.get(current_weapon, weapon_config[""]).get("proj_tex", null),
			"proj_scale": weapon_config.get(current_weapon, weapon_config[""]).get("projectile_scale", Vector2(1.7, 1.7)),
			"proj_flip": $Sprite2D.flip_h
		}
		action_history.append(frame_data)

	# 战斗与交互
	if attacking:
		perform_attack()

	if Input.is_action_just_pressed("switch"):
		toggle_weapon()

	if Input.is_action_just_pressed("pickup"):
		if not check_pickup():
			check_portal()

# ---------------------------------------------------------
# 【战斗】
# ---------------------------------------------------------
func drop_through_platform():
	position.y += 2
	set_collision_mask_value(16, false)
	await get_tree().create_timer(0.15).timeout
	set_collision_mask_value(16, true)

func perform_attack():
	if current_weapon != "":
		fire_projectile()
	else:
		var fist_damage = weapon_config[""].get("damage", 5)
		var targets = $AttackArea.get_overlapping_bodies()
		for target in targets:
			if target.is_in_group("enemies"):
				if target.has_method("take_damage"):
					target.take_damage(fist_damage)
				else:
					target.queue_free()
			elif target.is_in_group("grass"):
				target.queue_free()

func fire_projectile():
	var knife = arrow_knife_scene.instantiate()
	var is_flipped = $Sprite2D.flip_h
	var dir = 1.0 if is_flipped else -1.0
	var config = weapon_config.get(current_weapon, weapon_config[""])
	var tex = config.get("proj_tex", null)
	var p_scale = config.get("projectile_scale", Vector2(7.4, 7.4))

	knife.direction = dir
	knife.weapon_type = current_weapon

	get_parent().add_child(knife)

	var spawn_pos = global_position + Vector2(80 * dir, -8)
	knife.global_position = spawn_pos
	knife.setup_projectile(tex, is_flipped, p_scale)

# ---------------------------------------------------------
# 【受击与死亡】
# ---------------------------------------------------------
func take_damage(amount):
	var damage_val: int = 1
	if typeof(amount) == TYPE_STRING and weapon_config.has(amount):
		damage_val = weapon_config[amount].get("damage", 1)
	elif typeof(amount) == TYPE_INT or typeof(amount) == TYPE_FLOAT:
		damage_val = int(amount)

	current_health -= damage_val
	print("玩家受伤，伤害: ", damage_val, " 剩余血量: ", current_health)
	play_hit_effect()

	if current_health <= 0:
		die()

func die():
	movement_locked = false
	has_used_portal = false
	current_health = max_health
	
	print("玩家死亡")
	
	var hud_nodes = get_tree().get_nodes_in_group("hud_system")
	if hud_nodes.size() > 0:
		var hud = hud_nodes[0]
		if death_hints.size() > 0:
			# 先显示图片，显示完再 game over
			_show_death_hints(hud)
		else:
			hud.show_game_over()

func _show_death_hints(hud):
	for tex in death_hints:
		if hud.has_method("show_tutorial_hint"):
			hud.show_tutorial_hint(tex)
			await hud.tutorial_hint_closed
	# 所有图片显示完后再 game over
	if hud.has_method("show_game_over"):
		hud.show_game_over()
func play_hit_effect():
	var tween = create_tween()
	modulate = Color(10, 1, 1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)

# ---------------------------------------------------------
# 【拾取与传送】
# ---------------------------------------------------------
func check_pickup() -> bool:
	var areas = $AttackArea.get_overlapping_areas()
	for a in areas:
		if a.is_in_group("pickups"):
			var pickup_root = a.get_parent()
			if not "weapon_name" in pickup_root:
				continue

			var active_knife = current_weapon if current_weapon != "" else last_weapon
			if active_knife != "" and active_knife != pickup_root.weapon_name:
				spawn_dropped_weapon(active_knife)

			current_weapon = pickup_root.weapon_name
			last_weapon = current_weapon
			update_player_texture(current_weapon)
			update_hud(current_weapon)

			if pickup_root != self and pickup_root is RigidBody2D:
				pickup_root.queue_free()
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
			if not a._all_killed():
				print("还有目标未清除，无法进入传送门")
				return
			spawn_ghost()
			a.enter_portal()
			break

# ---------------------------------------------------------
# 【Ghost 生成】
# ---------------------------------------------------------
func spawn_ghost():
	var ghost_scene = load("res://scenes/ghostplayer/ghost_player.tscn")

	for g in get_tree().get_nodes_in_group("ghosts"):
		if g.is_playing:
			g.queue_free()

	if ghost_scene and action_history.size() > 0:
		var ghost = ghost_scene.instantiate()
		ghost.recorded_actions = action_history.duplicate()
		ghost.ghost_damage_player = ghost_damage_player
		ghost.ghost_damage_enemy = ghost_damage_enemy
		get_parent().add_child(ghost)

	action_history.clear()
	is_recording = false

func stop_recording_and_spawn_ghost():
	is_recording = false
	if action_history.size() <= 1:
		print("录制数据为空，无法生成影子")
		return

	var ghost_scene = load("res://scenes/ghostplayer/ghost_player.tscn")
	if not ghost_scene:
		print("错误：找不到影子场景文件！")
		return

	var ghost = ghost_scene.instantiate()
	ghost.recorded_actions = action_history.duplicate()
	ghost.ghost_damage_player = ghost_damage_player
	ghost.ghost_damage_enemy = ghost_damage_enemy
	get_tree().current_scene.call_deferred("add_child", ghost)
	print("影子生成成功！动作帧数: ", action_history.size())

# ---------------------------------------------------------
# 【出生点】
# ---------------------------------------------------------
func _apply_spawn_point():
	for i in spawn_points.size():
		var node = get_node_or_null(spawn_points[i])
		if node:
			var sprite = node.get_node_or_null("Sprite2D")
			if sprite:
				if i < spawn_point_textures.size():
					sprite.texture = spawn_point_textures[i]
				sprite.modulate = Color(1, 1, 1, 0.3)

	if spawn_index < spawn_points.size():
		var node = get_node_or_null(spawn_points[spawn_index])
		if node:
			global_position = node.global_position
			var sprite = node.get_node_or_null("Sprite2D")
			if sprite:
				sprite.modulate = Color(1, 1, 1, 1.0)
			print("出生在第 ", spawn_index + 1, " 个出生点: ", global_position)
	else:
		global_position = Vector2(100, 500)
		print("出生点数组已用完，使用默认坐标")

func respawn():
	if is_recording:
		stop_recording_and_spawn_ghost()

	spawn_index += 1
	if spawn_index < spawn_points.size():
		_apply_spawn_point()
		current_health = max_health
		
		# ✅ 加回锁定逻辑
		if lock_after_first_portal and not has_used_portal:
			has_used_portal = true
			movement_locked = true
		else:
			movement_locked = false
		for g in get_tree().get_nodes_in_group("ghosts"):
			if g.has_method("reset_and_play"):
				g.reset_and_play()
		
		call_deferred("_prepare_next_record")
	else:
		print("关卡结束")
func _prepare_next_record():
	action_history.clear()
	is_recording = true
	print("新一轮录制已准备就绪")

# ---------------------------------------------------------
# 【武器切换与外观】
# ---------------------------------------------------------
func toggle_weapon():
	if current_weapon != "":
		last_weapon = current_weapon
		current_weapon = ""
	else:
		if last_weapon != "":
			current_weapon = last_weapon
		else:
			return
	update_player_texture(current_weapon)
	update_hud(current_weapon)

func update_player_texture(weapon_name: String):
	if weapon_config.has(weapon_name):
		var config = weapon_config[weapon_name]
		var tex = config.get("path_tex", null)
		if tex:
			$Sprite2D.texture = tex
			$Sprite2D.scale = config["scale"]

func update_hud(weapon_name: String):
	var hud = get_tree().get_nodes_in_group("hud_system")
	if hud.size() == 0:
		return
	var hud_node = hud[0]
	if not weapon_config.has(weapon_name):
		return
	var tex = weapon_config[weapon_name].get("proj_tex", null)
	if tex and hud_node.has_method("update_weapon_icon"):
		hud_node.update_weapon_icon(tex)

func _apply_texture():
	var sprite = get_node_or_null("Sprite2D")
	if sprite and pending_texture_path != "":
		sprite.texture = load(pending_texture_path)
		sprite.visible = true

func set_projectile_texture(path: String):
	pending_texture_path = path
	_apply_texture()

# ---------------------------------------------------------
# 【调试】
# ---------------------------------------------------------
func _notification(what):
	if what == NOTIFICATION_PREDELETE:
		print("【警告】玩家被删除了！调用栈：")
		print(get_stack())
