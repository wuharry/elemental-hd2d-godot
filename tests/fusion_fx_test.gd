extends SceneTree
## godot --headless --path . --script res://tests/fusion_fx_test.gd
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
				_check(is_instance_valid(core) and visual.position.y < 0.0, name + " 外觀初始位置")
				_check(orbiters.size() == (4 if e == E.MAGIC_CRYSTAL else 0), name + " 衛星數")
				visual._process(0.4)
				_check(visual.position.is_zero_approx() and not visual.is_processing(), name + " 浮出後停止更新")
				visual.free()
				fx.raise(e, Vector3.ZERO)
			"beam":
				var end := Vector3(8.0, 1, 0)
				fx.beam(e, Vector3.UP, end)
				fx._process(1.0 / 60)
				_check(fx._segs.any(func(s: Dictionary) -> bool: return s.a == Vector3.UP and s.b == end),
					name + " 光軸兩端對齊實際射線")
			"zone":
				var prior := fx.particle_count()
				fx.zone_ambient(e, Vector3.ZERO, 2.0, 0.5)
				_check(fx.particle_count() > prior, name + " 持續粒子")
			"cone":
				var prior := fx._air.count
				fx.spray(e, Vector3.UP, Vector3.RIGHT, PackedFloat32Array([0.6]), 0.38, 0.2)
				var legal := false
				for i in range(prior, fx._air.count):
					if fx._air.shape[i] == SpellFx.Shape.VAPOR:
						var v := fx._air.vel[i]
						legal = Vector2(v.x, v.z).length() * fx._air.life[i] <= 0.601
						if not legal:
							break
				_check(legal, "蒸汽受遮擋射線限制")
			"pulse":
				for repel in [false, true]:
					var index := fx._air.count
					fx.magnetic_pulse(Vector3.ZERO, 3.5, repel)
					_check((fx._air.pos[index].dot(fx._air.vel[index]) > 0.0) == repel, "磁力粒子方向")
		for frame in 120:
			fx._process(1.0 / 60.0)
		_check(fx.particle_count() == 0 and fx.segment_count() == 0 and fx._warp.count == 0, name + " 全部回收")
	for i in 24:
		fx.magnetic_pulse(Vector3.ZERO, 3.5, i % 2 == 0)
		fx.beam(E.PLASMA, Vector3.UP, Vector3(8, 1, 0))
	fx._process(1.0 / 60.0)
	_check(fx._air.count == SpellFx.MAX_AIR and fx.segment_count() == SpellFx.MAX_SEGMENTS, "壓力測試遵守池上限")
	for frame in 120:
		fx._process(1.0 / 60.0)
	_check(fx.particle_count() == 0 and fx.segment_count() == 0 and fx.get_child_count() == children, "壓力測試回收且沒有新增節點")
	fx.free()
	orbit.free()
	print("fusion fx: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
