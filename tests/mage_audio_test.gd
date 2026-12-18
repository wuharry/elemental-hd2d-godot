extends SceneTree
## 用真實操作結果與播放器驗收，避免只測檔名或配方。

const E := Elements.Type
const MageAudio := preload("res://src/world/mage_audio.gd")
var passed := 0
var failed := 0
var player := Player.new()


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _run() -> void:
	Engine.max_fps = 120
	root.add_child(player)
	player.set_physics_process(false)
	var sound := MageAudio.new()
	sound.enabled = true
	root.add_child(sound)
	sound.setup(player)
	var queue := player.queue
	player.begin_element_hold("cancel", 0)
	player.finish_element_hold("cancel", true)
	check(sound._cues.is_empty(), "取消觸控不入列、不發聲")
	for e: int in Elements.SELECTABLE:
		queue.add(e)
		var last: AudioStreamPlayer = sound._cues.back()
		check(last.playing and last.stream == MageAudio.PICKS[e], "七種選取音 " + Elements.display_name(e))
		queue.clear()
	for i in 4:
		player.begin_element_hold("water", 0)
		player.finish_element_hold("water")
		check(is_equal_approx(sound._cues.back().pitch_scale, MageAudio.STEPS[i]), "重複選水音高隨格數遞增")
	queue.add(E.FIRE)
	check(sound._cues.back().stream == MageAudio.REJECT and queue.is_full(), "滿格不播新增音")
	queue.clear()
	queue.add(E.WATER)
	queue.add(E.LIGHTNING)
	queue.fuse_last_two()
	check(sound._cues.back().stream == MageAudio.REJECT and queue.slots.size() == 2, "相剋融合失敗")
	for product: int in Elements.FUSED_ICON_ORDER:
		queue.clear()
		for ingredient: int in Elements.INFO[product].ingredients:
			queue.add(ingredient)
		queue.fuse_last_two()
		check(sound._cues[-2].stream == MageAudio.FUSE and queue.slots == [product], "融合 " + Elements.display_name(product))
	player.begin_element_hold("shield", 1)
	player._tick_element_holds(player.shield_hold_seconds)
	var voice: AudioStreamPlayer = sound._cues.back()
	player.finish_element_hold("shield")
	check(sound._cues[-2].stream == MageAudio.WARD and sound._cues.back() == voice, "開盾後放手沒有重播")
	check(sound.get_child_count() == 4, "連續組招聲道數固定")
	player.set_physical_enabled(true)
	check(not voice.playing, "切換職業停止魔法殘音")
	sound.free()
	check(queue.added.get_connections().is_empty(), "過圖釋放組招連線")
	player.set_physical_enabled(false)
	queue.clear()
	await _combat()
	player.free()
	# 固定幀率測試也要等音訊執行緒回收最後一批 Ogg。
	var until := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < until:
		OS.delay_msec(5)
		await process_frame
	print("Mage audio: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _combat() -> void:
	var def := SceneDef.new()
	def.world_size = 36
	def.play_half = Vector2(15, 15)
	def.grass_count = 0
	def.flower_count = 0
	def.backdrop["kind"] = "none"
	def.training_targets = [Vector2(3, 0), Vector2(4, 0), Vector2(3, 4)]
	def.env_props = [{"kind": "puddle", "pos": Vector2(0, -3), "radius": 1.2, "spawn_mesh": true}]
	var world := GameWorld.new(def)
	root.add_child(world)
	var sky := TimeOfDay.new()
	root.add_child(sky)
	sky.apply_scene(def)
	var rt := SpellRuntime.new()
	world.add_child(rt)
	rt.setup(player, sky, player.knowledge)
	rt.set_physics_process(false)
	player.spell_cast.connect(rt.cast_spell)
	var sound := rt.sounds
	sound.enabled = true
	var kicks: Array[float] = []
	rt.impact.connect(func(strength: float) -> void: kicks.append(strength))
	await physics_frame
	await physics_frame
	player.queue.add(E.FIRE)
	player.cast_queue(Vector3.LEFT)
	check(sound._casts.back().stream == MageAudio.FIRE and sound._hits.is_empty(), "出手先響，未命中不響")
	for i in 65:
		rt._tick_projectiles(1.0 / 60.0)
	check(rt.projectiles.is_empty() and sound._hits.is_empty() and kicks.is_empty(), "到達射程末端沒有假命中")
	var target := rt.targets[0]
	var home := target.position
	player.queue.add(E.FIRE)
	player.cast_queue(Vector3.RIGHT)
	for i in 18:
		rt._tick_projectiles(1.0 / 60.0)
	check(not sound._hits.is_empty() and sound._hits.back().stream == MageAudio.BLAST, "噴火命中木樁")
	check(target.recoil.basis.y.x > 0.1 and target.position == home, "命中向右傾，木樁碰撞不移位")
	check(kicks.size() == 1, "火彈只發一次鏡頭震動")
	target.recoil._physics_process(0.2)
	check(target.recoil.basis.is_equal_approx(Basis.IDENTITY) and not target.recoil.is_physics_processing(), "回彈結束停用")
	sound._physics_process(0.1)
	sound.surface(E.FIRE, Vector3.RIGHT)
	check(sound._hits.back().volume_db <= -16.0 and kicks.size() == 1, "牆面碰撞較輕，不觸發目標震動")
	sound._physics_process(0.1)
	rt._physics_process(0.1)
	player.queue.add(E.LIGHTNING)
	player.cast_queue(Vector3.RIGHT)
	check(sound._hits.back().stream == MageAudio.CRACK, "雷擊命中")
	check(kicks.size() == 2 and kicks[1] < kicks[0], "連鎖只震一次，雷擊比噴火輕")
	var last: AudioStreamPlayer = sound._hits.back()
	sound.contact(E.LIGHTNING, Vector3.ZERO)
	check(sound._hits.back() == last, "同幀連鎖只響一次")
	sound._physics_process(0.1)
	player.queue.add(E.ICE)
	player.cast_queue(Vector3.FORWARD)
	rt._tick_projectiles(0.25)
	check(sound._hits.back().stream == MageAudio.SHARDS, "水窪凝結")
	sound._physics_process(0.1)
	player.queue.add(E.WATER)
	player.queue.add(E.ICE)
	player.cast_queue(Vector3.LEFT)
	var first: AudioStreamPlayer = sound._casts.back()
	rt._tick_bursts(0.1)
	check(first.stream == MageAudio.ICE and sound._casts.back() != first, "連發的第二錐出膛才發聲")
	player.queue.add(E.WATER)
	player.queue.add(E.ICE)
	player.queue.fuse_last_two()
	player.cast_queue(Vector3.LEFT)
	check(sound._casts[-2].stream == MageAudio.MIST, "同樣水冰主動融合後改播霧")
	sound.contact(E.ICE, Vector3.RIGHT, true)
	check(sound._hits.back().stream == MageAudio.METAL, "石甲或金屬多一層敲擊")
	for e: int in Elements.INFO:
		var spell := SpellRules.resolve([e])
		sound.release(spell, Vector3.ZERO)
		sound._physics_process(0.1)
		sound.contact(e, Vector3.ZERO)
		check(sound._hits.back().stream == MageAudio.VOICES[e][1] and sound._hits.back().playing,
				"施法與命中音 " + Elements.display_name(e))
	check(sound.get_child_count() == 12, "三組聲道有上限")
	var enemy := ElementalEnemy.new()
	enemy.configure("mire_slime", Vector2(1, 2), def)
	rt.add_child(enemy)
	var start := enemy.position
	rt._hit(enemy, {"spell": SpellRules.resolve([E.FIRE]), "credited": false}, Vector3.FORWARD)
	check(enemy.recoil.basis.y.z < -0.1 and enemy.position == start, "敵人沿入射方向受力，碰撞仍在原地")
	sound._physics_process(0.1)
	target.reset_target()
	target.combat_state.health = 1.0
	rt._hit(target, {"spell": SpellRules.resolve([E.WATER, E.LIGHTNING]), "credited": false}, Vector3.RIGHT)
	check(sound._hits.back().stream == MageAudio.SPLASH, "靜電水球首段致命仍有命中聲")
	world.free()
	sky.free()
