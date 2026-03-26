extends Control

func _ready():
	refresh_level_buttons()

func refresh_level_buttons():
	# 脚本挂在 HBoxContainer 上，直接用 get_children() 遍历自己的子节点
	for btn in get_children():
		if btn.name.begins_with("level_"):
			var level_num = btn.name.split("_")[1].to_int()
			btn.disabled = level_num > Global.max_unlocked_level
			btn.modulate = Color(1,1,1) if !btn.disabled else Color(0.5, 0.5, 0.5)

# ========== 关卡点击 ==========
func _on_level_1_pressed(): goto_level(1)
func _on_level_2_pressed(): goto_level(2)
func _on_level_3_pressed(): goto_level(3)
func _on_level_4_pressed(): goto_level(4)
func _on_level_5_pressed(): goto_level(5)
func  on_level_6_pressed(): goto_level(6)
func _on_level_7_pressed(): goto_level(7)
func _on_level_8_pressed(): goto_level(8)
func _on_level_9_pressed(): goto_level(9)

func goto_level(level):
	get_tree().change_scene_to_file(
		"res://scenes/world/level_" + str(level) + "/level_" + str(level) + ".tscn"
	)

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/world/chapter_select/chapter_select.tscn")
