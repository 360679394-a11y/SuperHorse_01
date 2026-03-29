extends CharacterBody2D

const KNIFE_SCENE = preload("res://scenes/common/arrow_knife/ArrowKnife.tscn")
@export var ghost_damage_player: bool = true
@export var ghost_damage_enemy: bool = false
var recorded_actions = [] 
var current_frame = 0
var is_playing = false

@onready var sprite = $Sprite2D 
const GRAVITY = 1450.0
const SPEED = 310.0
const JUMP_VELOCITY = -630.0
func _ready():
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		add_collision_exception_with(players[0])
	
	modulate = Color(0.6, 0.6, 0.6, 0.7)
	add_to_group("ghosts")
	add_to_group("enemies")
	z_index = 10
	top_level = true
	self.scale = Vector2(0.145, 0.145)
	set_collision_mask_value(16, true)  # 影子能碰到墙壁和地形
	if ghost_damage_player:
		set_collision_mask_value(1, true)
	else:
		set_collision_mask_value(1, false)
	
	if recorded_actions.size() > 0:
		var first_frame = recorded_actions[0]
		global_position = first_frame["pos"]
		if first_frame.has("scale"):
			self.scale = first_frame["scale"]
		is_playing = true
		print("ghost 开始播放, recorded_actions 长度: ", recorded_actions.size())
	else:
		print("ghost recorded_actions 为空")
func reset_and_play():
	current_frame = 0
	is_playing = true
	if recorded_actions.size() > 0:
		var first_frame = recorded_actions[0]
		global_position = first_frame["pos"]
func _physics_process(delta):
	if not is_playing or current_frame >= recorded_actions.size():
		is_playing = false
		return
	
	var data = recorded_actions[current_frame]
	
	# 重力
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	
	# 从录制数据读取水平速度
	if current_frame > 0:
		var prev_data = recorded_actions[current_frame - 1]
		var vertical_diff = data["pos"].y - prev_data["pos"].y
		# 如果录制时向上移动超过一定距离，触发跳跃
		if vertical_diff < -10 and is_on_floor():
			velocity.y = JUMP_VELOCITY
	
	# 水平方向
	var target_x = data["pos"].x
	var diff_x = target_x - global_position.x
	velocity.x = clamp(diff_x / delta, -SPEED, SPEED)
	
	if data.has("flip"):
		sprite.flip_h = data["flip"]
	
	if data.has("shoot") and data["shoot"]:
		if data.has("weapon") and data["weapon"] != "":
			current_frame += 1
			shoot_knife(data)
			return
	
	move_and_slide()
	current_frame += 1
func shoot_knife(data: Dictionary):
	if not is_inside_tree():
		return
	
	var knife = KNIFE_SCENE.instantiate()
	knife.ghost_damage_player = ghost_damage_player
	knife.ghost_damage_enemy = ghost_damage_enemy
	knife.weapon_type = data.get("weapon", "")
	
	# ✅ 先加入场景树再设置位置
	get_tree().current_scene.add_child(knife)
	knife.global_position = global_position + Vector2(80 * data.get("proj_dir", 1.0), -8)
	knife.z_index = 10
	
	if "direction" in knife:
		knife.direction = data.get("proj_dir", 1.0)
	
	# ✅ proj_tex 可能为 null，加保护
	var tex = data.get("proj_tex", null)
	knife.setup_projectile(tex, data.get("proj_flip", false), data.get("proj_scale", Vector2(1.7, 1.7)))
	
	var ks = knife.get_node_or_null("Sprite2D")
	if ks != null:
		ks.modulate = Color(0.5, 0.8, 1, 0.8)
func _notification(what):
	if what == NOTIFICATION_PREDELETE:
		print("ghost 被删除了，调用栈：")
		print(get_stack())
