extends Control

func _ready():
	refresh_chapter_buttons()

func refresh_chapter_buttons():
	# 脚本挂在 HBoxContainer 上，直接用 get_children() 遍历自己的子节点
	for btn in get_children():
		if btn.name.begins_with("level_"):
			var level_num = btn.name.split("_")[1].to_int()
			btn.disabled = level_num > Global.max_unlocked_level
			btn.modulate = Color(1,1,1) if !btn.disabled else Color(0.5, 0.5, 0.5)

# ========== 关卡点击 ==========
func _on_chapter_1_pressed(): goto_chapter(1)
func _on_chapter_2_pressed(): goto_chapter(2)
func _on_chapter_3_pressed(): goto_chapter(3)

func goto_chapter(chapter):
	get_tree().change_scene_to_file(
		"res://scenes/world/chapter_" + str(chapter) + "/chapter_" + str(chapter) + ".tscn"
	)

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/world/main_menu/main_menu.tscn")
