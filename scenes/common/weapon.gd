extends CharacterBody2D

# =========================================================
# 【投掷物通用模板】projectile_template.gd
# =========================================================

# ---------------------------------------------------------
# 【可配置参数】
# ---------------------------------------------------------
## 飞行速度
@export var speed: float = 700.0
## 伤害数值
@export var damage_amount: int = 1
## 武器类型（用于触发不同的受击反馈）
@export var weapon_type: String = "flying_knife"
## 存活时间（秒），防止飞出地图
@export var lifetime: float = 5.0

# ---------------------------------------------------------
# 【内部逻辑变量】
# ---------------------------------------------------------
var direction: float = 1.0
## 标记是谁发射的：true = 影子发射, false = 玩家或怪物发射
var is_ghost_projectile: bool = false

func _ready():
	# 5秒后自动销毁 [cite: 31]
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	# 固定水平飞行逻辑 [cite: 26]
	velocity = Vector2(speed * direction, 0.0)
	
	var collision = move_and_collide(velocity * delta)
	
	if collision:
		_handle_impact(collision.get_collider())

# ---------------------------------------------------------
# 【核心逻辑：单体消耗与身份判定】
# ---------------------------------------------------------
func _handle_impact(target):
	# 情况 A：如果是影子发射的，只能伤害玩家 [cite: 30]
	if is_ghost_projectile:
		if target.is_in_group("player"):
			_apply_damage(target)
			queue_free() # 命中销毁
		return # 如果撞到别的（墙、敌人），影子的刀直接穿过或消失，这里选择单体消耗直接消失
	
	# 情况 B：如果是玩家发射的，伤害草丛和敌人 [cite: 26]
	if target.is_in_group("grass") or target.is_in_group("enemies"):
		_apply_damage(target)
		queue_free() # 命中销毁

func _apply_damage(target):
	if target.has_method("take_damage"):
		target.take_damage(weapon_type)
	else:
		# 针对没有受击函数的小草 [cite: 26]
		target.queue_free()
