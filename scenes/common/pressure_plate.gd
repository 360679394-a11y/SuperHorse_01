extends Area2D

@export var doors: Array[NodePath] = []  # 支持拖入多个门
@export var tex_unpressed: Texture2D
@export var tex_pressed: Texture2D

var bodies_on_plate: int = 0

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if tex_unpressed:
		$Sprite2D.texture = tex_unpressed

func _on_body_entered(body):
	if body.is_in_group("player") or body.is_in_group("ghosts"):
		bodies_on_plate += 1
		if bodies_on_plate == 1:
			_set_doors(true)
			if tex_pressed:
				$Sprite2D.texture = tex_pressed

func _on_body_exited(body):
	if body.is_in_group("player") or body.is_in_group("ghosts"):
		bodies_on_plate -= 1
		if bodies_on_plate <= 0:
			bodies_on_plate = 0
			_set_doors(false)
			if tex_unpressed:
				$Sprite2D.texture = tex_unpressed

func _set_doors(is_open: bool):
	print("按钮: ", name, " 控制的门: ")
	for door_path in doors:
		print("  -> ", door_path)
		var door_node = get_node_or_null(door_path)
		if door_node:
			print("  找到门: ", door_node.name)
			if is_open:
				door_node.open()
			else:
				door_node.close()
		else:
			print("  找不到门节点！")
