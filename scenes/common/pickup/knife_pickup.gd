extends RigidBody2D

@export var weapon_name: String = ""

@onready var pickup_area = $PickupArea  # 指向那个 Area2D 子节点

func _ready():
	# ✅ 组加在 Area2D 上，而不是根节点
	pickup_area.add_to_group("pickups")
	
	# ✅ 让 Area2D 也能访问到 weapon_name
	# player 检测到 Area2D 后，用 a.get_parent().weapon_name 来读取
