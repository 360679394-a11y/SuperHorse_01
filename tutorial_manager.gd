extends Node2D

@export var monsters: Array[NodePath] = []
@onready var hud = get_tree().get_first_node_in_group("hud_system")
var current_index: int = 0

func _ready():
	for path in monsters:
		var m = get_node_or_null(path)
		if m:
			m.visible = false
			m.process_mode = Node.PROCESS_MODE_DISABLED
	_spawn_next()

func _spawn_next():
	if current_index >= monsters.size():
		print("所有怪物已生成完毕")
		return
	
	var m = get_node_or_null(monsters[current_index])
	if not m:
		return
	
	# 读取出现前图片
	var hint_node = m.get_node_or_null("MonsterHint")
	if hint_node and hint_node.spawn_hints.size() > 0:
		await _show_hints(hint_node.spawn_hints)
	
	m.visible = true
	m.process_mode = Node.PROCESS_MODE_INHERIT
	m.tree_exited.connect(_on_monster_killed)

func _on_monster_killed():
	var m = get_node_or_null(monsters[current_index])
	var hint_node = m.get_node_or_null("MonsterHint") if m else null
	if hint_node and hint_node.kill_hints.size() > 0:
		await _show_hints(hint_node.kill_hints)
	current_index += 1
	_spawn_next()

func _show_hints(textures: Array):
	if not hud or not hud.has_method("show_tutorial_hint"):
		return
	for tex in textures:
		hud.show_tutorial_hint(tex)
		await hud.tutorial_hint_closed  # 等玩家关闭后再显示下一张
