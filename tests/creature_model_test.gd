extends SceneTree
## godot --headless --path . --script res://tests/creature_model_test.gd
## 四種怪物都是像素紙片：同種共用貼圖，各自的圖格、朝向與外層分開。
const Sheet := preload("res://src/world/creature_sprite.gd")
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


func _spawn(kind: String, x: float) -> ElementalEnemy:
	var enemy := ElementalEnemy.new()
	enemy.configure(kind, Vector2(x, 0), SceneDef.new())
	root.add_child(enemy)
	return enemy


func _run() -> void:
	for kind: String in ["mire_slime", "stone_golem", "frost_sentinel", "ember_sentinel"]:
		var a := _spawn(kind, -3)
		var b := _spawn(kind, 3)
		var body: Sheet = a._body
		var other: Sheet = b._body
		var sheet: Dictionary = Sheet.SHEETS[kind]
		var cell: Vector2i = sheet.frame
		var art: Texture2D = body.sprite.texture
		_check(art == other.sprite.texture and body._mat != other._mat, kind + " 共用貼圖，各自一份材質")
		_check(art.get_size() == Vector2(cell * Vector2i(sheet.columns, sheet.rows)), kind + " 圖集尺寸符合欄列設定")
		_check(is_equal_approx(body.sprite.pixel_size, Player.PIXEL) and body.sprite.scale.x == 1.0, kind + " 與主角同一像素密度")
		for suffix: String in ["_n", "_m"]:
			var map: Texture2D = load("res://assets/creatures/%s%s.png" % [kind, suffix])
			_check(map != null and map.get_size() == art.get_size(), kind + suffix + " 與顏色圖同尺寸")
		var png := art.get_image()
		var hard := true
		var feet := false
		var spill := false
		for x in cell.x:
			feet = feet or png.get_pixel(x, sheet.ground - 1).a > 0.5
			spill = spill or (sheet.ground < cell.y and png.get_pixel(x, sheet.ground).a > 0.5)
		for y in png.get_height():
			for x in png.get_width():
				var alpha := png.get_pixel(x, y).a
				hard = hard and (alpha < 0.01 or alpha > 0.99)
		_check(hard, kind + " 整張圖集只有全透明與不透明")
		if kind.ends_with("sentinel"):
			_check(not feet, kind + " 懸空，尾刺不碰到腳底基準線")
		else:
			_check(feet and not spill, kind + " 待機格底緣貼齊腳底基準線")
		var start := a.transform
		# 沒有鏡頭時預設鏡頭在 +Z：面向 +Z 是正面，-Z 是背面，±X 是側面並左右鏡像。
		var rows := []
		for turn: float in [0.0, PI, PI * 0.5, -PI * 0.5]:
			body.rotation.y = turn
			body.pose(0.0, 0.0, 0.0, 0.0)
			rows.append([body.sprite.frame_coords.y % 3, body.sprite.flip_h])
		_check(rows[0][0] == 0 and rows[1][0] == 1 and rows[2] == [2, false] and rows[3] == [2, true], kind + " 依朝向換正面、背面與左右側面")
		body.rotation.y = 0.0
		body.pose(0.0, 0.0, 0.0, 0.0)
		_check(body.sprite.frame_coords.x < Sheet.MOVE, kind + " 靜止時播待機格")
		if kind == "mire_slime":
			body.pose(PI * 0.5 / 8.5, 0.016, 0.03, 0.0)
			_check(body.sprite.frame_coords.x in [Sheet.MOVE + 2, Sheet.MOVE + 3] and body.position.y > 0.12, "軟泥跳到頂點時播騰空格")
			body.pose(0.001, 0.016, 0.03, 0.0)
			_check(body.sprite.frame_coords.x == Sheet.MOVE and body.position.y < 0.01, "軟泥落地時播壓扁格")
		if kind == "stone_golem":
			_check(body.sprite.frame_coords.y == 0, "岩衛帶甲登場")
			a.combat_state.reset()
			_check(body.sprite.frame_coords.y == 3 and other.sprite.frame_coords.y == 0, "只卸下破甲者的雙肩甲")
			a.combat_state.activate_shield(Elements.Type.EARTH)
			_check(body.sprite.frame_coords.y == 0, "恢復石甲重新穿戴")
			var seen := {}
			for i in 24:
				body.pose(0.1 * i, 0.1, 0.04, 0.0)
				seen[body.sprite.frame_coords.x] = true
			_check(seen.size() == 6 and seen.keys().min() == Sheet.MOVE and seen.keys().max() == Sheet.MOVE + 5, "岩衛走路依步幅輪流播六格")
			_check(is_zero_approx(body.position.y), "岩衛走路不離地")
		if a._ranged:
			_check(body.position.y > 0.0, kind + " 盤旋時離地")
			a._charging = 0.1
			body.pose(0.0, 0.0, 0.0, 0.9)
			var glow: float = body._mat.get_shader_parameter("emission_strength")
			_check(body.sprite.frame_coords.x == Sheet.CHARGE + 3 and glow > sheet.glow + 1.0, kind + " 蓄能時張翼並變亮")
			_check(other.sprite.frame_coords.x < Sheet.CHARGE and is_equal_approx(other._mat.get_shader_parameter("emission_strength"), sheet.glow), kind + " 旁邊的同種不跟著蓄能")
			a.combat_state.statuses["frozen"] = 2.0
			a.step_ai(0.01, null, 0.01, Vector2.INF, false)
			_check(body._power == 0.0 and is_zero_approx(a._charging) and body.sprite.frame_coords.x < Sheet.CHARGE, kind + " 冰凍打斷收翼熄光")
			var frozen := body.sprite.frame_coords
			a.step_ai(0.3, null, 0.31, Vector2.INF, false)
			_check(body.sprite.frame_coords == frozen, kind + " 冰凍停止擺動")
			a.combat_state.reset()
		else:
			body.strike()
			body.pose(0.1, 0.01, 0.0, 0.0)
			_check(body.sprite.frame_coords.x == Sheet.LUNGE and body.sprite.position.z > 0.0, kind + " 出手時播出手格並往面朝方向探出")
			_check(other.sprite.frame_coords.x < Sheet.MOVE and is_zero_approx(other.sprite.position.z), kind + " 旁邊的同種不跟著出手")
			body.pose(0.5, 0.4, 0.0, 0.0)
			_check(is_zero_approx(body.sprite.position.z) and body.sprite.frame_coords.x < Sheet.MOVE, kind + " 出手後回位")
		_check(a.transform == start, kind + " 動作不推移碰撞體")
		if kind != "mire_slime":
			a.combat_state.statuses["wet"] = 2.0
			a.combat_state.changed.emit()
			_check(body._coating == 1 and is_equal_approx(body._mat.get_shader_parameter("wet_amount"), 1.0), kind + " 潮濕時轉成濕亮")
		a.combat_state.statuses["mud"] = 2.0
		a.combat_state.changed.emit()
		_check(body._coating == 2 and other._coating == 0 and body._mat.get_shader_parameter("coat_amount") > 0.5, kind + " 泥濘只蓋住自己")
		a.combat_state.statuses["petrified"] = 2.0
		a.combat_state.changed.emit()
		_check(body._coating == 3 and body._mat.get_shader_parameter("coat_amount") > 0.9, kind + " 石化蓋過泥濘與潮濕")
		a.combat_state.reset()
		_check(body._coating == 0 and is_zero_approx(body._mat.get_shader_parameter("coat_amount")) \
			and is_zero_approx(body._mat.get_shader_parameter("wet_amount")), kind + " 狀態消失時恢復原色")
		a.free()
		b.free()
	print("Creature sprites: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
