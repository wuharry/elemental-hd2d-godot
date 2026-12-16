extends SceneTree
## godot --headless --path . --script res://tests/enemy_awareness_test.gd

const State := EnemyAwareness.State
var passed := 0
var failed := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _init() -> void:
	for kind in EnemyAwareness.BASE_TIER:
		for level in [-1, 1, 5, 6, 10, 11, 15, 16, 21, 999]:
			var a := EnemyAwareness.new(kind, Vector2.ZERO, {"level": level})
			var base := 1 if kind == "mire_slime" else (2 if kind == "stone_golem" else 3)
			var promotion := int(level >= 6) + int(level >= 11) + int(level >= 16) + int(level >= 21)
			var expected := mini(5, base + promotion)
			var reach: float = [5.5, 7.0, 8.5, 10.0, 11.5][expected - 1]
			_check(a.tier == expected and a.sight_range == reach and a.level >= 1, "%s Lv%d 視距分級" % [kind, level])
			_check(a.in_cone(a.home, Vector2.DOWN * reach) and not a.in_cone(a.home, Vector2.DOWN * (reach + 0.01))
				and not a.in_cone(a.home, Vector2.UP * 0.2), "視距內外和背後盲區")
	var a := EnemyAwareness.new("stone_golem", Vector2.ZERO, {"facing": Vector2.LEFT})
	var front := Vector2.LEFT * 4.0
	var edge := front.rotated(deg_to_rad(49.9))
	_check(a.in_cone(a.home, edge) and not a.in_cone(a.home, front.rotated(deg_to_rad(50.1))), "正面 100 度")
	for n in 60:
		a.advance(1.0 / 60.0, n / 60.0, a.home, edge, false)
	_check(a.state == State.SUSPICIOUS and absf(a.alert - 50.0) < 1, "邊緣短暫目擊不立即鎖定")
	for n in 60:
		a.advance(1.0 / 60.0, 1.0 + n / 60.0, a.home, edge, false)
	_check(a.state == State.CHASE, "邊緣持續兩秒確認")
	a.advance(0.1, 2.1, a.home, Vector2.INF, true)
	_check(a.state == State.SEARCH and a.goal.is_equal_approx(edge) and a.alert < 100.0, "霧中先去舊目擊點")
	var time := a.last_seen_at
	a.investigate(Vector2.RIGHT, 2.2)
	_check(a.clue == Vector2.RIGHT and a.last_seen == edge and a.last_seen_at == time, "聲音不覆蓋目擊位置與時間")
	a.advance(0.1, 2.3, a.home, front, false)
	_check(a.state == State.CHASE and a.last_seen == front, "搜索中重見立即恢復追擊")
	a.advance(0.1, 2.4, front, Vector2.INF, false)
	a.advance(0.4, 2.8, front, Vector2.INF, false)
	a.advance(0.1, 2.9, front, Vector2.INF, false)
	var first := a.goal
	a.advance(0.1, 3.0, first, Vector2.INF, false)
	a.advance(0.4, 3.4, first, Vector2.INF, false)
	a.advance(0.1, 3.5, first, Vector2.INF, false)
	_check(first.is_finite() and a.goal.is_finite() and first.distance_to(a.goal) > 2.0, "目擊點兩側各有一個調查點")
	a.advance(5.0, 8.5, first, Vector2.INF, false)
	_check(a.state == State.RETURN and not a.last_seen.is_finite(), "五秒搜索逾時清除鎖定")
	a.advance(0.1, 8.6, a.home, Vector2.INF, false)
	_check(a.state == State.IDLE and a.facing == Vector2.LEFT, "獨行回位恢復初始面向")
	for i in 100:
		a.investigate(Vector2.RIGHT * 3, 9.0 + i)
		a.advance(0.05, 9.0 + i, a.home, Vector2.INF, false)
	_check(a.state == State.SUSPICIOUS and a.alert < 100 and not a.last_seen.is_finite(), "只聽聲音永遠不鎖定")
	a.advance(0.05, 110, Vector2.RIGHT * 12.0, Vector2.RIGHT * 13, false)
	_check(a.state == State.RETURN and a.goal == Vector2.ZERO, "超出 11.5 公尺強制返回")
	var b := EnemyAwareness.new("mire_slime", Vector2.ZERO, {"patrol": [Vector2.RIGHT]})
	_check(b.resting() and b.patrol.is_empty(), "無群組預設獨行不巡邏")
	var c := EnemyAwareness.new("mire_slime", Vector2.ZERO, {"social": "pack", "group_id": "bank",
		"patrol": [Vector2.RIGHT * 3.0, Vector2.INF, Vector2.UP * 30, Vector2.LEFT], "dwell": 1.0})
	_check(c.patrol.size() == 2 and c.state == State.PATROL, "過遠與非法路點不納入巡邏")
	c.advance(0.1, 0, Vector2.RIGHT * 3, Vector2.INF, false)
	c.advance(0.2, 0.2, Vector2.RIGHT * 3, Vector2.INF, false)
	_check(c.waypoint == 1 and c.pause > 0 and not c.goal.is_finite(), "抵達路點停留再轉身")
	_check(c.investigate(Vector2.ONE, 1, 8) and not c.investigate(Vector2.ZERO, 2, 8) \
		and not c.investigate(Vector2.ZERO, 3, 7) and c.clue == Vector2.ONE, "不重播重複與舊事件")
	c.advance(3.1, 4.1, Vector2.RIGHT * 2, Vector2.INF, false)
	_check(c.waypoint == 0 and c.state == State.RETURN, "調查結束回最近路點")
	print("Enemy awareness: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))
