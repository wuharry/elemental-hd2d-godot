extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/player_motion_test.gd
## 真實角色與實體牆面，依序切換物理頻率。平地與冰上都沿同一條路測試。
const ROLL := PhysicalCombat.Action.ROLL
var player := Player.new()
var ice := false
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", Engine.physics_ticks_per_second, " Hz ", label)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _reset() -> void:
	ice = false
	player.cancel_physical()
	player.physical.cooldowns.fill(0.0)
	player.physical_step_allowed = Callable()
	player.combat_state.reset()
	player.move_input = Vector2.ZERO
	player.aim_input = Vector2.ZERO
	player.position = Vector3.ZERO
	player.aim_dir = Vector3.RIGHT
	player.velocity = Vector3.ZERO


func _ground(hz: int) -> void:
	_reset()
	player.move_input = Vector2.RIGHT
	await _ticks(1)
	_check(player.velocity.x > 0.0 and player.velocity.x < Player.SPEED, "第一幀立刻起步，還沒全速")
	await _ticks(hz / 2 - 1)
	var start := player.position.x
	_check(absf(start - 2.34) < 0.003, "半秒含起步距離 %.3f" % start)
	player.move_input = Vector2.ZERO
	await _ticks(hz / 5)
	var coast := player.position.x - start
	_check(absf(coast - 0.08667) < 0.003 and not player._was_moving, "平地收步距離 %.3f" % coast)
	player.move_input = Vector2(1, 1)
	await _ticks(hz / 5)
	_check(absf(player.velocity.length() - Player.SPEED) < 0.01, "斜向輸入限速")
	var old := player.velocity
	player.move_input = -player.move_input
	await _ticks(1)
	_check(player.velocity.dot(old.normalized()) > -Player.SPEED * 0.5, "反向先卸力")
	await _ticks(hz / 10)
	_check(player.velocity.dot(old.normalized()) < -5.19, "反向很快跟手")
	player.combat_state.statuses["slow"] = 1.0
	await _ticks(1)
	_check(player.velocity.length() < 2.61, "緩速立即生效")
	player.combat_state.statuses["frozen"] = 1.0
	var frozen := player.position
	await _ticks(3)
	_check(player.position.distance_to(frozen) < 0.003, "冰凍不續滑")


func _ice_and_wall(hz: int) -> void:
	_reset()
	ice = true
	player.move_input = Vector2.RIGHT
	await _ticks(hz / 2)
	var start := player.position.x
	player.move_input = Vector2.ZERO
	await _ticks(1)
	_check(player.gliding and not player._was_moving, "放手後身體滑行，腳不空踏")
	await _ticks(hz / 3 - 1)
	_check(not player.gliding, "滑行結束解除標記")
	var glide := player.position.x - start
	_check(absf(glide - 0.8) < 0.003 and not player._was_moving, "冰上慣性 %.3f" % glide)
	player.move_input = Vector2.RIGHT
	await _ticks(hz / 2)
	_check(player.position.x < 4.61 and absf(player.velocity.x) < 0.01 and not player._was_moving, "冰面貼牆沒有蓄速或空踏")
	player.move_input = Vector2(1, 1)
	# 0.30 秒在三個更新頻率都是整數幀。
	await _ticks(3 * hz / 10)
	print("%d Hz wall slide %s" % [hz,player.position])
	_check(player.position.x < 4.61 and player.position.z > 0.4, "貼牆保留切向移動 %s" % player.position)
	player.cancel_physical()
	player.move_input = Vector2.ZERO
	var at := player.position
	await _ticks(2)
	_check(at.distance_to(player.position) < 0.003, "中斷清除舊慣性")


func _roll(hz: int) -> void:
	_reset()
	ice = true
	_check(player.request_physical(ROLL), "冰上翻滾")
	await _ticks(hz / 10)
	var middle := player.position.x
	_check(player.physical.evading() and not player.weapon.visible, "過肩收刀")
	await _ticks(hz / 10)
	var landing := player.position.x
	_check(not player.physical.evading() and landing < 2.5, "落地前先結束閃避")
	await _ticks(hz / 5)
	_check(absf(player.position.x - 2.5) < 0.003 and player.weapon.visible, "冰上不額外增加翻滾距離")
	print("%d Hz roll %.4f / %.4f / %.4f" % [hz, middle, landing, player.position.x])
	_reset()
	player.position.x = 3.7
	player.request_physical(ROLL)
	await _ticks(hz / 3)
	_check(player.position.x > 4.52 and player.position.x < 4.61, "遇牆停在接觸處")
	_reset()
	player.physical_step_allowed = func(at: Vector3) -> bool: return at.x < 0.7 or at.x > 0.82
	player.request_physical(ROLL)
	await _ticks(hz / 3)
	_check(player.position.x >= 0.59 and player.position.x < 0.7, "不跨越狹窄缺口")


func _run() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	Build.collider(arena, Vector3(30, 0.2, 30), Vector3(0, -0.1, 0))
	Build.collider(arena, Vector3(0.1, 2, 10), Vector3(5, 1, 0))
	player.accept_keyboard = false
	player.set_physical_enabled(true)
	player.on_ice = func(_at: Vector3) -> bool: return ice
	arena.add_child(player)
	await _ticks(3)
	_check(not player.motion_3d, "一般開局不啟用 3D")
	player.move_input = Vector2.RIGHT
	await _ticks(1)
	_check(is_equal_approx(player.velocity.x,Player.SPEED),"像素版維持立即全速")
	player.move_input = Vector2.ZERO
	await _ticks(1)
	_check(is_zero_approx(player.velocity.x),"像素版維持即停")
	_reset()
	player.request_physical(ROLL)
	await _ticks(6)
	_check(absf(player.position.x-2.5/1.8)<.003,"像素版維持 0.18 秒等速翻滾")
	player.motion_3d = true
	await _ticks(14)
	_check(absf(player.position.x-2.5)<.003,"切換外觀不會重算已經開始的翻滾")
	_reset()
	for hz: int in [30, 60, 120]:
		Engine.physics_ticks_per_second = hz
		await _ticks(3)
		await _ground(hz)
		await _ice_and_wall(hz)
		await _roll(hz)
	Engine.physics_ticks_per_second = 60
	arena.free()
	print("Player motion: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))
