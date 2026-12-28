extends SceneTree
## 用實際互動資料量路程，再從機關前沿路走，鍵盤與觸控各走一趟。

const AdventureRoute := preload("res://tests/adventure_route_test.gd")

var passed := 0
var failed := 0
var main: Node
var player: Player


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", message)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


const SHORTCUT_KEYS := [
	WorldRoutes.SLUICE,
	WorldRoutes.LIFT,
	WorldRoutes.GORGE_WINCH,
	WorldRoutes.CRYPT_GRATE,
	WorldRoutes.ABYSS_LIFT,
]


func _graph(mask: int) -> void:
	var flags := WorldRoutes.new()
	var open_bits := 0
	for b in SHORTCUT_KEYS.size():
		if mask & (1 << b):
			var k: String = SHORTCUT_KEYS[b]
			flags.unlock(k, WorldRoutes.LINKS[k][0])
			open_bits += 1
	var graph := {}
	var edges := 0
	for id: String in Scenes.LIST:
		var def := Scenes.make(id, "summer", flags)
		var links := []
		for action: String in def.interactions:
			if action.begins_with("go_"):
				links.append(action.trim_prefix("go_"))
			if action in ["to_village", "to_altar"]:
				links.append("forest" if action == "to_altar" else "village")
		graph[id] = links
		edges += links.size()
	_check(edges == 70 + open_bits * 2, "路網 %d 連接數 (%d)" % [mask, edges])
	var queue := ["plaza"]
	var distance := {"plaza": 0}
	while not queue.is_empty():
		var id: String = queue.pop_front()
		for next: String in graph[id]:
			_check(graph[next].has(id), "%s 可以回到 %s" % [next, id])
			if not distance.has(next):
				distance[next] = distance[id] + 1
				queue.append(next)
	_check(distance.size() == Scenes.LIST.size(), "路網 %d 全部 %d 區可達（含主殿與雙職業據點）" % [mask, Scenes.LIST.size()])
	if mask < 4:
		_check(distance.get("dungeon") == [6, 3, 1, 1][mask], "路網 %d 廣場至地下城最少過圖次數" % mask)
	# 終局升降梯（ABYSS_LIFT）打通後，星環主殿與灰燼熔爐形成 1 步直達垂直大回環。
	var nexus_q := ["astral_nexus"]
	var nexus_dist := {"astral_nexus": 0}
	while not nexus_q.is_empty():
		var nid: String = nexus_q.pop_front()
		for nxt: String in graph[nid]:
			if not nexus_dist.has(nxt):
				nexus_dist[nxt] = nexus_dist[nid] + 1
				nexus_q.append(nxt)
	if mask & 16:
		_check(nexus_dist.get("ash_foundry") == 1, "星環升降機開通後主殿一步直達灰燼熔爐")
	elif mask == 0:
		_check(nexus_dist.get("ash_foundry") == 7, "未開通捷徑時主殿至灰燼熔爐需完整徒步 7 站")


func _profile() -> void:
	var path := "user://route_test_%s.json" % Time.get_ticks_usec()
	var other := Player.new()
	root.add_child(other)
	var expected_saved := player.routes.export_data()
	_check(expected_saved.has("lift") and expected_saved.has("sluice") and expected_saved.has("abyss_lift")
		and expected_saved.has("arch_belfry"), "捷徑與拱心石碑皆已記錄於進度")
	_check(MageProfile.save(player, path) == OK and MageProfile.restore(other, path)
		and other.routes.export_data() == expected_saved, "多條獨立捷徑與拱心石碑一起存讀")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.outfit.hair = "braids"
	for version in [1, 2, 3]:
		data.version = version
		data.routes = {"lift": true, "sluice": "false", "rail": true}
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(data))
		file.close()
		_check(MageProfile.restore(other, path) and other.routes.export_data() == ({"lift": true} if version == 3 else {}),
			"v%d 重讀清除舊進度，不接受字串、未知路線或舊版夾帶的旗標" % version)
		if version >= 2:
			_check(other.outfit.hair == "braids", "v%d 已有的造型仍然保留" % version)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	other.free()


func _use(touch: bool) -> void:
	for down: bool in [true, false]:
		if touch:
			var e := InputEventScreenTouch.new()
			e.position = root.get_visible_rect().size - Vector2(165, 81)
			e.index = 2
			e.pressed = down
			root.push_input(e, true)
		else:
			var e := InputEventKey.new()
			e.physical_keycode = KEY_E
			e.keycode = KEY_E
			e.pressed = down
			root.push_input(e)


func _walk(point: Vector2) -> void:
	for i in 190:
		var p := Vector2(player.position.x, player.position.z)
		if p.distance_to(point) < 0.68:
			break
		player.move_input = p.direction_to(point).rotated(player.camera_yaw)
		await physics_frame
	player.move_input = Vector2.ZERO
	await _frames(4)
	_check(Vector2(player.position.x, player.position.z).distance_to(point) < 0.79, "走到 %s 的門前 %s，實際 %s" % [main.world.def.id, point, player.position])


func _locked(key: String, deep: String, near: String) -> void:
	main.switch_scene(near)
	await _frames(3)
	var def: SceneDef = main.world.def
	main._place_player(def.threshold + Vector2(0, 0.94))
	await _frames(3)
	_check(main._nearest_interaction() == "" and not def.interactions.has("go_" + deep)
		and not player.routes.unlock(key, near), near + " 無法從外側開門")
	_check(main.world.shortcut.bars.visible and main.world.shortcut.lock_body.collision_layer != 0
		and player.test_move(player.transform, Vector3.FORWARD * 0.8), near + " 柵門與碰撞一致")
	_use(false)
	_use(true)
	main._travel_to_scene(deep)
	_check(main.world.def.id == near and not player.routes.is_open(key), near + " 不得逆向穿越")


func _cross(target: String, touch: bool) -> void:
	var origin: String = main.world.def.id
	var action := "go_" + target
	_check(main._nearby_action == action and main.hud._via_shortcut, origin + " 亮起過圖提示 " + action)
	if main._nearby_action != action:
		return
	_use(touch)
	_check(main._gate_charging and paused and not main.hud.visible, origin + " 進入過場並凍結戰鬥")
	var deadline := Time.get_ticks_msec() + AdventureRoute.TRANSITION_TIMEOUT_MS
	var altitude := {}
	var on_platform := true
	var outlined := false
	var body := player.sprite.material_override
	while main._gate_charging and Time.get_ticks_msec() < deadline:
		var id: String = main.world.def.id
		if not altitude.has(id):
			main.interact()
			_use(not touch)
		if absf(player.position.y) > 0.25 and main.world.def.shortcut_id in WorldRoutes.HOISTS:
			on_platform = on_platform and is_equal_approx(player.position.y, main.world.shortcut.cage.position.y + 0.07)
		if absf(player.position.y) > 0.25:
			outlined = outlined or body.next_pass != null
		altitude[id] = maxf(altitude.get(id, 0.0), absf(player.position.y))
		await process_frame
	_check(altitude.get(origin, 0.0) > 0.7 and altitude.get(target, 0.0) > 0.7, "兩端都有升降或上下階梯的高度變化")
	if main.world.def.shortcut_id in WorldRoutes.HOISTS:
		_check(on_platform, "升降期間腳底始終跟著吊籠")
	_check(not outlined and body.next_pass != null, "沉進地板或門後時不描邊，抵達後恢復")
	_check(not main._gate_charging and not paused and main.hud.visible, "過場收尾恢復操作")
	if paused:
		paused = false
	await _frames(6)
	var def: SceneDef = main.world.def
	_check(def.id == target, "從 %s 到達 %s，快速連點不折返" % [origin, target])
	if def.id != target:
		return
	var p := Vector2(player.position.x, player.position.z)
	var back := "go_" + origin
	_check(def.interactions.has(back) and p.distance_to(def.interactions[back]) > main.INTERACTION_RADIUS
		and main._nearest_interaction().is_empty(), target + " 離開所有互動圈")
	var free := 0
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		if not player.test_move(player.transform, dir * 0.35):
			free += 1
	_check(free >= 3 and not def.is_void(p) and absf(player.position.y) < 0.04, target + " 落點可通行 " + str(p))
	_check(main.world.shortcut.signal_lamp.visible and not main.world.shortcut.bars.visible
		and main.world.shortcut.lock_body.collision_layer == 0, target + " 開通後外觀與碰撞一致")
	if def.shortcut_id in [WorldRoutes.SLUICE, WorldRoutes.CRYPT_GRATE]:
		var expected_stream := 3.0 if target == "cavern_entry" else -3.0
		_check(is_equal_approx(main.world.shortcut.stream.position.x, expected_stream), target + " 再進場水幕仍在側槽")
	if def.supports_seasons:
		var pos := player.position
		main.set_season("winter" if main.current_season != "winter" else "spring")
		await _frames(4)
		_check(main.world.def.interactions.has(back) and not main.world.shortcut.bars.visible
			and player.position.distance_to(pos) < 0.05, target + " 換季仍開通且位置不變")
	if main.world.def.interactions.has(back):
		await _walk(main.world.def.interactions[back])


func _round_trip(key: String, deep: String, near: String, start: Vector2) -> void:
	await _locked(key, deep, near)
	main.switch_scene(deep)
	main._place_player(start)
	await _frames(4)
	var action := "unlock_" + key
	var def: SceneDef = main.world.def
	_check(def.interactions.has(action) and not def.interactions.has("go_" + near), deep + " 初次僅能開機關")
	if not def.interactions.has(action):
		return
	await _walk(def.interactions[action])
	var touch := key == "lift"
	_use(touch)
	_check(player.routes.is_open(key) and main.world.shortcut.opening, deep + " 解鎖並播放機關動畫")
	for i in 4:
		_use(not touch)
		await _frames(4)
	await _frames(31)
	_check(main.world.def.id == deep and not main.world.shortcut.opening and not main.world.shortcut.bars.visible
		and not def.interactions.has(action), deep + " 按完開關不自動過圖")
	_check(not player.routes.unlock(key, deep), deep + " 不能重複領取進度")
	if key == "sluice":
		_check(is_equal_approx(main.world.shortcut.stream.position.x, 3.0) and not player.routes.is_open("lift"), "寒崖水幕改走右槽，留出左側晶窟步道，不連動吊籠")
	await _cross(near, not touch)
	await _cross(deep, touch)


func _archstones() -> void:
	main.switch_scene("astral_nexus")
	await _frames(4)
	var nexus_def: SceneDef = main.world.def
	_check(nexus_def.interactions.has("inspect_arch_belfry") and not nexus_def.interactions.has("warp_arch_belfry"),
		"未共鳴的霜鐘拱心碑在主殿僅能檢視碑文、不可偷傳")
	await _walk(nexus_def.interactions["rest_hearth"])
	player.combat_state.health = 42.0
	_use(false)
	await _frames(2)
	_check(is_equal_approx(player.combat_state.health, player.combat_state.max_health), "主殿楔火休憩回滿生命")

	# 前往霜鐘斷崖點亮界碑，再雙向傳送往返主殿（純《惡魔靈魂》主殿中轉制）
	main.switch_scene("frost_belfry")
	main._place_player(Vector2(25.5, -5.8))
	await _frames(4)
	var belfry_def: SceneDef = main.world.def
	_check(belfry_def.interactions.has("attune_arch_belfry") and not belfry_def.interactions.has("warp_nexus"),
		"初次抵達戰區界碑顯示共鳴互動")
	await _walk(belfry_def.interactions["attune_arch_belfry"])
	player.combat_state.health = 55.0
	_use(false)
	await _frames(3)
	var glow_nodes := get_nodes_in_group("archstone_glow_arch_belfry")
	_check(player.routes.is_open("arch_belfry") and belfry_def.interactions.has("warp_nexus")
		and not glow_nodes.is_empty() and (glow_nodes[0] as Node3D).visible
		and is_equal_approx(player.combat_state.health, player.combat_state.max_health),
		"共鳴當下點亮界碑符文光並切換為歸返主殿")

	# 由戰區界碑傳回主殿
	_use(true)
	await AdventureRoute.wait_for_transition(main)
	await _frames(4)
	_check(main.world.def.id == "astral_nexus" and main._nearest_interaction() == ""
		and main.world.def.interactions.has("warp_arch_belfry"),
		"歸返主殿落在霜藍拱心碑前方安全距離，且主殿碑石已開放傳送")

	# 由主殿霜藍拱心碑傳回霜鐘斷崖
	await _walk(main.world.def.interactions["warp_arch_belfry"])
	_use(false)
	await AdventureRoute.wait_for_transition(main)
	await _frames(4)
	_check(main.world.def.id == "frost_belfry" and main._nearest_interaction() == "",
		"由主殿拱心碑傳送回霜鐘斷崖界碑前且不連環觸發")


func _run() -> void:
	for mask in 32:
		_graph(mask)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	player = main.player
	player.accept_keyboard = false
	await _frames(5)
	_check(not main._persist_profile, "自動測試不碰玩家檔")
	player.set_physical_enabled(false)
	await _round_trip("sluice", "cavern_entry", "falls", Vector2(8, -1.2))
	await _round_trip("gorge_winch", "frost_belfry", "wind_gorge", Vector2(-22.5, -5.2))
	await _round_trip("crypt_grate", "sunken_crypt", "root_hollow", Vector2(-21.5, -8.5))
	player.set_physical_enabled(true)
	await _round_trip("lift", "dungeon", "plaza", Vector2(6, 11.5))
	await _round_trip("abyss_lift", "ash_foundry", "astral_nexus", Vector2(21.5, -7.2))
	await _archstones()
	_profile()
	print("shortcuts: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
