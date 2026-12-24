extends SceneTree
## godot --headless --path . --script res://tests/fusion_fx_test.gd
## 融合元素的特效契約：十二種都有出杖與命中、不穿牆、對準射線、構造物登場對拍、會自行消失、不超過容量。
## 蒸汽、霧、木、電漿、水晶、金屬、光、魔晶在寫實柔邊層；毒、熔岩、超導、磁力是像素粒子。
const E := Elements.Type
const Orbit := preload("res://src/player/element_orbit.gd")
const Visual := preload("res://src/world/fusion_structure.gd")
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _run() -> void:
	var fx := SpellFx.new()
	var queue := ElementQueue.new()
	var orbit := Orbit.new(queue)
	root.add_child(fx)
	root.add_child(orbit)
	fx._rng.seed = 2103
	var children := fx.get_child_count()
	for e: int in Elements.FUSED_ICON_ORDER:
		var name := Elements.display_name(e)
		var pair: Array = Elements.INFO[e].ingredients
		queue.add(E.LIFE)
		queue.add(pair[0])
		queue.add(pair[1])
		var before := orbit.active_particle_count()
		_check(queue.fuse_last_two() and orbit.visible_elements() == [E.LIFE, e], name + " 保留前面的槽位")
		_check(orbit.active_particle_count() >= before + 16, name + " 兩色聚合")
		queue.clear()
		_check(orbit.active_particle_count() == 0, name + " 清空殘影")
		fx.muzzle(e, Vector3.UP, Vector3.RIGHT)
		fx.impact(e, Vector3(3, 1, 0))
		_check(fx.particle_count() > 13, name + " 出杖與命中")
		match SpellRules.ATOMIC_CASTS[e].cast_type:
			"structure":
				var visual := Visual.new()
				root.add_child(visual)
				var orbiters: Array[Node3D] = []
				var core := visual.build(e, orbiters)
				# 樹與水晶由地下刺出、鐵柱從上方砸下、魔晶先收攏光點才現形。
				var staged := visual.position.y < 0.0
				if e == E.METAL:
					staged = visual.position.y > 2.0
				elif e == E.MAGIC_CRYSTAL:
					staged = not visual.visible
				_check(is_instance_valid(core) and staged, name + " 外觀初始位置")
				_check(orbiters.size() == (4 if e == E.MAGIC_CRYSTAL else 0), name + " 衛星數")
				visual._process(0.4)
				_check(visual.position.is_zero_approx() and visual.visible and not visual.is_processing(), name + " 到位後停止更新")
				visual.free()
				# 切回像素特效時，本體照原本的方式由地下升起，不砸、不凝聚。
				var plain := Visual.new()
				root.add_child(plain)
				var spare: Array[Node3D] = []
				plain.build(e, spare, false)
				var buried := plain.position.y < 0.0 and plain.visible
				plain._process(0.4)
				_check(buried and plain.position.is_zero_approx() and not plain.is_processing(), name + " 不走柔邊時由地下升起")
				plain.free()
				_check_entrance(fx, e, name)
			"beam":
				var end := Vector3(8.0, 1, 0)
				fx.beam(e, Vector3.UP, end)
				fx._process(1.0 / 60)
				var aligned := fx._segs.any(func(s: Dictionary) -> bool: return s.a == Vector3.UP and s.b == end)
				if fx.is_soft(e):
					aligned = fx.soft_layer()._arcs.any(func(a: SoftFx.Arc) -> bool:
						return a.points[0] == Vector3.UP and a.points[a.points.size() - 1] == end)
				_check(aligned, name + " 光軸兩端對齊實際射線")
			"zone":
				var prior := fx.particle_count()
				fx.zone_ambient(e, Vector3.ZERO, 2.0, 0.5)
				_check(fx.particle_count() > prior, name + " 持續粒子")
				if e == E.MIST:
					_check_mist(fx)
			"cone":
				# 貼牆噴：氣柱與雲團的中心都要停在牆前。先等前面的命中散掉。
				_settle(fx)
				var soft := fx.soft_layer()
				var wall := PackedFloat32Array([1.6, 1.6, 1.6, 1.6, 1.6])
				var reach := 0.0
				for i in 27:
					fx.spray(e, Vector3(0, 0.9, 0), Vector3.RIGHT, wall, 0.38, 1.0 / 60.0)
					fx._process(1.0 / 60.0)
					for m in soft.mote_count():
						var mote: SoftFx.Mote = soft._motes[m]
						if mote.look.kind == SoftFx.Kind.FLAME or mote.look.kind == SoftFx.Kind.SMOKE:
							reach = maxf(reach, mote.at.x)
				_check(reach > 0.8 and reach < 1.6 + 0.35, "蒸汽受遮擋射線限制（最遠 %.2f 公尺）" % reach)
			"pulse":
				for repel in [false, true]:
					var index := fx._air.count
					fx.magnetic_pulse(Vector3.ZERO, 3.5, repel)
					_check((fx._air.pos[index].dot(fx._air.vel[index]) > 0.0) == repel, "磁力粒子方向")
		# 地上的裂縫與焦痕留兩秒多，所以等四秒。
		for frame in 240:
			fx._process(1.0 / 60.0)
		_check(fx.particle_count() == 0 and fx.segment_count() == 0 and fx._warp.count == 0 and fx.soft_layer().is_idle(), name + " 全部回收")
	_check_vines(fx)
	_check_glow(fx)
	var soft := fx.soft_layer()
	for i in 24:
		fx.magnetic_pulse(Vector3.ZERO, 3.5, i % 2 == 0)
		fx.beam(E.SUPERCONDUCT, Vector3.UP, Vector3(8, 1, 0))
		fx.beam(E.PLASMA, Vector3.UP, Vector3(8, 1, 0))
		fx.impact(E.LIGHT, Vector3(8, 1, 0))
		fx.raise(E.CRYSTAL, Vector3(i, 0, 2))
		fx.raise(E.METAL, Vector3(i, 0, 4))
	fx._process(1.0 / 60.0)
	_check(fx._air.count == SpellFx.MAX_AIR and fx._segs.size() == SpellFx.MAX_SEGMENTS,
		"壓力測試遵守像素池上限：空中 %d／%d 顆、線段 %d／%d" % [fx._air.count, SpellFx.MAX_AIR, fx._segs.size(), SpellFx.MAX_SEGMENTS])
	var motes := 0
	var solids := 0
	for frame in 12:
		fx._process(1.0 / 60.0)
		motes = maxi(motes, soft.mote_count())
		solids = maxi(solids, soft.solid_count())
	_check(soft.arc_count() <= SoftFx.MAX_ARCS and motes > 200 and motes <= SoftFx.MAX_MOTES and solids > 40 and solids <= SoftFx.MAX_SOLIDS * 2,
		"壓力測試遵守柔邊層上限：粒子 %d、光帶 %d、碎塊 %d" % [motes, soft.arc_count(), solids])
	for frame in 240:
		fx._process(1.0 / 60.0)
	_check(fx.particle_count() == 0 and fx.segment_count() == 0 and soft.is_idle() and fx.get_child_count() == children, "壓力測試回收且沒有新增節點")
	fx.free()
	orbit.free()
	print("fusion fx: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


## 構造物登場：最亮的一下要落在本體到位的那一格，不是按下去的當下。
func _check_entrance(fx: SpellFx, e: int, name: String) -> void:
	var soft := fx.soft_layer()
	var lands := {E.WOOD: Visual.WOOD_RISE, E.CRYSTAL: Visual.CRYSTAL_RISE, E.METAL: Visual.METAL_FALL, E.MAGIC_CRYSTAL: Visual.ARCANE_GATHER}
	_settle(fx)
	fx.raise(e, Vector3.ZERO)
	fx._process(1.0 / 60.0)
	var early := _flares(soft)
	var seen := soft.mote_count() + soft.solid_count() + soft.arc_count()
	var burst_at := -1.0
	for frame in 30:
		fx._process(1.0 / 60.0)
		if burst_at < 0.0 and _flares(soft) > early:
			burst_at = (frame + 2) / 60.0
	var due: float = lands[e]
	_check(seen > 0 and early == 0 and burst_at > 0.0 and absf(burst_at - due) < 0.07,
		"%s 起手就有動靜，白閃落在本體到位的那一格（%.2f 秒，本體 %.2f 秒）" % [name, burst_at, due])


## 等場上的特效全部消失。
func _settle(fx: SpellFx) -> void:
	for frame in 240:
		fx._process(1.0 / 60.0)


func _flares(soft: SoftFx) -> int:
	var count := 0
	for m in soft.mote_count():
		count += 1 if soft._motes[m].look.kind == SoftFx.Kind.FLARE else 0
	return count


## 霧：落成時鋪滿判定半徑的霧底；光束提前驅散時，畫面跟著在半秒內散掉。
func _check_mist(fx: SpellFx) -> void:
	var soft := fx.soft_layer()
	_settle(fx)
	const RADIUS := 2.4
	var floored := fx.zone_floor(E.MIST, Vector3.ZERO, RADIUS, 6.0)
	var widest := 0.0
	for m in soft.mote_count():
		if soft._motes[m].look.kind == SoftFx.Kind.HAZE:
			widest = maxf(soft._motes[m].size0, soft._motes[m].size1) * 0.5
	_check(floored and widest > RADIUS * 0.95 and widest < RADIUS * 1.2, "霧底鋪到判定半徑（圖框半徑 %.2f／%.2f 公尺）" % [widest, RADIUS])
	# 補霧是隨機到達的，一秒約 15 片、上下差四片；等兩秒半（約 28 片）再數，門檻才不會踩在亂數的邊上。
	for frame in 150:
		fx.zone_ambient(E.MIST, Vector3.ZERO, RADIUS, 1.0 / 60.0)
		fx._process(1.0 / 60.0)
	var thick := soft.mote_count()
	var outside := 0
	for m in soft.mote_count():
		var mote: SoftFx.Mote = soft._motes[m]
		if mote.look.kind == SoftFx.Kind.SMOKE and Vector2(mote.at.x, mote.at.z).length() > RADIUS:
			outside += 1
	_check(thick > 12 and outside == 0, "霧持續補上（%d 片），雲片的中心都在判定半徑內（超出 %d 片）" % [thick, outside])
	# 不再補霧＝被驅散。
	for frame in 36:
		fx._process(1.0 / 60.0)
	_check(soft.mote_count() == 0, "霧被驅散後半秒內散光，實際還剩 %d 片" % soft.mote_count())
	_check(not fx.zone_floor(E.POISON, Vector3.ZERO, 1.5, 5.0), "毒沼仍用像素池面")


## 木的纏繞：藤蔓貼著地面由樹腳爬到目標腳邊，只在第一次長出來；沒有柔邊版的元素交回像素線。
func _check_vines(fx: SpellFx) -> void:
	var soft := fx.soft_layer()
	var tree := Vector3(1, 0, 1)
	var foe := Vector3(3, 0, 2)
	_check(fx.bind(E.WOOD, tree, foe), "木的纏繞由柔邊層畫")
	var reaches := soft._arcs.any(func(a: SoftFx.Arc) -> bool:
		var first := a.points[0]
		var last := a.points[a.points.size() - 1]
		return first.distance_to(tree) < 0.3 and last.distance_to(foe) < 0.3 and a.grow > 0.0)
	var flat := soft._arcs.all(func(a: SoftFx.Arc) -> bool:
		for p in a.points:
			if p.y > 0.4:
				return false
		return true)
	_check(reaches and flat, "藤蔓由樹腳長到目標腳邊，全程貼地")
	# 遊戲裡每半秒續一次。續四秒：一直是同一組三條，不另外再長，也沒有哪一條斷掉。
	var first := soft.arc_count()
	var steady := true
	for beat in 8:
		for frame in 30:
			fx._process(1.0 / 60.0)
		fx.bind(E.WOOD, tree, foe)
		steady = steady and soft.arc_count() == first
	_check(first == 3 and steady, "續纏四秒，藤蔓始終是同一組三條（現在 %d 條）" % soft.arc_count())
	_settle(fx)
	# 有編號的目標被推開 0.6 公尺：藤蔓照新位置重拉，舊的收掉，不會兩組並存。
	var moved := foe + Vector3(0.6, 0, 0)
	fx.bind(E.WOOD, tree, foe, 77)
	for frame in 30:
		fx._process(1.0 / 60.0)
	fx.bind(E.WOOD, tree, moved, 77)
	for frame in 15:
		fx._process(1.0 / 60.0)
	var follows := soft._arcs.any(func(a: SoftFx.Arc) -> bool: return a.points[a.points.size() - 1].distance_to(moved) < 0.3)
	_check(soft.arc_count() == 3 and follows, "目標被推開後藤蔓照新位置重拉，舊的收掉（剩 %d 條）" % soft.arc_count())
	_settle(fx)
	# 兩隻怪擠在一起（相距 0.2 公尺）各有各的藤蔓，不會互搶、每半秒閃一次。
	var pair_steady := true
	for beat in 6:
		fx.bind(E.WOOD, tree, foe, 11)
		fx.bind(E.WOOD, tree, foe + Vector3(0.2, 0, 0), 12)
		pair_steady = pair_steady and soft.arc_count() == 6
		for frame in 30:
			fx._process(1.0 / 60.0)
	_check(pair_steady, "擠在一起的兩個目標各有三條藤蔓（現在 %d 條）" % soft.arc_count())
	_settle(fx)
	# 十二個目標一起被纏住兩秒：每個目標三條，不會越續越多，把雷電的光帶名額吃光。
	for beat in 4:
		for k in 12:
			fx.bind(E.WOOD, tree, tree + Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 12.0) * 1.6, 100 + k)
		for frame in 30:
			fx._process(1.0 / 60.0)
	_check(soft.arc_count() > 20 and soft.arc_count() <= 36, "十二個目標同時被纏住最多佔 36 條光帶，實際 %d 條" % soft.arc_count())
	_check(not fx.bind(E.POISON, tree, foe), "沒有柔邊版的元素交回像素線")
	for frame in 240:
		fx._process(1.0 / 60.0)
	_check(soft.is_idle(), "鬆開後藤蔓收乾淨")


## 魔晶立著時的呼吸光：一直有但很省，儲能時更亮更急。
func _check_glow(fx: SpellFx) -> void:
	var soft := fx.soft_layer()
	var core := Vector3(0, 1.155, 0)
	var peaks := [0, 0]
	for strong in 2:
		var clock := 0.0
		for frame in 180:
			clock += 1.0 / 60.0
			fx.hum(E.MAGIC_CRYSTAL, core, clock, 1.0 / 60.0, strong == 1)
			fx._process(1.0 / 60.0)
			peaks[strong] = maxi(peaks[strong], soft.mote_count())
		for frame in 120:
			fx._process(1.0 / 60.0)
	_check(peaks[0] >= 1 and peaks[0] <= 8 and peaks[1] > peaks[0] and peaks[1] <= 40,
		"魔晶的呼吸光平時最多 %d 顆、儲能時 %d 顆" % [peaks[0], peaks[1]])
	fx.hum(E.POISON, core, 1.0, 1.0 / 60.0)
	_check(soft.is_idle(), "沒有柔邊版的元素不做事")
