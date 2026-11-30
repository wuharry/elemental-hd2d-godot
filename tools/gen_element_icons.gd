extends SceneTree
## godot --headless --path . --script res://tools/gen_element_icons.gd
## 每個字元是一格像素，空白用「.」。s 是暗面，b 是本色，h 與 w 是亮色。
## 產出：
## - res://assets/ui/element_icons.png（7 基礎元素，19×19/格）
## - res://assets/ui/fused_element_icons.png（12 融合元素，19×19/格）
## - res://assets/characters/element_wisps.png（角色周身的元素小靈，19 種各 9×9，欄位 = 元素 ID）

const OUT := "res://assets/ui/element_icons.png"
const FUSED_OUT := "res://assets/ui/fused_element_icons.png"
const TILE := 19
const WISP_OUT := "res://assets/characters/element_wisps.png"
const WISP_TILE := 9
const INK := Color("#242336")

const GLYPHS := {
	Elements.Type.WATER: [
		"..........h",
		".........hb",
		"........hhb",
		".......hhbbs",
		"......hhhbbs",
		".....hhhhhbb",
		"....hhwhhhbbs",
		"...hhwwhhhbbbs",
		"..hhwwhhhbbbbs",
		"..hwwhhhbbbbbbs",
		".bhwhhhbbbbbbbs",
		".bhwhhbbbbbbbbs",
		".sbhhbbbbbbbbss",
		"..sbbbbbbbbbss",
		"..ssbbbbbbbsss",
		"...sssbbbbbss",
		".....ssssss",
	],
	Elements.Type.FIRE: [
		".........h",
		"........bh",
		".......bhhs",
		"......bhhhs",
		"......bhhhs..h",
		"...h.bbhhhhs.h",
		"...hbbhhhhhsbh",
		"..bhbbhhwhhbhhs",
		"..bhhhhwwhhhhhs",
		".bbhhhhhwwhhhhs",
		".bhhhhhwwwhhhhbs",
		".shhhwwwwwhhhhbs",
		".sbhwwwwwwwhhbs",
		"..sbhwwwwwwhhbs",
		"..sbbhwwwwhhbs",
		"...ssbhwwhhbbs",
		".....ssbbbss",
	],
	Elements.Type.LIGHTNING: [
		".........hhwwww",
		"........hhwwwws",
		"........hwwwbs",
		".......hwwwbs",
		"......hwwwbs",
		".....hwwwbs",
		".....hwwbs",
		"....hwwbbhhhhhh",
		"...hwwbbbbhhhbs",
		"..hhbbbbbhhbbs",
		"..sssssshhbbs",
		".......hhbbs",
		"......hhbbs",
		"......hbbs",
		".....hbbs",
		"....hbs",
		"...hs",
	],
	Elements.Type.ICE: [
		"........w",
		"......w.w.h",
		"......hwwhh",
		"..w....hwh....w",
		"..w.....w.....h",
		"whhw....w....hhhw",
		"...whh.hwh.hhh",
		".....hhwwwhh",
		".......wwh",
		".....bhwwwhb",
		"...bhh.hwh.hhb",
		"bhhb....h....bhhb",
		"..h.....h.....b",
		"..b....bhb....b",
		"......bwhhb",
		"......b.h.b",
		"........b",
	],
	Elements.Type.EARTH: [
		".......hhh",
		"......hwwhh",
		".....hhwwhhs",
		"....hwwwhbbhs",
		"...hhhhbhbbbhs",
		"..hhhbbbhbbbbs",
		"..hbbbbhsbbbbbs",
		".hbbbbbsbbbbbbs",
		".hbbbbbssbbbbbs",
		".hbbbbsbbbbbbss",
		"..sbbbsbbbbbsss",
		"..ssbsbbbbbsss",
		"...ssbbbbbsss",
		"....sssssss",
	],
	Elements.Type.ARCANE: [
		"........w",
		".......hwh",
		"..h...hbwbh...h",
		".hwh..hbbbh..hwh",
		"..h..hbbbbbh..h",
		"....hbbhhhbbh",
		"...hbbh...hbbh",
		"..hhbh..w..hbhs",
		".hbbbb.wwwh.bbbhs",
		"..shbh..h..hbhs",
		"...sbbh...hbbs",
		"....sbbhhhbbs",
		"..h..sbbbbbs..h",
		".hwh..sbbbs..hwh",
		"..h...sbwbs...h",
		".......sws",
		"........s",
	],
	Elements.Type.LIFE: [
		".............hhh",
		"...........hhwwhs",
		"..........hhwwhbs",
		".hh......hhwhhbbs",
		".hwwhh...hwhhbbss",
		".hhwwhh..hhbbbss",
		"..hhwwhhs.hbbss",
		"..shhwwhs.hbss",
		"...sbbwhh.hbs",
		"....ssbwhhbs",
		"......sbhhbs",
		".......shbs",
		".......shbs",
		"......shhbs",
		".....shhhbbs",
		"....shbbbbbbs",
		".....sssssss",
	],
	# ---------- 12 種已定融合元素 ----------
	Elements.Type.STEAM: [
		".....ww...ww",
		"....whh..whhs",
		"....hhb..hhbs",
		".....hbb..hbs",
		"....hhwhh.bbs",
		"...hwwwwwb..s",
		"..hwwhhhhbbs",
		"..hhwhhhhhbbs",
		".bhhbbbbbbbbs",
		".bhwwhbbbbbbbs",
		".sbhhhhbbbbss",
		"..ssbbbbbbss",
		"....sssssss",
		"...ww...ww",
		"..whh..whh",
		"...bb...bb",
	],
	Elements.Type.MIST: [
		"......hhhhh",
		"....hhwwwhhhs",
		"...hwwhhhbhhbs",
		"..hwhb.....sbs",
		"......hhhhh",
		"..hhhhwwwhhhbs",
		".hwwhhhhbbbbss",
		".shbb....ssss",
		".....hhhhhhh",
		"...hhwwwhhhbbs",
		"..hwwhhhhbbbss",
		"..shbbbbbbss",
		"....ssssss",
		".......hhhh",
		".....hhwhhbs",
		"......sssss",
	],
	Elements.Type.WOOD: [
		"......hhhhh",
		"....hhwwwhhhs",
		"...hhwwhhhbbbs",
		"..hhwhhhbbbbbbs",
		"..hbbbbbbbbbbbs",
		"..sbbbbbbbbbbss",
		"...ssbbbbbssss",
		"......shbs",
		"....h.shbs.h",
		"....bhshbsbh",
		".....sshbss",
		"......shbs",
		"......shbs",
		".....sshbss",
		"....sshhbbss",
		"...ssbb..bbss",
	],
	Elements.Type.POISON: [
		".....w....h",
		".....h...hwh",
		"..........h",
		".......hh",
		"......hwhb",
		".....hhwhbs",
		"....hhwwhhbs",
		"...hhwwhhbbbs",
		"..hhwwhhbbbbbs",
		"..hwwhhbbbbbbbs",
		".bhwhhbbwbbbbbs",
		".bhwhbbwwhbbbbs",
		".sbhhbbwhbbbbss",
		"..sbbbbbbbbbss",
		"..ssbbbbbbbsss",
		"...ssssssssss",
	],
	Elements.Type.LAVA: [
		"........w",
		".......hwh",
		"......hhwhb",
		".....hhwwhbs",
		"....bhwwhhbbs",
		"...bbhwwhbbbbs",
		"..sbbhwwhbbbbbs",
		"..sbbhwhbbbbbbs",
		".ssbbhwhhbbbbss",
		".ssbbhhwwhhbbss",
		".ssbbbhwwhbbbss",
		"..sbbbhwhbbbbss",
		"..ssbbhwhbbbss",
		"...ssbhhhbbss",
		"....ssbbbbss",
		".....ssssss",
	],
	Elements.Type.PLASMA: [
		"........w",
		".......hwh",
		"....h..hwh..h",
		"...hwh.hwh.hwh",
		"....hhbhwbhhh",
		".....hwwwwwb",
		"..hhhwwwwwwbhh",
		".hwwwwwbwwwwwwh",
		"..hhhwwwwwwbhh",
		".....hwwwwwb",
		"....hhbhwbhhh",
		"...hwh.hwh.hwh",
		"....h..hwh..h",
		".......hwh",
		"........s",
	],
	Elements.Type.CRYSTAL: [
		"........w",
		".......hwh",
		"......hhwhb",
		"......hwwhb",
		"...w..hwwhbs",
		"..hwh.hwwhbs.w",
		"..hwhbhwwhbshwh",
		"..hwwbhwwhbshwb",
		".bhwwbhwwhbshbbs",
		".bhwwbhwwhbshbbs",
		".sbwwbhwwhbsbbss",
		"..sbbbhwhbbsbss",
		"..ssbbhhbbssss",
		"...ssbbbbssss",
		"....ssssssss",
	],
	Elements.Type.SUPERCONDUCT: [
		".....hhhhhh",
		"...hhww..wwhh",
		"..hwh......hwh",
		".hwh...ww...hwh",
		".hw...hwws...wh",
		".hb..hwwbs...bh",
		".hb.hwwbhhh..bh",
		".hb..ssswhb..bh",
		".hb....hwb...bh",
		".hw...hwb....wh",
		".hwh..hs....hwh",
		"..hwh......hwh",
		"...ssbb..bbss",
		".....ssssss",
	],
	Elements.Type.METAL: [
		".....hhhhhhh",
		"....hwwwwwwhs",
		"...hwwhhhhhwbs",
		"..hwwhbbbbhhbbs",
		".hwwhbbbbbbhbbs",
		".hwhbbwwwwbbhbs",
		".hwhbbwhhhbbhbs",
		".hwhbbwhbbbhbbs",
		".hbhbbwhbbbhbbs",
		".hbhbbbbbbbbhbs",
		".sbhbbbbbbbbhbs",
		"..sbhbbbbbbhbss",
		"...sbbbbbbbbss",
		"....sbbbbbbss",
		".....sssssss",
	],
	Elements.Type.LIGHT: [
		"........w",
		"........w",
		"...h....w....h",
		"....h..hwh..h",
		".....hhwwwhh",
		"....hhwwwwwhh",
		"....hwwwwwwwh",
		"wwwwhwwwwwwwhwwww",
		"....hwwwwwwwh",
		"....hhwwwwwhh",
		".....hhwwwhh",
		"....h..hwh..h",
		"...h....w....h",
		"........w",
		"........w",
	],
	Elements.Type.MAGNETISM: [
		"...hhhh..hhhh",
		"..hwwww..wwwwh",
		"..hwwhh..hhwwh",
		"..hbbb....bbbh",
		"..hbbb....bbbh",
		"..hbbb....bbbh",
		"..hbbb....bbbh",
		"..hbbb....bbbh",
		"..hbbbb..bbbbh",
		"..sbbbbhhbbbbs",
		"...sbbbbbbbbs",
		"....ssbbbbss",
		"......ssss",
		"....w......w",
		"...hwh....hwh",
	],
	Elements.Type.MAGIC_CRYSTAL: [
		"........w",
		".......hwh",
		"......hhwhb",
		".....hhwwhbs",
		"....hhwwhhbbs",
		"...hhwwwhhbbbs",
		"..hhwwwwwhhbbbs",
		"..hwwwhhwwhbbbs",
		"..hwwh..hwhbbbs",
		"..sbbh..hbbbbbss",
		"...sbbhhbbbbbss",
		"....sbbbbbbbss",
		".....sbbbbbss",
		"......sbbbss",
		".......sbss",
		"........ss",
	],
}

const PALETTES := {
	Elements.Type.WATER: {"s": Color("#285a99"), "b": Elements.INFO[Elements.Type.WATER]["color"], "h": Color("#65d3ef"), "w": Color("#ddffff")},
	Elements.Type.FIRE: {"s": Color("#ba393c"), "b": Elements.INFO[Elements.Type.FIRE]["color"], "h": Color("#ff9f39"), "w": Color("#ffdf85")},
	Elements.Type.LIGHTNING: {"s": Color("#4c287d"), "b": Elements.INFO[Elements.Type.LIGHTNING]["color"], "h": Color("#bd9bff"), "w": Color("#e4d1ff")},
	Elements.Type.ICE: {"b": Color("#62aaca"), "h": Elements.INFO[Elements.Type.ICE]["color"], "w": Color("#f0ffff")},
	Elements.Type.EARTH: {"s": Color("#70503e"), "b": Elements.INFO[Elements.Type.EARTH]["color"], "h": Color("#e5b474"), "w": Color("#ffe2a8")},
	Elements.Type.ARCANE: {"s": Color("#634294"), "b": Elements.INFO[Elements.Type.ARCANE]["color"], "h": Color("#dfa9ff"), "w": Color("#fff0ff")},
	Elements.Type.LIFE: {"s": Color("#24754f"), "b": Elements.INFO[Elements.Type.LIFE]["color"], "h": Color("#a4f3a3"), "w": Color("#e4ffc6")},
	# 12 融合元素色票
	Elements.Type.STEAM: {"s": Color("#7c93a8"), "b": Color("#b7c9d9"), "h": Color("#e4eff7"), "w": Color("#ffffff")},
	Elements.Type.MIST: {"s": Color("#54789c"), "b": Color("#8db7db"), "h": Color("#c8e3f7"), "w": Color("#eff9ff")},
	Elements.Type.WOOD: {"s": Color("#4a3b2a"), "b": Color("#62a84b"), "h": Color("#9ce070"), "w": Color("#d9ffb0")},
	Elements.Type.POISON: {"s": Color("#3b6e22"), "b": Color("#86cc33"), "h": Color("#c4f556"), "w": Color("#f0ffb8")},
	Elements.Type.LAVA: {"s": Color("#7a1f16"), "b": Color("#de4d1b"), "h": Color("#ff9a2e"), "w": Color("#fff08a")},
	Elements.Type.PLASMA: {"s": Color("#7a2499"), "b": Color("#d94ee6"), "h": Color("#ff9ef7"), "w": Color("#fff2ff")},
	Elements.Type.CRYSTAL: {"s": Color("#2b788a"), "b": Color("#5bc7d4"), "h": Color("#a4f4fa"), "w": Color("#ebffff")},
	Elements.Type.SUPERCONDUCT: {"s": Color("#3950a6"), "b": Color("#759cff"), "h": Color("#bdd8ff"), "w": Color("#f2faff")},
	Elements.Type.METAL: {"s": Color("#4a586b"), "b": Color("#899db5"), "h": Color("#c7d6e6"), "w": Color("#f2f8ff")},
	Elements.Type.LIGHT: {"s": Color("#b58122"), "b": Color("#f2c84b"), "h": Color("#fff09c"), "w": Color("#ffffeb")},
	Elements.Type.MAGNETISM: {"s": Color("#75224c"), "b": Color("#d64b8d"), "h": Color("#ff92c8"), "w": Color("#ffe3f2")},
	Elements.Type.MAGIC_CRYSTAL: {"s": Color("#622d8a"), "b": Color("#b35ae2"), "h": Color("#ef6c9a"), "w": Color("#ffe8ff")},
}


## 捏在手上的元素：7×7 的剪影加一圈墨色描邊。要在角色身邊一眼分得出是哪個元素，
## 所以每種各有自己的輪廓，不靠顏色單獨區分。
const WISP_GLYPHS := {
	Elements.Type.WATER: [
		"...h...",
		"..hb...",
		"..hbb..",
		".hwbbs.",
		".hbbbs.",
		".sbbbs.",
		"..sss..",
	],
	Elements.Type.FIRE: [
		"...b...",
		"..bh.b.",
		".bhhbb.",
		".bhwhb.",
		"bhwwhhb",
		"shwwwhs",
		".sbhbs.",
	],
	Elements.Type.LIGHTNING: [
		"...hww.",
		"..hwb..",
		".hwb...",
		"hwwwwb.",
		"..hwb..",
		".hwb...",
		"hb.....",
	],
	Elements.Type.ICE: [
		"...w...",
		".h.w.h.",
		"..hwh..",
		"wwwbwww",
		"..hwh..",
		".h.w.h.",
		"...w...",
	],
	Elements.Type.EARTH: [
		"..hhb..",
		".hhbbb.",
		"hhbbbbs",
		"hbbbsbs",
		"bbbsbss",
		".bsbss.",
		"..sss..",
	],
	Elements.Type.ARCANE: [
		".....hh",
		"..bhbh.",
		".bhwhb.",
		"hbhwhbh",
		".hbbbs.",
		".hsss..",
		"hh.....",
	],
	Elements.Type.LIFE: [
		"....hhb",
		"..hhhbb",
		".hhwbbb",
		".hwbbbs",
		"hwbbbs.",
		".bbss..",
		"s......",
	],
	Elements.Type.STEAM: [
		"..h.h..",
		".h..h..",
		"..h..h.",
		".hwwh..",
		"hwwwwh.",
		"bwwwwhb",
		".bbbbb.",
	],
	Elements.Type.MIST: [
		".......",
		".whhhh.",
		".......",
		"hhhhhw.",
		".......",
		"..whhhh",
		".......",
	],
	Elements.Type.WOOD: [
		"..h..h.",
		".hbh.hb",
		"..hbbb.",
		"...ss..",
		"..sss..",
		"..ssb..",
		".sssss.",
	],
	Elements.Type.POISON: [
		"...h...",
		"..hbb..",
		".hbbbb.",
		".bsbsb.",
		".bbbbb.",
		".sbsbs.",
		"..s.s..",
	],
	Elements.Type.LAVA: [
		"..w....",
		".swh.w.",
		"sswhsss",
		"swhsswh",
		"sshswhs",
		".sswhs.",
		"..s.ss.",
	],
	Elements.Type.PLASMA: [
		"h.....h",
		".hbhb..",
		".bwwhb.",
		".hwwwh.",
		".bhwwb.",
		"..bhbh.",
		"h.....h",
	],
	Elements.Type.CRYSTAL: [
		"...h...",
		"..hwb..",
		".hwbbb.",
		"hwbbbbs",
		".bbbbs.",
		"..bbs..",
		"...s...",
	],
	Elements.Type.SUPERCONDUCT: [
		".....ww",
		"..hhwb.",
		".h.wb.h",
		"h.www.h",
		"h.bw.h.",
		".bwhh..",
		"ww.....",
	],
	Elements.Type.METAL: [
		".......",
		"..whhh.",
		".whhhbs",
		"whhhbbs",
		"hbbbbss",
		"sssssss",
		".......",
	],
	Elements.Type.LIGHT: [
		"w..w..w",
		"..hwh..",
		".hwwwh.",
		"wwwwwww",
		".hwwwh.",
		"..hwh..",
		"w..w..w",
	],
	Elements.Type.MAGNETISM: [
		".ww.ww.",
		".ww.ww.",
		".bb.bb.",
		".bb.bb.",
		".bbsbb.",
		".sbbbs.",
		"..sss..",
	],
	Elements.Type.MAGIC_CRYSTAL: [
		"..h....",
		".hwb.h.",
		".hwb.hb",
		"hwbbhwb",
		"hbbbhbb",
		".bbs.bs",
		"..s....",
	],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err := _build_atlas(Elements.ICON_ORDER, OUT)
	if err == OK:
		err = _build_atlas(Elements.FUSED_ICON_ORDER, FUSED_OUT)
	if err == OK:
		err = _save_wisps()
	quit(0 if err == OK else 1)


func _build_atlas(order: Array, out_path: String) -> Error:
	var atlas := Image.create_empty(TILE * order.size(), TILE, false, Image.FORMAT_RGBA8)
	for column in order.size():
		var element: int = order[column]
		var rows: Array = GLYPHS[element]
		var tile := Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
		var y_off := maxi(1, (TILE - rows.size()) / 2)
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x] == ".":
					continue
				var point := Vector2i(x + 1, y + y_off)
				if point.x < 0 or point.x >= TILE or point.y < 0 or point.y >= TILE:
					continue
				for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var edge := point + offset
					if edge.x >= 0 and edge.x < TILE and edge.y >= 0 and edge.y < TILE and tile.get_pixelv(edge).a == 0.0:
						tile.set_pixelv(edge, INK)
				var pixel: Color = PALETTES[element][row[x]]
				if element in [Elements.Type.ARCANE, Elements.Type.MAGIC_CRYSTAL]:
					var blend := snappedf(float(y) / maxf(float(rows.size() - 1), 1.0), 0.25)
					pixel = _arcane_shade(row[x], blend)
				tile.set_pixelv(point, pixel)
		atlas.blit_rect(tile, Rect2i(0, 0, TILE, TILE), Vector2i(column * TILE, 0))
	var err := atlas.save_png(out_path)
	if err != OK:
		printerr("無法寫入 ", out_path, "：", error_string(err))
	return err


func _arcane_shade(shade: String, blend: float) -> Color:
	var tint := Elements.gradient_color(Elements.Type.ARCANE, blend)
	match shade:
		"s": return tint.darkened(0.48)
		"h": return tint.lightened(0.22)
		"w": return tint.lightened(0.55)
	return tint


## 欄位直接用元素 ID，執行時不需要另一張對照表。
func _save_wisps() -> Error:
	var count := Elements.Type.size()
	var atlas := Image.create_empty(WISP_TILE * count, WISP_TILE, false, Image.FORMAT_RGBA8)
	for element: int in WISP_GLYPHS:
		var rows: Array = WISP_GLYPHS[element]
		var shades: Dictionary = PALETTES[element]
		var origin := Vector2i(element * WISP_TILE, 0)
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x] == ".":
					continue
				var point := Vector2i(x + 1, y + 1)
				for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var edge := point + offset
					if atlas.get_pixelv(origin + edge).a == 0.0:
						atlas.set_pixelv(origin + edge, INK)
				var pixel: Color = shades.get(row[x], (shades["b"] as Color).darkened(0.4))
				if element in [Elements.Type.ARCANE, Elements.Type.MAGIC_CRYSTAL]:
					pixel = _arcane_shade(row[x], snappedf(float(y) / float(rows.size() - 1), 0.25))
				atlas.set_pixelv(origin + point, pixel)
	var err := atlas.save_png(WISP_OUT)
	if err != OK:
		printerr("無法寫入元素小靈：", error_string(err))
	return err
