extends CharacterBody2D

# =========================================================
# 【怪物模板】blade_monster.gd
# 复用方法：复制此脚本，修改下方 @export 参数即可创建不同怪物
# =========================================================

# ---------------------------------------------------------
# 【掉落配置】
# ---------------------------------------------------------
var pickup_scene = preload("res://scenes/items/Knife_pickup.tscn")

## 击败后掉落的武器类型，改成 "" 则不掉落
@export var drop_weapon_type: String = "flying_knife"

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
@export var patrol_point_a: float = 286.0   # 巡逻左端点 X 坐标
@export var patrol_point_b: float = 703.0   # 巡逻右端点 X 坐标

## 巡逻速度，数字越大走得越快
@export var patrol_speed: float = 1000.0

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
		if attack_mode == "ranged":
			_fire_knife()
		elif attack_mode == "melee":
			pass  # 近战由 HurtBox 碰撞信号处理，无需主动调用
		elif attack_mode == "both":
			# both 模式：近距离用近战（由 HurtBox 处理），远距离发飞刀
			var dist = abs(player.global_position.x - global_position.x)
			if dist > 60.0:
				_fire_knife()
			# 近战由 HurtBox 自动触发

		attack_timer = attack_cooldown

	# 玩家跑远了就切回追击
	var too_far = 350.0  # 【调整放弃追击的距离】修改这个数字
	if abs(player.global_position.x - global_position.x) > too_far:
		current_state = State.CHASE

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
			body.take_damage("melee")

# ---------------------------------------------------------
# 【视线检测】DetectionZone 信号
# ---------------------------------------------------------
func _on_player_detected(body):
	if body.is_in_group("player"):
		player = body
		current_state = State.CHASE
		print("怪物发现玩家，开始追击")

func _on_player_lost(body):
	if body.is_in_group("player"):
		player = null
		current_state = State.PATROL
		print("玩家离开视野，恢复巡逻")

# ---------------------------------------------------------
# 【受击/死亡】被玩家攻击时调用
# ---------------------------------------------------------
func take_damage(_weapon_type):
	print("怪物被击败，掉落武器: ", drop_weapon_type)

	# 掉落武器拾取物
	if pickup_scene and drop_weapon_type != "":
		var drop = pickup_scene.instantiate()
		get_parent().add_child(drop)
		drop.global_position = global_position

	queue_free()




## 第三步：编辑器里设置两个巡逻点

##脚本用的是 X 坐标数值，在编辑器 Inspector 里直接填：
##参数一：attack_mode攻击方式"melee" / "ranged" / "both"
##参数二：patrol_point_a/b巡逻范围填场景里的 X 坐标
##参数三：patrol_speed巡逻速度默认 80
##参数四：chase_speed追击速度默认 150
##参数五：attack_cooldown攻击频率默认 2.0 秒
##参数六：drop_weapon_type掉落武器"flying_knife" 或 ""
##
