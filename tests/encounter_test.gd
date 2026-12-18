extends SceneTree
## 真碰撞與兩個實際遭遇。godot --headless --fixed-fps 60 --path . --script res://tests/encounter_test.gd
## 加 -- --dev 同時驗證開發用感知圖層。

const State := EnemyAwareness.State
const E := Elements.Type
var passed := 0
var failed := 0
var world: GameWorld
var player: Player
var runtime: SpellRuntime


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _reset() -> void:
	for enemy in runtime.enemies:
		enemy.free()
	runtime.enemies.clear()
	runtime.alerts.tick(runtime._clock)
	player.position = Vector3(0, 0, -10)


func _spawn(kind: String, pos: Vector2, extras := {}) -> ElementalEnemy:
	var spec := {"kind": kind, "pos": pos}
	spec.merge(extras)
	runtime._spawn_enemy(spec)
	return runtime.enemies.back()


func _run() -> void:
	var def := SceneDef.new()
	def.id = "perception_fixture"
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
	root.add_child(player)
	player.set_physics_process(false)
	runtime = SpellRuntime.new()
	world.add_child(runtime)
	runtime.setup(player, lighting, player.knowledge)
	await _step(3)
	await _levels_and_patrol()
	await _vision()
	await _hearing()
	await _groups()
	await _fog()
	world.free()
	lighting.free()
	player.free()
	await _maps()
	print("Encounters: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))


func _levels_and_patrol() -> void:
	player.position = Vector3(0, 0, 6)
	var low := _spawn("mire_slime", Vector2(-1, 0), {"level": 5})
	var high := _spawn("mire_slime", Vector2(1, 0), {"level": 6})
	var golem := _spawn("stone_golem", Vector2.ZERO, {"level": 1})
	await _step(15)
	_check(low.awareness.resting() and high.awareness.state == State.SUSPICIOUS
		and golem.awareness.state == State.SUSPICIOUS, "六公尺外僅 Lv6 軟泥與 Lv1 岩衛發現玩家")
	_reset()
	var wall := Build.collider(world, Vector3(1.2, 2, 0.3), Vector3(0, 1, 1.4))
	var walker := _spawn("mire_slime", Vector2.ZERO, {"social": "pack", "group_id": "route",
		"patrol": [Vector2(0, 3), Vector2.ZERO]})
	var lateral := 0.0
	for frame in 300:
		await physics_frame
		lateral = maxf(lateral, absf(walker.position.x))
		if walker.awareness.waypoint == 1:
			break
	_check(walker.awareness.waypoint == 1 and lateral > 0.95, "巡邏遇到障礙會從側邊繞到目標")
	wall.free()
	_reset()


func _vision() -> void:
	var slime := _spawn("mire_slime", Vector2.ZERO)
	player.position = Vector3(0, 0, -1)
	await _step(120)
	_check(slime.awareness.state == State.IDLE and player.combat_state.health == 100, "一公尺背後步行不被偵測")
	var wall := Build.collider(world, Vector3(3, 2, 0.12), Vector3(0, 1, 0.55))
	player.position.z = 1.1
	await _step(90)
	runtime.emit_noise(player.position, "decoy")
	_check(slime.awareness.alert == 0 and not slime.awareness.clue.is_finite(), "實牆阻止索敵、近戰和誘餌")
	wall.free()
	await _step(16)
	_check(slime.awareness.state == State.SUSPICIOUS and slime.notice_time > 0, "短暫正面露頭提示起疑")
	await _step(52)
	_check(player.combat_state.health < 100 and slime.awareness.state == State.CHASE, "正面確認後近戰出手")
	wall = Build.collider(world, Vector3(3, 2, 0.12), Vector3(0, 1, 0.55))
	var before := player.combat_state.health
	await _step(115)
	_check(slime.awareness.state == State.SEARCH and player.combat_state.health == before, "追擊後隔牆不再近戰")
	wall.free()
	_reset()
	var eye := _spawn("ember_sentinel", Vector2.ZERO)
	player.position = Vector3(0, 0, 4)
	await _step(108)
	_check(eye._charging > 0, "視線從自己體內出發仍能對空地目標蓄能")
	wall = Build.collider(world, Vector3(4, 2, 0.2), Vector3(0, 1, 2))
	await _step(6)
	_check(eye._charging == 0 and eye.awareness.state == State.SEARCH, "臨時遮蔽物取消蓄能")
	wall.free()
	await _step(90)
	_check(player.combat_state.health < before, "重新看見後發射且實際命中")
	_reset()


func _hearing() -> void:
	for kind: String in ["run", "land", "decoy", "blast"]:
		var radius: float = {"run": 2.0, "land": 2.0, "decoy": 4.0, "blast": 6.0}[kind]
		var near := _spawn("stone_golem", Vector2(0, radius), {"level": 20})
		var far := _spawn("mire_slime", Vector2(radius + 0.1, 0))
		await _step(2)
		runtime.emit_noise(Vector3.ZERO, kind)
		_check(near.awareness.clue == Vector2.ZERO and near.awareness.state == State.SUSPICIOUS
			and far.awareness.resting(), "%s 只在聽覺半徑內調查聲源" % kind)
		_reset()
	var calls: Array[float] = []
	var heard := func(_at: Vector3, radius: float) -> void: calls.append(radius)
	runtime.noise_emitted.connect(heard)
	runtime.cast_spell(SpellRules.resolve([E.WATER, E.FIRE]), player.position + Vector3.UP, Vector3.RIGHT)
	await _step(120)
	_check(runtime.projectiles.is_empty(), "連發彈飛完，不帶到下一個遭遇")
	_check(calls == [6.0], "同一個連發法術只報一次聲響")
	runtime.noise_emitted.disconnect(heard)
	var victim := _spawn("mire_slime", Vector2.ZERO)
	victim.take_spell([E.LIFE], 5.0)
	_check(victim.awareness.resting(), "治療不拉警報")
	victim.take_spell([E.ARCANE], 1.0, Vector3.BACK)
	_check(victim.awareness.clue == Vector2.UP and not victim.awareness.last_seen.is_finite(), "挨打只知道入射方向，不偷看玩家")
	_reset()


func _groups() -> void:
	var pack := {"social": "pack", "group_id": "west", "report_range": 3.0}
	var source := _spawn("mire_slime", Vector2.ZERO, pack)
	var second := _spawn("mire_slime", Vector2(2, 0), pack)
	var distant := _spawn("mire_slime", Vector2(4, 0), pack)
	var alien := _spawn("stone_golem", Vector2(-2, 0), pack)
	var east := _spawn("mire_slime", Vector2(0, 2), {"social": "pack", "group_id": "east"})
	await _step(2)
	source.investigate(Vector2.UP, runtime._clock)
	_check(second.awareness.last_report > 0 and second.awareness.clue == Vector2.UP, "同類同群接收位置")
	_check(distant.awareness.resting() and alien.awareness.resting() and east.awareness.resting(), "不跨種、不跨群、不接力")
	_reset()
	var sentry := _spawn("ember_sentinel", Vector2.ZERO, {"social": "squad", "group_id": "a", "role": "sentry"})
	var guard := _spawn("stone_golem", Vector2(-2, 0), {"social": "squad", "group_id": "a", "role": "guard"})
	runtime.alerts.reserves.append({"kind": "stone_golem", "pos": Vector2(4, 0), "social": "squad", "group_id": "a", "role": "reserve"})
	player.position = Vector3(0, 0, 4)
	await _step(72)
	_check(sentry.awareness.state == State.CHASE and guard.awareness.last_report == 0
		and runtime.enemies.size() == 2, "缺少指揮者時哨兵仍能獨立接敵，無通報與後備")
	_reset()


func _fog() -> void:
	var eye := _spawn("frost_sentinel", Vector2.ZERO)
	player.position = Vector3(0, 0, 4)
	await _step(106)
	var a := eye.awareness
	var at := a.last_seen_at
	_check(eye._charging > 0 and a.last_seen == Vector2(0, 4), "霧前鎖定 A")
	var calls: Array[float] = []
	var heard := func(_at: Vector3, radius: float) -> void: calls.append(radius)
	runtime.noise_emitted.connect(heard)
	runtime.cast_spell(SpellRules.resolve([E.MIST]), player.position + Vector3.UP, Vector3.FORWARD)
	await _step(5)
	_check(a.state == State.SEARCH and eye._charging == 0 and calls.is_empty(), "施霧擋住視線、打斷蓄能且不發聲")
	_check(not eye.combat_state.is_wet_conductive(), "貼身水霧不會淋濕四公尺外的眼哨")
	player.position = Vector3(0, 0, 2.9)
	await _step(32)
	_check(player.combat_state.is_concealed and player.combat_state.is_wet_conductive(), "玩家走進同一片霧也得到遮蔽與潮濕")
	player.position = Vector3(9, 0, -3)
	await _step(58)
	_check(eye.combat_state.is_wet_conductive(), "眼哨搜索進入水霧後潮濕")
	_check(a.last_seen == Vector2(0, 4) and at == a.last_seen_at and eye.position.z > 1.0
		and absf(eye.position.x) < 0.1, "霧中改去 B，怪物只朝 A 搜索")
	runtime.noise_emitted.disconnect(heard)
	await _step(550)
	_check(a.state == State.IDLE and eye.position.length() <= 0.31, "搜索到期返回")
	_reset()


## 略抬碰撞盒排除腳底地板，檢查遭遇站位與最前方的視線。
func _check_post(scene: String, r: SpellRuntime, enemy: ElementalEnemy) -> void:
	var a := enemy.awareness
	var pose := enemy.global_transform
	pose.origin = enemy.home + Vector3.UP * 0.04
	var clear := not enemy.test_move(pose, Vector3.ZERO, null, 0.001, true)
	var start := enemy.home + Vector3.UP * 0.85
	var end := start + Vector3(a.facing.x, 0, a.facing.y) * 1.5
	_check(clear and EnemyPath.walkable(enemy.terrain, a.home) and r.has_line_of_sight(start, end),
		"%s %s 出生可站立且前方不被擋住" % [scene, a.home])


func _check_posts(scene: String, r: SpellRuntime) -> void:
	for enemy in r.enemies:
		_check_post(scene, r, enemy)


func _maps() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.player.accept_keyboard = false
	main.player.set_physics_process(false)
	for id in ["frost_pass", "snow", "cavern_entry", "dungeon"]:
		main.switch_scene(id)
		main.spell_runtime.set_physics_process(false)
		await _step(2)
		_check_posts(id, main.spell_runtime)
	main.switch_scene("forest")
	await _step(4)
	_check_posts("forest", main.spell_runtime)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_V
	event.keycode = KEY_V
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)
	if OS.get_cmdline_user_args().has("--dev") and OS.is_debug_build():
		_check(main._awareness_debug != null and main._awareness_debug.visible, "DEV 按 V 開啟感知圖層")
	else:
		_check(main._awareness_debug == null, "玩家模式按 V 不建立感知圖層")
	runtime = main.spell_runtime
	var first := runtime.enemies[0]
	var patrol := runtime.enemies[1]
	var solo := runtime.enemies[2]
	await _step(108)
	_check(patrol.position.x > patrol.home.x + 1 and solo.position == solo.home, "森林只有指定軟泥巡邏")
	main._place_player(Vector2(20, -3.1))
	await _step(15)
	_check(first.awareness.state == State.SUSPICIOUS and patrol.awareness.last_report > 0
		and not patrol.awareness.last_seen.is_finite() and solo.awareness.resting(), "森林通報只引起同群起疑，岩衛不跟進")
	await _step(58)
	_check(first.awareness.state == State.CHASE and patrol.awareness.state == State.SUSPICIOUS, "只有親眼目擊者確認追擊")
	var saved := first.awareness.last_seen_at
	var index := patrol.awareness.waypoint
	main.set_season("winter")
	_check(runtime == main.spell_runtime and first.awareness.last_seen_at == saved and patrol.awareness.waypoint == index
		and first.terrain == main.world.def, "換季保留目擊、巡邏與地形綁定")
	main._place_player(Vector2(15, 6))
	await _step(620)
	_check(first.awareness.state == State.IDLE and patrol.awareness.state == State.PATROL, "脫離後恢復森林巡邏")
	main.switch_scene("lava_mine")
	await _step(3)
	runtime = main.spell_runtime
	_check_posts("lava_mine", runtime)
	_check(EnemyPath.walkable(main.world.def, Vector2(8, -1.4)) and not EnemyPath.walkable(main.world.def, Vector2(8, 2.0)), "礦橋可通過，無橋處不踏空")
	var guard := runtime.enemies[1]
	var captain := runtime.enemies[2]
	_check(runtime.enemies.size() == 3 and runtime.alerts.reserves.size() == 1, "後備開場未入場")
	main._place_player(Vector2(7, -1.4))
	await _step(18)
	_check(runtime.enemies.size() == 3 and captain.awareness.last_report == 0, "哨兵起疑時不叫援軍")
	await _step(56)
	_check(runtime.enemies.size() == 4 and captain.awareness.last_report > 0 and runtime.alerts.reserves.is_empty(), "礦坑哨兵確認後指揮者派出後備")
	var reserve: ElementalEnemy = runtime.enemies.back()
	_check_post("lava_mine reserve", runtime, reserve)
	_check(reserve.awareness.role == "reserve" and reserve.awareness.last_report == captain.awareness.last_report
		and not captain.awareness.last_seen.is_finite(), "後備與指揮者收到同一事件，指揮者沒有透視")
	await _step(190)
	_check(guard.position == guard.home and reserve.position.distance_to(reserve.home) > 0.4, "守衛留守，後備移動")
	main._place_player(Vector2(-10, -1.4))
	await _step(900)
	_check(runtime.enemies.all(func(e: ElementalEnemy) -> bool: return e.awareness.resting()), "解除警報後全隊返回")
	var old_event := captain.awareness.last_report
	runtime.alerts.noticed(runtime.enemies[0], Vector2(7, -1.4), true)
	_check(captain.awareness.last_report > old_event and runtime.enemies.size() == 4, "再次報警不複製後備")
	main.switch_scene("village")
	_check(main.spell_runtime.enemies.is_empty() and not is_instance_valid(runtime), "過圖銷毀舊警戒與敵人")
	main.free()
