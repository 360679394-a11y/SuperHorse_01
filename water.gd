extends StaticBody2D

@export var tex_normal: Texture2D   # 河流默认贴图
@export var tex_frozen: Texture2D   # 结冰贴图

func _ready():
	# 默认没有碰撞，玩家会掉下去
	set_collision_layer_value(6, false)
	if tex_normal:
		$Sprite2D.texture = tex_normal
	add_to_group("mechanism")
func freeze():
	# 开启碰撞，玩家可以站上去
	set_collision_layer_value(6, true)
	if tex_frozen:
		$Sprite2D.texture = tex_frozen
	print("河流结冰，可通过")
