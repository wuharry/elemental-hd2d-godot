extends SceneTree
## 怪物外包美術工具：把原型圖集攤成給 Gemini／GPT 重畫的範本，再把畫好的圖轉回遊戲圖集。
##
## 輸出範本與風格參考圖（docs/reference/creatures/kit/）：
##   godot --headless --path . --script res://tools/creature_art_kit.gd -- --export
## 轉回圖集，先看結果（test_output/creature_import/）：
##   godot --headless --path . --script res://tools/creature_art_kit.gd -- --import=mire_slime --file=C:/path/art.png
## 確認後加 --apply 寫進 assets/creatures/，再跑 --import 讓 Godot 重新匯入。
##
## 範本每格位置固定，轉回時照同樣的格子切。外部畫的圖只要整張等比例縮放即可，不能移動格子。
## 注意：之後再跑 gen_creatures.gd 會把匯入的圖蓋回原型。

const Sheet := preload("res://src/world/creature_sprite.gd")
const ART := "res://assets/creatures/"
const KIT := "res://docs/reference/creatures/kit/"
const PREVIEW := "res://test_output/creature_import/"
const CANVAS := 1024
## 去背色。相鄰格用兩種洋紅交錯，看得出格子，又都能去背。
const KEY_A := Color("#ff00ff")
const KEY_B := Color("#e000e0")
const SAMPLES := 5

## 每張範本：哪一種怪、圖集的哪幾列、每行幾格、放大倍率。岩衛帶甲與卸甲各一張。
const PAGES := {
	"mire_slime": {"kind": "mire_slime", "rows": [0, 1, 2], "wrap": 6, "scale": 4},
	"stone_golem_armored": {"kind": "stone_golem", "rows": [0, 1, 2], "wrap": 6, "scale": 3},
	"stone_golem_bare": {"kind": "stone_golem", "rows": [3, 4, 5], "wrap": 6, "scale": 3},
	"frost_sentinel": {"kind": "frost_sentinel", "rows": [0, 1, 2], "wrap": 4, "scale": 4},
	"ember_sentinel": {"kind": "ember_sentinel", "rows": [0, 1, 2], "wrap": 4, "scale": 4},
}
## 匯入的圖沒有逐色材質資料，整隻用同一組粗糙度、金屬度與發光強度。
const SURFACE := {
	"mire_slime": {"rough": 0.22, "metal": 0.0, "glow": 0.5},
	"stone_golem": {"rough": 0.82, "metal": 0.0, "glow": 0.9},
	"frost_sentinel": {"rough": 0.36, "metal": 0.5, "glow": 0.9},
	"ember_sentinel": {"rough": 0.36, "metal": 0.5, "glow": 0.9},
}


func _init() -> void:
	var options := {}
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1] if pair.size() > 1 else ""
	var ok := false
	if options.has("export"):
		ok = _export()
	elif options.has("import"):
		ok = _import(options["import"], options.get("file", ""), options.has("apply"))
	else:
		printerr("用法：-- --export 或 -- --import=<範本名> --file=<圖檔> [--apply]。範本名：", ", ".join(PAGES.keys()))
	quit(0 if ok else 1)


## 範本上每一格的位置：{"source": 圖集欄列, "at": 畫布上左上角像素}。
static func cells(page: Dictionary) -> Array[Dictionary]:
	var sheet: Dictionary = Sheet.SHEETS[page.kind]
	var frame: Vector2i = sheet.frame
	var wrap: int = page.wrap
	var lines: int = ceili(float(sheet.columns) / wrap)
	var grid := Vector2i(wrap, lines * page.rows.size()) * frame * int(page.scale)
	var origin := (Vector2i(CANVAS, CANVAS) - grid) / 2
	var out: Array[Dictionary] = []
	for i: int in page.rows.size():
		for column: int in sheet.columns:
			var slot := Vector2i(column % wrap, i * lines + column / wrap)
			out.append({"source": Vector2i(column, page.rows[i]), "slot": slot,
				"at": origin + slot * frame * int(page.scale)})
	return out


func _export() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(KIT))
	for name: String in PAGES:
		var page: Dictionary = PAGES[name]
		var frame: Vector2i = Sheet.SHEETS[page.kind].frame
		var scale: int = page.scale
		var atlas := _load(ART + page.kind + ".png")
		if atlas == null:
			return false
		var canvas := Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGB8)
		canvas.fill(KEY_A)
		for cell: Dictionary in cells(page):
			if (cell.slot.x + cell.slot.y) % 2 == 1:
				canvas.fill_rect(Rect2i(cell.at, frame * scale), KEY_B)
			for y in frame.y:
				for x in frame.x:
					var c := atlas.get_pixelv(cell.source * frame + Vector2i(x, y))
					if c.a > 0.5:
						canvas.fill_rect(Rect2i(cell.at + Vector2i(x, y) * scale, Vector2i(scale, scale)), c)
		if not _save(canvas, KIT + name + "_template.png"):
			return false
		print(name, "：", cells(page).size(), " 格，每格 ", frame * scale, " px")

	# 風格參考：主角正面待機格放大，讓外部模型對齊像素顆粒、描邊與色階。
	var mage := _load("res://assets/characters/mage_idle.png")
	if mage == null:
		return false
	var zoom: int = mini(CANVAS / mage.get_width(), CANVAS / mage.get_height())
	var style := Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGB8)
	style.fill(KEY_A)
	var corner := (Vector2i(CANVAS, CANVAS) - mage.get_size() * zoom) / 2
	for y in mage.get_height():
		for x in mage.get_width():
			var c := mage.get_pixel(x, y)
			if c.a > 0.5:
				style.fill_rect(Rect2i(corner + Vector2i(x, y) * zoom, Vector2i(zoom, zoom)), c)
	return _save(style, KIT + "style_mage.png")


func _import(name: String, file: String, apply: bool) -> bool:
	if not PAGES.has(name):
		printerr("沒有這張範本：", name, "。可用：", ", ".join(PAGES.keys()))
		return false
	var page: Dictionary = PAGES[name]
	var kind: String = page.kind
	var frame: Vector2i = Sheet.SHEETS[kind].frame
	var art := _load(file)
	var atlas := _load(ART + kind + ".png")
	var atlas_n := _load(ART + kind + "_n.png")
	var atlas_m := _load(ART + kind + "_m.png")
	if art == null or atlas == null or atlas_n == null or atlas_m == null:
		return false
	if absf(float(art.get_width()) / art.get_height() - 1.0) > 0.02:
		printerr("圖不是正方形（", art.get_size(), "），格子會對不上。請外部模型輸出 1:1。")
		return false
	atlas_n.convert(Image.FORMAT_RGB8)
	var unit := float(art.get_width()) / CANVAS

	# 每個原生像素在來源圖上取 SAMPLES×SAMPLES 個點，過半是去背色就透明，否則取最多的顏色。
	var drawn := {}
	for cell: Dictionary in cells(page):
		for y in frame.y:
			for x in frame.x:
				var block := Vector2(cell.at + Vector2i(x, y) * int(page.scale))
				var c := _sample(art, block * unit, page.scale * unit)
				if c.a > 0.0:
					drawn[cell.source * frame + Vector2i(x, y)] = c

	# 相近的顏色合成一色，圖集才維持成塊的色階。
	var groups := {}
	for at: Vector2i in drawn:
		var key := _bucket(drawn[at], 8.0)
		var group: Array = groups.get_or_add(key, [0, Vector3.ZERO])
		var c: Color = drawn[at]
		group[0] += 1
		group[1] += Vector3(c.r, c.g, c.b)
	for at: Vector2i in drawn:
		var group: Array = groups[_bucket(drawn[at], 8.0)]
		var mean: Vector3 = group[1] / group[0]
		drawn[at] = Color(mean.x, mean.y, mean.z)

	var surface: Dictionary = SURFACE[kind]
	var dirs := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	var filled := 0
	for cell: Dictionary in cells(page):
		var base: Vector2i = cell.source * frame
		atlas.fill_rect(Rect2i(base, frame), Color(0, 0, 0, 0))
		atlas_n.fill_rect(Rect2i(base, frame), Color(0.5, 0.5, 1.0))
		atlas_m.fill_rect(Rect2i(base, frame), Color(0.86, 0.0, 0.0, 0.0))
		# 離邊緣的距離當高度，做出往外鼓的假立體。
		var height := {}
		for y in frame.y:
			for x in frame.x:
				if drawn.has(base + Vector2i(x, y)):
					height[Vector2i(x, y)] = _depth(drawn, base, frame, Vector2i(x, y))
		filled += int(not height.is_empty())
		for at: Vector2i in height:
			var c: Color = drawn[base + at]
			var gx: float = height.get(at + Vector2i.RIGHT, 0.0) - height.get(at + Vector2i.LEFT, 0.0)
			var gy: float = height.get(at + Vector2i.DOWN, 0.0) - height.get(at + Vector2i.UP, 0.0)
			var n := Vector3(-gx * 0.3, gy * 0.3, 1.0).normalized()
			var rim := 0.0
			for d: Vector2i in dirs:
				if not height.has(at + d):
					rim = 1.0
				elif rim < 1.0 and not height.has(at + d * 2):
					rim = 0.42
			# 又亮又鮮豔的像素當成發光（眼縫、瞳孔、爐火、水面高光），不吃輪廓光。
			var glow := 0.0
			if c.v > 0.86 and (c.s > 0.4 or c.v > 0.97):
				glow = surface.glow
				rim = 0.0
			atlas.set_pixelv(base + at, c)
			atlas_n.set_pixelv(base + at, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
			atlas_m.set_pixelv(base + at, Color(surface.rough, surface.metal, rim, glow))

	var out := ART if apply else PREVIEW
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREVIEW))
	var preview: Image = atlas.duplicate()
	preview.resize(atlas.get_width() * 3, atlas.get_height() * 3, Image.INTERPOLATE_NEAREST)
	for item: Array in [[atlas, out + kind + ".png"], [atlas_n, out + kind + "_n.png"],
			[atlas_m, out + kind + "_m.png"], [preview, PREVIEW + kind + "_preview.png"]]:
		if not _save(item[0], item[1]):
			return false
	print(name, "：", filled, "/", cells(page).size(), " 格有圖，", groups.size(), " 色，寫到 ", out)
	if filled < cells(page).size():
		printerr("有空白格，外部圖可能少畫或位移。")
	return true


static func _is_key(c: Color) -> bool:
	return c.a < 0.5 or (c.r > 0.55 and c.b > 0.55 and c.g < minf(c.r, c.b) - 0.3)


## 取一個原生像素範圍內最常出現的顏色；過半是去背色回傳透明。只取中間七成，避開相鄰像素的暈邊。
static func _sample(art: Image, corner: Vector2, span: float) -> Color:
	var counts := {}
	var keyed := 0
	var limit := art.get_size() - Vector2i.ONE
	for j in SAMPLES:
		for i in SAMPLES:
			var p := corner + Vector2(0.15 + 0.7 * (i + 0.5) / SAMPLES, 0.15 + 0.7 * (j + 0.5) / SAMPLES) * span
			var c := art.get_pixelv(Vector2i(p).clamp(Vector2i.ZERO, limit))
			if _is_key(c):
				keyed += 1
				continue
			var entry: Array = counts.get_or_add(_bucket(c, 16.0), [0, Vector3.ZERO])
			entry[0] += 1
			entry[1] += Vector3(c.r, c.g, c.b)
	if keyed * 2 >= SAMPLES * SAMPLES:
		return Color(0, 0, 0, 0)
	var best: Array = [0, Vector3.ZERO]
	for entry: Array in counts.values():
		if entry[0] > best[0]:
			best = entry
	var mean: Vector3 = best[1] / best[0]
	return Color(mean.x, mean.y, mean.z)


static func _bucket(c: Color, step: float) -> int:
	return (int(c.r8 / step) << 16) | (int(c.g8 / step) << 8) | int(c.b8 / step)


## 到最近透明像素的距離，最多算 4 格。
static func _depth(drawn: Dictionary, base: Vector2i, frame: Vector2i, at: Vector2i) -> float:
	var best := 4.0
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var next := at + Vector2i(dx, dy)
			var inside := next.x >= 0 and next.y >= 0 and next.x < frame.x and next.y < frame.y
			if not inside or not drawn.has(base + next):
				best = minf(best, Vector2(dx, dy).length())
	return best


static func _load(path: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path) if path.begins_with("res://") else path)
	if image == null:
		printerr("讀不到圖：", path)
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image


static func _save(image: Image, path: String) -> bool:
	var result := image.save_png(ProjectSettings.globalize_path(path))
	if result != OK:
		printerr("存不了 ", path, "：", error_string(result))
	return result == OK
