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


## 每顆動態核心的 shader element_id 必須與佇列元素一致。
func _matches(orbit: Node3D, elements: Array) -> bool:
	var dots := _visible_motes(orbit)
	if dots.size() != elements.size() or orbit.visible_elements() != elements:
		return false
	for i in dots.size():
		if not is_equal_approx(float(dots[i].get_instance_shader_parameter("element_id")), float(elements[i])):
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
	var initial_children := orbit.get_child_count()
	_check(initial_children == ElementQueue.CAPACITY + 1,
		"ElementOrbit 為 4 顆動態核心加 1 個固定粒子池 MultiMesh，實際 %d 個子節點" % initial_children)
	_check(_matches(orbit, [Elements.Type.WATER]), "掛上角色時同步已有的元素")
	player.queue.add(Elements.Type.FIRE)
	_check(_matches(orbit, [Elements.Type.WATER, Elements.Type.FIRE]), "加入火後立刻顯示水與火")
	_check(_evenly_spaced(_visible_motes(orbit)), "兩顆動態元素分居兩側")
	player.queue.fuse_last_two()
	_check(_matches(orbit, [Elements.Type.STEAM]), "融合後只有一顆蒸汽動態核心")
	player.queue.add(Elements.Type.LIGHTNING)
	player.queue.add(Elements.Type.ICE)
	_check(_evenly_spaced(_visible_motes(orbit)), "三顆動態元素均分軌道")
	player.queue.add(Elements.Type.ICE)
	player.queue.add(Elements.Type.FIRE)
	_check(_matches(orbit, [Elements.Type.STEAM, Elements.Type.LIGHTNING, Elements.Type.ICE, Elements.Type.ICE]),
		"重複冰各有一顆，超過四格不再增加")
	var dots := _visible_motes(orbit)
	_check(_evenly_spaced(dots), "四顆動態元素均分軌道")
	var relative := player.to_local(dots[0].global_position)
	_check(is_equal_approx(Vector2(relative.x, relative.z).length(), orbit.RADIUS * 1.2)
		and absf(relative.y - orbit.HEIGHT * 1.2) <= (orbit.BOB_PX + 0.5) * orbit.PX * 1.2 + 0.0001,
		"動態元素環繞放大後的角色，軌道半徑與高度同步（上下浮動不超過 2 像素）")
	_check(dots.all(func(w: MeshInstance3D) -> bool:
		return w.mesh is QuadMesh and is_equal_approx((w.mesh as QuadMesh).size.x, float(orbit.CORE_PX) / 32.0)),
		"動態核心為 14×14 像素、32 px／公尺的看板面片")

	# 動態局部粒子池：持續生成、不超過容量、不新增節點
	var particles_node := orbit.get_node("OrbitParticles") as MultiMeshInstance3D
	_check(particles_node != null and particles_node.multimesh.mesh is QuadMesh,
		"局部粒子池使用單一 QuadMesh MultiMeshInstance3D")
	var before := dots[0].position
	for _i in 12:
		orbit.call("_process", 1.0 / 30.0)
	_check(not dots[0].position.is_equal_approx(before), "動態元素會沿軌道移動")
	_check(orbit.active_particle_count() > 0 and orbit.active_particle_count() <= orbit.MAX_PARTICLES
		and particles_node.multimesh.visible_instance_count == orbit.active_particle_count(),
		"環繞中持續飄出元素粒子且受容量約束，實際 %d 顆" % orbit.active_particle_count())
	var old_world_pos := dots[0].global_position
	player.position += Vector3(10.0, 1.0, 4.0)
	_check((dots[0].global_position - old_world_pos).is_equal_approx(Vector3(10.0, 1.0, 4.0)),
		"玩家換位置時動態元素同步跟隨")
	player.cast_queue(Vector3.RIGHT)
	_check(_matches(orbit, []) and not orbit.is_processing() and orbit.active_particle_count() == 0,
		"施法後立刻隱藏所有核心、清空粒子並停止更新")
	player.queue.add(Elements.Type.FIRE)
	_check(orbit.is_processing(), "再次填入佇列即恢復環繞")
	player.queue.clear()
	_check(_matches(orbit, []) and not orbit.is_processing() and orbit.active_particle_count() == 0,
		"手動清空也立即移除核心與粒子")

	# 遍歷 19 種元素確認都能正常切核、發粒子且不新增節點
	var all_19_emit := true
	for e in Elements.Type.size():
		player.queue.clear()
		player.queue.add(e)
		orbit.call("_process", 0.05)
		if not _matches(orbit, [e]) or orbit.active_particle_count() <= 0:
			all_19_emit = false
	_check(all_19_emit, "全部 19 種基礎與融合元素皆具動態核心並持續發射專屬粒子")
	_check(orbit.get_child_count() == initial_children, "切換 19 種元素與發射粒子不新增任何節點")

	var core_shader := FileAccess.get_file_as_string("res://shaders/element_orbit_core.gdshader")
	_check(core_shader.contains("unshaded") and not core_shader.contains("EMISSION")
		and not core_shader.contains("uniform sampler2D") and core_shader.contains("vec3(1.55)"),
		"動態核心 shader 為純程式化像素動畫（非靜態貼圖）、且亮度安全壓在 <= 1.55")
	_check(orbit.get_children().all(func(n: Node) -> bool: return not n is Light3D), "環繞元素不帶光源")

	player.free()
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
