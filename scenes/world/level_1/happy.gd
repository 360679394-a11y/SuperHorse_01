extends Node2D

# ---------------------------------------------------------
# 【配置参数】在编辑器右侧 Inspector 面板中修改这些值
# ---------------------------------------------------------
@export var total_rounds_required: int = 3   # 每个关卡可以独立设置次数（3次、4次等）
@onready var player = $Player                # 确保你的玩家节点名字叫 Player
@onready var portal = $Portal                # 确保你的传送门节点名字叫 Portal

# ---------------------------------------------------------
# 【内部变量】
# ---------------------------------------------------------
var enter_count : int = 0

func _ready():
	# 1. 初始检查
	if not player or not portal:
		print("错误：场景中未找到 Player 或 Portal 节点")
		return
	
	# 2. 绑定传送门信号
	portal.body_entered.connect(_on_portal_entered)
	
	# 3. 初始化：让第一个出生点变暗（对应玩家脚本里的逻辑）
	if player.has_method("_apply_spawn_point"):
		player._apply_spawn_point()

func _on_portal_entered(body):
	# 确保是玩家进入了传送门
	if body == player:
		enter_count += 1
		print("进门次数: ", enter_count, " / 目标次数: ", total_rounds_required)
		
		# 判断是否达到关卡要求的次数
		if enter_count < total_rounds_required:
			# --- 还没到次数：触发重生逻辑 ---
			
			# 调用玩家脚本的 respawn (会自动生成影子并去下一个点)
			if player.has_method("respawn"):
				player.respawn()
			
			# 视觉效果：让传送门闪烁重置
			_refresh_portal_visual()
			
		else:
			# --- 达到次数：前往下一关 ---
			print("挑战完成，正在切换场景...")
			if player.next_scene_path != "":
				GlobalData.saved_weapon = player.current_weapon
				GlobalData.saved_last_weapon = player.last_weapon
				get_tree().change_scene_to_file(player.next_scene_path)
			else:
				print("错误：Player 节点未设置 next_scene_path")

## 传送门原地刷新的视觉小动画
func _refresh_portal_visual():
	# 暂时禁用碰撞，防止由于物理重叠导致瞬发多次
	portal.set_deferred("monitoring", false)
	
	# 简单的消失再现效果
	var tw = create_tween()
	tw.tween_property(portal, "modulate:a", 0.0, 0.1)
	tw.tween_interval(0.2)
	tw.tween_property(portal, "modulate:a", 1.0, 0.1)
	
	# 动画结束后重新开启检测
	tw.finished.connect(func(): portal.monitoring = true)
