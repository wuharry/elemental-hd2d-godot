extends SceneTree
## godot --headless --path . --script res://tools/gen_ui_atlas.gd
## 產生純像素風格的 HUD 圖集（res://assets/ui/hud_atlas.png，256×216，RGBA8），
## 與 element_icons.png 共用 #242336 墨色描邊與鍛金／深紫紅魔導書色盤（BLUEPRINT A2、A5）。
##
## 區域配置：
## - (x = i * 19, y = 0, 19×19) 像素圖示列：
##   0 fuse_idle, 1 fuse_ready, 2 locked, 3 portal, 4 book,
##   5 turret, 6 settings, 7 hp_gem, 8 star, 9 sundial
## - (0, 24, 24×24)   九宮格鍛金鉚釘牌匾（暗紫底）
## - (28, 24, 24×24)  九宮格鍛金鉚釘牌匾（高亮底）
## - (56, 24, 24×24)  九宮格簡潔金框牌匾（狀態晶片／血條框／配方條）
## - (84, 24, 32×32)  像素八角鍛金徽章外框（MEDALLION_RIM_GOLD）
## - (120, 24, 32×32) 像素切面寶石凹槽灰階底（MEDALLION_WELL，繪製時乘上元素色）
## - (156, 24, 36×36) 像素外圍發光選取環（MEDALLION_GLOW，繪製時乘上高亮色）
## - (196, 24, 32×32) 像素銀灰徽章外框（MEDALLION_RIM_NEUTRAL，元素鍵可乘元素色或古金）
## - (0, 62, 64×64)   像素星盤搖桿底座（STICK_BASE）
## - (68, 62, 24×24)  像素切面晶球搖桿頭（STICK_KNOB）
## - y = 128 生命框與戰鬥按鈕細框，y = 168 四格組招帶與桌面鍵帽
## - (196, 184) 鎖定血條、(196, 200) 鎖定箭頭、(216, 200) 小血條、(192, 92) 腳下選取環

const OUT := "res://assets/ui/hud_atlas.png"
const ATLAS_W := 256
const ATLAS_H := 216
const TILE := 19

const INK := Color("#242336")
const PLUM_DARK := Color("#160e20")
const PLUM := Color("#231830")
const PLUM_MID := Color("#312244")
const PLUM_HI := Color("#45305e")
const GOLD_DARK := Color("#7d5422")
const GOLD := Color("#dfb15b")
const GOLD_HI := Color("#fce49c")
const GOLD_WHITE := Color("#fff7dc")
const SILVER_DARK := Color("#5d526e")
const SILVER := Color("#aea2c0")
const SILVER_HI := Color("#e4dcf0")
const RUBY_DARK := Color("#781a2d")
const RUBY := Color("#d93854")
const RUBY_HI := Color("#ff9aa6")
const CYAN_DARK := Color("#29668c")
const CYAN := Color("#63c5ff")
const CYAN_HI := Color("#d4f5ff")
const PARCH_DARK := Color("#b89c72")
const PARCH := Color("#ead9b7")
const PARCH_HI := Color("#fff6e3")

const GLYPH_PALETTES := {
	0: { # fuse_idle：兩節相扣中空鎖鏈（待機銀紫）
		"s": SILVER_DARK, "b": SILVER, "h": SILVER_HI, "w": Color("#f6f2ff"),
		"d": Color("#463c57"), "m": Color("#8b7ea0"),
	},
	1: { # fuse_ready：兩節相扣中空鎖鏈（可融合亮金紫晶）
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE,
		"d": Color("#7c46a6"), "m": Color("#d492ff"),
	},
	2: { # locked：鍛金掛鎖
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE, "k": PLUM_DARK,
	},
	3: { # portal：石拱傳送門＋進門箭頭
		"s": SILVER_DARK, "b": SILVER, "h": GOLD_HI, "c": CYAN, "w": CYAN_HI,
	},
	4: { # book：翻開的魔導書
		"s": RUBY_DARK, "b": RUBY, "p": PARCH_DARK, "h": PARCH, "w": PARCH_HI, "g": GOLD_HI,
	},
	5: { # turret：試煉魔像菱晶符印
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "c": CYAN, "w": CYAN_HI,
	},
	6: { # settings：八齒鍛金齒輪
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE, "k": PLUM_DARK,
	},
	7: { # hp_gem：鑲金紅寶石端扣
		"g": GOLD_DARK, "y": GOLD_HI, "s": RUBY_DARK, "b": RUBY, "h": RUBY_HI, "w": Color("#fff0f3"),
	},
	8: { # star：具名秘術四芒金星
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE,
	},
	9: { # sundial：天象日晷（收合環境鍵用）
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE, "c": CYAN,
	},
	10: { # shield_crest：鍛金藍晶紋章盾（工坊護盾設定徽章）
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE, "d": CYAN_DARK, "c": CYAN, "l": CYAN_HI,
	},
	11: { # arrow_right：像素配方箭頭
		"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE,
	},
	12: {"s": GOLD_DARK, "b": GOLD, "h": GOLD_HI, "w": GOLD_WHITE, "r": RUBY},
}

## 17×17 內框像素圖（自動向外補 1px #242336 墨色描邊至 19×19）
const GLYPHS := {
	0: [ # fuse_idle：右上環 (m/d) 與左下環 (h/b/s) 中空穿扣（留出清晰透明中空）
		".......hhhhhh....",
		"......hmmmmmmh...",
		".....hmm....mmh..",
		"....hmm......mmh.",
		"....hmm......mmh.",
		"..hhhhhh....hmmh.",
		".hbbbbbbh...mmh..",
		"hbb....bbh.mmd...",
		"hbb.....bbmmd....",
		"hbb...mmhhmd.....",
		"hbb...mdddd......",
		"hbb.....bbh......",
		".hbb...bbh.......",
		"..sbbbbbs........",
		"...sssss.........",
	],
	1: [ # fuse_ready：同一相扣雙中空鎖鏈輪廓，亮金與紫晶交扣
		".......wwwwww....",
		"......wmmmmmmh...",
		".....wmm....mmh..",
		"....hmm......mmh.",
		"....hmm......mmh.",
		"..wwwwww....hmmh.",
		".whhhhhhw...mmh..",
		"whb....bhw.mmd...",
		"hbb.....hbmmd....",
		"hbb...mmwwmd.....",
		"hbb...mdddd......",
		"hbb.....bbh......",
		".hbb...bbh.......",
		"..sbbbbbs........",
		"...sssss.........",
	],
	2: [ # locked：掛鎖
		".....hhhhh.......",
		"....hbbbbbh......",
		"...hbb...bbh.....",
		"...hb.....bh.....",
		"...hb.....bh.....",
		"..hhhhhhhhhhh....",
		".hwwwwwwwwwwwh...",
		".hbbbbbbbbbbbs...",
		".hbbbbkkkbbbbs...",
		".hbbbbkkkbbbbs...",
		".hbbbbbkkbbbbs...",
		".sbbbbbbbkbbs....",
		".ssbbbbbbbbss....",
		"..ssssssssss.....",
	],
	3: [ # portal：石門框＋發光箭頭穿入
		".....hhhhhhh.....",
		"....hbbbbbbbh....",
		"...hbbcccccbbh...",
		"...hbccwwwccbs...",
		"...hbcwwcwwcbs...",
		"hhhhbcwcccwcbs...",
		"wwwwwwwwwwccbs...",
		"bbbbbbwwwwccbs...",
		"ssssbcwwcwwcbs...",
		"...hbcwcccwcbs...",
		"...hbccwwwccbs...",
		"...hbbcccccbbh...",
		"..hhbbbbbbbbbhh..",
		"..sssssssssssss..",
	],
	4: [ # book：翻開的羊皮紙法典
		"..hhhhh...hhhhh..",
		".hwwwwwh.hwwwwwh.",
		".hwhhhwhbhwhhhwh.",
		".hwpppwgsgwpppwh.",
		".hwhhhwhbhwhhhwh.",
		".hwpppwgsgwpppwh.",
		".hwhhhwhbhwhhhwh.",
		".hwpppwgsgwpppwh.",
		".hwhhhwhbhwhhhwh.",
		".hpppppgsgppppph.",
		".bbbbbbbgsbbbbbb.",
		"..ssssssgssssss..",
		"........g........",
	],
	5: [ # turret：菱晶魔像符印
		".......www.......",
		"......whhhw......",
		".....whccchw.....",
		"....whccwcchw....",
		"...whccwwwcchw...",
		"..whccwwwwwcchw..",
		".whccwwwcwwwcchw.",
		"..sbccwwwwwccbs..",
		"...sbccwwwccbs...",
		"....sbccwccbs....",
		".....sbcccbs.....",
		"......sbbbs......",
		".......sss.......",
	],
	6: [ # settings：八齒鍛金齒輪
		"......hhhh.......",
		"..hh..hbbh..hh...",
		".hbbhhhbbhhhbbh..",
		".hbbbbbbbbbbbbh..",
		"..hbbbkkkkbbbs...",
		"hhhbbkkkkkkbbshhh",
		"hbbbbkk..kkbbbbbs",
		"hbbbbkk..kkbbbbbs",
		"sssbbkkkkkkbbssss",
		"..sbbbkkkkbbbs...",
		".hbbbbbbbbbbbbs..",
		".hbbsssbbsssbbh..",
		"..ss..sbbh..ss...",
		"......ssss.......",
	],
	7: [ # hp_gem：鑲金心鑽紅寶石
		".......yyy.......",
		"......ygggy......",
		".....ygwhwgy.....",
		"....ygwwhbhgy....",
		"...ygwhhhbbhgy...",
		"..ygwhhhbbbbhgy..",
		".ygwhhhbbbbbbhgy.",
		"..gshhbbbbbbbsg..",
		"...gsbbbbbbbsg...",
		"....gsbbbbbsg....",
		".....gsssssg.....",
		"......ggggg......",
		".......ggg.......",
	],
	8: [ # star：四芒秘術星徽
		".......w.........",
		"......whw........",
		"......whw........",
		".....whbhw.......",
		"...wwhhbhhww.....",
		".wwhhhbwbbhhww...",
		"whhhbbbwwbbbhhw..",
		".ssbbbwbwbbbss...",
		"...ssbbbbbss.....",
		".....sbbbs.......",
		"......sbs........",
		"......sbs........",
		".......s.........",
	],
	9: [ # sundial：日月星盤
		"......hhhh.......",
		"....hhwwwwhh.....",
		"...hwwbbbbwwh....",
		"..hwbccccccbwh...",
		".hwbccwwwwccbwh..",
		".hwbcwwcccbcbwh..",
		".hwbcwwccccbbbs..",
		".hwbcwwcccbcbbs..",
		".hwbccwwwwccbbs..",
		"..swbccccccbbs...",
		"...swwbbbbwws....",
		"....ssbbbbss.....",
		"......ssss.......",
	],
	10: [ # shield_crest：鍛金藍晶盾徽
		"...hhhhhhhhhhh...",
		"..hwwwwwwwwwwwh..",
		"..hbbcccccccbbh..",
		"..hbcllcccddbbs..",
		"..hbclllccddbbs..",
		"..hbcclllcddbbs..",
		"...hbccclcddbs...",
		"...hbccclcddbs...",
		"....hbccccdbs....",
		".....hbccdbs.....",
		"......hbbbs......",
		".......hbs.......",
		"........s........",
	],
	11: [ # arrow_right：像素鍛金短箭頭
		"......hh.........",
		"......hwh........",
		"......hwwh.......",
		".hhhhhhwwwh......",
		".hwwwwwwwwwh.....",
		".hbbbbbbbbwh.....",
		".ssssssbbbbs.....",
		"......sbbbs......",
		"......sbbs.......",
		"......sss........",
	],
	12: [ # 服飾店金色短袍
		"....hhh...hhh....",
		"...hwwhwwwhwwh...",
		"..hwhbhhhhbbbhh..",
		".hwhhbbbbbbbbbbs.",
		"hwhhhbbbbbbbhbbbs",
		".hhs.hbbbbbs.bbs.",
		"..s..hbbwbbs..s..",
		".....rrrwhrr.....",
		"....hhbbbbbbh....",
		"....hhbbbbbbbs...",
		"...hhbbbbbbbbs...",
		"...hbbbbbbbbbs...",
		"..hwwhhhhhhhwhs..",
		"..sssssssssssss..",
	],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var atlas := Image.create_empty(ATLAS_W, ATLAS_H, false, Image.FORMAT_RGBA8)
	for col: int in GLYPHS.keys():
		_blit_glyph(atlas, col * TILE, 0, GLYPHS[col], GLYPH_PALETTES[col])

	_draw_plaque_9p(atlas, Vector2i(0, 24), PLUM, GOLD, GOLD_HI, GOLD_DARK, true)
	_draw_plaque_9p(atlas, Vector2i(28, 24), PLUM_HI, GOLD_HI, GOLD_WHITE, GOLD, true)
	_draw_plaque_9p(atlas, Vector2i(56, 24), PLUM, GOLD, GOLD_HI, GOLD_DARK, false)

	_draw_medallion_rim(atlas, Vector2i(84, 24), GOLD_DARK, GOLD, GOLD_HI)
	_draw_medallion_well(atlas, Vector2i(120, 24))
	_draw_medallion_glow(atlas, Vector2i(156, 24))
	_draw_medallion_rim(atlas, Vector2i(196, 24), Color("#7a7a88"), Color("#c8c8d6"), Color("#ffffff"))

	_draw_stick_base(atlas, Vector2i(0, 62))
	_draw_stick_knob(atlas, Vector2i(68, 62))

	# 工坊法典專用像素九宮格與火漆／鑲座／菱框
	_draw_parchment_9p(atlas, Vector2i(96, 62), Color("#e3d2af"), Color("#91786a"), Color("#f5ead2"), Color("#bfa57a"), false)
	_draw_parchment_9p(atlas, Vector2i(124, 62), Color("#f8f0dc"), GOLD_DARK, GOLD_HI, Color("#cbb489"), true)
	_draw_plaque_9p(atlas, Vector2i(152, 62), Color("#7d243b"), GOLD, GOLD_HI, Color("#4c1324"), true)
	_draw_plaque_9p(atlas, Vector2i(180, 62), Color("#a8344f"), GOLD_HI, GOLD_WHITE, Color("#61192e"), true)
	_draw_wax_seal(atlas, Vector2i(208, 62))
	_draw_empty_socket(atlas, Vector2i(96, 92))
	_draw_diamond_socket(atlas, Vector2i(132, 92))
	_draw_slider_grabber(atlas, Vector2i(160, 92))
	_draw_combat_trim(atlas)
	_draw_target_trim(atlas)

	if "--hud-only" in OS.get_cmdline_user_args():
		quit(atlas.save_png(OUT))
		return

	var err := _status_marks().save_png("res://assets/ui/status_marks.png")
	if err == OK:
		err = _physical_marks().save_png("res://assets/ui/physical.png")
	if err == OK:
		err = _awareness_marks().save_png("res://assets/ui/awareness.png")
	if err == OK:
		err = _fitting_room().save_png("res://assets/ui/fitting_room.png")
	if err == OK:
		err = preload("res://tools/job_stage.gd").new().generate()
	if err == OK:
		err = atlas.save_png(OUT)
	if err != OK:
		printerr("無法寫入 HUD 像素圖集：", error_string(err))
		quit(1)
		return
	quit(0)


## 斜切兩端的鍛金飾帶，亮邊只留在上緣。
func _ribbon(img: Image, rect: Rect2i, bevel: int, tone: Color) -> void:
	for row in rect.size.y:
		var inset := maxi(0, bevel - mini(row, rect.size.y - row - 1))
		img.fill_rect(Rect2i(rect.position.x + inset, rect.position.y + row, rect.size.x - 2 * inset, 1), tone)


func _draw_combat_trim(img: Image) -> void:
	# 生命框。左側菱形鑲紅寶石，右側做成羽尖。
	var rail := Rect2i(16, 136, 173, 24)
	_ribbon(img, rail, 11, PLUM_DARK)
	_ribbon(img, rail.grow(-2), 9, GOLD)
	_ribbon(img, rail.grow(-3), 8, GOLD_DARK)
	_ribbon(img, rail.grow(-4), 7, PLUM_DARK)
	img.fill_rect(Rect2i(33, 138, 141, 1), GOLD_HI)
	for i in 3:
		var length := 28 - i * 6
		img.fill_rect(Rect2i(21, 135 - i * 2, length, 2), PLUM_DARK)
		img.fill_rect(Rect2i(21, 135 - i * 2, length - 2, 1), GOLD if i == 0 else GOLD_DARK)
	for x in [20, 178]:
		var r := 19 if x == 20 else 7
		var diamond := Rect2i(x - r, 148 - r, r * 2, r * 2)
		_ribbon(img, diamond, r - 1, INK)
		_ribbon(img, diamond.grow(-2), r - 3, GOLD_HI)
		_ribbon(img, diamond.grow(-3), r - 4, GOLD_DARK)
		_ribbon(img, diamond.grow(-5), r - 6, PLUM if x == 20 else GOLD_WHITE)

	# 四格共用深色凹槽，兩端收成展翼；讓亮色留給排入的元素。
	var band := Rect2i(6, 173, 180, 38)
	_ribbon(img, band, 18, PLUM_DARK)
	_ribbon(img, band.grow(-2), 16, GOLD)
	_ribbon(img, band.grow(-3), 15, GOLD_DARK)
	_ribbon(img, band.grow(-4), 14, PLUM_MID)
	for i in 4:
		var socket := Rect2i(26 + 36 * i, 177, 32, 30)
		_ribbon(img, socket, 8, PLUM_HI)
		_ribbon(img, socket.grow(-1), 7, PLUM_DARK)
		_ribbon(img, socket.grow(-3), 6, INK)
		img.fill_rect(Rect2i(socket.position.x + 11, 175, 10, 1), GOLD_HI)
	for sign_x in [-1, 1]:
		var tip := 0 if sign_x == 1 else 191
		for row in 3:
			for i in 17 - 3 * row:
				var x: int = tip + sign_x * (2 + i + 4 * row)
				var y := 179 + row * 6 + floori(i / 2.0)
				img.fill_rect(Rect2i(x, y, 1, 5), INK)
				img.set_pixel(x, y + 1, GOLD_HI)
				img.set_pixel(x, y + 2, GOLD)
				img.set_pixel(x, y + 3, GOLD_DARK)
	for x in [20, 60, 96, 132, 172]:
		_ribbon(img, Rect2i(x - 3, 188, 6, 8), 2, PLUM_DARK)
		_ribbon(img, Rect2i(x - 2, 189, 4, 6), 1, GOLD)
		img.fill_rect(Rect2i(x - 1, 190, 2, 2), GOLD_WHITE)

	# 使用灰階讓同一圈細邊可染元素色、古金或冷卻時的灰紫。
	for y in 32:
		for x in 32:
			var dx := absf(x - 15.5)
			var dy := absf(y - 15.5)
			var d := maxf(maxf(dx, dy), (dx + dy) * 0.7071)
			if d > 15.2 or d < 11.5:
				continue
			var col := PLUM_DARK
			if d < 14.2 and d >= 12.8:
				col = Color.WHITE if x + y < 32 else Color("#968290")
			elif d < 12.8:
				col = Color("#4c415c")
			if minf(dx, dy) < 1.0 and d > 12.0:
				col = Color.WHITE
			img.set_pixel(196 + x, 128 + y, col)
	for rect: Rect2i in [Rect2i(196, 168, 18, 16), Rect2i(216, 168, 32, 16)]:
		_ribbon(img, rect, 3, PLUM_DARK)
		_ribbon(img, rect.grow(-1), 2, GOLD_DARK)
		_ribbon(img, rect.grow(-2), 1, INK)
		img.fill_rect(Rect2i(rect.position.x + 3, rect.position.y + 1, rect.size.x - 6, 1), GOLD)


func _draw_target_trim(img: Image) -> void:
	var rail := Rect2i(198, 186, 56, 12)
	_ribbon(img, rail, 5, PLUM_DARK)
	_ribbon(img, rail.grow(-1), 4, GOLD_DARK)
	_ribbon(img, rail.grow(-2), 3, GOLD)
	_ribbon(img, rail.grow(-3), 2, PLUM_DARK)
	img.fill_rect(Rect2i(203, 187, 46, 1), GOLD_HI)
	for x in [201, 251]:
		_ribbon(img, Rect2i(x - 5, 187, 10, 10), 4, INK)
		_ribbon(img, Rect2i(x - 3, 189, 6, 6), 2, GOLD_HI)
		_ribbon(img, Rect2i(x - 2, 190, 4, 4), 1, GOLD_DARK)
		img.fill_rect(Rect2i(x - 1, 191, 2, 2), GOLD_WHITE)
	# 中心菱光和向下的雙翼。暗色外輪廓保證雪地也能辨認。
	var rows := [
		".......k.......",
		"kk....khk....kk",
		"khkk.khwhk.kkhk",
		"kghhkkkhkkkhhgk",
		".kdghhkkkhhgdk.",
		"..kdgghhhggdk..",
		"...kddghgddk...",
		"....kkghgkk....",
		"......kgk......",
		".......k.......",
	]
	var palette := {"k": PLUM_DARK, "g": GOLD, "h": GOLD_HI, "w": GOLD_WHITE, "d": GOLD_DARK}
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != ".":
				img.set_pixel(196 + x, 200 + y, palette[key])
	_ribbon(img, Rect2i(216, 200, 26, 7), 3, PLUM_DARK)
	_ribbon(img, Rect2i(217, 201, 24, 5), 2, Color("#635064"))
	img.fill_rect(Rect2i(219, 202, 20, 3), INK)
	# 四枚黃銅箭簇圍住腳底。保留斷口，不蓋住地面法術。
	for y in 32:
		for x in 32:
			var dx := absf(x - 15.5)
			var dy := absf(y - 15.5)
			var distance := Vector2(dx, dy).length()
			var at := Vector2i(192 + x, 92 + y)
			if distance > 11.6 and distance < 14.6 and minf(dx, dy) > 3.0:
				img.set_pixelv(at, GOLD_HI if absf(distance - 13.1) < 0.66 else Color(INK, 0.84))
			var tip := minf(dx, dy) + absf(maxf(dx, dy) - 13.0)
			if tip < 3.8:
				img.set_pixelv(at, INK if tip > 2.0 else (GOLD_WHITE if tip < 1.5 else GOLD))


func _blit_glyph(atlas: Image, ox: int, oy: int, rows: Array, pal: Dictionary) -> void:
	var tile := Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	var y_off := maxi(1, (TILE - rows.size()) / 2)
	var max_w := 0
	for r: String in rows:
		max_w = maxi(max_w, r.length())
	var x_off := maxi(1, (TILE - max_w) / 2)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			var p := Vector2i(x + x_off, y + y_off)
			if p.x < 0 or p.x >= TILE or p.y < 0 or p.y >= TILE:
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var e := p + d
				if e.x >= 0 and e.x < TILE and e.y >= 0 and e.y < TILE and tile.get_pixelv(e).a == 0.0:
					tile.set_pixelv(e, INK)
			tile.set_pixelv(p, pal.get(ch, GOLD))
	atlas.blit_rect(tile, Rect2i(0, 0, TILE, TILE), Vector2i(ox, oy))


## 24×24 像素九宮格牌匾（8px 角邊，切角鍛金雙框＋四角像素鉚釘）
func _draw_plaque_9p(img: Image, origin: Vector2i, fill: Color, rim: Color, hi: Color, shade: Color, ornate: bool) -> void:
	var s := 24
	for y in s:
		for x in s:
			# 切掉四角各 1px 做出像素斜角牌匾
			if (x == 0 or x == s - 1) and (y == 0 or y == s - 1):
				continue
			var c := fill
			var edge_x := mini(x, s - 1 - x)
			var edge_y := mini(y, s - 1 - y)
			var edge := mini(edge_x, edge_y)
			if edge == 0 or (edge_x == 1 and edge_y == 1):
				c = INK
			elif edge == 1:
				c = hi if (y <= 2 or x <= 2) else shade
			elif edge == 2:
				c = rim if y < s - 3 else shade
			elif y == 3:
				c = fill.lightened(0.18)
			elif y == s - 4:
				c = PLUM_DARK
			elif ornate and edge == 4 and (x >= 4 and x <= s - 5) and (y >= 4 and y <= s - 5):
				if edge_x == 4 or edge_y == 4:
					c = fill.lerp(rim, 0.36)
			img.set_pixelv(origin + Vector2i(x, y), c)
	if ornate:
		for corner: Vector2i in [Vector2i(4, 4), Vector2i(s - 5, 4), Vector2i(4, s - 5), Vector2i(s - 5, s - 5)]:
			img.set_pixelv(origin + corner, hi)
			img.set_pixelv(origin + corner + Vector2i(1 if corner.x < 12 else -1, 0), rim)
			img.set_pixelv(origin + corner + Vector2i(0, 1 if corner.y < 12 else -1), shade)


## 32×32 像素八角切面鍛金圓章框（取代平滑向量 draw_circle）
func _draw_medallion_rim(img: Image, origin: Vector2i, dark: Color, mid: Color, bright: Color) -> void:
	var s := 32
	var center := Vector2(15.5, 15.5)
	for y in s:
		for x in s:
			var dx := absf(float(x) - center.x)
			var dy := absf(float(y) - center.y)
			# 八角像素距離場（結合歐氏與曼哈頓切角，消除平滑鋸齒感，呈現精緻像素圓章）
			var oct := maxf(maxf(dx, dy), (dx + dy) * 0.7071)
			if oct > 15.2:
				continue
			if oct >= 14.1:
				img.set_pixelv(origin + Vector2i(x, y), INK)
			elif oct >= 12.6:
				var top_left := (float(x) + float(y)) < 30.0
				img.set_pixelv(origin + Vector2i(x, y), bright if top_left else dark)
			elif oct >= 11.3:
				img.set_pixelv(origin + Vector2i(x, y), mid)
			elif oct >= 10.2:
				img.set_pixelv(origin + Vector2i(x, y), PLUM_DARK)
	# 四向鍛金鉚扣
	for stud: Vector2i in [Vector2i(15, 2), Vector2i(16, 2), Vector2i(15, 29), Vector2i(16, 29),
			Vector2i(2, 15), Vector2i(2, 16), Vector2i(29, 15), Vector2i(29, 16)]:
		img.set_pixelv(origin + stud, bright)


## 32×32 像素寶石凹槽內井（灰階白底，繪製時乘上元素色／面板色）
func _draw_medallion_well(img: Image, origin: Vector2i) -> void:
	var s := 32
	var center := Vector2(15.5, 15.5)
	for y in s:
		for x in s:
			var dx := absf(float(x) - center.x)
			var dy := absf(float(y) - center.y)
			var oct := maxf(maxf(dx, dy), (dx + dy) * 0.7071)
			if oct > 11.6:
				continue
			# 上亮下暗的階梯像素寶石切面亮度（3 階硬邊色階，非平滑漸層）
			var v := 0.78
			if y <= 8 and oct >= 7.0 and x >= 8 and x <= 23:
				v = 1.0
			elif y <= 13:
				v = 0.88
			elif y >= 21:
				v = 0.56
			if oct >= 9.6:
				v *= 0.72
			img.set_pixelv(origin + Vector2i(x, y), Color(v, v, v, 0.98))


## 36×36 像素選取／可融合外光環
func _draw_medallion_glow(img: Image, origin: Vector2i) -> void:
	var s := 36
	var center := Vector2(17.5, 17.5)
	for y in s:
		for x in s:
			var dx := absf(float(x) - center.x)
			var dy := absf(float(y) - center.y)
			var oct := maxf(maxf(dx, dy), (dx + dy) * 0.7071)
			if oct >= 15.3 and oct <= 17.3:
				var a := 0.92 if (oct >= 15.8 and oct <= 16.8) else 0.48
				img.set_pixelv(origin + Vector2i(x, y), Color(1.0, 1.0, 1.0, a))


## 64×64 像素星盤搖桿底盤
func _draw_stick_base(img: Image, origin: Vector2i) -> void:
	var s := 64
	var center := Vector2(31.5, 31.5)
	for y in s:
		for x in s:
			var dx := float(x) - center.x
			var dy := float(y) - center.y
			var adx := absf(dx)
			var ady := absf(dy)
			var oct := maxf(maxf(adx, ady), (adx + ady) * 0.7071)
			if oct > 30.6:
				continue
			if oct >= 27.4 and absf(adx - ady) > 3.0:
				var edge := Color(PLUM_DARK, 0.82)
				if oct >= 28.3 and oct < 29.4:
					edge = GOLD_HI if x + y < 62 else GOLD
				img.set_pixelv(origin + Vector2i(x, y), edge)
			elif absf(oct - 16.2) < 0.75 and ((x / 3 + y / 3) % 2 == 0):
				img.set_pixelv(origin + Vector2i(x, y), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.42))
			else:
				img.set_pixelv(origin + Vector2i(x, y), Color(PLUM_DARK.r, PLUM_DARK.g, PLUM_DARK.b, 0.36))
	# 指向外圈的四枚羅盤尖，斜角留白以透出地形。
	for p: Vector2i in [Vector2i(32, 4), Vector2i(32, 60), Vector2i(4, 32), Vector2i(60, 32)]:
		var r := Rect2i(origin + p - Vector2i(3, 3), Vector2i(6, 6))
		_ribbon(img, r, 2, PLUM_DARK)
		_ribbon(img, r.grow(-1), 1, GOLD)
		_ribbon(img, r.grow(-2), 0, GOLD_WHITE)


## 24×24 像素切面晶球搖桿頭（灰階白晶芯＋古金邊框，繪製時可染瞄準元素色）
func _draw_stick_knob(img: Image, origin: Vector2i) -> void:
	var s := 24
	var center := Vector2(11.5, 11.5)
	for y in s:
		for x in s:
			var adx := absf(float(x) - center.x)
			var ady := absf(float(y) - center.y)
			var oct := maxf(maxf(adx, ady), (adx + ady) * 0.7071)
			if oct > 11.2:
				continue
			if oct >= 10.0:
				img.set_pixelv(origin + Vector2i(x, y), INK)
			elif oct >= 8.5:
				img.set_pixelv(origin + Vector2i(x, y), GOLD_HI if (x + y < 22) else GOLD_DARK)
			else:
				var v := 0.84
				if x >= 7 and x <= 12 and y >= 5 and y <= 8:
					v = 1.0
				elif y >= 15:
					v = 0.62
				img.set_pixelv(origin + Vector2i(x, y), Color(v, v, v, 0.96))


## 24×24 羊皮紙卡片像素九宮格
func _draw_parchment_9p(img: Image, origin: Vector2i, fill: Color, border: Color, hi: Color, shade: Color, active: bool) -> void:
	var s := 24
	for y in s:
		for x in s:
			if (x == 0 or x == s - 1) and (y == 0 or y == s - 1):
				continue
			var edge_x := mini(x, s - 1 - x)
			var edge_y := mini(y, s - 1 - y)
			var edge := mini(edge_x, edge_y)
			var c := fill
			if edge == 0 or (edge_x == 1 and edge_y == 1):
				c = Color("#46333f") if active else border.darkened(0.28)
			elif edge == 1:
				c = hi if (x <= 2 or y <= 2) else border
			elif edge == 2 and active:
				c = GOLD if y < s - 3 else GOLD_DARK
			elif y >= s - 3:
				c = shade
			elif y == 2:
				c = hi
			img.set_pixelv(origin + Vector2i(x, y), c)
	if active:
		for corner: Vector2i in [Vector2i(3, 3), Vector2i(s - 4, 3), Vector2i(3, s - 4), Vector2i(s - 4, s - 4)]:
			img.set_pixelv(origin + corner, GOLD_HI)


## 28×28 像素火漆封印章（不規則封蠟邊＋內圈浮雕金環）
func _draw_wax_seal(img: Image, origin: Vector2i) -> void:
	var s := 28
	var center := Vector2(13.5, 13.5)
	var wax_dark := Color("#4c1324")
	var wax_mid := Color("#7d243b")
	var wax_hi := Color("#ad3854")
	for y in s:
		for x in s:
			var dx := float(x) - center.x
			var dy := float(y) - center.y
			var ang := atan2(dy, dx)
			var wobble := sin(ang * 5.0) * 0.55 + cos(ang * 3.0) * 0.35
			var r := sqrt(dx * dx + dy * dy) - wobble
			if r > 12.8:
				continue
			if r >= 11.6:
				img.set_pixelv(origin + Vector2i(x, y), INK)
			elif r >= 9.8:
				img.set_pixelv(origin + Vector2i(x, y), wax_hi if (dx + dy < -2.0) else wax_dark)
			elif r >= 8.2 and r <= 9.2:
				img.set_pixelv(origin + Vector2i(x, y), GOLD_HI if (dx + dy < 0.0) else GOLD)
			else:
				img.set_pixelv(origin + Vector2i(x, y), wax_mid if (dy > -3.0) else wax_hi)


## 32×32 空星槽像素八角凹座
func _draw_empty_socket(img: Image, origin: Vector2i) -> void:
	var s := 32
	var center := Vector2(15.5, 15.5)
	for y in s:
		for x in s:
			var adx := absf(float(x) - center.x)
			var ady := absf(float(y) - center.y)
			var oct := maxf(maxf(adx, ady), (adx + ady) * 0.7071)
			if oct > 14.8:
				continue
			if oct >= 13.6:
				img.set_pixelv(origin + Vector2i(x, y), INK)
			elif oct >= 12.1:
				img.set_pixelv(origin + Vector2i(x, y), GOLD_DARK if (x + y > 30) else GOLD)
			else:
				var manhattan := adx + ady
				if absf(manhattan - 6.0) < 0.85:
					img.set_pixelv(origin + Vector2i(x, y), Color("#6d5b84"))
				else:
					img.set_pixelv(origin + Vector2i(x, y), PLUM_DARK if y < 16 else PLUM)


## 24×24 融合元素菱形鍛金底座
func _draw_diamond_socket(img: Image, origin: Vector2i) -> void:
	var s := 24
	var half := 11.5
	for y in s:
		for x in s:
			var d := absf(float(x) - half) + absf(float(y) - half)
			if d > 11.2:
				continue
			if d >= 10.0:
				img.set_pixelv(origin + Vector2i(x, y), INK)
			elif d >= 8.4:
				img.set_pixelv(origin + Vector2i(x, y), GOLD_HI if (x + y < 22) else GOLD_DARK)
			else:
				img.set_pixelv(origin + Vector2i(x, y), PLUM_MID)


## 20×20 像素護盾滑桿藍晶游標
func _draw_slider_grabber(img: Image, origin: Vector2i) -> void:
	var s := 20
	var half := 9.5
	for y in s:
		for x in s:
			var d := absf(float(x) - half) + absf(float(y) - half)
			if d > 9.2:
				continue
			if d >= 8.0:
				img.set_pixelv(origin + Vector2i(x, y), INK)
			elif d >= 6.4:
				img.set_pixelv(origin + Vector2i(x, y), GOLD_HI if (x + y < 18) else GOLD_DARK)
			elif d >= 3.2:
				img.set_pixelv(origin + Vector2i(x, y), CYAN if (y < 11) else CYAN_DARK)
			else:
				img.set_pixelv(origin + Vector2i(x, y), CYAN_HI)

# 衣鏡的夜空、帷幕和木座。以四倍 nearest 顯示，中央留給角色與持物。
func _fitting_room() -> Image:
	var image := Image.create_empty(136, 136, false, Image.FORMAT_RGBA8)
	var sky := [Color("#241e44"), Color("#302653"), Color("#3c3268"), Color("#504176"), Color("#62497b")]
	var cloth := [Color("#38162f"), Color("#531833"), Color("#7d233e"), Color("#a83950"), Color("#ca5559")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 774
	for y in 136:
		for x in 136:
			var u := mini(x, 135 - x)
			var distance := Vector2(x - 67.5, (y - 92) * 0.73).length()
			var tone := clampi(int((81.0 - distance + rng.randf_range(-2.6, 2.6)) / 17.0), 0, 4)
			var color: Color = sky[tone]
			var arch := Vector2(x - 67.5, minf(0, y - 53)).length()
			if arch > 50:
				color = Color("#372240")
			elif arch > 48 or (arch > 45 and arch < 46):
				color = GOLD.lerp(PLUM_MID, 0.45)
			elif y < 102 and rng.randf() < 0.009:
				color = Color("#be94ae")
			image.set_pixel(x, y, color)
	for star: Vector2i in [Vector2i(36, 32), Vector2i(94, 19), Vector2i(109, 71), Vector2i(21, 85)]:
		image.fill_rect(Rect2i(star.x - 2, star.y, 5, 1), GOLD)
		image.fill_rect(Rect2i(star.x, star.y - 3, 1, 7), GOLD)
		image.set_pixelv(star, GOLD_WHITE)
	for y in range(109, 136):
		image.fill_rect(Rect2i(0, y, 136, 1), Color("#24162f") if y % 7 == 0 else Color("#44283b"))
	for y in 136:
		var width := 12 + roundi(34.0 * pow((y - 84.0) / 84.0, 2))
		for x in width:
			var fold := sin(float(x) * 22.0 / width + 0.3)
			var color: Color = cloth[roundi(1.6 + 1.55 * fold + x * 0.6 / width)]
			if x == width - 1:
				color = GOLD_DARK
			if x == width - 2 or absf(y - 84 - x * 0.25) < 1.6:
				color = GOLD_HI if fold > 0.5 else GOLD
			image.set_pixel(x, y, color)
			image.set_pixel(135 - x, y, color)
	for y in range(108, 135):
		var inset := maxi(0, absi(y - 119) - 4)
		var brass := y in [108, 109, 127, 128, 132]
		var color := GOLD if brass else (Color("#844356") if y < 127 else PLUM_DARK)
		image.fill_rect(Rect2i(17 + inset * 2, y, 102 - inset * 4, 1), color)
	image.fill_rect(Rect2i(43, 116, 50, 3), Color("#49273d"))
	image.fill_rect(Rect2i(49, 115, 38, 5), Color("#49273d"))
	return image


## 短暫的起疑與確認訊號。沿用 HUD 的墨邊、鍛金及紅寶石色票。
func _awareness_marks() -> Image:
	var image := Image.create_empty(2 * TILE, TILE, false, Image.FORMAT_RGBA8)
	_blit_glyph(image, 0, 0, [
		"..hhhhh", ".hwwwwhh", "hwwg.gwhg", "hhg...ghg", ".g....ghg", ".....hhg",
		"....hhg", "...hhg", "...hgg", "....g", "", "...whg", "...hhg", "....g",
	], {"w": GOLD_WHITE, "h": GOLD_HI, "g": GOLD})
	_blit_glyph(image, TILE, 0, [
		".whhh", "whhhrr", "whhrrr", "whhrrr", ".hrrrs", ".hrrr", ".hrrr", ".hrrs",
		"..rr", "..rs", "", ".whrr", ".hrrs", "..rs",
	], {"w": GOLD_WHITE, "h": RUBY_HI, "r": Color("#ff5136"), "s": RUBY_DARK})
	return image


## 依 PhysicalCombat.Action 順序。沿用 HUD 的銀邊、鍛金、紅寶石與青色切面。
func _physical_marks() -> Image:
	var image := Image.create_empty(15 * TILE, TILE, false, Image.FORMAT_RGBA8)
	var palette := {"w": GOLD_WHITE, "g": GOLD, "y": GOLD_HI, "b": GOLD_DARK,
		"c": CYAN_HI, "t": CYAN, "v": Color("#b992fc"), "p": Color("#7655a4"),
		"s": SILVER, "d": SILVER_DARK, "r": RUBY, "h": RUBY_HI,
		"k": INK, "l": Color("#b9ff7e"), "a": Color("#49b277")}
	var marks := [
		["............www", "..........wwwws", ".........wwwssd", "........wwcssd",
			".......wwcssd", "......wwcssd", "..y..wwcssd", "..gywwcssd",
			"...gycssd", "....yryd", "...gbyyg", "..gb...yg", ".yg.....g", "yg", "g"],
		[".....c......www", "......tc..wwwws", ".......ctwwssd", "........csstd",
			".....wwccstd", ".cccccttstd", "....tttcy....c", "....tcc.cg..ct",
			"..cccc...yctt", ".ctt...cctt", "tt..cctt", "..ctt", ".t"],
		[".......ccccc", ".....ccvvvc..c", "...ccvvpp...cc", "..cvpp....ccvc", ".cvp.....cvvvvc",
			".cp..v....ppppp", "cv...wv......vc", "cv....wwv....vc", "cp.....wwv..vc",
			"ppppp...wv..vc", ".vvvvc.....vc", "..vvc....pvc", "..vc..ppvcc", "..c..vvcc", "....ccc"],
		[".y............y", "..g...www....g", "...b..wyw...b", "......wyw", ".r....wyw....r",
			"..h...wyw...h", "..rh..wyw..hr", "...ry.wyw.yr", "....gywywyg", "..gggyhhhyggg",
			".....ghrhg", "......grg", "......gyg", ".......y", ".......g"],
		[".....ccccc", "...cccccccc...c", "..cct.....cc..c", ".cct.......cccc", ".ct..www....ccc",
			"ct..wwwc.wwwccc", "ct..ccc.cwws", "ct.....cccss", "ct..ww.ccc.s", "ct...scc.ct",
			".ct....ttt...c", ".cct........cc", "..cct.....ccc", "...ccccttccc", ".....cccc"],
		[".......y", "......ywy", ".....yhwhy", "..r..ghwhg..r", "..hr.ghwhg.rh", "...hr.hwh.rh",
			"....hrhwhrh", ".....gywyg", ".yyyywyrywyyyy", "...gghhwhhgg", "....ghhwhhg",
			"....rhgyghr", "...rh..g..hr", "..r....y....r", ".......g"],
		# 潛行的兜帽、帶鑰匙的發條鼠、煙幕瓶、刺殺提示。
		[".......cc", ".....cttttc", "....cttttttc", "...cttttttttc", "..cttt...ttttc",
			"..ctt.......tc", ".ct..yy...yy.tc", ".tt..yy...yy.tt", ".ttt.......tttt",
			"..ttcccttccctt", "...tcccttttct", "..ttttcccctttt", ".tttttttttttttt", "tttccttttttccttt"],
		["...yy.yy", "...yg.gy", "....ggg", ".....g...ww..ww", ".....b..wygywygw",
			"....ggggggbbbbbb", "...gyyyygggyyyg", "..gywwwyygyy.yy", "g.gyyggggggg.ggy", ".ggggbbbbggggggh",
			"..bgggggggggggb", "....bb....bbb", "....yy.....yy"],
		["...........ss", "........sssd", "......ssdd...s", "......d..sssd", ".....gyyg",
			".....bggb", ".....s..s", "....wsvvss", "...wsvvvvvss", "..wsvwvvvvvp", "..svvwwvvppp",
			"..svvvvppppp", "...sppppppp", "....ssssss"],
		# 背刺。青色背影、斜向白刃和接觸點金星，與正面重擊後的紅色處決分開。
		["....cccc........g", "...cttttc......gy", "..cttttttc....gy", "..cttttttc.y.gy",
			"..cttttttc.gyg", "...cttttc..wwgy", "....cttc..wws.gy", "..ccckkk.wws",
			".ctttykkwwsktc", "ctttkykwws.kttc", "cttyywywwyykttc", "ctttkygykkttttc",
			"cttkkgkytkktttc", "cttttttkttttttc", "ctttttttttttttc"],
		[".......ww", "......wcs", ".....wcts", ".....wcst....ww", "....wwct...wwcs",
			"wwwwwcttwwcccts", ".cccccgggtttss", "..tttgy.ygttt", ".sssttgggccccc",
			"stcccwwttcwwwww", "scww...tcw", "ww....tscw", "......scw", "......sw", "......w"],
		["..........ll", ".........lwal", "........lwwa", ".........aa", ".......ww...l", "......wc....a",
			".....wc..l", "....wc..lwl", "...wc....a", "..wc", ".wc", "w"],
		[".........ccccc", "............c", "...........c", ".........ccccc", ".......wc", "......wc..ccc",
			".....wc....c", "....wc....ccc", "...wc", "..wc", ".wc", "w"],
		[".......vvvvv", "......vp...vv", "......v..vv.v", "......vv..vvv", ".......wp",
			"......wc...v", ".....wc..vvv", "....wc", "...wc", "..wc", ".wc", "w"],
		["......y", ".....ywy....w", "....gywyg..wyw", ".y..ghrhg...w", "..g.ggrgg",
			"...gygyg", "....ggg", ".....g", ".....gb", ".....gb..y", "...y.gb.y", "....ygyg", "..yyywyyy", "....ygyg", "...y...y"],
	]
	for i in marks.size():
		_blit_glyph(image, i * TILE, 0, marks[i], palette)
	return image


## 狀態與拾取。以輪廓區別相近色相的負面效果，十字外擴一像素的墨線沿用 HUD。
func _status_marks() -> Image:
	const Marks := preload("res://src/ui/status_marks.gd")
	var art := {
		"sleep": [".....wwww......", "...wwbi........", "..wwbi......w..",
			".wwbbi.....www.", ".wbbbi......w..", "wwbbbi.........", "wbbbi.......g..",
			"wbbbi......ggg.", "wbbbbi......g..", "ibbbbbi........", ".ibbbbiii....ww",
			".ibbbbbbbwwwwb.", "..iibbbbbbbbi..", "....iiibbbii...", ".......iii....."],
		"confused": [".....wwwww.....", "...wwpppppww...", "..wppvvvvvppw..",
			".wpv.......vpw.", ".wpv..www...vp.", "wpv..wpppw...vp", "wpv.wpv.vpw..vp",
			"wpv.wp..vpw..vp", "wpv.wpppppv..vp", ".wpv.vvvvv..vp.", ".wpv.......vpv.",
			"..wppvvvvvppv..", "...wwpppppvv...", ".....vvvvv....."],
		"petrified": ["...wwwwwwwww..", "..wsssisssssd.", ".wsssissssssd.",
			".wssisssssssdd", "wssssiiisssssd", "wsssssidsssssd", "wssssisdsssssd",
			"wsdddisdddddss", "sssiidsssssssd", ".ssidsssssssd.", ".dssisssssssd.",
			"..dsssddddsd..", "..ddsidddsdd..", "...dddiddsd..."],
		"mud": ["..g......gg...", "..o......go..g", ".....g.......o", "....ggg...g...",
			".o..ggo...o...", "....ooo.......", "..gg...gggg...", ".googggoooog..",
			"goggoooogggoo.", "gooooooogooooo", ".doooddoooood.", "...ddddddddd.."],
		"slow": ["ww.........ww","bww.......wwb","ibww.....wwbi",".ibww...wwbi.",
			"..ibww.wwbi..","...ibwwwbi...","....ibbbi....","ww...iii...ww",
			"bww.......wwb","ibww.....wwbi",".ibww...wwbi.","..ibww.wwbi..","...ibwwwbi...",
			"....ibbbi....",".....iii....."],
		"bleeding": [".....w.........","....wrr........","....wrr.....w..","...wrrra...wr..",
			"...wrrra...wra.","..wrrrrra.wrra.","..rwrrrrarrraa.",".rwwrrrrar.aa..",
			".rwrrrrrra.....","rwrrrrrrraa....","rwrrrraaaaa....","rwrraaaaaaa....",
			".rrraaaaaa.....","..aaaaaaa......","....aaa........"],
		"vulnerable": [".....ww..ww....","...wwrg..rgww..","wwwrrg..grrrwww","grrrg..grrrrrrg",
			"graa..ggrraaarg","gra..ggggra.aag","graaaaaaag..arg",".graaaag..gaag.",".graaag..graig.",
			"..graa..graig..","...ga..graig...","...g..graig....",".....graig.....","......gag......"],
		"conductive": ["...w........w..","..wb...ww...bw.",".wb...wwb....bw","wb...wwb.....ib",
			"bi..wwwb..b..ib","bi..wwwbbbb..ib","bi...bbwww...ib","bi....bww....ib",
			".bi...ww....ib.", "..bi..w....ib..","...bi.....ib..."],
		"rooted": ["...ww.....ww...",".wllk.....kllw.",".wlllk...klllw.",".kllllk.kllllk.",
			"..kkkkklkkkkk..",".......l.......","......klk......","....ggggggg....",
			"...gooogooog...","..go..ogg..og..","..o...oggo..o..",".go..og..og.og.",
			"go...o...og..og","o...go....og..o"],
		"halted": ["wwww....wwww","wggg....wggg","wggg....wggg","wggg....wggg",
			"wggg....wggg","wggg....wggg","wggg....wggg","wggg....wggg","wggg....wggg",
			"wggg....wggg","gooo....gooo"],
		"heavy_burning": [".......g.......",".......gg......","...g...ggg.....","..gr..gggg...g.",
			".grr..gwwgg..rg",".grrgggwwgg.grg","grrgggwwwggggrr","grgggwwwwggggrr",
			"grggwwwwwwgggrr","grggwwggwwwggrr",".rggwgggggwggr.",".rrgggrrggggrr.",
			"..rrgrrarrgrr..","...rraaaaarr...",".....aaaaa....."],
		"coin": ["....wwwww....","..wwgggggww..",".wgggooogggg.",".wggooogoogg.",
			"wggoggggggogg","wggogwwgggogg","wggogwwgggogg","gggoggggggogo",".ggoogggoogo.",
			".oggggoogggo.","..oogggggoo..","....ooooo...."],
	}
	var palette := {"w": Color("#fff9de"), "s": Color("#cebea8"), "d": Color("#786562"),
		"p": Color("#f0aefe"), "v": Color("#9453e3"), "b": Color("#83e4ff"), "i": Color("#4884ca"),
		"g": Color("#ffcd55"), "o": Color("#b66b30"), "r": Color("#ff5538"), "a": Color("#ba2540"),
		"l": Color("#abed60"), "k": Color("#41855e")}
	var image := Image.create_empty(Marks.EXTRA.size() * TILE, TILE, false, Image.FORMAT_RGBA8)
	for i in Marks.EXTRA.size():
		_blit_glyph(image, i * TILE, 0, art[Marks.EXTRA[i]], palette)
	return image
