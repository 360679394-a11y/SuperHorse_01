extends Node2D

# 点击 "开始" → 打开选关界面
func _on_start_game_pressed():
	print("开始按钮被点击了！")  
	get_tree().change_scene_to_file("res://scenes/world/chapter_select/chapter_select.tscn")

# 点击 "退出" → 关闭游戏
func _on_exit_game_pressed():
	print("退出按钮被点击了！")
	get_tree().quit()
