extends Node

# =========================================================
# 【关卡管理器】level_manager.gd
# 挂在每个关卡的根节点上
# 负责：轮回数管理、出生点分配、影子出生点分配
# =========================================================

# ---------------------------------------------------------
# 【关卡配置】每个关卡只需修改这里
# ---------------------------------------------------------

## 本关卡总轮回数，有几个出生点就填几
## 例如：3 轮回关卡填 3，出生点也要放 3 个
@export var total_rounds: int = 3

# ---------------------------------------------------------
# 【内部状态】
# ---------------------------------------------------------
var current_round: int = 1   # 当前轮回，从 1 开始

@onready var player = $Player
@onready var spawn_points = $SpawnPoints   # 所有出生点的容器节点

# ---------------------------------------------------------
# 初始化：第一轮回，把玩家放到1号出生点
# ---------------------------------------------------------
func _ready():
	add_to_group("level_manager")
	_place_player(current_round)

# ---------------------------------------------------------
# 【轮回推进】玩家触碰沙漏后调用此函数
# 由 portal.gd 调用：get_parent().get_node("LevelManager").advance_round()
# ---------------------------------------------------------
func advance_round():
	# 1. 让玩家生成影子（录像传递）
	player.spawn_ghost()

	# 2. 轮回数 +1
	current_round += 1

	# 3. 检查是否已经完成所有轮回
	if current_round > total_rounds:
		_win()
		return

	# 4. 把玩家移动到新出生点
	_place_player(current_round)

	# 5. 把所有影子放到对应的历史出生点
	_place_ghosts()

	print("进入第 %d / %d 轮回" % [current_round, total_rounds])

# ---------------------------------------------------------
# 【放置玩家】移动玩家到指定轮回的出生点
# ---------------------------------------------------------
func _place_player(round_index: int):
	var point = _get_spawn_point(round_index)
	if point:
		player.global_position = point.global_position
		player.is_recording = false   # 重置录制状态
		print("玩家出现在 %d 阶出生点" % round_index)

# ---------------------------------------------------------
# 【放置影子】把所有历史轮回的影子放到对应出生点
# 第1轮回的影子从1号出生点出发
# 第2轮回的影子从2号出生点出发，以此类推
# ---------------------------------------------------------
func _place_ghosts():
	var ghosts = get_tree().get_nodes_in_group("ghosts")

	# 影子数量 = 当前轮回 - 1
	# 例如第3轮回，场上有2个影子：1阶影子和2阶影子
	for ghost in ghosts:
		# 影子身上记录了它属于第几轮回
		if ghost.has_meta("round_index"):
			var idx = ghost.get_meta("round_index")
			var point = _get_spawn_point(idx)
			if point:
				ghost.global_position = point.global_position

# ---------------------------------------------------------
# 【获取出生点】根据轮回编号返回对应的 Marker2D 节点
# SpawnPoints 下的子节点顺序就是出生点顺序
# 第1个子节点 = 1阶出生点，第2个 = 2阶出生点，以此类推
# ---------------------------------------------------------
func _get_spawn_point(round_index: int) -> Node:
	var points = spawn_points.get_children()
	var idx = round_index - 1   # 数组从0开始，轮回从1开始

	if idx >= 0 and idx < points.size():
		return points[idx]
	else:
		print("警告：找不到第 %d 阶出生点，请检查 SpawnPoints 下的节点数量" % round_index)
		return null

# ---------------------------------------------------------
# 【通关】
# ---------------------------------------------------------
func _win():
	print("通关！")
	# 在这里切换到通关界面或下一关
	# get_tree().change_scene_to_file("res://scenes/levels/next_level.tscn")
## 第四步：在编辑器里摆放出生点

#1. 在场景树里选中 `SpawnPoints`
#2. 添加子节点 → 选 **Marker2D** → 命名为 `SpawnPoint1`
#3. 把它拖到地图上第1个出生位置
##4. 重复添加 `SpawnPoint2`、`SpawnPoint3`
##5. **顺序很重要**：第1个子节点对应1阶出生点，不要搞错顺序

#---

## 每个关卡只需改一个参数
#```
#LevelManager Inspector:
#  total_rounds = 3   ← 改成这关的轮回数，出生点数量要对应
