extends CharacterBody2D

# =========================================================
# 【飞刀模板】arrow_knife.gd
# 复用方法：复制 arrow_knife.tscn，换贴图，修改下方 @export 参数
# =========================================================

# ---------------------------------------------------------
# 【飞行参数配置】
# ---------------------------------------------------------

## 飞行速度（像素/秒），数字越大飞得越快
@export var speed: float = 700.0

## 最大飞行距离（像素），超过后自动消失。改成 0 则永不消失
@export var max_range: float = 800.0

## 飞刀是否受重力影响（true = 抛物线飞行，false = 直线飞行）
@export var use_gravity: bool = false

## 重力强度，只在 use_gravity = true 时生效
@export var gravity: float = 500.0

# ---------------------------------------------------------
# 【伤害与交互配置】
# 可以命中的目标组名，在数组里填写组名即可
# 例如：["grass", "enemies", "boxes", "switches"]
# 【重要】组名必须和目标节点在 Godot 编辑器里设置的组名一致
# ---------------------------------------------------------

## 可以造成伤害并触发 take_damage() 的目标组
@export var damage_groups: Array[String] = ["grass", "enemies"]

## 可以触发特殊交互（不造成伤害）的目标组
## 交互目标需要有 on_hit_by_knife() 函数
## 例如：击中开关、击中传送门触发器等
@export var interact_groups: Array[String] = []

## 命中伤害目标后，飞刀是否消失（false = 穿透继续飞）
@export var destroy_on_damage: bool = true

## 命中交互目标后，飞刀是否消失
@export var destroy_on_interact: bool = true

## 命中墙壁（非目标物体）后，飞刀是否消失（false = 贴墙停住）
@export var destroy_on_wall: bool = true

# ---------------------------------------------------------
# 【视觉配置】
# ---------------------------------------------------------

## 飞刀颜色染色，默认白色（不染色）
## 影子飞刀可以改成 Color(0.5, 0.8, 1, 0.7) 变成半透明蓝色
@export var tint_color: Color = Color(1, 1, 1, 1)

# ---------------------------------------------------------
# 【内部状态，不需要修改】
# ---------------------------------------------------------

## 飞行方向：1.0 = 向右，-1.0 = 向左（由发射者赋值）
var direction: float = 1.0

var _traveled: float = 0.0   # 已飞行距离计数器

# ---------------------------------------------------------
# 初始化
# ---------------------------------------------------------
func _ready():
	# 应用颜色染色
	modulate = tint_color

# ---------------------------------------------------------
# 主循环
# ---------------------------------------------------------
func _physics_process(delta: float) -> void:
	# 1. 计算本帧速度
	velocity.x = speed * direction

	# 2. 重力（可选）
	if use_gravity:
		velocity.y += gravity * delta

	# 3. 执行移动，获取碰撞信息
	var collision = move_and_collide(velocity * delta)

	# 4. 累计飞行距离，超过最大射程则消失
	if max_range > 0:
		_traveled += speed * delta
		if _traveled >= max_range:
			queue_free()
			return

	# 5. 处理碰撞
	if collision:
		_handle_collision(collision.get_collider())

# ---------------------------------------------------------
# 【碰撞处理】核心逻辑
# ---------------------------------------------------------
func _handle_collision(target: Node) -> void:
	if target == null:
		return

	var hit_something = false

	# --- 检查是否命中伤害目标 ---
	for group in damage_groups:
		if target.is_in_group(group):
			# 优先调用 take_damage()，没有的话直接删除目标
			if target.has_method("take_damage"):
				target.take_damage("flying_knife")
			else:
				target.queue_free()

			hit_something = true

			if destroy_on_damage:
				queue_free()
				return  # 已销毁，直接退出

			break  # 已命中，不重复处理

	# --- 检查是否命中交互目标 ---
	# 【扩展方法】在目标脚本里写 on_hit_by_knife() 函数即可响应
	# 例如：击中开关让门打开，击中炸桶让它爆炸
	for group in interact_groups:
		if target.is_in_group(group):
			if target.has_method("on_hit_by_knife"):
				target.on_hit_by_knife()

			hit_something = true

			if destroy_on_interact:
				queue_free()
				return

			break

	# --- 命中的既不是伤害目标也不是交互目标（即普通墙壁）---
	if not hit_something and destroy_on_wall:
		queue_free()
