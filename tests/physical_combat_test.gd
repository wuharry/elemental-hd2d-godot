extends SceneTree
## 純規則，涵蓋出手到收招、不同物理步長、輸入及共用減傷。

const Action := PhysicalCombat.Action
var passed := 0
var failed := 0


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _init() -> void:
	_combo()
	_skills()
	_confirmation()
	_damage()
	print("Physical combat: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))


func _combo() -> void:
	var c := PhysicalCombat.new()
	check(not c.begin(-1, Vector3.BACK) and not c.begin(Action.RUSH, Vector3.ZERO), "無效指令不出手")
	check(c.begin(Action.ATTACK, Vector3.RIGHT) and c.combo == 1 and c.damage() == 7, "普攻起手")
	check(c.covers(Vector3.RIGHT * 1.7) and not c.covers(Vector3.RIGHT * 1.8), "近戰距離邊界")
	check(not c.covers(Vector3.LEFT) and not c.covers(Vector3.BACK), "普攻不打背後及側面")
	check(not c.advance(0.09) and c.advance(0.02), "跨過命中點才結算")
	check(not c.begin(Action.ATTACK, Vector3.LEFT), "過早輸入不連段")
	c.advance(0.1)
	check(c.begin(Action.ATTACK, Vector3.LEFT) and c.direction == Vector3.RIGHT, "收招末段預約不改方向")
	check(not c.begin(Action.ATTACK, Vector3.RIGHT) and not c.begin(Action.HEAVY, Vector3.LEFT), "不能連存或取消收招")
	check(not c.advance(0.12) and c.combo == 2 and c.damage() == 9 and c.direction == Vector3.LEFT, "第二段反向")
	c.advance(0.15)
	c.advance(0.2)
	check(c.begin(Action.ATTACK, Vector3.LEFT) and c.combo == 3 and c.damage() == 11, "第三段傷害")
	c.advance(0.12)
	c.advance(0.23)
	check(c.begin(Action.ATTACK, Vector3.LEFT) and c.combo == 1, "第四次回到第一段")
	c.advance(0.11)
	c.advance(0.7)
	check(c.combo == 0, "超時清除連段提示")
	check(c.begin(Action.ATTACK, Vector3.LEFT) and c.combo == 1, "中斷後重來")
	c.advance(0.22)
	c.begin(Action.ATTACK, Vector3.LEFT)
	c.cancel()
	check(not c.advance(1.0) and c.action == PhysicalCombat.IDLE, "取消時清除預約")


func _skills() -> void:
	for fps in [30, 60, 120]:
		for action in [Action.RUSH, Action.SPIN, Action.HEAVY, Action.DODGE]:
			var c := PhysicalCombat.new()
			c.begin(action, Vector3.RIGHT)
			var distance := 0.0
			var contacts := 0
			for i in fps:
				distance += c.travel(1.0 / fps)
				if c.advance(1.0 / fps):
					contacts += 1
			var expected := 3.1 if action == Action.RUSH else (2.5 if action == Action.DODGE else 0.0)
			check(is_equal_approx(distance, expected), "%d Hz 動作 %d 位移" % [fps, action])
			check(contacts == 1 and c.action == PhysicalCombat.IDLE, "%d Hz 動作 %d 只觸發一次" % [fps, action])
			check(not c.begin(action, Vector3.RIGHT), "技能獨立冷卻")
			c.advance(3.0)
			check(c.begin(action, Vector3.RIGHT), "冷卻後可再施放")
	var c := PhysicalCombat.new()
	c.begin(Action.ATTACK, Vector3.RIGHT)
	for i in 5:
		c.advance(1.0 / 60)
	check(c.advance(1.0 / 60), "60 Hz 第六幀準時命中")
	c.cancel()
	c.begin(Action.DODGE, Vector3.LEFT)
	check(c.evading() and not c.covers(Vector3.LEFT), "閃避起始無傷害判定")
	c.advance(0.16)
	check(not c.evading() and c.action == Action.DODGE, "閃避後段可受擊")
	c.cancel()
	check(not c.begin(Action.DODGE, Vector3.LEFT) and c.begin(Action.SPIN, Vector3.LEFT), "取消不洗冷卻")
	check(c.covers(Vector3.RIGHT * 2.2) and not c.covers(Vector3.RIGHT * 2.3), "迴旋斬全向但有限距離")


func _confirmation() -> void:
	var c := PhysicalCombat.new()
	check(not c.begin(Action.EXECUTE, Vector3.RIGHT), "處決不可直接下指令")
	c.begin(Action.HEAVY, Vector3.RIGHT)
	c.advance(0.35)
	c.offer_execution(42)
	c.in_reach = true
	c.target_direction = Vector3.BACK
	check(c.prompt_id() == 0 and not c.begin(Action.ATTACK, Vector3.RIGHT, 42), "重擊收招時不可偷跑")
	c.advance(0.32)
	check(c.prompt_id() == 42 and not c.begin(Action.ATTACK, Vector3.RIGHT), "舊普攻不得升格")
	check(not c.begin(Action.ATTACK, Vector3.RIGHT, 43), "不可換人")
	c.in_reach = false
	check(c.prompt_id() == 0 and not c.begin(Action.ATTACK, Vector3.RIGHT, 42), "離開範圍")
	c.in_reach = true
	check(c.begin(Action.ATTACK, Vector3.RIGHT, 42) and c.action == Action.EXECUTE and c.direction == Vector3.BACK, "確認同一隻並朝向牠")
	c.cancel()
	check(c.target_id == 0 and c.prompt_id() == 0, "切圖取消處決")
	c.offer_execution(45)
	c.in_reach = true
	c.advance(2.21)
	check(c.target_id == 0 and not c.begin(Action.ATTACK, Vector3.RIGHT, 45), "超時後舊按壓不能出招")


func _damage() -> void:
	var state := CombatState.new()
	check(state.apply_physical(INF) == 0 and state.apply_physical(-4.0) == 0 and state.health == 100, "拒絕非法傷害")
	state.activate_shield(Elements.Type.EARTH)
	check(is_equal_approx(state.apply_physical(10), 2) and state.shield_hp == 40, "石甲減傷並消耗耐久")
	state.apply_physical(50)
	check(not state.has_stone_armor() and not state.has_status("wet"), "破甲不製造水蝕反應")
	state.statuses["petrified"] = 4.0
	check(state.apply_physical(10) == 4 and state.has_status("petrified"), "石化減傷不破殼")
	state.reset()
	state.statuses["frozen"] = 4.0
	check(state.apply_physical(10) == 10 and state.has_status("frozen"), "物理命中保留冰凍")
	check(state.apply_physical(120) == 90 and state.apply_physical(5) == 0 and state.health == 0, "不重複結算死亡")
