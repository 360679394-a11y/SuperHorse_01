extends CanvasLayer

# 更新武器图片的函数
func update_weapon_icon(texture_path: String):
	if texture_path == "":
		$CurrentWeaponIcon.texture = null
	else:
		$CurrentWeaponIcon.texture = load(texture_path)
