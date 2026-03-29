extends CharacterBody2D
@export var first_hit_texture: Texture2D  # 第一次受击显示的图片
var first_hit_done: bool = false           # 是否已经触发过

var is_dead: bool = false # 如果没有，就加一行
# ---------------------------------------------------------
# 【视觉警告配置】 [新增]
# --- 导出变量 ---
var current_portal_round: int = 0  # 新增：用于记录玩家经历的轮回次数
@export var portal_rounds_required: int = 3
@export_group("战斗属性")
## 如果勾选，怪物可以被杀死；如果不勾选，怪物无敌。
@export var destructible: bool = true
## 怪物的基础生命值
@export var health: int = 10

#--------------------
## 进入视野时显示的文字内容
@export var alert_text: String = "小心！怪物发现了你！"
@onready var alert_ui = get_tree().root.find_child("MonsterAlert", true, false)
## 进入视野时显示的图片贴图（可选）
@export var alert_texture: Texture2D
# =========================================================
# 【怪物模板】blade_monster.gd
# 复用方法：复制此脚本，修改下方 @export 参数即可创建不同怪物
# =========================================================

# ---------------------------------------------------------
# 【掉落配置】
# ---------------------------------------------------------
@export var pickup_scene: PackedScene

## 击败后掉落的武器类型，改成 "" 则不掉落
@export var drop_weapon_type: String = "white_knife"
# -------------------------------------
@export_subgroup("击中触发配置") # [新增] 专门的配置分组
@export var trigger_on_hit: bool = false
@export var hit_trigger_max_count: int = 1
var hit_trigger_count: int = 0
@export var hit_alert_text: String = "目标达成！"
@export var hit_alert_texture: Texture2D
@export var trigger_scene: PackedScene
@export var trigger_spawn_offset: Vector2 = Vector2(0, -100)
# ---------------------------------------------------------
# 【攻击模式配置】
# 改变 attack_mode 来切换近战或远程：
#   "melee"  = 近战：碰到玩家直接造成伤害
#   "ranged" = 远程：发射飞刀
#   "both"   = 两种都有（先用近战，超出近战范围则用远程）
# ---------------------------------------------------------
@export var attack_mode: String = "melee"

## 远程攻击的飞刀场景路径（只在 ranged / both 模式下生效）
var knife_scene = preload("res://scenes/weapons/arrow_knife/arrow_knife.tscn")

## 远程攻击冷却时间（秒），数字越大攻击越慢
@export var attack_cooldown: float = 2.0

## 近战伤害范围（只在 melee / both 模式下生效）
## 这个数值对应 HurtBox 的碰撞形状大小，建议直接在编辑器里调整 HurtBox 的 CollisionShape
# （此处仅作说明，无需改代码）

# ---------------------------------------------------------
# 【巡逻配置】
# 在编辑器里直接拖动设置两个巡逻端点的 X 坐标
# patrol_point_a 是左边的点，patrol_point_b 是右边的点
# ---------------------------------------------------------
@export var patrol_point_a: float = 356.0   # 巡逻左端点 X 坐标
@export var patrol_point_b: float = 734.0   # 巡逻右端点 X 坐标

## 巡逻速度，数字越大走得越快
@export var patrol_speed: float = 80.0

# ---------------------------------------------------------
# 【视线检测配置】
# 检测范围对应 DetectionZone 的 CollisionShape 宽度
# 建议直接在编辑器里调整 DetectionZone 的 CollisionShape 尺寸
# 这里的数值只是说明，不影响代码逻辑
# ---------------------------------------------------------
## 追击速度（发现玩家后冲向玩家的速度）
@export var chase_speed: float = 150.0

# ---------------------------------------------------------
# 【内部状态，不需要修改】
# ---------------------------------------------------------
enum State { PATROL, CHASE, ATTACK }   # 怪物的三种状态
var current_state: State = State.PATROL

var patrol_direction: float = 1.0      # 当前巡逻方向：1.0=向右，-1.0=向左
var player: Node = null                # 当前检测到的玩家引用
var attack_timer: float = 0.0          # 攻击冷却计时器
var gravity: float = 980.0             # 重力

@onready var sprite = $Sprite2D
@onready var hurt_box = $HurtBox       # 近战伤害区域
@onready var detection_zone = $DetectionZone  # 视线检测区域

# ---------------------------------------------------------
# 初始化
# ---------------------------------------------------------
func _ready():
	add_to_group("enemies")
	health = health
	is_dead = false
	set_physics_process(true)
	# 监听 DetectionZone 的进入/离开信号
	detection_zone.body_entered.connect(_on_player_detected)
	detection_zone.body_exited.connect(_on_player_lost)

	# 监听 HurtBox 碰到玩家（近战用）
	if attack_mode == "melee" or attack_mode == "both":
		hurt_box.body_entered.connect(_on_hurtbox_body_entered)

	# 确保从 A 点出发
	global_position.x = patrol_point_a

# ---------------------------------------------------------
# 主循环
# ---------------------------------------------------------
func _physics_process(delta):
	# 始终施加重力，让怪物站在地面上
	if not is_on_floor():
		velocity.y += gravity * delta

	# 攻击冷却计时
	if attack_timer > 0:
		attack_timer -= delta

	# 根据当前状态执行不同行为
	match current_state:
		State.PATROL:
			_do_patrol()
		State.CHASE:
			_do_chase()
		State.ATTACK:
			_do_attack()

	move_and_slide()

	# 根据移动方向翻转图片
	if velocity.x > 0:
		sprite.flip_h = false
	elif velocity.x < 0:
		sprite.flip_h = true

# ---------------------------------------------------------
# 【巡逻行为】在 A、B 两点之间来回
# ---------------------------------------------------------
func _do_patrol():
	velocity.x = patrol_speed * patrol_direction

	# 到达 B 点，转向左
	if global_position.x >= patrol_point_b:
		patrol_direction = -1.0

	# 到达 A 点，转向右
	if global_position.x <= patrol_point_a:
		patrol_direction = 1.0

# ---------------------------------------------------------
# 【追击行为】朝玩家方向移动
# ---------------------------------------------------------
func _do_chase():
	if not is_instance_valid(player):
		current_state = State.PATROL
		return

	var dir = sign(player.global_position.x - global_position.x)
	velocity.x = chase_speed * dir

	# 判断是否进入攻击距离
	# 【调整攻击触发距离】修改下面的数字（单位：像素）
	var attack_range = 60.0 if (attack_mode == "melee" or attack_mode == "both") else 300.0
	if abs(player.global_position.x - global_position.x) <= attack_range:
		current_state = State.ATTACK

# ---------------------------------------------------------
# 【攻击行为】
# ---------------------------------------------------------
func _do_attack():
	if not is_instance_valid(player):
		current_state = State.PATROL
		return

	velocity.x = 0  # 攻击时停下来

	if attack_timer <= 0:
		# --- 新增/修改逻辑 ---
		var dist = abs(player.global_position.x - global_position.x)
		
		# 检查是否在近战范围内 (60.0 是你设定的范围) [cite: 19, 20]
		if dist <= 60.0:
			# 主动触发伤害判定
			_apply_melee_damage()
		elif attack_mode == "ranged" or attack_mode == "both":
			_fire_knife()

		attack_timer = attack_cooldown
	# 玩家跑远了就切回追击
	var too_far = 350.0  # 【调整放弃追击的距离】修改这个数字
	if abs(player.global_position.x - global_position.x) > too_far:
		current_state = State.CHASE
func _apply_melee_damage():
	if is_instance_valid(player) and player.has_method("take_damage"):
		# 传入 "melee" 字符串，让玩家类根据配置计算伤害 
		player.take_damage("melee")
		print("怪兽发动了主动近战攻击！")
# ---------------------------------------------------------
# 【发射飞刀】
# ---------------------------------------------------------
func _fire_knife():
	if not knife_scene:
		return

	var knife = knife_scene.instantiate()
	var dir = -1.0 if sprite.flip_h else 1.0

	knife.global_position = global_position + Vector2(30 * dir, -50)
	knife.direction = dir

	var ks = knife.get_node_or_null("Sprite2D")
	if ks:
		ks.flip_h = sprite.flip_h

	get_parent().add_child(knife)

# ---------------------------------------------------------
# 【近战碰撞】HurtBox 碰到玩家时触发
# ---------------------------------------------------------
func _on_hurtbox_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage("10")

# -------------------------- -------------------------------
# 【视线检测】DetectionZone 信号
# ---------------------------------------------------------
func _on_player_detected(body):
	if not is_visible_in_tree():
		return
	if body.is_in_group("player"):
		player = body
		current_state = State.CHASE
		
		# 使用组来查找，百分之百准确
		var hud_nodes = get_tree().get_nodes_in_group("hud_system")
		if hud_nodes.size() > 0:
			var hud = hud_nodes[0] # 获取组里的第一个节点
			if hud.has_method("show_alert"):
				hud.show_alert(alert_text, alert_texture)
				print("成功通过组调用 HUD")
			else:
				print("错误：找到的节点没有 show_alert 函数，请检查脚本是否挂在 CanvasLayer 上")
		else:
			print("错误：场景中没有节点属于 'hud_system' 组")
# ---------------------------------------------------------
# 【视线检测】Player 离开视野信号
# ---------------------------------------------------------
func _on_player_lost(body):
	if body.is_in_group("player"):
		# 1. 执行原有的逻辑：清空目标并恢复巡逻 [cite: 5]
		player = null
		current_state = State.PATROL
		print("玩家离开视野，恢复巡逻")

		# 2. 新增：通过节点组精准寻找 HUD 并隐藏警告 
		var hud_nodes = get_tree().get_nodes_in_group("hud_system")
		if hud_nodes.size() > 0:
			var hud = hud_nodes[0]
			# 确保调用的函数名是整合脚本里的 hide_alert 
			if hud.has_method("hide_alert"):
				hud.hide_alert()
			else:
				print("错误：在 HUD 节点上找不到 hide_alert 函数")
		else:
			print("错误：场景中没有节点属于 'hud_system' 组，请检查 HUD 节点的分组设置")
# ---------------------------------------------------------
# 【受击/死亡】被玩家攻击时调用
# ---------------------------------------------------------
# [修改] monster.txt 中的 take_damage 函数
func take_damage(amount):
	play_hit_effect()
	
	# ✅ 第一次受击显示 UI
	if not first_hit_done and first_hit_texture:
		first_hit_done = true
		var hud_nodes = get_tree().get_nodes_in_group("hud_system")
		if hud_nodes.size() > 0:
			var hud = hud_nodes[0]
			if hud.has_method("show_tutorial_hint"):
				hud.show_tutorial_hint(first_hit_texture)
	
	if not destructible:
		if trigger_on_hit:
			_execute_hit_trigger()
		return
	
	var damage_val: int = 0
	if typeof(amount) == TYPE_STRING:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			if "weapon_config" in p:
				var cfg = p.weapon_config.get(amount, {})
				damage_val = cfg.get("damage", 5)
		if damage_val == 0:
			damage_val = 5
	else:
		damage_val = int(amount)
	
	health -= damage_val
	print(name, " 受到伤害: ", damage_val, " 剩余生命: ", health)
	
	if health <= 0:
		die()
func die():
	print(name, " 已死亡")
	_spawn_drop()
	# 在销毁前，确保 UI 计数器能正常减小（如果有逻辑需要）
	var hud_nodes = get_tree().get_nodes_in_group("hud_system")
	if hud_nodes.size() > 0:
		hud_nodes[0].hide_alert()
		
	queue_free() # 彻底从场景中移除，触发 tree_exited 信号
# 在 monster.gd 的末尾添加
func play_hit_effect():
	# 创建一个渐变动画 (Tween)
	var tween = create_tween()
	# 瞬间把怪物颜色调成红色 (调节自发光颜色调制)
	modulate = Color(10, 1, 1) # 这里的 10 会产生一种过曝的闪光感
	# 在 0.1 秒内恢复为原本的白色/透明度
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)
func _spawn_drop():
	# 检查是否配置了掉落场景以及是否指定了武器类型 
	if pickup_scene and drop_weapon_type != "":
		var drop = pickup_scene.instantiate()
		# 必须先添加到父节点（关卡），掉落物才能存在于世界上
		get_parent().add_child(drop)
		
		# 设置掉落物的位置为当前怪物的位置
		drop.global_position = global_position
		
		# 设置掉落物的武器属性（确保你的 pickup 脚本里有 weapon_name 变量）
		if "weapon_name" in drop:
			drop.weapon_name = drop_weapon_type
			print(name, " 掉落了武器: ", drop_weapon_type)
	else:
		print(name, " 没有配置掉落或 drop_weapon_type 为空")
# [修改] monster.txt 中的触发逻辑函数
func _execute_hit_trigger():
	
	if hit_trigger_count >= hit_trigger_max_count:
		print(name, " 触发次数已达上限，不再生成")
		return
	var existing_portals = get_tree().get_nodes_in_group("portals")
	if existing_portals.size() > 0:
		print(name, " 场景中已有传送门，等待玩家使用后再生成")
		return
	
	hit_trigger_count += 1
	
	# 1. 弹出专属的击中提示（使用独立变量）
	var hud_nodes = get_tree().get_nodes_in_group("hud_system")
	if hud_nodes.size() > 0:
		var hud = hud_nodes[0]
		if hud.has_method("show_alert"):
			hud.show_alert(hit_alert_text, hit_alert_texture)
	
	# 2. 生成触发场景（如传送门）
	if trigger_scene:
		# 防止重复生成：使用唯一标识符检查
		var trigger_id = "SpawnedTrigger_" + str(get_instance_id())
		if get_parent().has_node(trigger_id):
			return
			
		var instance = trigger_scene.instantiate()
		instance.name = trigger_id
		get_parent().add_child(instance)
		
		# 【核心改动】使用导出变量 trigger_spawn_offset 来决定位置
		instance.global_position = global_position + trigger_spawn_offset
		if "rounds_required" in instance:
			instance.rounds_required = portal_rounds_required
			print("生成的传送门需要次数: ", instance.rounds_required)
		print("已生成第 ", hit_trigger_count, " / ", hit_trigger_max_count, " 次触发物体")
## 第三步：编辑器里设置两个巡逻点

##脚本用的是 X 坐标数值，在编辑器 Inspector 里直接填：
##参数一：attack_mode攻击方式"melee" / "ranged" / "both"
##参数二：patrol_point_a/b巡逻范围填场景里的 X 坐标
##参数三：patrol_speed巡逻速度默认 80
##参数四：chase_speed追击速度默认 150
##参数五：attack_cooldown攻击频率默认 2.0 秒
##参数六：drop_weapon_type掉落武器"flying_knife" 或 ""
##
