extends SceneTree
## --headless --fixed-fps 60。先用真實碰撞校驗警戒與刺殺，再由 main 送鍵盤和觸控到森林遭遇。

const AdventureRoute := preload("res://tests/adventure_route_test.gd")
const Action := PhysicalCombat.Action
const State := EnemyAwareness.State
const Item := FieldKit.Item

var passed := 0
var failed := 0
var player: Player
var runtime: SpellRuntime
var world: GameWorld
var noises: Array[Vector3] = []


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func frames(n := 3) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var def := SceneDef.new()
	def.id = "stealth_fixture"
	def.world_size = 32
	def.play_half = Vector2(14, 14)
	def.grass_count = 0
	def.flower_count = 0
	def.backdrop["kind"] = "none"
	def.ambient = {}
	world = GameWorld.new(def)
	root.add_child(world)
	var lighting := TimeOfDay.new()
	root.add_child(lighting)
	lighting.apply_scene(def)
	player = Player.new()
	player.accept_keyboard = false
	player.set_physical_enabled(true)
	root.add_child(player)
	runtime = SpellRuntime.new()
	world.add_child(runtime)
	runtime.setup(player, lighting, player.knowledge)
	runtime.noise_emitted.connect(func(at: Vector3, _radius: float) -> void: noises.append(at))
	await frames()
	await _movement()
	await _openings()
	await _gadget_rules()
	await _belt_projectiles()
	world.free()
	lighting.free()
	player.free()
	await frames()
	await _input()
	print("Stealth runtime: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))


func _reset() -> void:
	for enemy in runtime.enemies:
		enemy.free()
	runtime.enemies.clear()
	runtime.alerts.tick(runtime._clock)
	player.position = Vector3.ZERO
	player.aim_dir = Vector3.BACK
	player.move_input = Vector2.ZERO
	player.combat_state.reset()
	player.cancel_physical()
	player.physical.cooldowns.fill(0.0)
	player.kit.refill()
	noises.clear()


func _spawn(at := Vector2(0, 1.3), rank := "normal", kind := "mire_slime") -> ElementalEnemy:
	runtime._spawn_enemy({"pos": at, "rank": rank, "kind": kind})
	return runtime.enemies.back()


func _movement() -> void:
	_reset()
	var enemy := _spawn(Vector2(0, 2.5))
	player.toggle_sneak()
	player.move_input = Vector2.DOWN
	await frames(28)
	player.move_input = Vector2.ZERO
	await frames()
	var distance := player.position.z
	check(noises.is_empty() and enemy.awareness.resting(), "潛行接近背後不驚動")
	check(player.physical.prompt_id() == enemy.get_instance_id(), "距離內亮起刺殺")
	player.toggle_sneak()
	check(not player.physical.sneaking and player.physical.prompt_id() == 0, "再次按下解除")
	_reset()
	enemy = _spawn(Vector2(0, 2.5))
	player.move_input = Vector2.DOWN
	await frames(18)
	check(player.position.z > distance and not noises.is_empty(), "奔跑速度較快且有腳步聲")
	check(enemy.awareness.state == State.SUSPICIOUS and not enemy.awareness.last_seen.is_finite(), "只聽聲音不直接鎖定")
	_reset()
	enemy = _spawn(Vector2(0, -3))
	player.toggle_sneak()
	await frames(70)
	check(enemy.awareness.state == State.CHASE and player.physical.prompt_id() == 0, "正面潛行仍被識破")
	player.request_physical(Action.ROLL)
	check(not player.physical.sneaking, "翻滾解除潛行")
	await frames(23)
	check(noises.size() == 1 and noises[0].z > 2.3, "翻滾只在落地發聲")
	_reset()
	player.toggle_sneak()
	player.request_physical(Action.ATTACK)
	check(not player.physical.sneaking, "攻擊解除潛行")


func _openings() -> void:
	# 先固定 AI，逐一隔離轉身、狀態改變與遮擋。角色與武器繼續跑實際物理幀。
	runtime.set_physics_process(false)
	for mode in ["normal", "elite", "armor", "armored_elite", "boss", "front", "side", "far", "petrified"]:
		_reset()
		var armored: bool = mode in ["armor", "armored_elite"]
		var rank: String = "elite" if "elite" in mode else ("boss" if mode == "boss" else "normal")
		var e := _spawn(Vector2(0, 1.3), rank, "stone_golem" if armored else "mire_slime")
		match mode:
			"front": e.awareness.facing = Vector2.UP
			"side": e.awareness.facing = Vector2.RIGHT
			"far": e.position.z = 1.8
			"petrified": e.combat_state.statuses["petrified"] = 2.0
		player.toggle_sneak()
		await frames()
		var id := player.physical.prompt_id()
		if mode in ["boss", "front", "side", "far", "petrified"]:
			check(id == 0, "不開放刺殺 %s" % mode)
			continue
		check(id == e.get_instance_id() and player.physical.ambush, "標記正確目標 %s" % mode)
		check(not player.request_physical(Action.ATTACK), "舊普攻不升格")
		check(player.request_physical(Action.ATTACK, id) and not player.physical.sneaking, "確認後離開潛行")
		check(not player.request_physical(Action.ATTACK, id), "不可在同一幀重複結算")
		await frames(15)
		if armored:
			check(is_equal_approx(e.combat_state.health, 65.2) and is_equal_approx(e.combat_state.shield_hp, 20.8), "兩倍重擊經石甲減傷且不疊乘 %s" % mode)
		elif mode == "normal":
			check(runtime.enemies.is_empty(), "滿血普通怪一擊擊倒")
		else:
			check(e.combat_state.health == 12 and e.awareness.state == State.SUSPICIOUS, "精英受 34 點傷害並調查")
	for reason in ["turn", "alert", "search", "chase", "wall", "range", "defeated"]:
		_reset()
		var target := _spawn()
		player.toggle_sneak()
		await frames()
		var id := player.physical.prompt_id()
		check(player.request_physical(Action.ATTACK, id), "確認刺殺 %s" % reason)
		var other := _spawn(Vector2(0.6, 1))
		var wall: StaticBody3D
		match reason:
			"turn": target.awareness.facing = Vector2.UP
			"alert": target.investigate(Vector2.RIGHT, runtime._clock)
			"search": target.awareness.state = State.SEARCH
			"chase": target.awareness.state = State.CHASE
			"wall": wall = Build.collider(world, Vector3(3, 2, 0.1), Vector3(0, 1, 0.64))
			"range": target.position.z = 1.72
			"defeated": target.take_spell([Elements.Type.EARTH], 100)
		await frames(16)
		check(other.combat_state.health == 46 and player.physical.target_id == 0, "失效不換人 %s" % reason)
		if reason != "defeated":
			check(target.combat_state.health == 46, "命中再次確認 %s" % reason)
		if wall != null:
			wall.free()
	_reset()
	var obstacle := Build.collider(world, Vector3(3, 2, 0.1), Vector3(0, 1, 0.64))
	_spawn()
	player.toggle_sneak()
	await frames()
	check(player.physical.prompt_id() == 0, "隔牆無刺殺提示")
	obstacle.free()
	runtime.set_physics_process(true)


func _gadget_rules() -> void:
	_reset()
	var near := _spawn(Vector2(0, 7))
	var far := _spawn(Vector2(4.2, 5))
	player.toggle_sneak()
	player.begin_item(Item.MOUSE, "test")
	await frames()
	check(player.kit.landing.is_equal_approx(Vector3(0, 0.04, 5)), "預覽發條鼠落點")
	player.kit.release("test")
	await frames(10)
	check(noises.is_empty() and player.kit.stock.slice(0, 2) == [2, 2] and player.physical.sneaking, "投出扣一次，飛行途中無聲")
	await frames(18)
	check(noises.size() == 1 and near.awareness.clue == Vector2(0, 5), "只調查一次實際落點")
	check(near.awareness.state == State.SUSPICIOUS and far.awareness.resting(), "只驚動 4 m 內的怪物")
	await frames(20)
	check(near.position.z < 7 and not near.awareness.last_seen.is_finite(), "怪物走向誘餌，沒有得到玩家位置")
	_reset()
	var wall := Build.collider(world, Vector3(4, 2, 0.1), Vector3(0, 1, 2))
	near = _spawn(Vector2(0, 2.7))
	player.begin_item(Item.MOUSE, "test")
	await frames()
	check(player.kit.landing.z > 1.4 and player.kit.landing.z < 1.8, "牆前截短落點")
	player.kit.release("test")
	await frames(26)
	check(near.awareness.resting(), "聲音不穿牆")
	wall.free()
	_reset()
	var eye := _spawn(Vector2(0, -4), "normal", "frost_sentinel")
	await frames(106)
	var at := eye.awareness.last_seen
	var before := player.knowledge.export_data()
	check(eye._charging > 0, "煙幕前魔眼已鎖定")
	player.begin_item(Item.SMOKE, "test")
	player.kit.release("test")
	await frames(16)
	check(player.combat_state.is_concealed and not player.combat_state.is_wet_conductive(), "煙幕遮蔽且不潮濕")
	check(eye._charging == 0 and eye.awareness.state == State.SEARCH and eye.awareness.alert > 0, "失去視線會搜索，警戒不歸零")
	player.position.x = 6.0
	await frames(66)
	check(eye.awareness.last_seen == at and not eye.combat_state.is_wet_conductive(), "乾煙保留舊目擊點，範圍內的敵人不潮濕")
	check(player.knowledge.export_data() == before and noises.is_empty(), "無法術熟練、無誘餌聲源")
	await frames(211)
	check(runtime.zones.is_empty() and not runtime.is_in_mist(Vector3.ZERO), "乾煙到期消散")
	_reset()
	player.position.z = 13
	player.begin_item(Item.MOUSE, "test")
	player.kit.release("test")
	await frames()
	check(player.kit.stock.slice(0, 2) == [3, 2] and player.kit.selected == FieldKit.NONE, "場外無效投放不扣量")


func _belt_projectiles() -> void:
	_reset()
	var kit := player.kit
	check(not player.begin_item(Item.STAR, "locked"), "未買斷不能投放")
	for i in 10:
		kit.earn()
	for item in range(Item.STAR, Item.CONFUSE + 1):
		check(kit.buy(item) and kit.stock[item] == FieldKit.CAPACITY[item], "買斷即補滿 %s" % FieldKit.NAMES[item])
	check(kit.cycle_needle() and kit.needle == Item.POISON, "切換回第一種飛鏢")
	var near := _spawn(Vector2(0, 2))
	var far := _spawn(Vector2(0, 4))
	runtime.set_physics_process(false)
	var before := near.combat_state.health
	await frames()
	player.begin_item(Item.STAR, "star")
	kit.release("star")
	await frames(12)
	check(near.combat_state.health == before - FieldGadgets.STAR_DAMAGE and far.combat_state.health == before,
		"手裡劍只打中直線上的第一隻怪")
	check(kit.stock[Item.STAR] == 7 and near.combat_state.has_status("halted"), "命中後止步")
	var at := near.position
	near._step_move(Vector3.RIGHT, 1, 0.1)
	check(near.position == at, "止步期間無法移動")
	near.combat_state.tick(0.301)
	check(not near.combat_state.has_status("halted"), "0.3 秒後結束")
	near.combat_state.statuses.clear()
	for status: String in ["poisoned", "sleep", "confused"]:
		var type := kit.needle
		check(player.begin_item(type, "dart") and not kit.cycle_needle(), "投放中不偷換鏢種")
		kit.release("dart")
		await frames(14)
		check(near.combat_state.has_status(status) and kit.stock[type] == FieldKit.CAPACITY[type] - 1, "飛鏢狀態與獨立數量 " + status)
		if status == "poisoned":
			var old_hp := near.combat_state.health
			near.combat_state.tick(0.5)
			check(near.combat_state.health < old_hp, "毒鏢持續扣血")
		if status == "sleep":
			check(near.combat_state.is_immobilized(), "睡眠停止行動")
			near.take_physical(1.0, Vector3.BACK)
			check(not near.combat_state.is_immobilized(), "受傷解除睡眠")
		if status == "confused":
			var facing := near.awareness.facing
			near.step_ai(0.1, player, 0.1, Vector2.ZERO, false)
			check(near.awareness.facing != facing, "混亂時改變方向")
		near.combat_state.statuses.clear()
		kit.cycle_needle()
	var wall := Build.collider(world, Vector3(3, 2, 0.1), Vector3(0, 1, 1.0))
	await frames()
	player.begin_item(Item.STAR, "wall")
	kit.release("wall")
	before = near.combat_state.health
	await frames(28)
	check(near.combat_state.health == before and kit.stock[Item.STAR] == 6, "手裡劍遇牆消失")
	wall.free()
	var coins := kit.gold
	near.take_physical(999.0, Vector3.BACK)
	check(kit.gold == coins + FieldKit.REWARD, "擊倒取得金幣")
	# 三種鏢同用一格，耗盡一種不能動到其他種類。
	for item in kit.owned:
		if item >= Item.POISON:
			kit.needle = item
		var remaining := kit.stock[item]
		for n in remaining:
			check(kit.begin(item, "test"), "仍可用 %s" % FieldKit.NAMES[item])
			kit.landing = Vector3.ZERO
			kit.release("test")
			check(kit.consume() and kit.stock[item] == remaining - n - 1, "每次只扣一個")
		check(not kit.begin(item, "empty"), "耗盡不能再用 " + FieldKit.NAMES[item])
	kit.refill()
	check(kit.stock == [3, 2, 8, 5, 2, 3], "回村依各道具上限補滿")
	runtime.set_physics_process(true)


func _key(code: Key, down := true, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.echo = echo
	root.push_input(event)


func _touch(pos: Vector2, down: bool, cancel := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = pos
	event.pressed = down
	event.canceled = cancel
	root.push_input(event, true)


func _drag(pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 3
	event.position = pos
	root.push_input(event, true)


func _input() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames()
	player = main.player
	player.accept_keyboard = false
	player.set_physical_enabled(false)
	_key(KEY_C)
	_key(KEY_Q)
	_key(KEY_F)
	check(not player.physical.sneaking and player.kit.selected == FieldKit.NONE, "法師不能啟用潛行與腰帶")
	player.set_physical_enabled(true)
	main.switch_scene("forest")
	main._place_player(Vector2(25.9, -3.1))
	await frames()
	runtime = main.spell_runtime
	var btn := {}
	for w: Dictionary in main.hud._widgets:
		if w.kind == "item":
			btn[w.item] = w.c
		elif w.kind == "sneak" or (w.kind == "physical" and w.action == Action.ATTACK):
			btn[w.kind] = w.c
	check(btn.size() == 6 and btn.has(Item.STAR) and btn.has(Item.POISON), "潛行、四格戰術腰帶與普攻入口存在")
	_touch(btn.physical, true)
	_key(KEY_C)
	_key(KEY_C, true, true)
	await frames()
	_touch(btn.physical, false)
	check(player.physical.sneaking and player.physical.ambush and player.physical.action == PhysicalCombat.IDLE, "森林東口舊輸入不升格，重複鍵不切換")
	_touch(btn.physical, true)
	_touch(btn.physical, false)
	await frames(38)
	check(runtime.enemies.size() == 2 and runtime.enemies[0].awareness.resting(), "刺殺普通怪後同伴不憑空鎖定")
	check(main.hud._coins == FieldKit.REWARD and main.hud._coin_time > 0, "實際刺殺後以金幣圖示與數字提示獎勵")
	_touch(btn.sneak, true)
	_touch(btn.sneak, false)
	check(player.physical.sneaking, "觸控切換潛行")
	var mouse: Vector2 = btn[Item.MOUSE]
	var smoke: Vector2 = btn[Item.SMOKE]
	_touch(mouse, true)
	_drag(mouse + Vector2.LEFT * 120)
	await frames()
	check(player.kit.landing.x < player.position.x - 2, "拖曳可改發條鼠方向")
	_drag(mouse)
	_touch(mouse, false)
	_touch(smoke, true)
	_touch(smoke, false, true)
	_key(KEY_Q)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_key(KEY_Q, false)
	await frames()
	check(player.kit.selected == FieldKit.NONE and player.kit.stock.slice(0, 2) == [3, 2], "拖回、取消及失焦不扣道具")
	_touch(smoke, true)
	_drag(smoke + Vector2.LEFT * 118)
	_touch(smoke + Vector2.LEFT * 118, false)
	await frames(27)
	check(player.kit.stock.slice(0, 2) == [3, 1] and not player.combat_state.is_concealed and runtime.zones.size() == 1, "可把煙幕投到遠處")
	_key(KEY_F)
	_key(KEY_F, false)
	await frames(14)
	check(player.combat_state.is_concealed and player.kit.stock.slice(0, 2) == [3, 0], "F 在腳下放煙幕")
	_key(KEY_F)
	_key(KEY_F, false)
	await frames()
	check(player.kit.stock.slice(0, 2) == [3, 0] and runtime.zones.size() == 2, "第三次煙幕不可用")
	player.aim_dir = Vector3.LEFT
	_key(KEY_Q)
	_key(KEY_Q, false)
	await frames(28)
	_touch(mouse, true)
	_touch(mouse, false)
	await frames(30)
	check(player.kit.stock.slice(0, 2) == [1, 0], "兩個發條鼠用完後仍可再投一個")
	_touch(mouse, true)
	_touch(mouse, false)
	await frames(30)
	check(player.kit.stock.slice(0, 2) == [0, 0] and not player.begin_item(Item.MOUSE, "empty"), "發條鼠三次與煙幕瓶兩次")
	main.set_season("winter")
	player.set_physical_enabled(false)
	player.set_physical_enabled(true)
	check(player.kit.stock.slice(0, 2) == [0, 0], "換季與切換職業不補充")
	main.switch_scene("snow")
	await frames()
	check(player.kit.stock.slice(0, 2) == [0, 0] and main.spell_runtime.zones.is_empty() and not player.physical.sneaking, "跨區保留用量、清理乾煙及潛行")
	main.switch_scene("forest")
	main._place_player(main.world.def.interactions["to_village"])
	await frames()
	_key(KEY_E)
	_key(KEY_E, false)
	await AdventureRoute.wait_for_transition(main)
	await frames()
	check(main.world.def.id == "village" and player.kit.stock.slice(0, 2) == [3, 2], "森林傳送門按 E 回村才補滿")
	_touch(mouse, true)
	main.switch_scene("forest")
	_touch(mouse, false)
	await frames()
	check(player.kit.stock.slice(0, 2) == [3, 2] and player.kit.selected == FieldKit.NONE, "不接收過圖前的舊放開")
	# 同一處遭遇另走水窪南側，發條鼠引走軟泥，潛行繞行至岩衛視野外。
	main._place_player(Vector2(22, 2.1))
	player.aim_dir = Vector3.FORWARD
	runtime = main.spell_runtime
	_key(KEY_C)
	_key(KEY_Q)
	_key(KEY_Q, false)
	await frames(44)
	check(runtime.enemies[0].awareness.state == State.SUSPICIOUS and runtime.enemies[1].awareness.state == State.SUSPICIOUS, "東口兩隻軟泥調查誘餌")
	player.move_input = Vector2.RIGHT.rotated(player.camera_yaw)
	await frames(130)
	player.move_input = Vector2.ZERO
	check(player.position.x > 26.5 and runtime.enemies[0].position.x < 23 and not runtime.enemies[1].awareness.last_seen.is_finite(), "引開後繞過巡邏怪")
	check(runtime.enemies[2].awareness.resting() and player.combat_state.health == 100, "岩衛不跨群跟隨")
	main.switch_scene("lava_mine")
	main._place_player(Vector2(1.2, 2))
	player.aim_dir = Vector3.RIGHT
	_key(KEY_Q)
	_key(KEY_Q, false)
	await frames()
	check(player.kit.stock[Item.MOUSE] == 2, "熔岩谷底不接受投放也不扣量")
	main.free()
