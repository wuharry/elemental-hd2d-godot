extends SceneTree
## 使用實體碰撞、主場景、鍵盤及多點觸控。建議以 --fixed-fps 60 執行。

const Action := PhysicalCombat.Action
var passed := 0
var failed := 0
var player: Player
var runtime: SpellRuntime
var world: GameWorld


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func frames(count := 2) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	var def := SceneDef.new()
	def.id = "physical_fixture"
	def.world_size = 20
	def.play_half = Vector2(8, 8)
	def.grass_count = 0
	def.flower_count = 0
	def.backdrop["kind"] = "none"
	def.ambient = {}
	def.training_targets = [Vector2(0, -5)]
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
	# 固定怪物位置，保留真實角色移動與出招、碰撞、命中和提示。
	runtime.set_physics_process(false)
	await frames()
	await _hits()
	await _openings()
	await _dodge()
	world.free()
	player.free()
	lighting.free()
	await frames()
	await _game_input()
	print("Physical runtime: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))


func _reset() -> void:
	for enemy in runtime.enemies:
		enemy.free()
	runtime.enemies.clear()
	player.combat_state.reset()
	player.position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.aim_dir = Vector3.BACK
	player.physical.cancel()
	player.physical.cooldowns.fill(0.0)


func _spawn(at := Vector2(0, 1.3), health := 28.0, rank := "normal") -> ElementalEnemy:
	runtime._spawn_enemy({"kind": "mire_slime", "pos": at, "rank": rank})
	var enemy: ElementalEnemy = runtime.enemies.back()
	enemy.combat_state.health = health
	return enemy


func _hits() -> void:
	_reset()
	var front := _spawn()
	var back := _spawn(Vector2(0, -1.2))
	var outside := _spawn(Vector2(3, 0))
	await frames()
	player.request_physical(Action.ATTACK)
	await frames(4)
	check(front.combat_state.health == 28, "普攻前搖不扣血")
	await frames(18)
	check(front.combat_state.health == 21 and back.combat_state.health == 28, "朝向只打前方一隻")
	check(not front.awareness.resting(), "命中驚動敵人")
	player.request_physical(Action.SPIN)
	await frames(36)
	check(front.combat_state.health == 7 and back.combat_state.health == 14 and outside.combat_state.health == 28, "迴旋斬範圍內各一次")
	check(player.physical.target_id == 0, "非重擊打到殘血沒有處決")
	_reset()
	front = _spawn()
	var wall := Build.collider(world, Vector3(3, 2, 0.12), Vector3(0, 1, 0.65))
	wall.set_meta("spell_passthrough", true)
	await frames()
	player.request_physical(Action.HEAVY)
	await frames(42)
	check(front.combat_state.health == 28 and player.physical.target_id == 0, "近戰不能穿過允許法術穿透的牆")
	for action in [Action.RUSH, Action.ROLL]:
		player.request_physical(action)
		await frames(30)
		check(player.position.z < 0.6 and front.combat_state.health == 28, "位移受牆壁阻擋 %s" % action)
	wall.free()
	_reset()
	front = _spawn(Vector2(0, 3.5))
	await frames()
	player.request_physical(Action.RUSH)
	await frames(30)
	check(player.position.z > 2 and player.position.z < 3.5 and front.combat_state.health == 16, "突進接近後命中，停在敵人面前")
	_reset()
	player.position.z = -3.6
	player.aim_dir = Vector3.FORWARD
	await frames()
	player.request_physical(Action.HEAVY)
	await frames(43)
	check(runtime.targets[0].combat_state.health == 83 and player.physical.target_id == 0, "訓練木樁可受擊不可處決")
	_reset()
	front = _spawn()
	await frames()
	player.request_physical(Action.HEAVY)
	player.combat_state.statuses["frozen"] = 2.0
	await frames(42)
	check(front.combat_state.health == 28 and not player.request_physical(Action.ROLL), "冰凍中斷前搖並鎖住翻滾")
	player.combat_state.reset()
	player.combat_state.health = 0.0
	check(not player.request_physical(Action.ATTACK), "死亡不能出招")


func _openings() -> void:
	for rank in ["elite", "boss"]:
		_reset()
		var defended := _spawn(Vector2(0, 1.3), 28, rank)
		await frames()
		player.request_physical(Action.HEAVY)
		await frames(43)
		check(defended.combat_state.health == 11 and player.physical.target_id == 0, "%s 正常扣血、排除處決" % rank)
	_reset()
	var enemy := _spawn(Vector2(0, 1.3), 12)
	enemy.combat_state.activate_shield(Elements.Type.EARTH)
	await frames()
	player.request_physical(Action.HEAVY)
	await frames(44)
	check(is_equal_approx(enemy.combat_state.health, 8.6) and player.physical.target_id == 0, "石甲阻擋處決")
	_reset()
	_spawn(Vector2(0, 1.3), 15)
	await frames()
	player.request_physical(Action.HEAVY)
	await frames(44)
	check(runtime.enemies.is_empty() and player.physical.target_id == 0, "重擊致死直接結算")
	_reset()
	enemy = _spawn()
	await frames()
	player.request_physical(Action.HEAVY)
	await frames(44)
	var id := enemy.get_instance_id()
	check(player.physical.prompt_id() == id and enemy.combat_state.health == 11, "重擊殘血普通怪可處決")
	player.position.z = -1.2
	await frames()
	check(player.physical.prompt_id() == 0 and not player.request_physical(Action.ATTACK, id), "走遠不可確認")
	player.position.z = 0
	await frames()
	check(player.physical.prompt_id() == id, "時限內靠近可再確認")
	await frames(140)
	check(player.physical.target_id == 0 and enemy.combat_state.health == 11, "逾時未確認不扣血")
	for reason in ["wall", "move", "heal", "armor", "dead"]:
		_reset()
		enemy = _spawn()
		var other := _spawn(Vector2(-1.2, 0), 4)
		await frames()
		player.request_physical(Action.HEAVY)
		await frames(43)
		check(player.request_physical(Action.ATTACK, enemy.get_instance_id()), "確認處決 %s" % reason)
		var blocker: StaticBody3D
		match reason:
			"wall": blocker = Build.collider(world, Vector3(1, 2, 0.1), Vector3(0, 1, 0.65))
			"move": enemy.position.z = 3.5
			"heal": enemy.combat_state.health = 40
			"armor": enemy.combat_state.activate_shield(Elements.Type.EARTH)
			"dead": enemy.take_physical(100, Vector3.BACK)
		await frames(15)
		check(other.combat_state.health == 4 and player.physical.target_id == 0, "處決失效不換人 %s" % reason)
		if reason != "dead":
			check(runtime.enemies.has(enemy) and enemy.combat_state.health == (40 if reason == "heal" else 11), "命中時重新檢查 %s" % reason)
		if blocker != null:
			blocker.free()


func _dodge() -> void:
	_reset()
	var enemy := _spawn(Vector2(0, 1.0))
	await frames()
	for dodging in [true, false]:
		if dodging:
			player.request_physical(Action.ROLL)
		else:
			player.physical.cancel()
		enemy.awareness.alert = EnemyAwareness.CONFIRMED
		enemy._attack_cd = 0.0
		enemy.step_ai(0.016, player, 1.0, Vector2.ZERO, false)
		check(enemy._attack_cd > 0 and player.combat_state.health == (100 if dodging else 93), "實際近戰與翻滾 %s" % dodging)
		runtime._on_enemy_bolt_fired(enemy, Elements.Type.FIRE, Vector3(0, 0.75, 1.1), Vector3.FORWARD)
		runtime._tick_projectiles(0.2)
		check(runtime.projectiles.is_empty() and player.combat_state.health == (100 if dodging else 84), "實際飛行物與翻滾 %s" % dodging)


func _key(code: Key, echo := false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		event.echo = echo
		root.push_input(event)


func _touch(at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 2
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event, true)


func _game_input() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(4)
	player = main.player
	player.accept_keyboard = false
	var args := OS.get_cmdline_user_args()
	var physical_boot := OS.is_debug_build() and args.has("--dev") and args.has("--physical")
	check(player.physical_enabled == physical_boot and not main._persist_profile, "僅開發入口啟動物理試玩，測試不寫存檔")
	player.set_physical_enabled(false)
	var original := player.equipped_weapon
	var outfit := player.outfit.duplicate()
	_key(KEY_1)
	check(player.queue.slots == [Elements.Type.WATER], "法師短按排元素")
	player.set_physical_enabled(true)
	check(player.equipped_weapon == Player.BLADE and not player.has_prepared_spell(), "換持物、停用施法")
	var buttons := {}
	for w: Dictionary in main.hud._widgets:
		if w.kind == "physical":
			buttons[w.action] = w.c
	check(buttons.size() == 5, "觸控含普攻及四技能")
	var primary: Vector2 = buttons.get(Action.ATTACK, Vector2.ZERO)
	_touch(primary, true)
	_touch(primary, false, true)
	_touch(primary, true)
	_touch(Vector2.ZERO, false)
	check(player.physical.action == PhysicalCombat.IDLE, "取消或滑出不出招")
	main.switch_scene("forest")
	main._place_player(Vector2(23.3, -3.1))
	player.aim_dir = Vector3.RIGHT
	runtime = main.spell_runtime
	await frames(4)
	var target := runtime.enemies[0]
	var id := target.get_instance_id()
	for hp in [39, 30, 19]:
		_key(KEY_SPACE)
		await frames(21)
		check(target.combat_state.health == hp, "森林軟泥三連擊剩 %s" % hp)
	_key(KEY_3)
	await frames(26)
	_touch(primary, true)
	await frames(19)
	_touch(primary, false)
	_key(KEY_SPACE, true)
	check(player.physical.prompt_id() == id and target.combat_state.health == 2, "提前按住或鍵盤重複不處決")
	_touch(primary, true)
	_touch(primary, false)
	check(player.physical.action == Action.EXECUTE, "重新點按普攻才處決")
	await frames(14)
	check(runtime.enemies.size() == 2 and player.physical.target_id == 0, "只擊倒指定目標一次")
	await frames(26)
	_key(KEY_SHIFT)
	check(player.physical.action == Action.ROLL, "Shift 翻滾")
	await frames(6)
	check(not player.weapon.visible and not player.hand_sprite.visible and player.sprite.frame > 0
		and player.sprite.hframes == Player.CharacterAnimation.ROLL_ANGLES.size(), "翻滾時收起持物並播放專用九格")
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(player.physical.action == PhysicalCombat.IDLE and player.weapon.visible and player.hand_sprite.visible
		and player.sprite.vframes == Player.ATLAS_ROWS, "失焦取消位移並還原紙娃娃")
	var spin: Vector2 = buttons.get(Action.SPIN, Vector2.ZERO)
	_touch(spin, true)
	_touch(spin, false)
	check(player.physical.action == Action.SPIN, "觸控迴旋斬")
	main.switch_scene("lava_mine")
	check(player.physical.action == PhysicalCombat.IDLE and main.spell_runtime.melee != null, "換圖中斷攻擊並重建近戰")
	main._place_player(Vector2(3.0, 2.0))
	player.aim_dir = Vector3.RIGHT
	await frames(3)
	_key(KEY_1)
	await frames(31)
	check(player.position.x > 3.0 and player.position.x < 4.32 and not main.world.def.is_void(Vector2(player.position.x, player.position.z)), "突進在熔岩谷邊停止")
	main._place_player(Vector2(3.0, -1.5))
	player.aim_dir = Vector3.RIGHT
	check(player.physical.cooldowns[Action.ROLL] > 0, "失焦與換圖保留冷卻")
	await frames(44)
	_key(KEY_4)
	check(player.physical.action == Action.ROLL, "冷卻後按 4 翻滾")
	await frames(22)
	check(player.position.x > 4.5 and main.world.def.on_bridge(Vector2(player.position.x, player.position.z)), "可翻滾登橋")
	player.cast_queue(Vector3.RIGHT)
	check(player.queue.slots == [Elements.Type.WATER] and player.outfit == outfit, "保留法師佇列與造型")
	player.set_physical_enabled(false)
	check(player.equipped_weapon == original and player.has_prepared_spell() and main.spell_runtime.melee._gadgets == null, "切回法師還原持物和施法")
	_key(KEY_2)
	check(player.queue.slots == [Elements.Type.WATER, Elements.Type.FIRE], "還原鍵盤元素操作")
	main.free()
