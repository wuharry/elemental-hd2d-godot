extends SceneTree
## 重複元素遞減、施法收招、倒地退回入口、賞金只付一次、血條讓位。
## godot --headless --fixed-fps 60 --path . --script res://tests/stakes_test.gd

const E := Elements.Type
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func frames(count := 3) -> void:
	for i in count:
		await physics_frame


func power(elements: Array[int]) -> float:
	return SpellRules.resolve(elements).damage


func _rules() -> void:
	for row: Array in [[1, 12.0], [2, 24.0], [3, 32.4], [4, 38.4]]:
		var same: Array[int] = []
		same.resize(row[0])
		same.fill(E.FIRE)
		check(is_equal_approx(power(same), row[1]), "%d 顆火 = %.1f" % row)
	check(is_equal_approx(power([E.WATER, E.FIRE, E.LIGHTNING, E.ICE]), 48.0), "四種各一顆不遞減")
	check(is_equal_approx(power([E.FIRE, E.ICE, E.FIRE, E.FIRE]), power([E.FIRE, E.FIRE, E.FIRE, E.ICE])), "順序不影響威力")
	check(is_equal_approx(power([E.STEAM, E.WATER, E.WATER]), 36.0), "融合元素不與材料合併計數")
	# 潮濕軟泥 46 血：冰凍接碎冰兩顆能擊倒，兩顆雷不行。
	var chain := CombatState.new()
	chain.max_health = 46.0
	chain.health = 46.0
	chain.statuses["wet"] = 999.0
	var storm := CombatState.new()
	storm.health = 46.0
	storm.statuses["wet"] = 999.0
	chain.apply([E.ICE], power([E.ICE]))
	chain.apply([E.EARTH], power([E.EARTH]))
	storm.apply([E.LIGHTNING, E.LIGHTNING], power([E.LIGHTNING, E.LIGHTNING]))
	check(chain.health <= 0.0 and storm.health > 0.0, "兩顆元素的連鎖勝過兩顆同元素")


func _defeat(main: Node) -> void:
	var player: Player = main.player
	main.switch_scene("lava_mine")
	main._place_player(Vector2(-22, -9))
	await frames(3)
	var runtime: SpellRuntime = main.spell_runtime
	var entry := player.position
	var posts := runtime.enemies.size()
	check(posts == 3 and runtime.alerts.reserves.size() == 1, "礦坑三隻駐守、一隻後備")
	runtime._spawn_enemy(runtime.alerts.reserves.pop_back())
	runtime.enemies[0].take_physical(999.0, Vector3.BACK)
	player.position = Vector3(-12, 0, 8.5)
	runtime._zone({"spell": SpellRules.resolve([E.LAVA] as Array[int]), "credited": true}, Vector3(-10, 0, 8.5), E.LAVA)
	var gold: int = player.kit.gold
	player.combat_state.health = 0.0
	await frames(60)
	check(player.combat_state.health == 0.0 and player.position.distance_to(entry) > 5.0, "倒地期間留在原地")
	await frames(70)
	check(player.combat_state.health == player.combat_state.max_health, "生命回滿")
	check(player.position.distance_to(entry) < 0.2, "退回本區入口")
	check(main.rig.global_position.distance_to(player.position + main.rig.look_offset) < 2.0, "鏡頭直接切到入口")
	check(runtime.enemies.size() == posts and runtime.alerts.reserves.size() == 1, "駐守與後備都重置")
	check(runtime.zones.is_empty() and player.kit.gold == gold, "清掉殘留法術，不扣金幣")
	for enemy in runtime.enemies:
		check(enemy.combat_state.health == enemy.combat_state.max_health and enemy.awareness.resting(), "敵人滿血且未警戒")


func _bounties(main: Node) -> void:
	var player: Player = main.player
	player.set_physical_enabled(true)
	main.switch_scene("village")
	main.switch_scene("snow")
	await frames()
	var start: int = player.kit.gold
	var count: int = main.spell_runtime.enemies.size()
	for enemy: ElementalEnemy in main.spell_runtime.enemies.duplicate():
		enemy.take_physical(9999.0, Vector3.BACK)
		if enemy.active():
			enemy.combat_state.health = 0.0
			enemy._die(false)
	check(player.kit.gold == start + count * FieldKit.REWARD, "首次擊倒每隻都付賞金")
	main.switch_scene("frost_pass")
	main.switch_scene("snow")
	await frames()
	main.spell_runtime.enemies[0]._die(false)
	check(player.kit.gold == start + count * FieldKit.REWARD, "換區重生的同一隻不再付")
	main.switch_scene("village")
	main.switch_scene("snow")
	await frames()
	main.spell_runtime.enemies[0]._die(false)
	check(player.kit.gold == start + (count + 1) * FieldKit.REWARD, "回村後重新計算")
	player.set_physical_enabled(false)


func _plates(main: Node) -> void:
	var player: Player = main.player
	main.switch_scene("forest")
	main._place_player(Vector2(27.0, -3.1))
	main.spell_runtime.set_physics_process(false)
	await frames(8)
	var hud: Node = main.hud
	var vis: Rect2 = root.get_visible_rect()
	var plates: Array[Dictionary] = hud._enemy_plates(vis)
	check(plates.size() >= 3, "森林東口三隻怪都在畫面內，實際 %d" % plates.size())
	check(plates.filter(func(p: Dictionary) -> bool: return p.focus).size() == 1 and plates.back().focus, "只有一個鎖定目標，畫在最上層")
	var nearest: ElementalEnemy = plates.back().enemy
	for plate in plates:
		check(plate.focus == plate.tag.has_area(), "只有鎖定目標顯示狀態牌")
		check(player.position.distance_to(nearest.position) <= player.position.distance_to(plate.enemy.position) + 0.81, "未瞄準時鎖定最近的怪")
	# 把三隻怪疊在同一點，血條仍須分開。
	for enemy: ElementalEnemy in main.spell_runtime.enemies:
		enemy.position = Vector3(28.5, 0, -3)
	plates = hud._enemy_plates(vis)
	var clear := true
	for i in plates.size():
		for j in i:
			clear = clear and not plates[i].bar.intersects(plates[j].bar) and not plates[i].tag.intersects(plates[j].bar)
	check(clear, "完全重疊的怪，血條與狀態牌互不覆蓋")
	var far: ElementalEnemy = main.spell_runtime.enemies[2]
	far.position = Vector3(27.0, 0, 1.5)
	player.aim_input = Vector2(0, 1)
	player.aim_dir = Vector3.BACK
	player.set_physics_process(false)
	plates = hud._enemy_plates(vis)
	check(plates.back().enemy == far, "瞄準時改鎖定瞄準方向上的怪")


func _run() -> void:
	_rules()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.player.accept_keyboard = false
	await frames(6)
	await _defeat(main)
	await _bounties(main)
	await _plates(main)
	print("Stakes: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))
