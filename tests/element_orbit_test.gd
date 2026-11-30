extends SceneTree
## godot --headless --path . --script res://tests/element_orbit_test.gd

var _passed := 0
var _failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", label)


func _visible_motes(orbit: Node3D) -> Array[MeshInstance3D]:
	var visible_motes: Array[MeshInstance3D] = []
	for wisp: MeshInstance3D in orbit.wisps:
		if wisp.visible:
			visible_motes.append(wisp)
	return visible_motes


## 每隻小靈顯示的圖集欄位就是元素 ID；順序必須與佇列相同。
func _matches(orbit: Node3D, elements: Array) -> bool:
	var dots := _visible_motes(orbit)
	if dots.size() != elements.size() or orbit.visible_elements() != elements:
		return false
	for i in dots.size():
		if not is_equal_approx(float(dots[i].get_instance_shader_parameter("cell")), float(elements[i])):
			return false
	return true


func _evenly_spaced(dots: Array[MeshInstance3D]) -> bool:
	for i in dots.size():
		var p := dots[i].position
		var next := dots[(i + 1) % dots.size()].position
		var radial := Vector2(p.x, p.z)
		var next_radial := Vector2(next.x, next.z)
		var gap := fposmod(radial.angle_to(next_radial), TAU)
		if radial.length() < 0.5 or not is_equal_approx(gap, TAU / dots.size()):
			return false
	return true


func _run() -> void:
	var player := Player.new()
	player.queue.add(Elements.Type.WATER)
	root.add_child(player)
	var orbit := player.get_node("ElementOrbit") as Node3D
	_check(_matches(orbit, [Elements.Type.WATER]), "掛上角色時同步已有的元素")
	player.queue.add(Elements.Type.FIRE)
	_check(_matches(orbit, [Elements.Type.WATER, Elements.Type.FIRE]), "加入火後立刻顯示水與火")
	_check(_evenly_spaced(_visible_motes(orbit)), "兩顆光點分居兩側")
	player.queue.fuse_last_two()
	_check(_matches(orbit, [Elements.Type.STEAM]), "融合後只有一顆蒸氣色光點")
	player.queue.add(Elements.Type.LIGHTNING)
	player.queue.add(Elements.Type.ICE)
	_check(_evenly_spaced(_visible_motes(orbit)), "三顆光點均分軌道")
	player.queue.add(Elements.Type.ICE)
	player.queue.add(Elements.Type.FIRE)
	_check(_matches(orbit, [Elements.Type.STEAM, Elements.Type.LIGHTNING, Elements.Type.ICE, Elements.Type.ICE]),
			"重複冰各有一顆，超過四格不再增加")
	var dots := _visible_motes(orbit)
	_check(_evenly_spaced(dots), "四顆光點均分軌道")
	var relative := player.to_local(dots[0].global_position)
	_check(is_equal_approx(Vector2(relative.x, relative.z).length(), orbit.RADIUS * 1.2)
		and absf(relative.y - orbit.HEIGHT * 1.2) <= (orbit.BOB_PX + 0.5) * orbit.PX * 1.2 + 0.0001,
		"小靈環繞放大後的角色，軌道半徑與高度同步（上下浮動不超過 2 像素）")
	var trails := orbit.get_children().filter(func(n: Node) -> bool:
		return n.name.begins_with("WispTrail") and (n as MeshInstance3D).visible)
	_check(trails.size() == dots.size() * 2, "每隻小靈後面拖兩格殘影，實際 %d" % trails.size())
	_check(dots.all(func(w: MeshInstance3D) -> bool:
		return w.mesh is QuadMesh and is_equal_approx((w.mesh as QuadMesh).size.x, 9.0 / 32.0)),
		"小靈是 9×9 像素、32 px／公尺的面片")
	var before := dots[0].position
	orbit.call("_process", 0.1)
	_check(not dots[0].position.is_equal_approx(before), "元素會沿軌道移動")
	var old_world_pos := dots[0].global_position
	player.position += Vector3(10.0, 1.0, 4.0)
	_check((dots[0].global_position - old_world_pos).is_equal_approx(Vector3(10.0, 1.0, 4.0)),
			"玩家換位置時光點同步跟隨")
	player.cast_queue(Vector3.RIGHT)
	_check(_matches(orbit, []) and not orbit.is_processing(), "施法後立刻隱藏所有光點並停止更新")
	player.queue.add(Elements.Type.FIRE)
	_check(orbit.is_processing(), "再次填入佇列即恢復環繞")
	player.queue.clear()
	_check(_matches(orbit, []) and not orbit.is_processing(), "手動清空也移除光點")
	player.queue.add(Elements.Type.ARCANE)
	_check(_matches(orbit, [Elements.Type.ARCANE]), "奧術顯示自己的小靈")
	var atlas := Image.load_from_file("res://assets/characters/element_wisps.png")
	_check(atlas.get_width() == 9 * Elements.Type.size() and atlas.get_height() == 9, "小靈圖集每個元素一格 9×9")
	var shapes := {}
	var opaque_only := true
	for e in Elements.Type.size():
		var key := ""
		for y in 9:
			for x in 9:
				var a := atlas.get_pixel(e * 9 + x, y).a
				opaque_only = opaque_only and (a == 0.0 or a == 1.0)
				key += "1" if a > 0.5 else "0"
		shapes[key] = true
	_check(shapes.size() == Elements.Type.size(), "19 種元素的剪影各不相同，不只靠顏色區分")
	_check(opaque_only, "小靈圖集的 alpha 只有 0 或 1")
	var arcane_x := Elements.Type.ARCANE * 9 + 4
	var top := atlas.get_pixel(arcane_x, 2)
	var bottom := atlas.get_pixel(arcane_x, 5)
	_check(top.b - top.r > bottom.b - bottom.r + 0.2 and bottom.r > bottom.b, "奧術小靈上紫下紅，兩端可辨識")
	var wisp_shader := FileAccess.get_file_as_string("res://shaders/element_wisp.gdshader")
	_check(wisp_shader.contains("unshaded") and not wisp_shader.contains("EMISSION") and not wisp_shader.contains("* 2."),
		"小靈不輸出 HDR 亮度，避免在角色身邊造成光害")
	_check(orbit.get_children().all(func(n: Node) -> bool: return not n is Light3D), "小靈不帶光源")
	player.queue.clear()
	player.queue.add(Elements.Type.LIGHTNING)
	_check(_matches(orbit, [Elements.Type.LIGHTNING]), "奧術換成雷時換回雷的小靈")
	player.free()
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
