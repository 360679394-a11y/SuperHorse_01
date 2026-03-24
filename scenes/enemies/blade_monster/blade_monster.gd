extends CharacterBody2D
var pickup_scene = preload("res://Knife_Pickup.tscn")

# 怪物被击败后会掉落的刀种（用于第一关换刀教学）
@export var drop_weapon_type = "flying_knife" 

func take_damage(weapon_type):
	var drop = pickup_scene.instantiate()
	get_parent().add_child(drop) # 在关卡中生成掉落物
	drop.global_position = global_position # 位置就在怪死掉的地方
	queue_free()
