extends Area2D

@export_file("*.tscn") var next_scene_path: String

func _ready():
	add_to_group("portals")

func enter_portal():
	var level_manager = get_tree().get_first_node_in_group("level_manager")

	if level_manager:
		# 还有轮回未完成，推进轮回
		level_manager.advance_round()
	else:
		# 没有 LevelManager 说明是最后一关，直接切场景
		if next_scene_path != "":
			get_tree().change_scene_to_file(next_scene_path)
