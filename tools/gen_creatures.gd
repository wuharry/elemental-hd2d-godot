extends SceneTree
## 怪物像素圖集。和主角同一套畫法：成塊的 2–3 階明暗、彩色描邊、硬邊透明。
## godot --headless --path . --script res://tools/gen_creatures.gd
## 每列 12 格：待機 4、跳躍 6（蓄力、起跳、上升、頂點、下落、落地）、出手 2（後縮、撲出）。
## 三列依序為正面、背面、側面，圖都朝右畫，朝左由遊戲鏡像。

const Sheet := preload("res://src/world/creature_sprite.gd")
const OUT := "res://assets/creatures/"
const W := 40
const H := 36
const SLIME_GROUND := 35
const LIGHT := Vector3(-0.55, 0.65, 0.52)

# 潮汐軟泥：藏青裙邊、藍綠身體、浪冠與水沫。色票取自原本的 3D 模型。
const SLIME := {
	"d": Color("#0f527e"), "k": Color("#166e99"),
	"s": Color("#1583a8"), "m": Color("#18a8c0"), "l": Color("#34bfd0"),
	"c": Color("#58dfde"), "f": Color("#8ef6de"), "h": Color("#affff4"),
	"e": Color("#182031"), "g": Color("#d8fff0"),
	"O": Color("#143f6b"), "P": Color("#0c2f55"), "Q": Color("#1a6f8f"),
}
# 描邊跟著相鄰材質：裙邊用最深的藏青，浪冠與水沫用偏亮的青色。
const OUTLINE := {"d": "P", "k": "P", "c": "Q", "f": "Q", "h": "Q"}
# 粗糙度。水面要亮，眼睛不反光。
const ROUGH := {"d": 0.36, "k": 0.34, "s": 0.22, "m": 0.2, "l": 0.18, "c": 0.16, "f": 0.16,
	"h": 0.1, "e": 0.55, "g": 0.2, "O": 0.6, "P": 0.6, "Q": 0.5}
const GLOW := {"h": 0.5, "g": 0.4}

const CREST := [
	"...f....",
	"...c...f",
	"f..cc..c",
	"c.cccc.c",
	"cccccccc",
]

# 半寬、身高、浪冠擺動、身體前移、頂部前傾、離地、表情。
const POSES := [
	{"hw": 12.0, "h": 18, "sway": 0},
	{"hw": 12.0, "h": 17, "sway": 0},
	{"hw": 13.0, "h": 16, "sway": 1},
	{"hw": 12.0, "h": 17, "sway": 1},
	{"hw": 14.0, "h": 13, "sway": 1, "face": "squint"},
	{"hw": 10.0, "h": 21, "sway": -1, "lean": -1, "spray": 1},
	{"hw": 11.0, "h": 20, "sway": -1, "air": true},
	{"hw": 12.0, "h": 18, "sway": 0, "air": true},
	{"hw": 11.0, "h": 20, "sway": 1, "air": true},
	{"hw": 15.0, "h": 12, "sway": 1, "spray": 2, "face": "squint"},
	{"hw": 13.0, "h": 15, "sway": 1, "lean": -2, "shift": -2, "face": "squint"},
	{"hw": 13.0, "h": 19, "sway": -1, "lean": 3, "shift": 3, "face": "bite"},
]


func _init() -> void:
	for directory: String in [OUT, "res://test_output"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	for kind: String in Sheet.SHEETS:
		var sheet: Dictionary = Sheet.SHEETS[kind]
		var cell: Vector2i = sheet.frame
		var size := cell * Vector2i(sheet.columns, sheet.rows)
		var atlas := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		var atlas_n := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
		var atlas_m := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		atlas_n.fill(Color(0.5, 0.5, 1.0))
		atlas_m.fill(Color(0.86, 0.0, 0.0, 0.0))
		for row: int in sheet.rows:
			for column: int in sheet.columns:
				var maps := draw(kind, row, column)
				var at := Vector2i(column, row) * cell
				atlas.blit_rect(maps.albedo, Rect2i(Vector2i.ZERO, cell), at)
				atlas_n.blit_rect(maps.normal, Rect2i(Vector2i.ZERO, cell), at)
				atlas_m.blit_rect(maps.material, Rect2i(Vector2i.ZERO, cell), at)
		var preview: Image = atlas.duplicate()
		preview.resize(size.x * 3, size.y * 3, Image.INTERPOLATE_NEAREST)
		var outputs := {
			OUT + kind + ".png": atlas,
			OUT + kind + "_n.png": atlas_n,
			OUT + kind + "_m.png": atlas_m,
			"res://test_output/%s_preview.png" % kind: preview,
		}
		for path: String in outputs:
			var result: Error = outputs[path].save_png(path)
			if result != OK:
				printerr("Cannot save ", path, ": ", error_string(result))
				quit(1)
				return
		print(kind, " atlas: ", size)
	quit()


## 圖集第 row 列、第 column 欄的一格。岩衛第 3–5 列是卸下肩甲的版本。
static func draw(kind: String, row: int, column: int) -> Dictionary:
	match kind:
		"mire_slime":
			return draw_slime(row, column)
		"stone_golem":
			return draw_golem(row % 3, column, row < 3)
	return draw_watcher(kind, row, column)


## 回傳一格的顏色、法線與材質遮罩。facing：0 正面、1 背面、2 側面。
static func draw_slime(facing: int, column: int) -> Dictionary:
	var pose: Dictionary = POSES[column]
	var cells := {}
	var normals := {}
	var hw: float = pose.hw
	var tall: int = pose.h
	var air: bool = pose.get("air", false)
	var lean: int = pose.get("lean", 0) if facing == 2 else 0
	var center: float = W * 0.5 + (pose.get("shift", 0) if facing == 2 else 0)
	# 描邊佔掉最底下一列，身體往上讓一格，腳底才會貼齊基準線。
	var ground := SLIME_GROUND - 1
	var top := ground - tall
	var tuck := PackedFloat32Array([4.0, 2.0, 1.0] if air else [2.0, 1.0, 0.0])

	for r in tall:
		var t := (r + 0.5) / tall
		var extent: float = hw * sqrt(1.0 - pow(t, 2.3)) - (tuck[r] if r < 3 else 0.0)
		var mid := center + roundf(lean * t)
		var y := ground - 1 - r
		for x in W:
			var u := (x + 0.5 - mid) / maxf(extent, 0.5)
			if absf(u) > 1.0:
				continue
			var v := t * 2.0 - 1.0
			var n := Vector3(u * 0.8, v * 0.5 + 0.25, sqrt(maxf(0.05, 1.0 - u * u * 0.8 - v * v * 0.5)))
			var lit := n.normalized().dot(LIGHT.normalized())
			# 裙邊沿著身體弧度往兩側翹起，每兩格一個小波浪。
			var hem := 3.0 + 2.2 * u * u + (1.0 if posmod(x, 4) < 2 else 0.0)
			var symbol := "l" if lit > 0.74 else ("m" if lit > 0.3 else "s")
			if r < hem - (2.0 if air else 0.0):
				symbol = "k" if lit > 0.36 else "d"
			cells[Vector2i(x, y)] = symbol
			normals[Vector2i(x, y)] = n

	# 浪冠：往身後甩的小浪尖，上半段比身體慢一拍。
	var sway: int = pose.get("sway", 0)
	var crest := Vector2i(int(center) + lean - 5, top - CREST.size() + 2)
	for y in CREST.size():
		var row: String = CREST[y]
		for x in row.length():
			if row[x] == ".":
				continue
			var at := crest + Vector2i(x - (sway if y < 3 else 0), y)
			cells[at] = row[x]
			normals[at] = Vector3(-0.25, 0.6, 0.7)

	# 高光：左上一小塊亮面，再帶一顆水珠。
	var shine := Vector2i(int(center + lean * 0.7 - hw * 0.5), top + maxi(2, int(tall * 0.2)))
	for at: Vector2i in [shine, shine + Vector2i(1, 0), shine + Vector2i(0, 1), shine + Vector2i(-1, 3)]:
		if cells.has(at):
			cells[at] = "h"

	if facing != 1:
		_face(cells, facing, pose, center + lean * 0.5, top)

	# 起跳與落地濺起的水珠。
	var spray: int = pose.get("spray", 0)
	for i in spray * 2:
		var side := -1 if i % 2 == 0 else 1
		var reach := hw + 3 + i / 2 * 2
		cells[Vector2i(int(center + side * reach), ground - 3 - i / 2 * 3 - (i % 2))] = "f"

	return _finish(cells, normals, SPECS.mire_slime, Vector2i(W, H))


static func _face(cells: Dictionary, facing: int, pose: Dictionary, center: float, top: int) -> void:
	var tall: int = pose.h
	var hw: float = pose.hw
	var mood: String = pose.get("face", "")
	var eye_y := top + int(tall * 0.36)
	var height := 4 if tall >= 16 else 3
	# 正面是朝右的四分之三側臉：五官整體右移，近眼寬、遠眼窄。
	var eyes := [[int(center) - 4, 3], [int(center) + 4, 2]]
	if facing == 2:
		eyes = [[int(center + hw * 0.42), 2]]
	for eye: Array in eyes:
		for dx in eye[1]:
			if mood == "squint":
				cells[Vector2i(eye[0] + dx, eye_y + 1)] = "e"
				continue
			for dy in height:
				cells[Vector2i(eye[0] + dx, eye_y + dy)] = "e"
		if mood == "squint":
			cells[Vector2i(eye[0] + eye[1], eye_y + 1)] = "e"
		else:
			cells[Vector2i(eye[0], eye_y)] = "g"
	if mood == "bite":
		var mouth := Vector2i(int(center) + (0 if facing == 0 else int(hw * 0.42) + 2), eye_y + height + 1)
		for dx in 3 if facing == 0 else 2:
			for dy in 2:
				if cells.has(mouth + Vector2i(dx, dy)):
					cells[mouth + Vector2i(dx, dy)] = "e"


## 補上外圈描邊，再把符號轉成三張圖。輪廓光權重依實際剪影標在材質圖的 B。
static func _finish(cells: Dictionary, normals: Dictionary, spec: Dictionary, size: Vector2i) -> Dictionary:
	var dirs := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	var frame := Rect2i(Vector2i.ZERO, size)
	var palette: Dictionary = spec.palette
	var lines: Dictionary = spec.outline
	var outline := {}
	for at: Vector2i in cells:
		if lines.values().has(cells[at]) or cells[at] == "O":
			continue
		for d: Vector2i in dirs:
			var next := at + d
			if frame.has_point(next) and not cells.has(next) and not outline.has(next):
				outline[next] = lines.get(cells[at], "O")
				normals[next] = normals.get(at, Vector3.BACK)
	cells.merge(outline)

	var albedo := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var normal := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	var material := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	normal.fill(Color(0.5, 0.5, 1.0))
	material.fill(Color(0.86, 0.0, 0.0, 0.0))
	for at: Vector2i in cells:
		if not frame.has_point(at):
			continue
		var symbol: String = cells[at]
		var rim := 0.0
		for d: Vector2i in dirs:
			if not cells.has(at + d):
				rim = 1.0
			elif rim < 1.0 and not cells.has(at + d * 2):
				rim = 0.42
		if symbol in spec.flat:
			rim = 0.0
		var n: Vector3 = normals.get(at, Vector3.BACK).normalized()
		albedo.set_pixelv(at, palette[symbol])
		normal.set_pixelv(at, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
		material.set_pixelv(at, Color(spec.rough.get(symbol, 0.82), spec.metal.get(symbol, 0.0), rim, spec.glow.get(symbol, 0.0)))
	return {"albedo": albedo, "normal": normal, "material": material}


## 一格的畫布。每個部件先畫一圈描邊再填色，疊在前面的部件自然和後面的分開。
class Art:
	var cells := {}
	var normals := {}
	var line := "O"

	func put(x: int, y: int, symbol: String, n := Vector3.BACK) -> void:
		cells[Vector2i(x, y)] = symbol
		normals[Vector2i(x, y)] = n

	func rect(x: int, y: int, w: int, h: int, symbol: String) -> void:
		for py in h:
			for px in w:
				put(x + px, y + py, symbol, normals.get(Vector2i(x + px, y + py), Vector3.BACK))

	func row(x: int, y: int, w: int, symbol: String) -> void:
		rect(x, y, w, 1, symbol)

	func stamp(x: int, y: int, rows: Array) -> void:
		for py in rows.size():
			var text: String = rows[py]
			for px in text.length():
				if text[px] != ".":
					put(x + px, y + py, text[px], normals.get(Vector2i(x + px, y + py), Vector3.BACK))

	func _commit(inside: Dictionary, ring: bool) -> void:
		if ring:
			for at: Vector2i in inside:
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if not inside.has(at + d):
						cells[at + d] = line
						normals[at + d] = inside[at][1]
		for at: Vector2i in inside:
			cells[at] = inside[at][0]
			normals[at] = inside[at][1]

	## 切角方塊。tones 依序是亮面、中間、暗面，光從左上來。
	func box(x: int, y: int, w: int, h: int, tones: String, cut := 1) -> void:
		var inside := {}
		for py in h:
			for px in w:
				if mini(px, w - 1 - px) + mini(py, h - 1 - py) < cut:
					continue
				var tone := tones[1]
				if py <= (1 if h >= 9 else 0) or (px == 0 and py < h - 2):
					tone = tones[0]
				if py >= h - (2 if h >= 6 else 1) or px == w - 1:
					tone = tones[2]
				var u := (px + 0.5) / w * 2.0 - 1.0
				var v := 1.0 - (py + 0.5) / h * 2.0
				inside[Vector2i(x + px, y + py)] = [tone, Vector3(u * 0.7, v * 0.5 + 0.2, 0.75)]
		_commit(inside, true)

	func disc(cx: float, cy: float, rx: float, ry: float, tones: String, ring := true) -> void:
		var inside := {}
		var light := Vector3(-0.55, 0.65, 0.52).normalized()
		for py in range(int(cy - ry) - 1, int(cy + ry) + 2):
			for px in range(int(cx - rx) - 1, int(cx + rx) + 2):
				var u := (px + 0.5 - cx) / rx
				var v := (cy - py - 0.5) / ry
				if u * u + v * v > 1.0:
					continue
				var n := Vector3(u * 0.8, v * 0.8, sqrt(maxf(0.05, 1.0 - u * u * 0.8 - v * v * 0.8)))
				var lit := n.normalized().dot(light)
				inside[Vector2i(px, py)] = [tones[0] if lit > 0.62 else (tones[1] if lit > 0.12 else tones[2]), n]
		_commit(inside, ring)

	func tri(a: Vector2, b: Vector2, c: Vector2, symbol: String, n := Vector3(0, 0.4, 0.8), ring := true) -> void:
		var inside := {}
		var flip := 1.0 if (b - a).cross(c - a) >= 0.0 else -1.0
		var low := a.min(b).min(c).floor()
		var high := a.max(b).max(c).ceil()
		for py in range(int(low.y) - 1, int(high.y) + 2):
			for px in range(int(low.x) - 1, int(high.x) + 2):
				var p := Vector2(px + 0.5, py + 0.5)
				var ok := true
				for edge: Array in [[a, b], [b, c], [c, a]]:
					var along: Vector2 = (edge[1] - edge[0]).normalized()
					if along.cross(p - edge[0]) * flip < -0.4:
						ok = false
				if ok:
					inside[Vector2i(px, py)] = [symbol, n]
		_commit(inside, ring)

	func seg(a: Vector2, b: Vector2, symbol: String) -> void:
		var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
		for i in steps + 1:
			var p := a.lerp(b, float(i) / steps)
			put(int(floor(p.x)), int(floor(p.y)), symbol, normals.get(Vector2i(int(floor(p.x)), int(floor(p.y))), Vector3.BACK))


# 覆甲岩衛：石甲、青苔、金飾與埋火的眼縫。色票取自原本的 3D 模型。
const GOLEM := {
	"e": Color("#93a0ab"), "t": Color("#6b7888"), "n": Color("#536071"),
	"c": Color("#4b5870"), "a": Color("#3d4860"), "b": Color("#303a50"),
	"i": Color("#182031"), "g": Color("#dd9e4b"), "y": Color("#ffe4a3"), "r": Color("#815037"),
	"m": Color("#648645"), "M": Color("#94b34a"), "o": Color("#ff9420"), "w": Color("#ffd98a"),
	"O": Color("#1b2233"),
}
const EMBLEM := [
	"..g..",
	".gog.",
	"gowog",
	".gog.",
	"..g..",
]


static func _boot(a: Art, x: int, y: int, near: bool) -> void:
	a.box(x, y, 9, 7, "tna" if near else "nab")
	a.row(x, y + 2, 9, "r")
	if near:
		a.row(x + 1, y + 4, 4, "e")


static func _fist(a: Art, x: int, y: int, near: bool) -> void:
	a.box(x, y, 9, 13, "etn" if near else "nab")
	a.row(x, y + 3, 9, "g" if near else "r")
	a.row(x, y + 4, 9, "r")
	if near:
		a.put(x + 1, y + 3, "y")
		a.row(x + 2, y + 8, 5, "e")
	a.put(x + 2, y + 12, "b")
	a.put(x + 5, y + 12, "b")


static func _mantle(a: Art, x: int, y: int) -> void:
	a.box(x, y, 13, 8, "etn", 2)
	a.row(x + 1, y + 5, 11, "g")
	a.put(x + 2, y + 5, "y")
	a.row(x + 2, y, 9, "m")
	a.row(x + 3, y - 1, 6, "M")


static func _moss_cap(a: Art, x: int, y: int) -> void:
	a.row(x, y, 13, "m")
	a.row(x + 1, y - 1, 10, "M")
	for sprout: Array in [[1, 2], [5, 1], [8, 3], [10, 1]]:
		for i: int in sprout[1]:
			a.put(x + sprout[0], y - 2 - i, "M")


## facing：0 正面、1 背面、2 側面。欄位：待機 4、走路 6、舉拳、揮下。
static func draw_golem(facing: int, column: int, armored: bool) -> Dictionary:
	var a := Art.new()
	var cx := 28
	var bob := 0
	var lift := [0, 0]
	var reach := [0, 0]
	var arm := Vector2i.ZERO
	var far := Vector2i.ZERO
	var lean := 0
	var sway := 0
	if column < 4:
		bob = [0, 0, 1, 1][column]
	elif column < 10:
		var phase := TAU * (column - 4) / 6.0
		lift = [roundi(maxf(0.0, sin(phase)) * 4.0), roundi(maxf(0.0, -sin(phase)) * 4.0)]
		sway = roundi(sin(phase))
		reach = [roundi(cos(phase) * 3.0), roundi(-cos(phase) * 3.0)]
		bob = 1 if (column - 4) % 3 == 0 else 0
		arm = Vector2i(-reach[0], 0) if facing == 2 else Vector2i(0, roundi(-sin(phase) * 2.0))
		far = -arm
	elif column == 10:
		bob = 1
		lean = -1
		arm = Vector2i(-5, -8) if facing == 2 else Vector2i(2, -12)
	else:
		bob = 2
		lean = 2
		arm = Vector2i(9, 3) if facing == 2 else Vector2i(0, 2)
	var ub := bob

	if facing == 2:
		var tx := cx + lean
		_fist(a, tx - 2 + far.x, 25 + ub, false)
		_boot(a, cx - 5 + reach[1], 39 - lift[1], false)
		a.box(tx - 6, 35 + ub, 13, 4, "cab")
		a.box(tx - 9, 22 + ub, 18, 13, "etn", 2)
		a.rect(tx - 9, 31 + ub, 18, 2, "r")
		a.stamp(tx + 6, 25 + ub, ["gg", "og", "gg"])
		_boot(a, cx - 4 + reach[0], 39 - lift[0], true)
		a.tri(Vector2(tx - 3, 10 + ub), Vector2(tx + 2, 9 + ub), Vector2(tx - 6, 1 + ub), "y")
		a.box(tx - 8, 8 + ub, 19, 15, "etn", 2)
		a.rect(tx + 4, 14 + ub, 7, 6, "i")
		a.rect(tx + 7, 16 + ub, 3, 3, "o")
		a.put(tx + 7, 16 + ub, "i")
		a.put(tx + 9, 18 + ub, "w")
		_moss_cap(a, tx - 7, 8 + ub)
		a.box(tx - 3, 21 + ub, 6, 5, "abi")
		_fist(a, tx - 4 + arm.x, 24 + ub + arm.y, true)
		if armored:
			_mantle(a, tx - 9, 17 + ub)
		return _finish(a.cells, a.normals, SPECS.stone_golem, Sheet.SHEETS.stone_golem.frame)

	_boot(a, cx - 11, 39 - lift[0], true)
	_boot(a, cx + 2, 39 - lift[1], true)
	# 走路時上半身往踩地的那隻腳偏一格，重心才看得出來。
	cx += sway
	a.box(cx - 7, 35 + ub, 14, 4, "cab")
	a.box(cx - 11, 22 + ub, 22, 13, "etn", 2)
	a.rect(cx - 11, 31 + ub, 22, 2, "r")
	if facing == 0:
		a.stamp(cx - 1, 31 + ub, ["gy", "gg"])
		a.stamp(cx - 2, 24 + ub, EMBLEM)
	else:
		a.rect(cx - 1, 24 + ub, 2, 6, "n")
		a.row(cx - 8, 27 + ub, 5, "n")
		a.row(cx + 3, 27 + ub, 5, "n")
	a.box(cx - 17, 21 + ub, 6, 5, "abi")
	a.box(cx + 11, 21 + ub, 6, 5, "abi")
	var punch := column == 11 and facing == 0
	if not punch:
		_fist(a, cx - 21 + arm.x, 24 + ub + arm.y, true)
	_fist(a, cx + 12, 24 + ub + far.y, true)
	if armored:
		_mantle(a, cx - 23, 16 + ub)
		_mantle(a, cx + 10, 16 + ub)
	for side: int in [-1, 1]:
		a.tri(Vector2(cx + side * 10, 12 + ub), Vector2(cx + side * 6, 9 + ub), Vector2(cx + side * 13, 2 + ub), "y")
	a.box(cx - 10, 8 + ub, 20, 15, "etn", 2)
	if facing == 0:
		a.rect(cx - 6, 14 + ub, 14, 6, "i")
		a.rect(cx - 5, 16 + ub, 4, 3, "o")
		a.rect(cx + 3, 16 + ub, 4, 3, "o")
		a.put(cx - 2, 16 + ub, "i")
		a.put(cx + 3, 16 + ub, "i")
		a.put(cx - 5, 18 + ub, "w")
		a.put(cx + 6, 18 + ub, "w")
		a.stamp(cx, 9 + ub, [".g.", "gyg", ".g."])
	else:
		a.rect(cx - 1, 11 + ub, 2, 11, "n")
	_moss_cap(a, cx - 7, 8 + ub)
	if punch:
		# 朝鏡頭揮下的拳頭畫得比較大，蓋在腰前。
		a.box(cx - 9, 27, 13, 14, "etn", 2)
		a.rect(cx - 9, 30, 13, 2, "g")
		a.row(cx - 9, 32, 13, "r")
		a.row(cx - 6, 36, 7, "e")
	return _finish(a.cells, a.normals, SPECS.stone_golem, Sheet.SHEETS.stone_golem.frame)


# 霜晶與餘燼魔眼共用符號：外殼 abc、護瞳環 tu、瞳 e／n、翼 xyz、發光縫 s。
const FROST := {
	"a": Color("#5d86b8"), "b": Color("#3f6596"), "c": Color("#2c4874"),
	"t": Color("#add9ee"), "u": Color("#7fb2d0"), "i": Color("#182031"),
	"e": Color("#38c8ff"), "n": Color("#a2ffff"), "w": Color("#ffffff"), "g": Color("#dd9e4b"),
	"x": Color("#52bdeb"), "y": Color("#afefff"), "z": Color("#365384"), "s": Color("#d6fbff"),
	"O": Color("#16233f"), "Q": Color("#1f5f93"),
}
const EMBER := {
	"a": Color("#63404f"), "b": Color("#462c3c"), "c": Color("#2f1d2b"),
	"t": Color("#e97934"), "u": Color("#ae5430"), "i": Color("#182031"),
	"e": Color("#ff4817"), "n": Color("#ffc04e"), "w": Color("#fff1c9"), "g": Color("#dd9e4b"),
	"x": Color("#4a2f3d"), "y": Color("#8e4836"), "z": Color("#2f1d2b"), "s": Color("#ff5b17"),
	"O": Color("#1c1220"), "Q": Color("#1c1220"),
}
const WATCHER_ROUGH := {"a": 0.36, "b": 0.38, "c": 0.42, "t": 0.3, "u": 0.34, "g": 0.26,
	"e": 0.2, "n": 0.2, "w": 0.1, "x": 0.18, "y": 0.14, "z": 0.4, "s": 0.2}
const WATCHER_METAL := {"a": 0.6, "b": 0.6, "c": 0.6, "t": 0.55, "u": 0.55, "g": 0.7}

const SPECS := {
	"mire_slime": {"palette": SLIME, "outline": OUTLINE, "rough": ROUGH, "metal": {}, "glow": GLOW, "flat": ["e", "g"]},
	"stone_golem": {"palette": GOLEM, "outline": {},
		"rough": {"g": 0.28, "y": 0.4, "r": 0.45, "o": 0.2, "w": 0.2, "m": 0.9, "M": 0.9},
		"metal": {"g": 0.7, "r": 0.5}, "glow": {"o": 0.8, "w": 1.0}, "flat": ["o", "w", "i"]},
	"frost_sentinel": {"palette": FROST, "outline": {"x": "Q", "y": "Q", "s": "Q"}, "rough": WATCHER_ROUGH,
		"metal": WATCHER_METAL, "glow": {"e": 0.8, "n": 1.0, "w": 1.0, "s": 0.3}, "flat": ["e", "n", "w", "i", "x", "y", "Q"]},
	"ember_sentinel": {"palette": EMBER, "outline": {}, "rough": WATCHER_ROUGH,
		"metal": WATCHER_METAL, "glow": {"e": 0.8, "n": 1.0, "w": 1.0, "s": 1.0}, "flat": ["e", "n", "w", "i", "s"]},
}


static func _wing(a: Art, frost: bool, origin: Vector2, side: float, open: float, flap: float) -> void:
	a.line = "Q"
	if frost:
		# 三片冰晶，蓄能時往外張開。每片中間有一道亮稜。
		var shards := [
			[Vector2(6, -5), Vector2(9, 0), Vector2(15 + 3 * open, -12 - 3 * open + flap)],
			[Vector2(7, -2), Vector2(7, 4), Vector2(21 + 4 * open, 1 - 2 * open + flap)],
			[Vector2(7, 2), Vector2(4, 7), Vector2(15 + 3 * open, 11 + open - flap)],
		]
		for shard: Array in shards:
			var p: Array[Vector2] = []
			for point: Vector2 in shard:
				p.append(origin + Vector2(point.x * side, point.y))
			a.tri(p[0], p[1], p[2], "x", Vector3(side * 0.4, 0.5, 0.7))
			var root := (p[0] + p[1]) * 0.5
			a.seg(root.lerp(p[2], 0.25), root.lerp(p[2], 0.8), "y")
	else:
		# 厚重的爐殼翼，三道爐火縫。
		var top := origin + Vector2(side * (15 + 3 * open), -11 - 2 * open + flap)
		var tip := origin + Vector2(side * (18 + 4 * open), 3 + flap)
		var shoulder := origin + Vector2(side * 6, -7)
		a.tri(origin + Vector2(side * 7, 5), origin + Vector2(side * 12, 5), origin + Vector2(side * 9, 11), "z")
		a.tri(shoulder, top, tip, "x", Vector3(side * 0.4, 0.4, 0.75))
		a.tri(shoulder, tip, origin + Vector2(side * 7, 7), "x", Vector3(side * 0.4, 0.2, 0.75))
		a.seg(shoulder + Vector2(side, 1), top + Vector2(-side, 2), "y")
		for k: int in [-3, 0, 3]:
			a.seg(origin + Vector2(side * 10, k), origin + Vector2(side * (14 + 3 * open), k - 1 + flap), "s")
	a.line = "O"


## facing：0 正面、1 背面、2 側面。欄位：盤旋 4、蓄能 4（翼片逐格張開、瞳孔變亮）。
static func draw_watcher(kind: String, facing: int, column: int) -> Dictionary:
	var a := Art.new()
	var frost := kind == "frost_sentinel"
	var open := 0.0 if column < 4 else (column - 3) / 4.0
	var flap: float = [0.0, -1.0, 0.0, 1.0][column] if column < 4 else 0.0
	var cx := 28.0
	var cy := 21.0
	var mid := Vector2(cx, cy)
	if facing != 2:
		_wing(a, frost, mid, -1.0, open, flap)
		_wing(a, frost, mid, 1.0, open, flap)
		for side: float in [-1.0, 1.0]:
			a.tri(mid + Vector2(side * 7, -5), mid + Vector2(side * 2, -9), mid + Vector2(side * 6, -15), "b")
		a.tri(mid + Vector2(-3, 7), mid + Vector2(3, 7), mid + Vector2(0, 16), "b")
		a.seg(mid + Vector2(0, 10), mid + Vector2(0, 13), "e")
		a.disc(cx, cy, 9.5, 9.5, "abc")
		a.stamp(int(cx) - 2, int(cy) - 12, ["..g..", ".gwg.", "..g.."])
		if facing == 0:
			# 朝右的四分之三側臉：整顆眼略偏右。
			var ex := cx + 1.0
			a.disc(ex, cy, 7.6, 7.6, "ttu")
			a.disc(ex, cy, 6.0, 6.0, "iii", false)
			a.disc(ex, cy, 4.6 + open * 0.8, 4.6 + open * 0.8, "eee", false)
			a.disc(ex, cy, 2.8 + open * 1.4, 2.8 + open * 1.4, "nnn", false)
			var slit := 2 if open < 0.6 else 1
			a.rect(int(ex), int(cy) - slit, 1, slit * 2 + 1, "i")
			a.put(int(ex) - 3, int(cy) - 3, "w")
		else:
			a.disc(cx, cy, 5.0, 5.0, "bcc")
			a.rect(int(cx), int(cy) - 8, 1, 17, "c")
			a.row(int(cx) - 8, int(cy), 17, "c")
			a.stamp(int(cx) - 1, int(cy) - 1, ["gg.", "gg."])
	else:
		a.tri(mid + Vector2(-1, -6), mid + Vector2(4, -9), mid + Vector2(-1, -15), "b")
		a.tri(mid + Vector2(-4, 7), mid + Vector2(2, 7), mid + Vector2(-1, 16), "b")
		a.seg(mid + Vector2(-1, 10), mid + Vector2(-1, 13), "e")
		a.disc(cx - 1, cy, 7.2, 9.5, "abc")
		a.disc(cx + 4.5, cy, 3.4, 7.4, "ttu")
		a.disc(cx + 5.5, cy, 2.4, 5.8, "iii", false)
		a.disc(cx + 6.0, cy, 1.7, 4.2 + open * 0.8, "eee", false)
		a.rect(int(cx) + 6, int(cy) - 1 - int(open * 2), 1, 3 + int(open * 2) * 2, "n")
		a.stamp(int(cx) - 1, int(cy) - 12, [".g.", "gwg", ".g."])
		# 近側的翼片往身後收。
		_wing(a, frost, mid + Vector2(3, 0), -1.0, open, flap)
	return _finish(a.cells, a.normals, SPECS[kind], Sheet.SHEETS[kind].frame)
