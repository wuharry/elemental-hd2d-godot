extends SceneTree
## godot --headless --path . --script res://tools/vfx_lab/check_study.gd
const Study := preload("res://tools/vfx_lab/study_fx.gd")
var failures := 0
var checks := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)


func _run() -> void:
	var trial := Study.new()
	var base := SpellFx.new()
	for fx: SpellFx in [base, trial]:
		root.add_child(fx)
		fx.set_process(false)
		fx.soft_elements.clear()
	var initial := trial.get_child_count()
	var source := Vector3.UP * 0.9
	var destination := source + Vector3.RIGHT * 4.6
	for e in [Elements.Type.LIGHTNING, Elements.Type.PLASMA, Elements.Type.ARCANE]:
		var stats := []
		for fx: SpellFx in [base, trial]:
			fx._rng.seed = 8352
			fx.beam(e, source, destination)
			var peak := 0
			for i in 80:
				fx._process(1.0 / 60.0)
				if i == 0:
					_check(fx._segs.any(func(s: Dictionary) -> bool: return s.a.is_equal_approx(source)), "start")
					_check(fx._segs.any(func(s: Dictionary) -> bool: return s.b.is_equal_approx(destination)), "end")
				peak = maxi(peak, fx.segment_count())
			stats.append(peak)
			_check(fx.segment_count() == 0 and fx.particle_count() == 0, "beam cleanup")
		print(Elements.display_name(e), " peak segments ", stats)
		if e == Elements.Type.ARCANE:
			_check(stats[1] == stats[0], "other beams use original path")
		elif e == Elements.Type.PLASMA:
			# 交織光束已進正式版。固定 4.6 m、60 Hz，兩條路徑都要守住實測峰值。
			_check(stats[0] <= 11 and stats[1] <= 11, "plasma segment budget")
		else:
			_check(stats[1] < stats[0], "reduced segments")
	_check(trial._poses.size() == 16 and trial._poses[0].size() == 9, "ice bake samples")
	_check(not trial._poses[1][0].basis.is_equal_approx(trial._poses[9][0].basis), "ice rotations")
	trial.impact(Elements.Type.ICE, destination, 0.45)
	_check(trial._events.is_empty(), "expired shot skips shards")
	for i in 12:
		trial.impact(Elements.Type.ICE, source + Vector3.RIGHT * i)
	trial._process(1.0 / 60.0)
	_check(trial._events.size() == Study.BURSTS and trial._ice.visible_instance_count == 27, "ice bound")
	for i in 180:
		trial._process(1.0 / 60.0)
	_check(trial._ice.visible_instance_count == 0 and trial._events.is_empty(), "shard cleanup")
	_check(trial.get_child_count() == initial, "no new nodes during impacts")
	trial.free()
	base.free()
	print("VFX study: %d passed, %d failed" % [checks - failures, failures])
	quit(int(failures > 0))
