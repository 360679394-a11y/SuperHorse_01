extends StaticBody2D

@export var river: NodePath         # 把河流节点拖进来
@export var tex_normal: Texture2D   # 默认贴图
@export var tex_hit: Texture2D      # 被打中后的贴图

func _ready():
	add_to_group("enemies")  # 让飞刀能检测到它
	if tex_normal:
		$Sprite2D.texture = tex_normal

func take_damage(weapon_type):
	if weapon_type == "blue_knife":
		_trigger()

func _trigger():
	if tex_hit:
		$Sprite2D.texture = tex_hit
	
	var river_node = get_node_or_null(river)
	if river_node:
		river_node.freeze()
