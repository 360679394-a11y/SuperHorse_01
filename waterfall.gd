extends StaticBody2D

@export var tex_normal: Texture2D   # 默认贴图（可通过）
@export var tex_blocked: Texture2D  # 攻击后贴图（不可通过）

func _ready():
	
	set_collision_layer_value(10, false)  # 阻挡玩家的层，默认关闭
	set_collision_layer_value(3, true)    # 给飞刀检测用的层，永远开启
	if tex_normal:
		$Sprite2D.texture = tex_normal
	add_to_group("mechanism")
func _block():
	set_collision_layer_value(10, true)   # 开启阻挡玩家
	set_collision_layer_value(3, false)   # 关掉飞刀检测层，打过就不能再打
	if tex_blocked:
		$Sprite2D.texture = tex_blocked
	print("瀑布被封住，不可通过")
func take_damage(weapon_type):
	if weapon_type == "blue_knife":  # 换成你想要的武器名
		_block()
