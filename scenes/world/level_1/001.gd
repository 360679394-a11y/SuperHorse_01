extends CanvasLayer # 确保继承自 CanvasLayer 

# --- 变量定义 ---
# 记录当前有多少只怪物正在盯着玩家 
var active_monsters_count = 0

# --- 初始化 ---
func _ready():
	
	# 初始状态确保怪物警报 UI 隐藏 
	if has_node("MonsterAlert"):
		$MonsterAlert.visible = false
	
	# 如果有武器图标，也可以在这里做初始检查
	if has_node("CurrentWeaponIcon"):
		print("HUD: 武器图标节点已就绪")

# --- 模块 1：武器系统 UI (整合自 hud1.txt) ---

# 更新武器图片的函数 
func update_weapon_icon(tex: Texture2D):
	$CurrentWeaponIcon.texture = tex
# --- 模块 2：怪物警报系统 (整合自 hud2.txt) ---

# 显示怪物警告 
func show_alert(text: String, tex: Texture2D):
	active_monsters_count += 1
	
	# 获取警报相关的子节点 
	var label = get_node_or_null("MonsterAlert/Label")
	var rect = get_node_or_null("MonsterAlert/TextureRect")
	
	if label:
		label.text = text
	if rect:
		rect.texture = tex
	
	if has_node("MonsterAlert"):
		$MonsterAlert.visible = true

# 隐藏怪物警告 
func hide_alert():
	active_monsters_count -= 1
	
	# 只有当没有任何怪物盯着玩家时，才彻底隐藏 UI 
	if active_monsters_count <= 0:
		active_monsters_count = 0
		if has_node("MonsterAlert"):
			$MonsterAlert.visible = false
func show_game_over():
	# 3秒后跳转主菜单
	await get_tree().create_timer(2.0).timeout
	get_tree().call_deferred("change_scene_to_file", "res://scenes/world/main_menu/main_menu.tscn")
func update_timer(time_remaining: float, time_limit: float):
	var ratio = clamp(time_remaining / time_limit, 0.0, 1.0)
	$TimerBar.material.set_shader_parameter("progress", ratio)
signal tutorial_hint_closed  # 玩家关闭图片时发出

var hint_showing: bool = false
var hint_min_time_done: bool = false

func show_tutorial_hint(tex: Texture2D):
	$TutorialHint/TextureRect.texture = tex
	$TutorialHint.visible = true
	hint_showing = true
	hint_min_time_done = false
	
	# 至少显示1秒
	await get_tree().create_timer(1.0).timeout
	hint_min_time_done = true

func _input(event):
	if hint_showing and hint_min_time_done:
		if event is InputEventKey or event is InputEventMouseButton:
			$TutorialHint.visible = false
			hint_showing = false
			hint_min_time_done = false
			tutorial_hint_closed.emit()  # 通知 tutorial_manager 可以显示下一张
