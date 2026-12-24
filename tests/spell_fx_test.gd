extends SceneTree
## godot --headless --path . --script res://tests/spell_fx_test.gd
## 法術粒子池與雙平台火花契約：固定容量、不逐顆建節點、水反層隔離、HDR <= 1.95、會自行消失。
## 畫面好不好看仍要看 tools/capture.sh 與實機渲染截圖。

## 已經換成寫實柔邊的元素：六種基礎元素與八種融合元素。水、毒、熔岩、超導、磁力仍是像素粒子。
const SOFT_SET: Array[int] = [Elements.Type.FIRE, Elements.Type.LIGHTNING, Elements.Type.ICE,
	Elements.Type.EARTH, Elements.Type.ARCANE, Elements.Type.LIFE,
	Elements.Type.STEAM, Elements.Type.MIST, Elements.Type.WOOD, Elements.Type.PLASMA,
	Elements.Type.CRYSTAL, Elements.Type.METAL, Elements.Type.LIGHT, Elements.Type.MAGIC_CRYSTAL]
## 其中只有起手、飛行與光束在柔邊層的元素：冰的命中、寒氣與領域沿用像素粒子。
const CAST_ONLY: Array[int] = [Elements.Type.ICE]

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


func _check_graphics_profiles() -> void:
	var fp := GraphicsProfile.for_method("forward_plus")
	_check(not fp.is_mobile and fp.supports_gpu_particles and fp.ssao_enabled and fp.ssil_enabled
		and fp.ssr_enabled and fp.volumetric_fog_enabled
		and fp.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		and is_equal_approx(fp.water_reflection_scale, 0.5)
		and fp.spark_collision_enabled and fp.spark_ribbon_shape == RibbonTrailMesh.SHAPE_CROSS
		and is_equal_approx(fp.spark_ribbon_size(), 1.5 / 32.0)
		and fp.spark_fixed_fps == 60,
		"Forward+ profile 保留完整後製、4 級陰影、1.5 體素十字絲帶與地板碰撞")

	var mob := GraphicsProfile.for_method("mobile")
	_check(mob.is_mobile and mob.supports_gpu_particles and not mob.ssao_enabled and not mob.ssil_enabled
		and not mob.ssr_enabled and not mob.volumetric_fog_enabled
		and mob.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		and mob.water_reflection_scale > 0.0 and mob.water_reflection_scale < fp.water_reflection_scale
		and not mob.spark_collision_enabled and mob.spark_ribbon_shape == RibbonTrailMesh.SHAPE_FLAT
		and mob.spark_burst_count < fp.spark_burst_count
		and is_equal_approx(mob.spark_ribbon_size(), 1.45 / 32.0)
		and mob.spark_fixed_fps == 60,
		"Mobile profile 停用不支援的後製與粒子碰撞、降為單面 1.45 體素扁平絲帶並維持 60Hz")

	var compat := GraphicsProfile.for_method("gl_compatibility")
	_check(not compat.supports_gpu_particles and not compat.spark_collision_enabled
		and is_zero_approx(compat.water_reflection_scale) and compat.spark_burst_count == 0,
		"gl_compatibility profile 安全停用 GPU 粒子與水反")

	# Layer 6 (32) 不可落入 WaterReflection.CULL_MASK（避免水面倒影重複畫細碎火花）
	_check((WaterReflection.CULL_MASK & GraphicsProfile.VFX_SPARK_LAYER) == 0
		and GraphicsProfile.VFX_SPARK_LAYER != 2,
		"火花專用層 Layer 6 (32) 避開 Layer 2 主角且不在水面倒影 CULL_MASK 內")

	var clamped := GraphicsProfile.clamp_hdr(Color(4.6, 2.3, 1.15, 1.0))
	_check(is_equal_approx(clamped.r, GraphicsProfile.MAX_HDR)
		and is_equal_approx(clamped.g, GraphicsProfile.MAX_HDR * 0.5)
		and is_equal_approx(clamped.b, GraphicsProfile.MAX_HDR * 0.25),
		"clamp_hdr 等比例壓至 1.95 上限且不偏色")


func _check_profile_variants() -> void:
	# Mobile 實例：單面絲帶、關閉剛體碰撞與地板碰撞盒
	var mob_fx := SpellFx.new(GraphicsProfile.for_method("mobile"))
	root.add_child(mob_fx)
	var mob_floor := mob_fx.get_node("SparkFloorCollider") as GPUParticlesCollisionBox3D
	var mob_spark := mob_fx.get_node("SparkBurst0") as GPUParticles3D
	var mob_proc := mob_spark.process_material as ParticleProcessMaterial
	var mob_ribbon := mob_spark.draw_pass_1 as RibbonTrailMesh
	_check(not mob_floor.visible and mob_proc.collision_mode == ParticleProcessMaterial.COLLISION_DISABLED
		and mob_ribbon.shape == RibbonTrailMesh.SHAPE_FLAT
		and mob_spark.layers == GraphicsProfile.VFX_SPARK_LAYER,
		"Mobile SpellFx 關閉碰撞盒、改單面絲帶並維持 Layer 6 隔離")
	mob_fx.spark_burst(Elements.Type.FIRE, Vector3(1, 0.5, 1), 1.0)
	_check(mob_fx.active_spark_bursts() == 1, "Mobile SpellFx 仍可正常發射火花池")
	mob_fx.free()

	# Compatibility 實例：安全停用、不噴錯不發射
	var compat_fx := SpellFx.new(GraphicsProfile.for_method("gl_compatibility"))
	root.add_child(compat_fx)
	var compat_spark := compat_fx.get_node("SparkBurst0") as GPUParticles3D
	compat_fx.spark_burst(Elements.Type.FIRE, Vector3(1, 0.5, 1), 1.0)
	_check(not compat_spark.visible and compat_fx.active_spark_bursts() == 0,
		"Compatibility SpellFx 安全停用 GPU 火花不報錯")
	compat_fx.free()


## 寫實柔邊層（BLUEPRINT 第 2 節法術例外）：只接管列出的元素、固定容量、不穿牆、手機減量且不折射。
func _check_soft_layer() -> void:
	var fire := Elements.Type.FIRE
	var wall := PackedFloat32Array([1.6, 1.6, 1.6, 1.6, 1.6])
	var counts := {}
	for method: String in ["forward_plus", "mobile", "gl_compatibility"]:
		var fx := SpellFx.new(GraphicsProfile.for_method(method))
		root.add_child(fx)
		var soft := fx.soft_layer()
		var nodes := soft.get_child_count()
		_check(Elements.Type.values().all(func(e: int) -> bool:
			return fx.is_soft(e) == SOFT_SET.has(e) and fx.lands_soft(e) == (SOFT_SET.has(e) and not CAST_ONLY.has(e))),
			"%s 柔邊層接管六種基礎元素與八種融合元素，其中冰只交出起手與飛行" % method)
		fx.spray(fire, Vector3(0, 0.9, 0), Vector3.RIGHT, wall, 0.38, 1.0 / 60.0)
		fx.call("_process", 1.0 / 60.0)
		_check(soft.mote_count() >= 8 and fx.particle_count() == soft.mote_count(), "%s 噴火第一幀就有火鋒，且不再發像素粒子" % method)
		var peak := 0
		var reach := 0.0
		for i in 26:
			fx.spray(fire, Vector3(0, 0.9, 0), Vector3.RIGHT, wall, 0.38, 1.0 / 60.0)
			fx.call("_process", 1.0 / 60.0)
			peak = maxi(peak, soft.mote_count())
			for m in soft.mote_count():
				var mote: SoftFx.Mote = soft._motes[m]
				if mote.look.kind == SoftFx.Kind.FLAME:
					reach = maxf(reach, mote.at.x)
		counts[method] = peak
		_check(reach < 1.6 + 0.35, "%s 貼牆噴火，火舌中心停在牆前（最遠 %.2f 公尺）" % [method, reach])
		# 最壞情況：八個目標同時著火，並連放全部柔邊元素。
		var full := 0
		var arcs := 0
		var solids := 0
		for i in 60:
			for e in SOFT_SET:
				fx.muzzle(e, Vector3.UP, Vector3.RIGHT)
				fx.impact(e, Vector3(2, 0.9, 0))
				fx.beam(e, Vector3.UP, Vector3(6, 1, 0))
				fx.pulse(e, Vector3.ZERO, 1.8)
				fx.trail(e, Vector3(i * 0.2, 1, 0), Vector3.RIGHT, 1.0 / 60.0, 0.2)
			for k in 8:
				fx.burn_body(Vector3(k, 0, 0), 1.2, Vector3.ZERO, true, i / 60.0, 1.0 / 60.0, k == 0)
			fx.zone_floor(fire, Vector3.ZERO, 1.6, 0.5)
			fx.zone_ambient(fire, Vector3.ZERO, 1.6, 1.0 / 60.0)
			fx.call("_process", 1.0 / 60.0)
			full = maxi(full, soft.mote_count())
			arcs = maxi(arcs, soft.arc_count())
			solids = maxi(solids, soft.solid_count())
			if fx.get_node("SoftFx/SoftRefraction").multimesh.visible_instance_count > (0 if method == "mobile" else SoftFx.MAX_REFRACT):
				arcs = 9999
		_check(full > 200 and full <= SoftFx.MAX_MOTES and arcs > 20 and arcs <= SoftFx.MAX_ARCS and soft.get_child_count() == nodes,
			"%s 連放一秒不超過容量也不加節點：粒子 %d、光帶 %d" % [method, full, arcs])
		_check(solids > 20 and solids <= SoftFx.MAX_SOLIDS * (2 if method == "forward_plus" else 1),
			"%s 冰晶與碎石有上限，手機減半：最多 %d 塊" % [method, solids])
		for i in 240:
			fx.call("_process", 1.0 / 60.0)
		_check(soft.is_idle(), "%s 四秒後柔邊層全部清空" % method)
		fx.free()
	_check(counts["mobile"] < counts["forward_plus"] * 0.75, "手機噴火的粒子明顯較少：%d 對 %d" % [counts["mobile"], counts["forward_plus"]])
	_check_low_frame_rate()
	_check_crowded_heads()
	_check_reach()
	_check_debris()
	_check_pixel_split()
	for look_name: String in SoftFx._looks:
		var look: SoftFx.Look = SoftFx._looks[look_name]
		_check(look.opacity <= 1.0 and look.cover <= 1.0 and maxf(look.hue.r, maxf(look.hue.g, look.hue.b)) <= 1.0,
			"柔邊外觀 %s 的色相、遮蔽與不透明度都在 0–1，亮度只由熱度決定" % look_name)


## 玩家靠地上的痕跡判斷範圍，所以畫出來的圈要跟判定半徑一致；飄向目標的光點要真的抵達。
func _check_reach() -> void:
	var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
	root.add_child(fx)
	var soft := fx.soft_layer()
	const RADIUS := 1.8
	for e in SOFT_SET:
		if CAST_ONLY.has(e):
			continue
		var marks := 0
		var widest := 0.0
		fx.pulse(e, Vector3.ZERO, RADIUS)
		for i in 240:
			fx.call("_process", 1.0 / 60.0)
			for m in soft.mote_count():
				var mote: SoftFx.Mote = soft._motes[m]
				if mote.look.kind >= SoftFx.Kind.SCORCH:
					marks += 1
					widest = maxf(widest, Vector2(mote.at.x, mote.at.z).length() + maxf(mote.size0, mote.size1) * 0.5)
		_check(marks > 0 and widest <= RADIUS * 1.35, "%s範圍技的貼地痕跡不超出判定半徑（圖框 %.2f／%.2f 公尺）" % [Elements.display_name(e), widest, RADIUS])
	fx.impact(Elements.Type.LIFE, Vector3(0, 0.9, 0))
	var ring := 0.0
	for m in soft.mote_count():
		if soft._motes[m].look.kind == SoftFx.Kind.GROVE:
			ring = soft._motes[m].size1 * 0.5 * 0.84
	_check(absf(ring - 1.35) < 0.02, "生命命中的藤蔓光環就是 1.35 公尺的治療範圍，實際 %.2f" % ring)
	for i in 240:
		fx.call("_process", 1.0 / 60.0)
	var goal := Vector3(6, 1, 0)
	for shown: int in [60, 30]:
		var seed_mote := soft.waft("seed", Vector3(0, 1, 0), Vector3(3, 2.4, 1), goal, 0.6, 0.1, 0.1)
		var closest := INF
		for i in int(0.6 * shown):
			fx.call("_process", 1.0 / shown)
			closest = minf(closest, seed_mote.at.distance_to(goal))
		_check(closest < 0.45, "每秒 %d 格時生命光點沿弧線飄到目標身上（差 %.2f 公尺）" % [shown, closest])
	fx.free()


## 碎石要有重量：會落地、彈一下、滑行後停住，不穿進地面也不浮在空中。
func _check_debris() -> void:
	var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
	root.add_child(fx)
	var pile: Array = fx.soft_layer()._solids[SoftFx.Solid.ROCK]
	fx.impact(Elements.Type.EARTH, Vector3(0, 0.9, 0))
	var thrown := pile.size()
	var top := 0.0
	var lowest := INF
	for i in 54:
		fx.call("_process", 1.0 / 60.0)
		for c: SoftFx.Shard in pile:
			if c.gravity > 0.0 and c.age > 0.0:
				top = maxf(top, c.at.y)
				lowest = minf(lowest, c.at.y)
	var resting := pile.filter(func(c: SoftFx.Shard) -> bool: return c.gravity > 0.0 and c.at.y < 0.3 and c.velocity.length() < 1.2)
	_check(thrown >= 10 and top > 0.9 and lowest > -0.02 and resting.size() >= 4,
		"土命中崩出 %d 塊，最高 %.1f 公尺，落地後停住 %d 塊" % [thrown, top, resting.size()])
	fx.free()


## 水整套、冰的命中與留在場上的東西定案用像素粒子；冰的起手、冰錐尾跡與冰束在柔邊層。
func _check_pixel_split() -> void:
	var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
	root.add_child(fx)
	var soft := fx.soft_layer()
	var water := Elements.Type.WATER
	var ice := Elements.Type.ICE
	var reaches := PackedFloat32Array([3.0, 4.0, 4.5])
	fx.muzzle(water, Vector3.UP, Vector3.RIGHT)
	fx.cast_circle(water, Vector3.ZERO)
	fx.spray(water, Vector3.UP, Vector3.RIGHT, reaches, 0.38, 0.1)
	fx.trail(water, Vector3.UP, Vector3.RIGHT, 0.1, 0.5)
	fx.impact(water, Vector3(2, 0.9, 0))
	fx.beam(water, Vector3.UP, Vector3(4, 1, 0))
	fx.pulse(water, Vector3.ZERO, 1.4)
	fx.call("_process", 1.0 / 60.0)
	_check(soft.spell(water) == null and soft.is_idle() and fx._air.count > 40 and fx._ground.count > 0 and fx._segs.size() > 0
		and not fx.zone_floor(water, Vector3.ZERO, 1.6, 2.0),
		"水的出杖、噴射、命中、水束與範圍全是像素粒子（空中 %d 顆、貼地 %d 片），柔邊層沒有東西" % [fx._air.count, fx._ground.count])
	_check(fx.active_spark_bursts() == 1, "水的命中沿用原本的飛濺火花池，實際 %d 格" % fx.active_spark_bursts())
	for i in 240:
		fx.call("_process", 1.0 / 60.0)
	fx.impact(ice, Vector3(2, 0.9, 0))
	fx.pulse(ice, Vector3.ZERO, 1.4)
	fx.zone_ambient(ice, Vector3.ZERO, 1.5, 0.1)
	var floored := fx.zone_floor(ice, Vector3.ZERO, 1.6, 2.0)
	fx.call("_process", 1.0 / 60.0)
	_check(not floored and soft.is_idle() and fx._air.count > 30 and fx._ground.count > 0,
		"冰的命中、寒氣與領域是像素粒子（空中 %d 顆），領域沿用像素池面，柔邊層沒有東西" % fx._air.count)
	for i in 240:
		fx.call("_process", 1.0 / 60.0)
	fx.muzzle(ice, Vector3.UP, Vector3.RIGHT)
	fx.cast_circle(ice, Vector3.ZERO)
	fx.trail(ice, Vector3.UP, Vector3.RIGHT, 1.0 / 60.0, 0.3)
	fx.beam(ice, Vector3.UP, Vector3(4, 1, 0))
	fx.call("_process", 1.0 / 60.0)
	_check(soft.mote_count() > 20 and soft.solid_count() > 5 and soft.arc_count() >= 3 and fx._air.count == 0 and fx._ground.count == 0 and fx._segs.is_empty(),
		"冰的起手、冰錐尾跡與冰束在柔邊層（粒子 %d、冰晶 %d、光帶 %d），不發像素粒子" % [soft.mote_count(), soft.solid_count(), soft.arc_count()])
	for e in SOFT_SET:
		if not CAST_ONLY.has(e):
			fx.impact(e, Vector3(-2, 0.9, 0))
	fx.call("_process", 1.0 / 60.0)
	_check(fx.active_spark_bursts() == 0, "柔邊命中的十三種元素都不噴放射狀的直線火花，實際 %d 格" % fx.active_spark_bursts())
	fx.free()


## 大混戰把粒子用完時，敵人射來的火球與雷球仍要看得見。
func _check_crowded_heads() -> void:
	for e: int in [Elements.Type.FIRE, Elements.Type.LIGHTNING]:
		var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
		root.add_child(fx)
		var soft := fx.soft_layer()
		var peak := 0
		var hidden := 0
		for i in 90:
			for k in 3:
				fx.impact(Elements.Type.FIRE, Vector3(3, 0.6, k * 2))
			for k in 4:
				fx.trail(e, Vector3(k, 0.9, -6 + i * 0.1), Vector3.BACK, 1.0 / 60.0, 0.1)
			fx.call("_process", 1.0 / 60.0)
			peak = maxi(peak, soft.mote_count())
			var heads := 0
			for m in soft.mote_count():
				var mote: SoftFx.Mote = soft._motes[m]
				if mote.look.kind == SoftFx.Kind.BLAST and mote.look.vital and mote.age < 0.02:
					heads += 1
			hidden += 1 if heads < 4 else 0
		_check(peak > SoftFx.MAX_MOTES - SoftFx.HEAD_ROOM and hidden == 0,
			"粒子用完時（最多 %d 顆）四顆%s球的彈頭每幀都在，缺了 %d 幀" % [peak, "火" if e == Elements.Type.FIRE else "雷", hidden])
		fx.free()


## 手機掉到 30、20 格時，物理仍是 60 格：彈頭要照樣畫得出來，身上的火不能忽疏忽密。
func _check_low_frame_rate() -> void:
	var step := 1.0 / 60.0
	for shown: int in [60, 30, 20]:
		var ticks := 60 / shown
		var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
		root.add_child(fx)
		var soft := fx.soft_layer()
		for e: int in [Elements.Type.LIGHTNING, Elements.Type.FIRE]:
			for i in ticks:
				fx.trail(e, Vector3(i * 0.2, 1, 0), Vector3.RIGHT, step, 0.2)
			fx.call("_process", 1.0 / shown)
			var core := 0.0
			for m in soft.mote_count():
				var mote: SoftFx.Mote = soft._motes[m]
				if mote.look.kind == SoftFx.Kind.BLAST:
					core = maxf(core, 1.0 - mote.age / mote.life)
			_check(core > 0.5, "每秒 %d 格時%s球的本體第一幀還有過半的壽命（%.2f）" % [shown, "雷" if e == Elements.Type.LIGHTNING else "火", core])
			for i in 240:
				fx.call("_process", step)
		# 三個站位的補火拍子不同，平均數量都要接近 60 格時的樣子。
		var clock := 0.0
		for spot: float in [0.0, 0.9, 1.7]:
			var total := 0.0
			for frame in shown * 4:
				for i in ticks:
					clock += step
					fx.burn_body(Vector3(spot, 0, 0), 1.5, Vector3.ZERO, false, clock, step, true)
				fx.call("_process", 1.0 / shown)
				if frame >= shown:
					for m in soft.mote_count():
						total += 1.0 if soft._motes[m].look.kind == SoftFx.Kind.TONGUE else 0.0
			var average := total / (shown * 3)
			_check(average > 15.0 and average < 23.0, "每秒 %d 格時身上的火苗平均 %.1f 撮，站在哪裡都差不多" % [shown, average])
			for i in 120:
				fx.call("_process", step)
		fx.free()


func _check_reactions() -> void:
	var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
	root.add_child(fx)
	var at := Vector3(0, 0.9, 0)
	fx.reaction(at, "wet+armor_melted")
	_check(fx._air.count == SpellFx.MUD_CLODS, "石甲化泥只掉泥塊，不冒滅火的白煙（%d 顆）" % fx._air.count)
	var before := fx._air.count
	fx.reaction(at, "melted")
	_check(fx._air.count == before + 5, "融冰照舊冒五團白汽")
	before = fx._air.count
	fx.reaction(at, "crust_shattered")
	_check(fx._air.count == before + 9, "破殼只濺一次碎石，不因名稱裡有 shattered 重複")
	before = fx._air.count
	fx.reaction(at, "wet+burning")
	_check(fx._air.count == before, "沒有轉換的反應不播特效")
	fx.free()


func _run() -> void:
	_check_graphics_profiles()
	_check_profile_variants()
	_check_soft_layer()
	_check_reactions()

	var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
	root.add_child(fx)
	var expected_nodes := 4 + SpellFx.MAX_LIGHTS + SpellFx.MAX_SPARK_BURSTS + 1 + 1
	var nodes := fx.get_child_count()
	_check(nodes == expected_nodes, "四個 MultiMesh、固定閃光燈、火花池、地板碰撞盒與柔邊層共 %d 個子節點，實際 %d" % [expected_nodes, nodes])
	for light: Node in fx.get_children():
		if light is OmniLight3D:
			_check(not light.shadow_enabled and light.light_volumetric_fog_energy == 0.0
				and light.is_in_group("magic_lights") and not light.visible,
				"%s 無陰影、不進體積霧、登記魔法光、平時關閉" % light.name)

	var floor_box := fx.get_node("SparkFloorCollider") as GPUParticlesCollisionBox3D
	_check(floor_box.visible and is_equal_approx(floor_box.size.y, SpellFx.SPARK_FLOOR_THICKNESS)
		and is_equal_approx(floor_box.position.y + floor_box.size.y * 0.5, 0.0),
		"Forward+ 地板粒子碰撞盒厚 2.0m 且頂面精準貼齊地面 y=0")

	var all_sparks_valid := true
	var shared_mat: Material = null
	for i in SpellFx.MAX_SPARK_BURSTS:
		var sp := fx.get_node("SparkBurst%d" % i) as GPUParticles3D
		var ribbon := sp.draw_pass_1 as RibbonTrailMesh
		var proc := sp.process_material as ParticleProcessMaterial
		if shared_mat == null and ribbon != null:
			shared_mat = ribbon.material
		if sp.layers != GraphicsProfile.VFX_SPARK_LAYER \
			or sp.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
			or ribbon == null or ribbon.shape != RibbonTrailMesh.SHAPE_CROSS \
			or not is_equal_approx(ribbon.size, 1.5 / 32.0) \
			or ribbon.material != shared_mat \
			or proc == null or proc.collision_mode != ParticleProcessMaterial.COLLISION_RIGID:
			all_sparks_valid = false
	_check(all_sparks_valid, "全部 %d 格火花池共用單一材質、對齊 1.5 體素寬、啟用剛體彈跳與 Layer 6" % SpellFx.MAX_SPARK_BURSTS)

	var all_hdr_safe := true
	for e in Elements.Type.size():
		_check(SpellFx.palette(e).size() == 2, "%s 有主色與亮色" % Elements.display_name(e))
		var ramp := SpellFx.spark_ramp(e)
		if ramp.size() != 4:
			all_hdr_safe = false
		for c: Color in ramp:
			if c.r > GraphicsProfile.MAX_HDR + 0.0001 or c.g > GraphicsProfile.MAX_HDR + 0.0001 \
				or c.b > GraphicsProfile.MAX_HDR + 0.0001 or c.r < 0.0 or c.g < 0.0 or c.b < 0.0:
				all_hdr_safe = false
		fx.muzzle(e, Vector3.UP, Vector3.RIGHT)
		fx.cast_circle(e, Vector3.ZERO)
		fx.impact(e, Vector3(2, 0.9, 0))
		fx.beam(e, Vector3.UP, Vector3(4, 1, 0))
		fx.pulse(e, Vector3.ZERO, 1.4)
		fx.raise(e, Vector3(1, 0, 1))
		fx.trail(e, Vector3.UP, Vector3.RIGHT, 0.1, 0.5)
		fx.zone_ambient(e, Vector3.ZERO, 1.5, 0.1)
		fx.spray(e, Vector3.UP, Vector3.RIGHT, PackedFloat32Array([3.0, 4.0, 4.5]), 0.38, 0.1)
		fx.call("_process", 1.0 / 60.0)
	_check(all_hdr_safe, "19 種元素的火花色階全數 <= 1.95（雙平台 HDR 安全上限）")
	_check(fx.particle_count() > 0 and fx.segment_count() > 0, "各元素的特效確實發出粒子與光束線段")
	_check(fx.active_spark_bursts() == 2, "火花池只剩水與冰的命中在用，實際 %d 格" % fx.active_spark_bursts())
	_check(fx.particle_count() <= SpellFx.MAX_AIR + SpellFx.MAX_GROUND + SoftFx.MAX_MOTES
		and fx.segment_count() <= SpellFx.MAX_SEGMENTS + SoftFx.MAX_ARCS
		and fx.active_spark_bursts() <= SpellFx.MAX_SPARK_BURSTS,
		"19 種元素同時全放也不超過容量：粒子 %d、線段 %d、火花池 %d" % [fx.particle_count(), fx.segment_count(), fx.active_spark_bursts()])
	_check(fx.get_child_count() == nodes, "發射特效不新增節點")

	var air := fx.get_node("AirParticles") as MultiMeshInstance3D
	_check(air.multimesh.visible_instance_count <= SpellFx.MAX_AIR and air.multimesh.mesh is QuadMesh,
		"空中粒子是面片實例，顯示數量受上限約束")
	_check((fx.get_node("BeamSegments") as MultiMeshInstance3D).multimesh.mesh is BoxMesh, "光束線段是方塊實例（A3）")
	for i in 240:
		fx.call("_process", 1.0 / 60.0)
	_check(fx.particle_count() == 0 and fx.segment_count() == 0 and fx.active_spark_bursts() == 0,
		"四秒後全部自行消失，實際剩 %d 顆、%d 段、%d 格火花" % [fx.particle_count(), fx.segment_count(), fx.active_spark_bursts()])
	_check(fx.get_children().all(func(n: Node) -> bool: return not (n is OmniLight3D) or not (n as OmniLight3D).visible),
		"閃光結束後燈全部關閉")
	_check(fx.get_children().all(func(n: Node) -> bool: return not (n is GPUParticles3D) or not (n as GPUParticles3D).emitting),
		"火花爆發結束後全部粒子發射器停止發射")
	for path: String in ["res://shaders/fx_particle.gdshader", "res://shaders/fx_beam.gdshader", "res://shaders/spell_orb.gdshader"]:
		var text := FileAccess.get_file_as_string(path)
		_check(not text.contains("blend_add") and not text.contains("blend_mix"), "%s 不用半透明混色（淡出走像素抖動）" % path.get_file())
	fx.free()
	print("spell fx: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
