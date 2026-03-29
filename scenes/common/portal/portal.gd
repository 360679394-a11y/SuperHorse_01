extends Area2D

@export var rounds_required: int = 3
@export var required_kills: Array[NodePath] = []  # 拖入需要清除的怪物节点

var current_round: int = 0
var is_entered: bool = false

func _ready():
	add_to_group("portals")
	_update_texture()

func _process(_delta):
	_update_texture()

func _all_killed() -> bool:
	for path in required_kills:
		var node = get_node_or_null(path)
		if node != null and is_instance_valid(node):
			return false  # 还有目标活着
	return true  # 全部消灭

func _update_texture():
	if _all_killed():
		modulate = Color(1, 1, 1, 1.0)
	else:
		modulate = Color(0.5, 0.5, 0.5, 1.0)

func enter_portal():
	if is_entered:
		return
	
	if not _all_killed():
		print("还有目标未清除，无法进入传送门")
		return
	
	is_entered = true
	
	var players = get_tree().get_nodes_in_group("player")
	if players.size() == 0:
		queue_free()
		return
	
	var p = players[0]
	p.portal_round += 1
	print("当前轮回：", p.portal_round, " / ", rounds_required)
	
	if p.portal_round >= rounds_required:
		if p.next_scene_path != "":
			get_tree().change_scene_to_file(p.next_scene_path)
	else:
		p.respawn()
	
	queue_free()
