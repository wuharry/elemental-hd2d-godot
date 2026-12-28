extends SceneTree
## godot --headless --path . --script res://tools/tide_mage/wizard_trail_test.gd
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const Trail := preload("res://tools/tide_mage/wizard_trail.gd")
const Action := PhysicalCombat.Action

var player := Player.new()
var wizard := Wizard.new()
var trail := Trail.new()
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error(label)


func _pose(action: int, elapsed: float, dt: float, combo := 1) -> void:
	player.physical.action = action
	player.physical.elapsed = elapsed
	player.physical.combo = combo
	wizard.sword_action = action
	wizard.combo = combo
	var move: Dictionary = PhysicalCombat.MOVES[action]
	var phase := .5 * inverse_lerp(0., move.hit, elapsed) if elapsed < move.hit \
			else .5 + .5 * inverse_lerp(move.hit, move.total, elapsed)
	wizard.pose(elapsed, 0., 0., phase, 0.)
	trail.advance(wizard, player, dt)


func _sweep(action: int, hz: int) -> void:
	trail.reset()
	var move: Dictionary = PhysicalCombat.MOVES[action]
	var dt := 1. / hz
	var first := true
	var max_error := 0.
	var peak_count := 0
	var at_impact := false
	for i in ceili(move.total * hz):
		var elapsed := i * dt
		if action == Action.RUSH:
			player.position.x = 4. + minf(1., elapsed / .18) * 3.1
		_pose(action, elapsed, dt)
		if not trail.visible:
			continue
		var points: PackedVector3Array = trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if first:
			_check(points.size() >= 4 and points.size() % 2 == 0, "完整的銀刃帶")
			first = false
		max_error = maxf(max_error, points[-1].distance_to(wizard.wand.tip()))
		max_error = maxf(max_error, points[-2].distance_to(wizard.wand.to_global(Trail.EDGE_ROOT)))
		peak_count = maxi(peak_count, points.size())
		if elapsed >= move.hit and elapsed < move.hit + dt:
			at_impact = true
	var label := "%s %d Hz" % [move.name, hz]
	_check(at_impact and not first, label + " 空揮命中時刻可見")
	_check(max_error < .001, label + " 銀刃兩端吻合，偏差 %f m" % max_error)
	_check(peak_count <= Trail.LIMIT * 12, label + " 頂點有上限")
	_pose(action, move.total - .001, dt)
	_check(not trail.visible and trail.mesh.get_surface_count() == 0, label + " 收刀消退")


func _run() -> void:
	player.accept_keyboard = false
	player.position = Vector3(4., .3, 2.)
	player.set_physical_enabled(true)
	player.motion_3d = true
	root.add_child(player)
	wizard.scale = Vector3.ONE*Wizard.SIZE
	player.add_child(wizard)
	wizard.change_costume(Wizard.Look.MOON)
	player.add_child(trail)
	_check(trail.top_level and trail.global_transform.is_equal_approx(Transform3D.IDENTITY),
		"玩家移動時刀跡留在世界座標")
	_check(not trail.visible and trail.layers == 2 and trail.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"初始隱藏、無投影、使用角色層")
	for hz: int in [30, 60, 120]:
		for action: int in [Action.ATTACK, Action.HEAVY, Action.SPIN, Action.RUSH, Action.EXECUTE]:
			_sweep(action, hz)
	const DT := 1. / 60.
	_pose(Action.ATTACK, .08, DT)
	_pose(Action.ATTACK, .1, DT)
	var count := trail._history.size()
	trail.advance(wizard, player, DT)
	_check(trail.visible and count == trail._history.size(), "同一物理幀重繪不重複記錄")
	wizard.rotation.y += .04
	trail.advance(wizard, player, DT)
	var points: PackedVector3Array = trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_check(count == trail._history.size() and points[-1].distance_to(wizard.wand.tip()) < .001,
		"同一物理幀轉身，亮線仍貼合刀尖")
	player.position.z += 2.
	_pose(Action.ATTACK, .12, DT)
	_check(not trail.visible, "位置跳轉不連線")
	_pose(Action.ATTACK, .14, DT)
	player.camera_pitch_deg = 14.
	_pose(Action.ATTACK, .16, DT)
	_check(not trail.visible, "鏡位改變清除舊刀跡")
	_pose(Action.ATTACK, .08, DT, 2)
	_check(not trail.visible, "反手連段重啟")
	_pose(Action.ATTACK, .1, DT, 2)
	_check(trail.visible, "反手連段有新刀跡")
	player.motion_3d = false
	trail.advance(wizard, player, DT)
	_check(not trail.visible and trail.mesh.get_surface_count() == 0, "切回像素不留 3D 刀跡")
	player.motion_3d = true
	_pose(Action.ATTACK, .08, DT)
	_pose(Action.ATTACK, .1, DT)
	player.physical.action = Action.ROLL
	trail.advance(wizard, player, DT)
	_check(not trail.visible, "翻滾中斷")
	wizard.change_costume(Wizard.Look.VIOLET)
	_pose(Action.HEAVY, .29, DT)
	_pose(Action.HEAVY, .34, DT)
	_check(not trail.visible, "換成法杖不產生刀跡")
	player.free()
	print("Wizard trail: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))
