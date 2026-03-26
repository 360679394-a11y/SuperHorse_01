extends CharacterBody2D

const KNIFE_SCENE = preload("res://scenes/weapons/arrow_knife/arrow_knife.tscn")

var recorded_actions = [] 
var current_frame = 0
var is_playing = false

@onready var sprite = $Sprite2D 

func _ready():
	modulate = Color(0.5, 0.8, 1.0, 0.7)
	add_to_group("ghosts")
	if recorded_actions.size() > 0:
		var first_frame = recorded_actions[0]
		global_position = first_frame["pos"]
		if first_frame.has("scale"):
			self.scale = first_frame["scale"]
		is_playing = true

func _physics_process(_delta):
	# 播放结束自动消失
	if not is_playing or current_frame >= recorded_actions.size():
		is_playing = false
		queue_free() 
		return
	
	var data = recorded_actions[current_frame]
	
	# 同步位置
	global_position = data["pos"]
	
	# 同步大小
	if data.has("scale"):
		self.scale = data["scale"]
	
	# 同步朝向
	if data.has("flip"):
		sprite.flip_h = data["flip"]
	
	# 同步射击
	if data.has("shoot") and data["shoot"]:
		if data.has("weapon") and data["weapon"] == "flying_knife":
			shoot_knife()
	
	current_frame += 1

func shoot_knife():
	var knife = KNIFE_SCENE.instantiate()
	var dir = -1.0 if sprite.flip_h else 1.0
	
	# 【发射高度】和玩家保持一致的 -50
	var offset_x = 30 * dir
	var offset_y = -50 
	
	knife.global_position = global_position + Vector2(offset_x, offset_y)
	get_parent().add_child(knife)
	
	if "direction" in knife:
		knife.direction = dir
		
	var ks = knife.get_node_or_null("Sprite2D")
	if ks: 
		ks.flip_h = sprite.flip_h
	
	# 影子发射的飞刀也染成半透明
	knife.modulate = Color(0.5, 0.8, 1, 0.7)
