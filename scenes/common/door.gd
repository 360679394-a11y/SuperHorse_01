extends StaticBody2D

func _ready():
	close()
	add_to_group("doors")
func open():
	modulate.a = 0.3
	set_collision_layer_value(6, false)  # 从 layer 6 移除，玩家撞不到它

func close():
	modulate.a = 1.0
	set_collision_layer_value(6, true)   # 恢复 layer 6
