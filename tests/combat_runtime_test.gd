extends SceneTree
## Godot 真實物理世界驗證：命中、遮擋、狀態、霧、元素場與生命週期。

var passed := 0
var failed := 0
var world: GameWorld
var player: Player
var lighting: TimeOfDay
var runtime: SpellRuntime
var knowledge := SpellKnowledge.new()


func _init() -> void:
	_run.call_deferred()


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func frames(count: int = 2) -> void:
	for i in count:
		await physics_frame


func spell(elements: Array[int], named: String = "") -> Dictionary:
	return SpellRules.resolve(elements, named)


func cast_from(resolved: Dictionary, origin: Vector3, direction: Vector3) -> void:
	# Use the real Player muzzle contract; arbitrary test origins must move the caster too.
	player.position = origin - Vector3.UP * 0.9 - direction.normalized() * 0.5
	runtime.cast_spell(resolved, origin, direction)


func clear_effects() -> void:
	for collection: Array[Dictionary] in [runtime.projectiles, runtime.zones, runtime.structures, runtime._flashes, runtime._chill_patches]:
		for item in collection:
			(item["node"] as Node).free()
		collection.clear()


## 柔邊層裡還活著的火舌數。
func _tongues() -> int:
	var soft := runtime.fx.soft_layer()
	var total := 0
	for m in soft.mote_count():
		total += 1 if soft._motes[m].look.kind == SoftFx.Kind.TONGUE else 0
	return total


func reset_targets() -> void:
	for target in runtime.targets:
		target.reset_target()


func _run() -> void:
	var def := SceneDef.new()
	def.id = "combat_fixture"
	def.world_size = 20
	def.play_half = Vector2(8, 8)
	def.grass_count = 0
	def.flower_count = 0
	# 關閉遠景，但保留地形邊界所需的樹色等預設值。
	def.backdrop["kind"] = "none"
	def.ambient = {}
	def.training_targets = [Vector2(2, 0), Vector2(4, 0), Vector2(6, 0)]
	def.training_turret = Vector2(6, 3)
	world = GameWorld.new(def)
	root.add_child(world)
	lighting = TimeOfDay.new()
	root.add_child(lighting)
	lighting.apply_scene(def)
	lighting.set_time("day", true)
	lighting.set_weather("clear", true)
	player = Player.new()
	player.accept_keyboard = false
	root.add_child(player)
	player.set_physics_process(false)
	runtime = SpellRuntime.new()
	world.add_child(runtime)
	runtime.setup(player, lighting, knowledge)
	runtime.set_physics_process(false)
	for target in runtime.targets:
		target.set_physics_process(false)
	await frames()
	var messages: Array[String] = []
	runtime.feedback.connect(func(message: String) -> void: messages.append(message))
	var first := runtime.targets[0]
	var second := runtime.targets[1]
	var origin := Vector3(0, 0.9, 0)

	check(runtime.targets.size() == 3 and runtime.targets[2].is_metal, "三具實體標的含金屬，放在場景子樹")
	cast_from(spell([Elements.Type.WATER]), origin, Vector3.RIGHT)
	check(first.combat_state.has_status("wet") and first.combat_state.health < 100, "水錐經實際瞄準命中並潮濕")
	check((first.get_node("WetStatusFX") as Node3D).visible and not (second.get_node("WetStatusFX") as Node3D).visible,
		"潮濕的標的腳下有水窪、身上滴水，沒淋到的沒有")
	check(second.combat_state.health == 100, "前方實體木樁遮擋後方標的")
	cast_from(spell([Elements.Type.ICE]), origin, Vector3.RIGHT)
	check(not first.combat_state.has_status("frozen") and runtime._chill_patches.is_empty(), "冰塊飛行中不提前凍結或留雲")
	runtime._tick_projectiles(0.4)
	check(first.combat_state.has_status("frozen") and runtime._chill_patches.size() == 1, "碎冰命中濕木樁才凍結並留下寒氣雲")
	check((first.get_node("FreezeStatusFX") as Node3D).visible and not (second.get_node("FreezeStatusFX") as Node3D).visible,
		"凍住的標的包著冰晶，沒凍住的沒有")
	reset_targets()
	check(not (first.get_node("FreezeStatusFX") as Node3D).visible and not (first.get_node("WetStatusFX") as Node3D).visible,
		"重置後冰晶與水窪都收起")
	clear_effects()
	cast_from(spell([Elements.Type.FIRE]), origin, Vector3.RIGHT)
	for i in 4:
		runtime._physics_process(0.05)
	check(first.combat_state.health < 100 and first.combat_state.has_status("burning"), "火焰扇形命中後燃燒")
	check(runtime.projectiles.is_empty(), "火焰噴射沒有飛行物")
	check(messages.is_empty(), "濕木樁、凍結與點燃透過標的本身傳達，不彈出戰鬥文字")

	reset_targets()
	clear_effects()
	# 前面火焰扇形的餘火先放完，柔邊層有空位，下面才量得到玩家身上的火。
	runtime._bursts.clear()
	for i in 40:
		runtime.fx.call("_process", 0.1)
	var tongues := _tongues()
	player.combat_state.apply([Elements.Type.FIRE], 2)
	runtime._physics_process(0.12)
	var lit_tongues := _tongues()
	check(runtime._player_burning and not runtime._player_wet_root.visible and lit_tongues > tongues,
		"點燃玩家後身上燒起柔邊火焰（火舌 %d → %d 撮）" % [tongues, lit_tongues])
	# 站著不動、只轉鏡頭：火源跟著繞到背後，但不能算成角色在移動。
	var soft := runtime.fx.soft_layer()
	var first_new := soft.mote_count()
	player.camera_yaw += 1.0
	runtime._physics_process(0.12)
	var new_tongues := 0
	var sideways := 0.0
	for m in range(first_new, soft.mote_count()):
		var mote := soft._motes[m]
		if mote.look.kind == SoftFx.Kind.TONGUE:
			new_tongues += 1
			sideways = maxf(sideways, Vector2(mote.velocity.x, mote.velocity.z).length())
	check(new_tongues > 0 and sideways < 0.01,
		"轉鏡頭不會把玩家身上的火甩向一側（新火舌 %d 撮，水平速度最大 %.2f）" % [new_tongues, sideways])
	player.camera_yaw -= 1.0
	lit_tongues = _tongues()
	player.combat_state.apply([Elements.Type.WATER], 2)
	runtime._physics_process(0.12)
	check(not runtime._player_burning and runtime._player_wet_root.visible and _tongues() <= lit_tongues, "水滅火的同一幀改為滴水，不再補火舌")
	player.combat_state.apply([Elements.Type.ICE], 2)
	runtime._physics_process(0.12)
	check(runtime._player_ice.visible and not runtime._player_wet_root.visible, "冰封時收起水滴")
	player.combat_state.reset()
	runtime._physics_process(0.12)
	check(not runtime._player_ice.visible and not runtime._player_burning and not runtime._player_wet_root.visible, "重置狀態清除角色身上特效")
	# S7 兩次命中治療不可被普攻中斷，額外回復則會中止。
	first.combat_state.health = 50
	player.combat_state.health = 60
	cast_from(spell([Elements.Type.LIFE]), origin, Vector3.RIGHT)
	check(first.combat_state.health == 55 and player.combat_state.health == 60, "生命射線第一段只治療命中的活體")
	first.combat_state.apply_physical(2.0)
	first.combat_state.tick(0.5)
	check(first.combat_state.health == 58, "受擊仍結算第二段 +5")
	first.combat_state.tick(2.0)
	check(first.combat_state.health == 58, "受擊停止額外回血")
	cast_from(spell([Elements.Type.LIFE]), origin, Vector3.RIGHT)
	first.combat_state.tick(3.0)
	check(first.combat_state.health == 70, "未受擊額外回血僅兩秒")
	first.combat_state.undead = true
	cast_from(spell([Elements.Type.LIFE]), origin, Vector3.RIGHT)
	first.combat_state.tick(3.0)
	check(first.combat_state.health < 70, "不死族被生命射線傷害且不掛治療")
	first.combat_state.undead = false
	player.combat_state.reset()
	reset_targets()
	# 以角色到木樁的距離驗收。射線與投射物先撞上半寬 0.375 m 的碰撞盒。
	first.position = Vector3(5, 0, -2)
	await frames()
	for sample in [[Elements.Type.FIRE, 5.0], [Elements.Type.ARCANE, 8.375], [Elements.Type.ICE, 12.375]]:
		for margin in [0.12, -0.12]:
			var dist: float = sample[1] + margin
			cast_from(spell([sample[0]]), Vector3(5.5 - dist, 0.9, -2), Vector3.RIGHT)
			runtime._tick_projectiles(2.0)
			check((first.combat_state.health < 100) == (margin < 0), "角色起算 %s 距離 %.2f" % [sample[0], dist])
			first.combat_state.reset()
			clear_effects()
	reset_targets()
	var wall := Build.collider(world, Vector3(0.2, 2, 2), Vector3(1, 1, 0))
	await frames()
	cast_from(spell([Elements.Type.FIRE]), origin, Vector3.RIGHT)
	for i in 4:
		runtime._physics_process(0.05)
	check(first.combat_state.health == 100, "牆壁阻擋噴火")
	cast_from(spell([Elements.Type.EARTH]), origin, Vector3.RIGHT)
	runtime._tick_projectiles(0.5)
	check(first.combat_state.health == 100 and runtime.projectiles.is_empty(), "牆壁阻擋飛行物")
	cast_from(spell([Elements.Type.ARCANE]), origin, Vector3.RIGHT)
	check(first.combat_state.health == 100, "牆壁阻擋光束")
	check(is_equal_approx(runtime.aim_points(spell([Elements.Type.ARCANE]), Vector3.RIGHT)[0].x, 0.9), "射線預覽停在同一面牆")
	check(runtime.aim_points(spell([Elements.Type.WATER]), Vector3.RIGHT).size() == 3, "噴射預覽兩側與中央")
	check(runtime.aim_points(spell([Elements.Type.EARTH, Elements.Type.LIGHTNING]), Vector3.RIGHT).size() == 5, "佈雷預覽五個落點")
	wall.set_meta("spell_passthrough", true)
	runtime._collect_passthrough(wall)
	cast_from(spell([Elements.Type.ARCANE]), origin, Vector3.RIGHT)
	check(first.combat_state.health < 100, "標記的移動專用隱形牆不阻擋魔法")
	wall.free()
	await frames()
	clear_effects()
	reset_targets()
	# Exact Player muzzle entry: .35m capsule stays before the .05m wall, while .5m muzzle crosses it.
	player.position = Vector3(0, 0, -4)
	first.position = Vector3(2, 0, -4)
	wall = Build.collider(world, Vector3(0.05, 2, 2), Vector3(0.4, 1, -4))
	await frames()
	player.spell_cast.connect(runtime.cast_spell)
	player.queue.add(Elements.Type.FIRE)
	player.cast_queue(Vector3.RIGHT)
	for i in 4:
		runtime._physics_process(0.05)
	check(first.combat_state.health == 100 and runtime.projectiles.is_empty(), "真正Player出杖點跨過薄牆時仍不可穿牆射擊")
	player.queue.add(Elements.Type.WATER)
	player.queue.add(Elements.Type.ICE)
	player.cast_queue(Vector3.RIGHT)
	for i in 10:
		runtime._physics_process(0.05)
	check(first.combat_state.health == 100, "延遲出手的連射冰錐每一發都受杖前薄牆阻擋")
	first.combat_state.reset()
	var metal := spell([Elements.Type.METAL])
	for i in 3:
		player.knowledge.record_use(metal.id)
	player.knowledge.equip_shortcut(0, [Elements.Type.METAL])
	player.arm_shortcut(0)
	player.cast_queue(Vector3.RIGHT)
	check(runtime.structures.is_empty(), "真正Player不可跨薄牆生成金屬障礙")
	check(player.knowledge.cooldown_left(metal.id) == 0.0 and player.armed_shortcut < 0, "沒有可用落點不扣快捷冷卻")
	player.queue.add(Elements.Type.METAL)
	player.cast_queue(Vector3.RIGHT)
	check(player.queue.slots == [Elements.Type.METAL], "貼牆施放保留手搓構造配方")
	player.queue.clear()
	wall.free()
	await frames()
	first.combat_state.activate_shield(Elements.Type.ICE)
	player.aim_dir = Vector3.RIGHT
	player.queue.add(Elements.Type.ICE)
	player.queue.add(Elements.Type.EARTH)
	player.mage_key(true)
	player._tick_charge(1.0)
	player.mage_key(false)
	runtime._tick_projectiles(0.5)
	check(is_equal_approx(first.combat_state.health, 70), "冰盾只擋冰雹的冰傷，蓄力加成全部屬於物傷")
	player.spell_cast.disconnect(runtime.cast_spell)
	reset_targets()
	await frames()

	reset_targets()
	clear_effects()
	first.combat_state.apply([Elements.Type.WATER], 0)
	second.combat_state.apply([Elements.Type.WATER], 0)
	cast_from(spell([Elements.Type.LIGHTNING]), origin, Vector3.RIGHT)
	check(first.combat_state.health < 100 and second.combat_state.health < 100, "濕目標引導紫雷連鎖到後方濕目標")
	check(runtime.targets[2].combat_state.health == 100, "連鎖有距離限制")
	# 第三具目標也淋濕時，雙圈重疊不限次數一路連鎖到底
	reset_targets()
	first.combat_state.apply([Elements.Type.WATER], 0)
	second.combat_state.apply([Elements.Type.WATER], 0)
	runtime.targets[2].combat_state.apply([Elements.Type.WATER], 0)
	cast_from(spell([Elements.Type.LIGHTNING]), origin, Vector3.RIGHT)
	check(runtime.targets[2].combat_state.health < 100, "潮濕雙圈重疊支援多段無限次數連鎖")
	# D03 靜電水球同幀三段高爆發且不連鎖
	reset_targets()
	second.combat_state.apply([Elements.Type.WATER], 0)
	cast_from(spell([Elements.Type.WATER, Elements.Type.LIGHTNING]), origin, Vector3.RIGHT)
	for i in 4:
		runtime._physics_process(0.05)
	check(first.combat_state.health < 72 and first.combat_state.has_status("wet") and second.combat_state.health == 100,
		"靜電水球同幀吃滿潮濕增傷且單體不連鎖")

	clear_effects()
	reset_targets()
	player.position = Vector3(3, 0, 3)
	await frames()
	runtime.toggle_turret()
	runtime._turret_timer = 0
	runtime._physics_process(0.01)
	check(runtime.turret_shots == 1, "訓練砲台看見角色時實際射擊")
	clear_effects()
	player.combat_state.activate_shield(Elements.Type.FIRE)
	runtime._turret_timer = 0
	runtime._physics_process(0.01)
	for i in 8:
		runtime._physics_process(0.05)
	check(player.combat_state.health == 100 and not player.combat_state.has_status("burning"), "火盾實際擋住砲台火彈且不附加燃燒")
	check(runtime._shield.visible, "固定時間護盾有世界內外殼")
	clear_effects()
	var shots := runtime.turret_shots
	cast_from(spell([Elements.Type.MIST]), player.position + Vector3(0.5, 0.9, 0), Vector3.RIGHT)
	check(runtime.zones[0].node.position.distance_to(player.position) < 0.04, "單霧以角色為中心")
	runtime._turret_timer = 0
	runtime._physics_process(0.1)
	check(runtime.turret_shots == shots, "霧實際阻擋砲台鎖定，不只是視覺面片")
	check(player.combat_state.is_concealed, "角色身處霧中有遮蔽狀態")
	cast_from(spell([Elements.Type.LIGHT]), player.position + Vector3(0.5, 0.9, 0), Vector3.RIGHT)
	runtime._physics_process(0.1)
	check(runtime.zones.is_empty(), "光穿過霧場後驅散霧")
	runtime.turret_mode = -1
	clear_effects()

	reset_targets()
	first.combat_state.apply([Elements.Type.FIRE], 1)
	knowledge.unlock_named("rain")
	var rain := spell([Elements.Type.MIST, Elements.Type.WATER, Elements.Type.WATER], "rain")
	cast_from(rain, origin, Vector3.RIGHT)
	check(lighting.weather == "rain", "具名降雨接進既有天氣系統")
	var rain_uses := knowledge.mastery_progress("rain")
	cast_from(rain, origin, Vector3.RIGHT)
	check(knowledge.mastery_progress("rain") == rain_uses, "已經下雨時反覆空放不累積熟練")
	lighting.set_weather("rain", true)
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("wet") and not first.combat_state.has_status("burning"), "有效露天雨勢淋濕與滅火")
	def.outer_ground = false
	lighting.apply_scene(def)
	first.combat_state.statuses.clear()
	first.combat_state.apply([Elements.Type.FIRE], 1)
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("burning") and not first.combat_state.has_status("wet"), "保留rain選擇的室內不淋雨、不滅火")
	def.outer_ground = true
	lighting.apply_scene(def)
	lighting.set_weather("clear", true)
	clear_effects()

	player.position = Vector3(-5, 0, -4)
	await frames()
	var field_origin := Vector3(2, 0.9, 2.8)
	cast_from(spell([Elements.Type.POISON]), field_origin, Vector3.FORWARD)
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("poisoned"), "毒場保留地面並對圈內目標施毒")
	clear_effects()
	cast_from(spell([Elements.Type.LAVA]), field_origin, Vector3.FORWARD)
	await frames()
	cast_from(spell([Elements.Type.WATER]), Vector3(0, 0.9, 2.2), Vector3.RIGHT)
	runtime._physics_process(0.1)
	check(runtime.zones.is_empty() and runtime.structures.size() == 1, "水使熔岩區凝固成有碰撞石障")
	clear_effects()
	await frames()

	var metal_origin := Vector3(1, 0.9, -4)
	cast_from(spell([Elements.Type.METAL]), metal_origin, Vector3.RIGHT)
	await frames()
	check(runtime.structures.size() == 1, "金屬是獨立有碰撞構造")
	var metal_node := runtime.structures[0]["node"] as Node3D
	var before := metal_node.position
	cast_from(spell([Elements.Type.MAGNETISM]), Vector3(2, 0.9, -2), Vector3.RIGHT)
	check(not metal_node.position.is_equal_approx(before), "磁力移動實際金屬物件")
	clear_effects()
	await frames()
	cast_from(spell([Elements.Type.MAGIC_CRYSTAL]), metal_origin, Vector3.RIGHT)
	await frames()
	cast_from(spell([Elements.Type.ARCANE]), metal_origin, Vector3.RIGHT)
	check(float(runtime.structures[0]["charge"]) > 0, "魔晶儲存實際命中的秘法能量")
	# 遊戲時間拉長後再充一次能：光點只能順著軌道多走一小步，不能整段跳走。
	var node_data: Dictionary = runtime.structures[0]
	var orbiter := (node_data["orbiters"] as Array)[0] as Node3D
	runtime._clock += 120.0
	runtime._tick_structures(0.016)
	var orbit_before := orbiter.position
	node_data["charge"] = minf(float(node_data["charge"]) + 10.0, 80.0)
	runtime._tick_structures(0.016)
	check(orbit_before.distance_to(orbiter.position) < 0.08, "魔晶充能時環繞光點不瞬移，只是轉得更快")
	first.position = (runtime.structures[0]["node"] as Node3D).position + Vector3.RIGHT * 2.0
	first.position.y = 0
	first.combat_state.reset()
	await frames()
	var light_id: String = spell([Elements.Type.LIGHT])["id"]
	var light_uses: int = knowledge.mastery_progress(light_id)["current"]
	cast_from(spell([Elements.Type.LIGHT]), metal_origin, Vector3.RIGHT)
	check(float(runtime.structures[0]["charge"]) == 0, "光束觸發魔晶釋放儲能")
	check(first.combat_state.health < 100, "儲能光束實際命中晶體後方木樁")
	check(int(knowledge.mastery_progress(light_id)["current"]) == light_uses + 1, "一次穿晶並命中只增加一次光法術熟練")
	clear_effects()
	await frames()

	# 45° 水晶實際把光轉向；將木樁放到反射路徑上，直線原方向沒有目標。
	cast_from(spell([Elements.Type.CRYSTAL]), metal_origin, Vector3.RIGHT)
	await frames()
	var crystal := runtime.structures[0]["node"] as Node3D
	var query_hit := runtime._trace(metal_origin, metal_origin + Vector3.RIGHT * 8, [player.get_rid()])
	var reflected := Vector3.RIGHT.bounce(query_hit["normal"])
	first.position = (query_hit["position"] as Vector3) + reflected * 2.0
	first.position.y = 0
	first.combat_state.reset()
	await frames()
	cast_from(spell([Elements.Type.LIGHT]), metal_origin, Vector3.RIGHT)
	check(first.combat_state.health < 100, "光被45度水晶改變方向後實際命中轉角目標")
	clear_effects()
	reset_targets()
	await frames()

	cast_from(spell([Elements.Type.WOOD]), Vector3(2, 0.9, 2.5), Vector3.FORWARD)
	await frames()
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("rooted"), "木構造以實際範圍纏繞附近目標")
	var wooden := runtime.structures[0]["node"] as Node3D
	cast_from(spell([Elements.Type.FIRE]), wooden.position + Vector3(0, 0.9, 2), Vector3.FORWARD)
	for i in 5:
		runtime._physics_process(0.05)
	check(runtime.zones.size() == 1, "噴火點燃木構造產生燃燒區")
	check(int(runtime.zones[0]["element"]) == Elements.Type.FIRE, "燃燒木仍是火，不憑空質變熔岩")
	first.combat_state.reset()
	first.combat_state.activate_shield(Elements.Type.FIRE)
	runtime._physics_process(0.6)
	check(first.combat_state.health == 100, "火盾擋住燃燒木的火區")
	await frames()
	cast_from(spell([Elements.Type.WATER]), Vector3(0, 0.9, 2.2), Vector3.RIGHT)
	runtime._physics_process(0.1)
	check(runtime.zones.is_empty() and runtime.structures.is_empty(), "水只熄滅燃燒木，不像真正熔岩凝固石障")
	clear_effects()
	reset_targets()
	await frames()
	var before_push := first.position
	cast_from(spell([Elements.Type.STEAM]), origin, Vector3.RIGHT)
	check(first.position.x > before_push.x, "蒸汽以壓力實際推動目標")
	reset_targets()
	clear_effects()
	await frames()
	cast_from(spell([Elements.Type.SUPERCONDUCT]), field_origin, Vector3.FORWARD)
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("conductive") and first.combat_state.has_status("vulnerable"), "超導區賦予導電與脆弱，與磁力搬運不同")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.MIST, Elements.Type.WATER, Elements.Type.WATER]), field_origin, Vector3.FORWARD)
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("wet") and lighting.weather == "clear", "普通霧水水只造成局部水霧，沒有偷換具名降雨")
	check(first.combat_state.health == 100, "純水霧零傷害，水只提供潮濕")
	check(not runtime.targets[2].combat_state.has_status("wet"), "普通水霧不會淋濕範圍外目標")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.MIST, Elements.Type.ARCANE]), field_origin, Vector3.FORWARD)
	runtime._physics_process(0.1)
	check(first.combat_state.health < 100, "霧加秘法保留有效傷害，不吞掉純傷害附加成分")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.MIST, Elements.Type.WATER, Elements.Type.LIGHTNING]), field_origin, Vector3.FORWARD)
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("wet") and first.combat_state.health < 97, "水雷霧先潮濕再雷傷，產生濕雷反應")
	clear_effects()
	reset_targets()
	first.combat_state.health = 50
	player.combat_state.health = 50
	await frames()
	cast_from(spell([Elements.Type.MIST, Elements.Type.LIFE]), field_origin, Vector3.FORWARD)
	player.position = Vector3(2, 0, 1.9)
	await frames()
	runtime._physics_process(0.1)
	check(first.combat_state.health > 50 and player.combat_state.health > 50, "生命霧實際治療圈內標的與玩家")
	player.combat_state.reset()
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.SUPERCONDUCT, Elements.Type.WATER]), field_origin, Vector3.FORWARD)
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("wet") and first.combat_state.has_status("conductive"), "超導加水同時保留導電與附加潮濕")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.METAL, Elements.Type.LIGHTNING]), field_origin, Vector3.FORWARD)
	await frames()
	runtime._physics_process(0.1)
	check(first.combat_state.health < 100 and second.combat_state.health < 100, "金屬加雷構造放電命中附近多具目標")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.WOOD, Elements.Type.FIRE]), field_origin, Vector3.FORWARD)
	await frames()
	runtime._physics_process(0.1)
	check(runtime.zones.size() == 1 and int(runtime.zones[0]["element"]) == Elements.Type.FIRE,
		"木加火普通融合組招直接燃燒，不吞掉火成分")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.MAGIC_CRYSTAL, Elements.Type.FIRE]), field_origin, Vector3.FORWARD)
	await frames()
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("burning"), "魔晶加火保留近場燃燒作用")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.CRYSTAL, Elements.Type.WATER]), field_origin, Vector3.FORWARD)
	await frames()
	runtime._physics_process(0.1)
	check(first.combat_state.has_status("wet"), "水晶加水保留近場潮濕作用")
	clear_effects()
	reset_targets()
	await frames()
	cast_from(spell([Elements.Type.MAGNETISM, Elements.Type.WATER]), field_origin, Vector3.FORWARD)
	check(first.combat_state.has_status("wet"), "磁力加水保留脈衝範圍潮濕作用")
	clear_effects()

	for i in 12:
		cast_from(spell([Elements.Type.MIST]), Vector3(-3, 0.9, 3), Vector3.RIGHT)
	check(runtime.zones.size() == SpellRuntime.MAX_ZONES, "霧場有固定容量上限")
	runtime._physics_process(20)
	check(runtime.zones.is_empty(), "霧場到期實際移除，遮蔽不殘留")
	for i in 40:
		cast_from(spell([Elements.Type.EARTH]), Vector3(-3, 0.9, 3), Vector3.RIGHT)
	check(runtime.projectiles.size() == SpellRuntime.MAX_PROJECTILES, "飛行物有固定容量上限")
	clear_effects()

	# D12 地雷共通上限 15 枚
	for i in 4:
		cast_from(spell([Elements.Type.EARTH, Elements.Type.LIGHTNING]), Vector3(-2, 0.9, 2), Vector3.RIGHT)
	check(runtime.mines.size() == SpellRuntime.MAX_MINES, "場上地雷遵守 15 枚共通上限")
	for m in runtime.mines:
		(m["node"] as Node).free()
	runtime.mines.clear()

	# 場景水窪結冰／融化與覆甲岩衛（石甲遇水化泥→遇火石化→重土破殼）
	def.env_props = [{"kind": "puddle", "pos": Vector2(-2.0, -3.0), "radius": 1.3, "spawn_mesh": true},
		{"kind": "brazier", "pos": Vector2(-2.0, -5.5), "lit": false}]
	runtime._setup_env_props()
	await frames()
	cast_from(spell([Elements.Type.ICE]), Vector3(-4.0, 0.9, -3.0), Vector3.RIGHT)
	runtime._tick_projectiles(0.5)
	check(float(runtime.env_objects[0]["frozen_remaining"]) > 0.0, "冰法術使場景水窪結冰")
	cast_from(spell([Elements.Type.FIRE]), Vector3(-4.0, 0.9, -3.0), Vector3.RIGHT)
	runtime._physics_process(0.1)
	check(is_zero_approx(float(runtime.env_objects[0]["frozen_remaining"])), "火法術融化結冰水窪")
	cast_from(spell([Elements.Type.FIRE]), Vector3(-4.0, 0.9, -5.5), Vector3.RIGHT)
	for i in 6:
		runtime._physics_process(0.05)
	check(bool(runtime.env_objects[1]["lit"]), "火法術點燃引路火盆")

	var golem := ElementalEnemy.new()
	golem.configure("stone_golem", Vector2(2.5, -3.5), def)
	runtime.add_child(golem)
	runtime.enemies.append(golem)
	await frames()
	check(golem.combat_state.shield_hp > 0.0, "覆甲岩衛開場具石甲護盾")
	cast_from(spell([Elements.Type.WATER, Elements.Type.ARCANE]), Vector3(0.0, 0.9, -3.5), Vector3.RIGHT)
	check(golem.combat_state.shield_element == -1 and golem.combat_state.has_status("mud"), "高壓水束沖融岩衛石甲並化為泥濘")
	cast_from(spell([Elements.Type.FIRE]), Vector3(0.0, 0.9, -3.5), Vector3.RIGHT)
	for i in 5:
		runtime._physics_process(0.05)
	check(golem.combat_state.has_status("petrified"), "噴火將泥濘岩衛烤硬為石化")

	golem.combat_state.reset()
	golem.take_spell([Elements.Type.FIRE], 2)
	check(not golem.combat_state.has_status("burning") and golem.combat_state.health < golem.combat_state.max_health, "大型岩衛第一擊只受直傷")
	golem.take_spell([Elements.Type.FIRE], 2)
	check(golem.combat_state.has_status("burning"), "大型岩衛達標才點燃")

	# S2 單冰寒氣留地緩速與礦車磁力衝撞敵人
	runtime._chill_patches.clear()
	var sentinel := ElementalEnemy.new()
	sentinel.configure("ember_sentinel", Vector2(-1.8, 5.2), def)
	runtime.add_child(sentinel)
	runtime.enemies.append(sentinel)
	await frames()
	cast_from(spell([Elements.Type.ICE]), Vector3(-4.0, 0.9, 5.2), Vector3.RIGHT)
	runtime._physics_process(0.25)
	check(not runtime._chill_patches.is_empty() and sentinel.combat_state.has_status("slow"), "單冰施放留下地面寒氣雲並緩速範圍內敵人")

	def.env_props = [{"kind": "mine_cart", "pos": Vector2(-4.5, 5.2), "yaw": 0.0}]
	runtime.env_objects.clear()
	runtime._setup_env_props()
	await frames()
	var hp_before_ram := sentinel.combat_state.health
	cast_from(spell([Elements.Type.MAGNETISM]), Vector3(-2.5, 0.9, 5.2), Vector3.RIGHT)
	for i in 8:
		runtime._physics_process(0.05)
	check((runtime.env_objects[0]["pos"] as Vector3).x > -3.5 and sentinel.combat_state.health < hp_before_ram - 20.0,
		"磁力拉動鐵礦車滑行並實際衝撞敵人造成重傷")

	# 潮濕與冰凍的畫面掛在各自身上：敵人凍住的冰晶與腳下水窪，玩家濕身時的水窪與滴水。
	sentinel.combat_state.statuses.erase("wet")
	sentinel.combat_state.statuses["frozen"] = 2.0
	sentinel.combat_state.changed.emit()
	check(sentinel._freeze_root.visible and not sentinel._wet_puddle.visible, "敵人凍住時身上包著冰晶")
	sentinel.combat_state.statuses.erase("frozen")
	sentinel.combat_state.statuses["wet"] = 2.0
	sentinel.combat_state.changed.emit()
	check(sentinel._wet_puddle.visible and not sentinel._freeze_root.visible, "敵人潮濕時腳下有水窪")
	player.combat_state.statuses["wet"] = 2.0
	runtime._update_status_fx(0.1)
	check(runtime._player_wet_root.visible, "玩家濕身時腳下有水窪、身上滴水")
	player.combat_state.reset()
	runtime._update_status_fx(0.1)
	check(not runtime._player_wet_root.visible, "玩家乾了以後水窪收起")

	var runtime_ref: WeakRef = weakref(runtime)
	world.free()
	await frames()
	check(runtime_ref.get_ref() == null and get_nodes_in_group("spell_runtime").is_empty(), "移除世界同步清理所有法術、標的與計時器")
	player.free()
	lighting.free()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
