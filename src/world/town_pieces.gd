class_name TownPieces
extends RefCounted
## 城鎮零件：木骨架外牆、噴泉廣場、三角旗、招牌、遮陽棚、花盆、露天酒館、市集攤位、城門與城牆。
## 規則同 PropBuilder／SetPieces：只用方塊與三角柱、材質只從 Mats 拿、尺寸寫進 mesh.size（BLUEPRINT A3、A6）。
## 沒有另開貼圖：上色的表面一律用 "snow" 這張近乎素面的貼圖染色，布料用同一張貼圖的隨風材質。
## 這樣合併網格後，所有顏色各只多一個批次（色調存在頂點裡）。

const Water := preload("res://src/world/water_surface.gd")

const TIMBER := Color("#4a3324")
const WOOD := Color("#9a7650")
const WOOD_DARK := Color("#6b4a2e")
const IRON := Color("#26262c")
const GOLD := Color("#e8bd4c")
const CREAM := Color("#f4ead2")
const SANDSTONE := Color("#e2cc9c")
const SAND_TRIM := Color("#e4d2aa")
const FESTIVE := [Color("#d8473a"), Color("#f0a030"), Color("#f2d24a"), Color("#3f9a8f"), Color("#4a6fc0"), Color("#9a5ac0")]
const BLOOMS := [Color("#e8504a"), Color("#f6a8c0"), Color("#f4c84a"), Color("#ffffff"), Color("#c890e0")]

## 盆栽與樹籬的葉片貼圖與色調；場景依季節設定（同 TreeBuilder.bush 的用法）。
static var leaf_tex := "leaves"
static var leaf_tint := Color("#e6f0c0")
static var leaf_snow := false


static func set_greenery(tex_name: String, tint: Color, snow: bool = false) -> void:
	leaf_tex = tex_name
	leaf_tint = tint
	leaf_snow = snow


## 上了漆或抹了灰泥的素面。
static func paint(color: Color) -> StandardMaterial3D:
	return Mats.tri("snow", color, 0.9, 0.6)


## 布料：整塊隨風輕晃；擋在鏡頭與主角之間時跟樹冠一樣鏤空。
static func cloth(color: Color, sway: float = 0.03) -> ShaderMaterial:
	return Mats.foliage(color, sway, "snow")


static func _wood(tint: Color = WOOD) -> StandardMaterial3D:
	return Mats.tri("planks", tint)


## 門內外同一塊菱紋織毯，門前半截墊在石階上。
static func inn_mat(step := true) -> Node3D:
	var root := Node3D.new()
	var trim := paint(GOLD)
	var y := 0.14 if step else 0.03
	Build.box(root, Vector3(1.38, 0.04, 1.18), Vector3(0, y, 0), paint(Color("#a63732")))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(1.31, 0.012, 0.055), Vector3(0, y + 0.025, side * 0.46), trim)
		for end: int in [-1, 1]:
			Build.box(root, Vector3(0.05, 0.012, 0.42), Vector3(0.15 * side, y + 0.025, end * 0.15), trim, Vector3(0, -45 * side * end, 0))
	if step:
		Build.box(root, Vector3(1.5, 0.12, 0.72), Vector3(0, 0.06, 0.3), Mats.tri("stone_wall"))
		Build.box(root, Vector3(0.94, 0.045, 0.035), Vector3(0, 0.21, -0.62), Mats.lamp_glow())
	return root


## 兩層木骨牆。窗洞保留實際投影，玻璃本身不遮日光。
static func inn_wall(bays: int, windows: Array, infill: Material, timber: Material) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#bda397"))
	var length := bays * 2.0
	Build.box(root, Vector3(length, 0.74, 0.34), Vector3(0, 0.37, 0), stone)
	for level: float in [0.76, 2.48, 4.16]:
		Build.box(root, Vector3(length, 0.16, 0.44), Vector3(0, level, 0), timber)
	for i in bays + 1:
		var x := i * 2.0 - bays
		Build.box(root, Vector3(0.18, 4.25, 0.41), Vector3(x, 2.125, 0), timber)
		if i == bays:
			break
		x += 1.0
		for y: float in [1.62, 3.32]:
			if not i in windows:
				Build.box(root, Vector3(1.9, 1.62, 0.24), Vector3(x, y, 0), infill)
				if y > 3:
					Build.box(root, Vector3(0.14, 2.36, 0.14), Vector3(x, y, 0.13), timber, Vector3(0, 0, 50 if i % 2 else -50))
				continue
			for side: int in [-1, 1]:
				Build.box(root, Vector3(1.9, 0.38, 0.24), Vector3(x, y + side * 0.62, 0), infill)
				var pane := Build.quad(root, Vector2(0.75, 0.75), Vector3(x + side * 0.41, y, 0), Mats.window(0))
				pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				Build.box(root, Vector3(1.87, 0.1, 0.27), Vector3(x, y + side * 0.42, 0), timber)
				Build.box(root, Vector3(0.13, 0.8, 0.3), Vector3(x + side * 0.85, y, 0), timber)
			Build.box(root, Vector3(0.08, 0.8, 0.24), Vector3(x, y, 0), timber)
			Build.box(root, Vector3(1.6, 0.06, 0.13), Vector3(x, y, 0.03), timber)
	Build.collider(root, Vector3(length, 4.2, 0.4), Vector3(0, 2.1, 0))
	return root


## 東、南面剖開，近鏡頭的門柱只留到腰部。屋頂只投影，天井四周保持遮光。
static func inn_cutaway(half: Vector2) -> Node3D:
	var root := Node3D.new()
	var wood := _wood(TIMBER)
	var lights: Dictionary = TimeOfDay.PRESETS.inn_door
	Build.warm_light(root, Vector3(0, 1.46, half.y - 0.65), lights.energy, lights.range)
	var skylight := Rect2(-3.85, -3.45, 3.7, 2.65)
	var panels := Build.subtract_rects(Rect2(-half, half * 2), [skylight])
	for i in [1, 2]:
		panels.append(Rect2(skylight.position + Vector2(skylight.size.x * i / 3.0, 0), Vector2(0.12, skylight.size.y)))
	panels.append(Rect2(skylight.position + Vector2(0, 1.32), Vector2(skylight.size.x, 0.13)))
	for panel: Rect2 in panels:
		var c := panel.get_center()
		var roof := Build.box(root, Vector3(panel.size.x, 0.15, panel.size.y), Vector3(c.x, 4.35, c.y), wood)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for east: bool in [false, true]:
		var side := Node3D.new()
		var span := half.y if east else half.x
		side.position = Vector3(half.x, 0, 0) if east else Vector3(0, 0, half.y)
		side.rotation_degrees.y = 90.0 if east else 0.0
		root.add_child(side)
		Build.collider(side, Vector3(span * 2, 4, 0.32), Vector3(0, 2, 0))
		for end: int in [-1, 1]:
			var gap := 0.0 if east else 1.12
			var x := (span + gap) * 0.5 * end
			Build.box(side, Vector3(span - gap, 0.54, 0.29), Vector3(x, 0.26, 0), Mats.tri("stone_wall"))
			Build.box(side, Vector3(span - gap, 0.12, 0.38), Vector3(x, 0.58, 0), wood)
			if not east:
				Build.box(side, Vector3(0.26, 0.92, 0.32), Vector3(end * gap, 0.46, 0), wood)
				Build.box(side, Vector3(0.18, 0.23, 0.18), Vector3(end * gap, 1.02, 0), Mats.lamp_glow())
				Build.box(side, Vector3(0.27, 0.07, 0.27), Vector3(end * gap, 1.17, 0), Mats.metal(IRON))
		Build.box(side, Vector3(span * 2 + 0.4, 0.36, 0.46), Vector3(0, -0.14, 0), wood)
	return root


## 吧台上方是客房迴廊，矮欄杆在房門前留出視線。
static func inn_gallery(floor_y: float, doors: Array) -> Node3D:
	var root := Node3D.new()
	var wood := _wood()
	var post := _wood(WOOD_DARK)
	var trim := paint(Color("#cfa86b"))
	var slab := Vector3(5.92, 0.15, 1.5)
	var center := Vector3(0, floor_y - slab.y * 0.5, 0)
	Build.box(root, slab, center, wood)
	Build.collider(root, slab, center).add_to_group("upper_floors")
	# 北牆向內貼齊門板。欄杆只擋二樓，樓下的吧檯工作道維持開放。
	Build.collider(root, Vector3(5.92, 1.6, 0.16), Vector3(0, floor_y + 0.8, -0.61))
	Build.collider(root, Vector3(4.5, 0.65, 0.11), Vector3(-0.72, floor_y + 0.305, 0.7))
	Build.box(root, Vector3(5.98, 0.17, 0.16), Vector3(0, 2.47, 0.76), post)
	for x: float in doors:
		Build.box(root, Vector3(1.25, 1.6, 0.1), Vector3(x, 3.36, -0.6), post)
		Build.quad(root, Vector2(1, 1.5), Vector3(x, 3.34, -0.535), Mats.quad("door"))
	# 東端四格留給客房樓梯上層平台。
	for i in 13:
		var x := (i - 8) * 0.36
		var width := 0.12 if i % 4 == 0 else 0.065
		Build.box(root, Vector3(width, 0.55, width), Vector3(x, 2.84, 0.7), wood)
		if i % 4 == 0:
			Build.box(root, Vector3(0.14, 0.09, 0.14), Vector3(x, 3.18, 0.7), trim)
	for level: float in [2.66, 3.1]:
		Build.box(root, Vector3(4.5, 0.078, 0.12), Vector3(-0.72, level, 0.7), post)
	# 補齊兩側轉角，右欄與樓梯右扶手相接。
	for x: float in [-2.88, 2.76]:
		Build.collider(root, Vector3(0.11, 0.65, 1.35), Vector3(x, floor_y + 0.305, 0.075))
		for level: float in [2.66, 3.1]:
			Build.box(root, Vector3(0.12, 0.078, 1.34), Vector3(x, level, 0.08), post)
		for i in 4:
			var z := -0.475 + i * 0.39
			if i == 3 and x < 0:
				continue
			Build.box(root, Vector3(0.095, 0.55, 0.095), Vector3(x, 2.84, z), wood)
			Build.box(root, Vector3(0.12, 0.063, 0.12), Vector3(x, 3.16, z), trim)
	for x: float in [-2.84, 2.84]:
		Build.box(root, Vector3(0.19, 1.08, 0.19), Vector3(x, 2.14, 0.31), post, Vector3(45, 0, 0))
	return root


static func inn_runner(color := Color("#882f3b")) -> Node3D:
	var root := SetPieces.runner(5.4, color)
	var trim := paint(Color("#e4ab59"))
	var indigo := paint(Color("#4c3349"))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.26, 0.009, 5.34), Vector3(side * 1.48, 0.039, 0), indigo)
		for i in 17:
			Build.box(root, Vector3(0.083, 0.013, 0.083), Vector3(side * 1.49, 0.047, (i - 8) * 0.31), trim, Vector3(0, 45, 0))
		for i in 3:
			Build.box(root, Vector3(2.72, 0.012, 0.05), Vector3(0, 0.043, side * (2.25 + i * 0.14)), trim if i != 1 else indigo)
		for x in 11:
			Build.box(root, Vector3(0.12, 0.011, 0.12), Vector3((x - 5) * 0.24, 0.044, side * 1.94), trim, Vector3(0, 45, 0))
	return root


## 壁爐的柴薪、銅架與石砌煙囪留在靜態批次。火舌和反光共用同一個開關。
static func fireplace() -> Node3D:
	var root := Node3D.new()
	var brick := Mats.tri("brick", Color("#cd9784"))
	var lintel := Mats.tri("flagstone", Color("#cfb598"))
	var iron := Mats.metal(IRON)
	Build.box(root, Vector3(2.72, 0.18, 1.69), Vector3(0, 0.09, 0), lintel)
	Build.box(root, Vector3(2.28, 1.63, 0.38), Vector3(0, 0.99, -0.48), Mats.tri("stone_wall", Color("#534450")))
	for side: int in [-1, 1]:
		for row in 5:
			Build.box(root, Vector3(0.43 if row % 2 else 0.54, 0.305, 1.22), Vector3(side * 1.02, 0.34 + row * 0.32, -0.06), brick if row % 2 else lintel)
		Build.box(root, Vector3(0.12, 0.44, 0.8), Vector3(side * 0.62, 0.4, 0.22), iron)
		Build.box(root, Vector3(0.18, 0.14, 0.18), Vector3(side * 0.62, 0.63, 0.55), Mats.metal(GOLD))
		Build.box(root, Vector3(1.21, 0.16, 0.16), Vector3(0, 0.32, 0.25 + side * 0.13), _wood(TIMBER), Vector3(0, 14 * side, 7 * side))
	Build.box(root, Vector3(2.55, 0.27, 1.32), Vector3(0, 1.86, -0.06), brick)
	Build.box(root, Vector3(2.83, 0.17, 1.44), Vector3(0, 2.07, -0.04), _wood())
	for i in 4:
		Build.box(root, Vector3(2.27 - 0.33 * i, 0.24, 0.97 - 0.08 * i), Vector3(0, 2.27 + i * 0.24, -0.18), brick)
	Build.box(root, Vector3(1.25, 1.25, 0.79), Vector3(0, 3.72, -0.18), brick)
	# 煙道穿出剖面的屋頂，石帽四片收口，中央留孔。
	Build.box(root, Vector3(1.22, 0.04, 0.78), Vector3(0, 4.355, -0.18), paint(Color("#1a1216")))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(1.43, 0.21, 0.2), Vector3(0, 4.43, -0.18 + side * 0.36), lintel)
		Build.box(root, Vector3(0.25, 0.21, 0.52), Vector3(0.59 * side, 4.43, -0.18), lintel)
	var crest := shop_sign("inn")
	crest.position = Vector3(0, 2.68, 0.34)
	root.add_child(crest)
	var body := Build.collider(root, Vector3(2.56, 2.0, 1.44), Vector3(0, 1, 0))
	var glow := Build.hearth(root, body, Vector3(0, 0.41, 0.25), 0.86)
	var smoke := AmbientLife.smoke(Vector3(0, 4.45, -0.18))
	smoke.amount = 6
	smoke.lifetime = 1.85
	smoke.preprocess = 1.85
	(smoke.draw_pass_1 as BoxMesh).size = Vector3.ONE * 0.19
	glow.add_child(smoke)
	for i in 7:
		Build.box(glow, Vector3(0.13, 0.08, 0.22), Vector3((i - 3) * 0.15, 0.37, 0.37 + 0.08 * (i % 2)), Mats.altar_energy(Color("#ff7721"), 1.6))
	var preset: Dictionary = TimeOfDay.PRESETS.hearth
	var light := OmniLight3D.new()
	light.set_script(preload("res://src/world/flicker_light.gd"))
	light.set("base_energy", preset.energy)
	light.light_color = preset.color
	light.omni_range = preset.range
	light.light_volumetric_fog_energy = preset.fog
	light.shadow_enabled = true
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.position = Vector3(0, 0.85, 0.68)
	glow.add_child(light)
	return root


static func _leaf(shade: float = 0.0, sway: float = 0.02) -> ShaderMaterial:
	return Mats.foliage(leaf_tint.darkened(shade), sway, leaf_tex)


static func _rng(seed_value: int, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * salt + 17
	return rng


# ---------------------------------------------------------------------------
# 木骨架房屋（HouseBuilder 在設定有 "plaster" 時呼叫）
# ---------------------------------------------------------------------------

## 在既有木屋的上層牆與山牆外加深色木骨架。root 是房屋節點，roof 是屋頂節點（屋脊沿 local X）。
static func timber_frame(root: Node3D, roof: Node3D, cfg: Dictionary, ridge_len: float, span: float) -> void:
	var w: float = cfg["w"]
	var d: float = cfg["d"]
	var base_h: float = cfg["base_h"]
	var wall_h: float = cfg["wall_h"]
	var roof_h: float = cfg["roof_h"]
	var cols: int = cfg["cols"]
	var floors: int = maxi(int(cfg["floors"]), 1)
	var beam := _wood(TIMBER)
	var top := base_h + wall_h
	# 正面與左右兩側；背面鏡頭看不到，不加。
	for k: int in [0, 1, 3]:
		var face := Node3D.new()
		face.rotation.y = PI * 0.5 * k
		root.add_child(face)
		var is_front := k == 0
		var face_w := (w if is_front else d) + 0.2
		var z := (d if is_front else w) * 0.5 + 0.13
		Build.box(face, Vector3(face_w, 0.14, 0.07), Vector3(0, top - 0.07, z), beam)
		for f in floors:
			var y0 := base_h + f * 1.6
			var y1 := minf(y0 + 1.6, top)
			if f > 0:
				Build.box(face, Vector3(face_w, 0.14, 0.07), Vector3(0, y0, z), beam)
			if is_front:
				for c in range(1, cols):
					var x := (c - cols * 0.5) * (w / cols)
					Build.box(face, Vector3(0.12, y1 - y0, 0.07), Vector3(x, (y0 + y1) * 0.5, z), beam)
			else:
				# 側牆中央一扇窗，兩邊各一根斜撐
				var dx := face_w * 0.5 - 1.0
				var dy := y1 - y0 - 0.25
				var length := sqrt(dx * dx + dy * dy)
				var angle := rad_to_deg(atan2(dy, dx))
				for side: float in [-1.0, 1.0]:
					Build.box(face, Vector3(length, 0.1, 0.07),
						Vector3(side * (0.85 + dx * 0.5), y0 + 0.12 + dy * 0.5, z), beam, Vector3(0, 0, -side * angle))
	# 兩端山牆：沿屋坡的斜梁、橫梁、中柱與短柱
	var half := span * 0.5
	var a := atan2(roof_h, half)
	var slope := sqrt(half * half + roof_h * roof_h)
	for end: float in [-1.0, 1.0]:
		var gable := Node3D.new()
		gable.position.x = end * ridge_len * 0.5
		gable.rotation.y = end * PI * 0.5
		roof.add_child(gable)
		Build.box(gable, Vector3(span - 0.1, 0.14, 0.07), Vector3(0, 0.07, 0.03), beam)
		for side: float in [-1.0, 1.0]:
			var center := Vector2(half * 0.5, roof_h * 0.5) + Vector2(-sin(a), -cos(a)) * 0.24
			Build.box(gable, Vector3(slope * 0.8, 0.12, 0.07), Vector3(side * center.x, center.y, 0.03), beam,
				Vector3(0, 0, -side * rad_to_deg(a)))
			var stud_h := roof_h * 0.58 - 0.34
			if stud_h > 0.2:
				Build.box(gable, Vector3(0.1, stud_h, 0.07), Vector3(side * half * 0.42, 0.14 + stud_h * 0.5, 0.03), beam)
		var collar_w := half * 0.76 - 0.24
		if collar_w > 0.3:
			Build.box(gable, Vector3(collar_w, 0.1, 0.07), Vector3(0, roof_h * 0.62, 0.03), beam)
			Build.box(gable, Vector3(0.1, roof_h * 0.26, 0.07), Vector3(0, roof_h * 0.76, 0.03), beam)


# ---------------------------------------------------------------------------
# 街道裝飾
# ---------------------------------------------------------------------------

## 一串三角旗：從原點沿 local X 拉到 length，中間下垂 sag 公尺。
static func bunting(length: float, seed_value: int, sag: float = 0.45) -> Node3D:
	var root := Node3D.new()
	var rope := paint(Color("#6b5a48"))
	var segs := maxi(4, int(length / 0.52))
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var p0 := Vector2(t0 * length, -sag * 4.0 * t0 * (1.0 - t0))
		var p1 := Vector2(t1 * length, -sag * 4.0 * t1 * (1.0 - t1))
		var mid := (p0 + p1) * 0.5
		Build.box(root, Vector3(p0.distance_to(p1) + 0.02, 0.04, 0.04), Vector3(mid.x, mid.y, 0), rope,
			Vector3(0, 0, rad_to_deg((p1 - p0).angle())))
		var color: Color = FESTIVE[(i + seed_value) % FESTIVE.size()]
		Build.prism(root, Vector3(0.3, 0.36, 0.03), Vector3(mid.x, mid.y - 0.2, 0), cloth(color, 0.035), Vector3(0, 0, 180))
	return root


## 纏著彩帶的節慶柱，頂端可以拉三角旗。
static func festival_pole(height: float, seed_value: int) -> Node3D:
	var root := Node3D.new()
	var pole := paint(Color("#4a68b0")) if seed_value % 2 == 0 else _wood(WOOD_DARK)
	Build.box(root, Vector3(0.4, 0.2, 0.4), Vector3(0, 0.1, 0), Mats.tri("stone_wall"))
	Build.box(root, Vector3(0.14, height, 0.14), Vector3(0, height * 0.5, 0), pole)
	var bands := int((height - 0.7) / 0.3)
	for i in bands:
		var color: Color = FESTIVE[(seed_value + i * 2) % FESTIVE.size()]
		var tilt := 16.0 if i % 2 == 0 else -16.0
		Build.box(root, Vector3(0.19, 0.07, 0.19), Vector3(0, 0.5 + i * 0.3, 0), paint(color), Vector3(0, 0, tilt))
	Build.box(root, Vector3(0.22, 0.07, 0.22), Vector3(0, height + 0.03, 0), paint(GOLD))
	Build.box(root, Vector3(0.13, 0.13, 0.13), Vector3(0, height + 0.15, 0), paint(GOLD), Vector3(45, 0, 45))
	Build.collider(root, Vector3(0.26, 3.0, 0.26), Vector3(0, 1.5, 0))
	return root


## 服飾店門楣的鍍金短袍，與衣櫃互動圖示共用剪影。
static func tailor_sign() -> Node3D:
	var root := Node3D.new()
	var brass := paint(GOLD)
	Build.box(root, Vector3(1.36, 0.93, 0.12), Vector3.ZERO, _wood(TIMBER))
	Build.box(root, Vector3(1.29, 0.86, 0.05), Vector3(0, 0, 0.07), brass)
	Build.box(root, Vector3(1.21, 0.79, 0.05), Vector3(0, 0, 0.10), paint(Color("#462450")))
	Build.box(root, Vector3(0.36, 0.49, 0.05), Vector3(0, 0.04, 0.15), brass)
	Build.box(root, Vector3(0.54, 0.14, 0.05), Vector3(0, -0.22, 0.15), brass)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.19, 0.31, 0.05), Vector3(side * 0.27, 0.12, 0.15), brass, Vector3(0, 0, side * 34))
		Build.box(root, Vector3(0.08, 0.08, 0.05), Vector3(side * 0.49, 0, 0.15), brass, Vector3(0, 0, 45))
	Build.box(root, Vector3(0.16, 0.12, 0.04), Vector3(0, 0.26, 0.19), paint(CREAM))
	Build.box(root, Vector3(0.4, 0.07, 0.04), Vector3(0, -0.06, 0.19), paint(Color("#ab354e")))
	return root


static func dress_form(color := Color("#b53058")) -> Node3D:
	var root := Node3D.new()
	var fabric := cloth(color, 0.012)
	Build.box(root, Vector3(0.56, 0.1, 0.45), Vector3(0, 0.05, 0), _wood(TIMBER))
	Build.box(root, Vector3(0.11, 1.44, 0.11), Vector3(0, 0.78, 0), _wood(WOOD))
	Build.box(root, Vector3(0.21, 0.14, 0.21), Vector3(0, 1.45, 0), paint(GOLD))
	Build.box(root, Vector3(0.5, 0.78, 0.39), Vector3(0, 0.95, 0), fabric)
	Build.box(root, Vector3(0.68, 0.3, 0.44), Vector3(0, 0.59, 0), fabric)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.26, 0.46, 0.32), Vector3(side * 0.34, 1.1, 0), fabric, Vector3(0, 0, side * 26))
	Build.box(root, Vector3(0.54, 0.09, 0.42), Vector3(0, 0.86, 0), paint(GOLD))
	Build.box(root, Vector3(0.28, 0.18, 0.42), Vector3(0, 1.28, 0), paint(CREAM))
	Build.collider(root, Vector3(0.52, 1.24, 0.4), Vector3(0, 0.62, 0))
	return root


## 掛在門楣上方的店招：原點貼牆，面朝 +Z。kind：tavern／potion／smith／bakery／inn／item。
static func shop_sign(kind: String) -> Node3D:
	var root := Node3D.new()
	var iron := Mats.flat(IRON, 0.6)
	Build.box(root, Vector3(0.96, 0.05, 0.05), Vector3(0, 0.36, 0.15), iron)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.05, 0.05, 0.16), Vector3(side * 0.44, 0.36, 0.07), iron)
		Build.box(root, Vector3(0.03, 0.12, 0.03), Vector3(side * 0.3, 0.28, 0.15), iron)
	Build.box(root, Vector3(0.8, 0.46, 0.06), Vector3(0, 0, 0.15), _wood(Color("#c49a62")))
	Build.box(root, Vector3(0.86, 0.05, 0.08), Vector3(0, 0.235, 0.15), _wood(TIMBER))
	Build.box(root, Vector3(0.86, 0.05, 0.08), Vector3(0, -0.235, 0.15), _wood(TIMBER))
	var z := 0.195
	match kind:
		"tavern":
			Build.box(root, Vector3(0.18, 0.2, 0.03), Vector3(-0.03, -0.03, z), paint(Color("#e8b040")))
			Build.box(root, Vector3(0.22, 0.07, 0.035), Vector3(-0.03, 0.1, z), paint(Color.WHITE))
			Build.box(root, Vector3(0.07, 0.13, 0.03), Vector3(0.12, -0.03, z), paint(Color("#b98030")))
		"potion":
			Build.box(root, Vector3(0.2, 0.16, 0.03), Vector3(0, -0.07, z), paint(Color("#9a5ac0")))
			Build.box(root, Vector3(0.08, 0.12, 0.03), Vector3(0, 0.06, z), paint(Color("#c8e4f0")))
			Build.box(root, Vector3(0.1, 0.04, 0.035), Vector3(0, 0.14, z), paint(Color("#b98a54")))
		"smith":
			Build.box(root, Vector3(0.06, 0.32, 0.03), Vector3(0, 0, z), paint(Color("#d8dce4")), Vector3(0, 0, 45))
			Build.box(root, Vector3(0.18, 0.05, 0.035), Vector3(-0.07, -0.07, z), paint(GOLD), Vector3(0, 0, 45))
		"bakery":
			Build.box(root, Vector3(0.32, 0.16, 0.03), Vector3(0, -0.01, z), paint(Color("#d99a4a")))
			for i in 3:
				Build.box(root, Vector3(0.03, 0.12, 0.035), Vector3(-0.09 + i * 0.09, -0.01, z), paint(Color("#f6dca0")), Vector3(0, 0, 24))
		"inn":
			Build.box(root, Vector3(0.2, 0.2, 0.03), Vector3(-0.02, 0, z), paint(Color("#f2d24a")), Vector3(0, 0, 45))
			Build.box(root, Vector3(0.16, 0.16, 0.035), Vector3(0.06, 0.03, z), paint(Color("#c49a62")), Vector3(0, 0, 45))
		_:
			Build.box(root, Vector3(0.2, 0.2, 0.03), Vector3(0, 0, z), paint(Color("#3f9a8f")), Vector3(0, 0, 45))
			Build.box(root, Vector3(0.09, 0.09, 0.035), Vector3(0, 0.02, z), paint(Color("#c8f0e8")), Vector3(0, 0, 45))
	return root


## 條紋遮陽棚：原點在牆面上緣中央，往 +Z 斜下。
static func awning(width: float, color_a: Color, color_b: Color, depth: float = 0.85) -> Node3D:
	var root := Node3D.new()
	var tilt := deg_to_rad(20.0)
	var slope := Node3D.new()
	slope.rotation.x = tilt
	root.add_child(slope)
	var stripes := maxi(2, int(round(width / 0.26)))
	var sw := width / stripes
	var iron := Mats.flat(IRON, 0.6)
	for i in stripes:
		var x := -width * 0.5 + (i + 0.5) * sw
		var mat := cloth(color_a if i % 2 == 0 else color_b, 0.012)
		Build.box(slope, Vector3(sw, 0.04, depth), Vector3(x, 0, depth * 0.5), mat)
		Build.box(root, Vector3(sw, 0.14, 0.03), Vector3(x, -sin(tilt) * depth - 0.07, cos(tilt) * depth), mat)
	for side: float in [-1.0, 1.0]:
		Build.box(slope, Vector3(0.04, 0.04, depth), Vector3(side * (width * 0.5 - 0.02), -0.04, depth * 0.5), iron)
	if leaf_snow:
		# 屋簷下積雪較厚，前緣仍看得到店家的條紋。
		var snow := Mats.tri("snow")
		Build.box(slope, Vector3(width, 0.07, depth * 0.54), Vector3(0, 0.055, depth * 0.27), snow)
		for i in range(0, stripes, 3):
			var x := -width * 0.5 + (i + 0.5) * sw
			Build.box(slope, Vector3(sw, 0.06, depth * 0.23), Vector3(x, 0.05, depth * 0.65), snow)
	return root


## 掛在牆上或橫桿上的長旗：原點在上緣中央，面朝 +Z。
static func hanging_banner(color: Color, height: float = 1.6, width: float = 0.7) -> Node3D:
	var root := Node3D.new()
	var mat := cloth(color, 0.02)
	Build.box(root, Vector3(width + 0.2, 0.07, 0.07), Vector3(0, 0, 0.06), _wood(TIMBER))
	Build.box(root, Vector3(width, height, 0.03), Vector3(0, -height * 0.5, 0.06), mat)
	for side: float in [-1.0, 1.0]:
		Build.prism(root, Vector3(width * 0.5, 0.22, 0.03), Vector3(side * width * 0.25, -height - 0.11, 0.06), mat, Vector3(0, 0, 180))
	var gold := cloth(GOLD, 0.02)
	Build.box(root, Vector3(width, 0.08, 0.035), Vector3(0, -height + 0.14, 0.065), gold)
	Build.box(root, Vector3(0.26, 0.26, 0.035), Vector3(0, -height * 0.42, 0.065), gold, Vector3(0, 0, 45))
	return root


## 立旗：木柱加橫桿，掛一面長旗。
static func banner_post(color: Color, height: float = 3.0) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(0.36, 0.18, 0.36), Vector3(0, 0.09, 0), Mats.tri("stone_wall"))
	Build.box(root, Vector3(0.12, height, 0.12), Vector3(0, height * 0.5, 0), _wood(WOOD_DARK))
	Build.box(root, Vector3(0.18, 0.08, 0.18), Vector3(0, height + 0.03, 0), paint(GOLD))
	var flag := hanging_banner(color, minf(1.5, height - 1.3))
	flag.position = Vector3(0, height - 0.12, 0.06)
	root.add_child(flag)
	Build.collider(root, Vector3(0.26, 3.0, 0.26), Vector3(0, 1.5, 0))
	return root


## 盆栽：陶盆加一叢葉子與幾朵花。
static func pot(seed_value: int, s: float = 1.0) -> Node3D:
	var rng := _rng(seed_value, 6151)
	var root := Node3D.new()
	var clay := paint(Color("#b8623e"))
	Build.box(root, Vector3(0.34, 0.3, 0.34) * s, Vector3(0, 0.15 * s, 0), clay)
	Build.box(root, Vector3(0.4 * s, 0.07, 0.4 * s), Vector3(0, 0.3 * s, 0), clay)
	_tuft(root, rng, Vector3(0, 0.34 * s, 0), 0.4 * s, 3)
	return root


## 長花槽：木箱或石槽，上面一排葉子與花。meta "flower_spots" 交給 FoliageField 種真的花。
static func planter(width: float, seed_value: int, stone: bool = false) -> Node3D:
	var rng := _rng(seed_value, 7333)
	var root := Node3D.new()
	var body: Material = Mats.tri("stone_wall", Color("#d8d2c6")) if stone else _wood(Color("#8a6444"))
	Build.box(root, Vector3(width, 0.32, 0.38), Vector3(0, 0.16, 0), body)
	Build.box(root, Vector3(width + 0.06, 0.06, 0.44), Vector3(0, 0.31, 0), body)
	var spots: Array[Vector3] = []
	var n := maxi(2, int(width / 0.3))
	for i in n:
		var x := -width * 0.5 + (i + 0.5) * (width / n)
		_tuft(root, rng, Vector3(x, 0.34, 0), 0.3, 1)
		spots.append(Vector3(x, 0.36, 0.08))
	root.set_meta("flower_spots", spots)
	return root


static func _tuft(root: Node3D, rng: RandomNumberGenerator, at: Vector3, size: float, blooms: int) -> void:
	for i in 2:
		var s := snappedf(size * rng.randf_range(0.7, 1.0), 0.0625)
		Build.box(root, Vector3(s, s * 0.8, s), at + Vector3(rng.randf_range(-0.06, 0.06), s * 0.4 + i * 0.1, rng.randf_range(-0.05, 0.05)), _leaf(0.12 * i))
	if leaf_snow:
		Build.box(root, Vector3(size * 0.8, 0.08, size * 0.8), at + Vector3(0, size * 0.85, 0), Mats.tri("snow"))
		return
	for i in blooms:
		var color: Color = BLOOMS[rng.randi() % BLOOMS.size()]
		Build.box(root, Vector3(0.09, 0.09, 0.09), at + Vector3(rng.randf_range(-0.16, 0.16), size * rng.randf_range(0.7, 1.0), rng.randf_range(0.02, 0.16)), cloth(color, 0.02))


## 矮樹籬：石緣加一排修剪過的葉子方塊。沿 local X。
static func hedge(length: float, seed_value: int) -> Node3D:
	var rng := _rng(seed_value, 5231)
	var root := Node3D.new()
	Build.box(root, Vector3(length, 0.14, 0.56), Vector3(0, 0.07, 0), Mats.tri("stone_wall", Color("#cfc9bc")))
	var x := -length * 0.5
	while x < length * 0.5 - 0.1:
		var bw := minf(snappedf(rng.randf_range(0.5, 0.75), 0.125), length * 0.5 - x)
		var bh := snappedf(rng.randf_range(0.5, 0.75), 0.0625)
		Build.box(root, Vector3(bw, bh, 0.44), Vector3(x + bw * 0.5, 0.14 + bh * 0.5, 0), _leaf(0.1 * (rng.randi() % 2)))
		if leaf_snow:
			Build.box(root, Vector3(bw, 0.08, 0.46), Vector3(x + bw * 0.5, 0.16 + bh, 0), Mats.tri("snow"))
		x += bw
	Build.collider(root, Vector3(length, 1.2, 0.5), Vector3(0, 0.6, 0))
	return root


## 攀在牆上的常春藤：原點貼牆、面朝 +Z，從地面往上長。
static func ivy(width: float, height: float, seed_value: int) -> Node3D:
	var rng := _rng(seed_value, 4409)
	var root := Node3D.new()
	var x := -width * 0.5
	while x < width * 0.5:
		var bw := snappedf(rng.randf_range(0.25, 0.5), 0.125)
		var column := height * rng.randf_range(0.45, 1.0)
		var y := 0.0
		while y < column:
			var bh := snappedf(rng.randf_range(0.375, 0.75), 0.125)
			Build.box(root, Vector3(bw, bh, 0.14), Vector3(x + bw * 0.5, y + bh * 0.5, 0.07), _leaf(0.14 * (rng.randi() % 2), 0.012))
			y += bh
		x += bw
	return root


static func bollard() -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#bdb6c4"))
	Build.box(root, Vector3(0.24, 0.46, 0.24), Vector3(0, 0.23, 0), stone)
	Build.box(root, Vector3(0.3, 0.08, 0.3), Vector3(0, 0.5, 0), stone)
	Build.collider(root, Vector3(0.24, 1.0, 0.24), Vector3(0, 0.5, 0))
	return root


## 長椅：椅背在 -Z，面朝 +Z。
static func bench(length: float = 1.4) -> Node3D:
	var root := Node3D.new()
	var wood := _wood(Color("#a8825a"))
	var dark := _wood(WOOD_DARK)
	if leaf_snow:
		Build.box(root, Vector3(length, 0.065, 0.38), Vector3(0, 0.49, 0.025), Mats.tri("snow"))
	Build.box(root, Vector3(length, 0.07, 0.42), Vector3(0, 0.42, 0), wood)
	Build.box(root, Vector3(length, 0.3, 0.06), Vector3(0, 0.72, -0.2), wood)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.08, 0.42, 0.4), Vector3(side * (length * 0.5 - 0.1), 0.21, 0), dark)
		Build.box(root, Vector3(0.08, 0.5, 0.07), Vector3(side * (length * 0.5 - 0.1), 0.64, -0.2), dark)
	Build.collider(root, Vector3(length, 1.0, 0.44), Vector3(0, 0.5, 0))
	return root


## 佈告欄：兩根柱子、木板、幾張紙與小屋簷。
static func notice_board() -> Node3D:
	var root := Node3D.new()
	var dark := _wood(WOOD_DARK)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.12, 1.8, 0.12), Vector3(side * 0.7, 0.9, 0), dark)
	Build.box(root, Vector3(1.3, 0.9, 0.06), Vector3(0, 1.15, 0), _wood(Color("#b08a5e")))
	Build.box(root, Vector3(1.7, 0.08, 0.5), Vector3(0, 1.84, 0.06), Mats.tri("roof", SceneDef.ROOF_RED), Vector3(14, 0, 0))
	var papers := [Vector3(-0.36, 1.26, 0.3), Vector3(0.02, 1.12, 0.26), Vector3(0.38, 1.3, 0.22), Vector3(0.3, 0.92, 0.2)]
	for i in papers.size():
		var p: Vector3 = papers[i]
		Build.box(root, Vector3(p.z, p.z * 1.3, 0.02), Vector3(p.x, p.y, 0.04), paint(CREAM if i % 2 == 0 else Color("#f0dca8")), Vector3(0, 0, (i - 1.5) * 5.0))
	Build.collider(root, Vector3(1.5, 1.6, 0.2), Vector3(0, 0.8, 0))
	return root


## 石板鋪面：略高於地面的一片石板，邊緣有幾塊錯出去的散石。草由場景的 can_grow 排除。
static func paving(size: Vector2, seed_value: int, tint: Color = Color("#e6c4b4")) -> Node3D:
	var rng := _rng(seed_value, 3559)
	var root := Node3D.new()
	# "roof" 是全套貼圖裡最淺的磚紋，染色後當鋪面磚；flagstone 本身太暗，染不亮。
	var stone := Mats.tri("roof", tint, 0.9, 0.5)
	var edge := Mats.tri("roof", tint.darkened(0.16), 0.9, 0.5)
	Build.box(root, Vector3(size.x, 0.05, size.y), Vector3(0, 0.0, 0), stone)
	# 一圈深一階的收邊
	Build.box(root, Vector3(size.x + 0.5, 0.04, size.y + 0.5), Vector3(0, -0.005, 0), edge)
	for i in int((size.x + size.y) * 0.8):
		var s := snappedf(rng.randf_range(0.375, 0.75), 0.125)
		var along := rng.randf_range(-0.5, 0.5)
		var p := Vector2(along * size.x, (size.y * 0.5 + 0.3) * (1.0 if rng.randf() < 0.5 else -1.0))
		if rng.randf() < 0.5:
			p = Vector2((size.x * 0.5 + 0.3) * (1.0 if rng.randf() < 0.5 else -1.0), along * size.y)
		Build.box(root, Vector3(s, 0.04, s * rng.randf_range(0.7, 1.0)), Vector3(p.x, -0.002, p.y), edge, Vector3(0, rng.randf_range(-20, 20), 0))
	return root


# ---------------------------------------------------------------------------
# 噴泉廣場
# ---------------------------------------------------------------------------

## 法師石像：長袍、尖帽、高舉法杖。杖頭晶石是暖色燈，跟路燈一起亮。原點在腳底。
static func mage_statue() -> Node3D:
	var root := Node3D.new()
	var stone := paint(Color("#bcb8ae"))
	var shade := paint(Color("#98948c"))
	Build.box(root, Vector3(0.62, 0.3, 0.52), Vector3(0, 0.15, 0), shade)
	Build.box(root, Vector3(0.54, 0.34, 0.46), Vector3(0, 0.46, 0), stone)
	Build.box(root, Vector3(0.46, 0.34, 0.4), Vector3(0, 0.78, 0), stone)
	Build.box(root, Vector3(0.6, 0.16, 0.38), Vector3(0, 1.0, 0), shade)
	Build.box(root, Vector3(0.38, 0.36, 0.36), Vector3(0, 1.26, 0), stone)
	# 尖帽：帽簷加三段往後彎的帽尖
	Build.box(root, Vector3(0.74, 0.06, 0.74), Vector3(0, 1.46, 0), shade)
	Build.box(root, Vector3(0.4, 0.18, 0.4), Vector3(0, 1.58, 0), stone)
	Build.box(root, Vector3(0.28, 0.18, 0.28), Vector3(-0.03, 1.75, -0.02), stone)
	Build.box(root, Vector3(0.16, 0.18, 0.16), Vector3(-0.09, 1.91, -0.04), stone, Vector3(0, 0, 18))
	# 左手垂在身側，右手舉杖
	Build.box(root, Vector3(0.13, 0.44, 0.15), Vector3(-0.36, 0.76, 0.02), stone)
	Build.box(root, Vector3(0.13, 0.46, 0.15), Vector3(0.38, 1.14, 0.06), stone, Vector3(0, 0, -24))
	Build.box(root, Vector3(0.07, 2.1, 0.07), Vector3(0.5, 1.2, 0.12), shade)
	Build.box(root, Vector3(0.26, 0.06, 0.1), Vector3(0.5, 2.22, 0.12), shade)
	Build.box(root, Vector3(0.2, 0.2, 0.2), Vector3(0.5, 2.4, 0.12), Mats.lamp_glow(), Vector3(45, 0, 45))
	Build.warm_light(root, Vector3(0.5, 2.5, 0.4), 2.0, 6.5)
	return root


## 八角噴泉：石砌水池、中央石柱與水盤，柱頂站著法師石像。
static func fountain() -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#d0cabe"), 0.95, 1.3)
	var cap := Mats.tri("flagstone", Color("#f4e8dc"), 0.9, 1.2)
	var apothem := 1.6
	for i in 8:
		var seg := Node3D.new()
		seg.rotation.y = TAU * i / 8.0
		root.add_child(seg)
		Build.box(seg, Vector3(1.46, 0.5, 0.3), Vector3(0, 0.25, apothem), stone)
		Build.box(seg, Vector3(1.56, 0.08, 0.42), Vector3(0, 0.54, apothem), cap)
	var rects := [Rect2(-1.42, -0.6, 2.84, 1.2), Rect2(-0.6, -1.42, 1.2, 2.84), Rect2(-1.05, -1.05, 2.1, 2.1)]
	var bed := Mats.tri("flagstone", Color("#b9c6c8"))
	for i in rects.size():
		var rect: Rect2 = rects[i]
		Build.box(root, Vector3(rect.size.x, 0.1 + i * 0.02, rect.size.y), Vector3(0, 0.05 + i * 0.01, 0), bed)
	Water.add_surface(root, rects, 0.42, 0.06, Water.material())
	Water.share_reflection(root, rects, 0.42)
	# 中央石柱與兩層水盤
	Build.box(root, Vector3(0.8, 0.7, 0.8), Vector3(0, 0.35, 0), stone)
	Build.box(root, Vector3(1.3, 0.12, 1.3), Vector3(0, 0.74, 0), cap, Vector3(0, 45, 0))
	Build.box(root, Vector3(1.0, 0.1, 1.0), Vector3(0, 0.76, 0), cap)
	Build.box(root, Vector3(0.56, 0.3, 0.56), Vector3(0, 0.95, 0), stone)
	Build.box(root, Vector3(0.76, 0.08, 0.76), Vector3(0, 1.12, 0), cap)
	# 四道落水
	var fall := paint(Color("#cdeaf4"))
	for i in 4:
		var jet := Node3D.new()
		jet.rotation.y = PI * 0.5 * i + PI * 0.25
		root.add_child(jet)
		Build.box(jet, Vector3(0.1, 0.34, 0.05), Vector3(0, 0.58, 0.9), fall)
	var statue := mage_statue()
	statue.position = Vector3(0, 1.16, 0)
	root.add_child(statue)
	Build.collider(root, Vector3(3.3, 1.6, 3.3), Vector3(0, 0.8, 0))
	return root


# ---------------------------------------------------------------------------
# 露天酒館與市集
# ---------------------------------------------------------------------------

## 掛燈木柱：暖光，跟路燈一樣由 TimeOfDay 控制亮度。
static func lantern_post(height: float = 2.3) -> Node3D:
	var root := Node3D.new()
	var dark := _wood(WOOD_DARK)
	var iron := Mats.flat(IRON, 0.6)
	Build.box(root, Vector3(0.3, 0.16, 0.3), Vector3(0, 0.08, 0), Mats.tri("stone_wall"))
	Build.box(root, Vector3(0.12, height, 0.12), Vector3(0, height * 0.5, 0), dark)
	Build.box(root, Vector3(0.1, 0.07, 0.44), Vector3(0, height - 0.14, 0.2), dark)
	Build.box(root, Vector3(0.03, 0.14, 0.03), Vector3(0, height - 0.24, 0.36), iron)
	Build.box(root, Vector3(0.2, 0.24, 0.2), Vector3(0, height - 0.43, 0.36), Mats.lamp_glow())
	Build.box(root, Vector3(0.26, 0.05, 0.26), Vector3(0, height - 0.29, 0.36), iron)
	Build.box(root, Vector3(0.24, 0.04, 0.24), Vector3(0, height - 0.56, 0.36), iron)
	Build.warm_light(root, Vector3(0, height - 0.5, 0.5), 2.4, 7.0)
	Build.collider(root, Vector3(0.26, 3.0, 0.26), Vector3(0, 1.5, 0))
	return root


## 長桌與兩條長凳，桌上有酒杯、盤子與一盞小燈。沿 local X。
static func long_table(length: float, seed_value: int, place_settings := true) -> Node3D:
	var rng := _rng(seed_value, 2797)
	var root := Node3D.new()
	var wood := _wood(Color("#b08a5e"))
	var dark := _wood(WOOD_DARK)
	Build.box(root, Vector3(length, 0.08, 0.8), Vector3(0, 0.66, 0), wood)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.12, 0.62, 0.66), Vector3(side * (length * 0.5 - 0.3), 0.31, 0), dark)
		Build.box(root, Vector3(length - 0.2, 0.07, 0.3), Vector3(0, 0.38, side * 0.7), wood)
		for end: float in [-1.0, 1.0]:
			Build.box(root, Vector3(0.08, 0.38, 0.26), Vector3(end * (length * 0.5 - 0.35), 0.19, side * 0.7), dark)
	Build.box(root, Vector3(length - 0.5, 0.07, 0.07), Vector3(0, 0.2, 0), dark)
	Build.collider(root, Vector3(length, 1.0, 1.7), Vector3(0, 0.5, 0))
	if not place_settings:
		return root
	var mug := paint(Color("#c98c3a"))
	var foam := paint(Color.WHITE)
	var plate := paint(Color("#ece4d0"))
	var n := int(length / 0.6)
	for i in n:
		var x := -length * 0.5 + (i + 0.5) * (length / n) + rng.randf_range(-0.08, 0.08)
		var z := (0.22 if i % 2 == 0 else -0.22) + rng.randf_range(-0.05, 0.05)
		if rng.randf() < 0.6:
			Build.box(root, Vector3(0.1, 0.13, 0.1), Vector3(x, 0.765, z), mug)
			Build.box(root, Vector3(0.11, 0.03, 0.11), Vector3(x, 0.84, z), foam)
		else:
			Build.box(root, Vector3(0.2, 0.025, 0.2), Vector3(x, 0.71, z), plate)
			Build.box(root, Vector3(0.1, 0.06, 0.08), Vector3(x, 0.75, z), paint(Color("#d99a4a")))
	Build.box(root, Vector3(0.1, 0.14, 0.1), Vector3(0, 0.77, 0), Mats.lamp_glow())
	Build.box(root, Vector3(0.13, 0.03, 0.13), Vector3(0, 0.855, 0), Mats.flat(IRON, 0.6))
	return root


## 咖啡座：小方桌、兩張凳子與一頂階梯狀的陽傘。
static func cafe_table(color_a: Color, color_b: Color) -> Node3D:
	var root := Node3D.new()
	var dark := _wood(WOOD_DARK)
	Build.box(root, Vector3(0.1, 0.6, 0.1), Vector3(0, 0.3, 0), dark)
	Build.box(root, Vector3(0.84, 0.06, 0.84), Vector3(0, 0.63, 0), _wood(Color("#b08a5e")))
	Build.box(root, Vector3(0.88, 0.03, 0.88), Vector3(0, 0.675, 0), paint(CREAM), Vector3(0, 45, 0))
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.3, 0.36, 0.3), Vector3(side * 0.74, 0.18, 0.12), _wood(Color("#a8825a")))
	Build.box(root, Vector3(0.1, 0.12, 0.1), Vector3(0.18, 0.75, 0.14), paint(Color("#c98c3a")))
	Build.box(root, Vector3(0.06, 2.2, 0.06), Vector3(0, 1.1, 0), dark)
	var sizes := [1.9, 1.4, 0.9, 0.4]
	for i in sizes.size():
		var s: float = sizes[i]
		Build.box(root, Vector3(s, 0.1, s), Vector3(0, 1.95 + i * 0.1, 0), cloth(color_a if i % 2 == 0 else color_b, 0.012))
	Build.box(root, Vector3(0.1, 0.1, 0.1), Vector3(0, 2.38, 0), paint(GOLD))
	Build.collider(root, Vector3(0.9, 1.2, 0.9), Vector3(0, 0.6, 0))
	return root


## 三個酒桶：兩個立著，一個橫躺在上面。
static func barrel_stack() -> Node3D:
	var root := Node3D.new()
	var wood := _wood(Color("#8d6540"))
	var iron := Mats.flat(IRON, 0.5)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.62, 0.9, 0.62), Vector3(side * 0.37, 0.45, 0), wood)
		Build.box(root, Vector3(0.7, 0.07, 0.7), Vector3(side * 0.37, 0.24, 0), iron)
		Build.box(root, Vector3(0.7, 0.07, 0.7), Vector3(side * 0.37, 0.66, 0), iron)
	Build.box(root, Vector3(0.9, 0.6, 0.6), Vector3(0, 1.2, 0), wood)
	Build.box(root, Vector3(0.07, 0.68, 0.68), Vector3(-0.24, 1.2, 0), iron)
	Build.box(root, Vector3(0.07, 0.68, 0.68), Vector3(0.24, 1.2, 0), iron)
	Build.box(root, Vector3(0.06, 0.08, 0.08), Vector3(0.48, 1.08, 0), paint(GOLD))
	Build.collider(root, Vector3(1.4, 1.5, 0.7), Vector3(0, 0.75, 0))
	return root


## 露天吧台：櫃台、酒桶、後方酒架與條紋棚。面朝 +Z。
static func bar_counter(indoor := false, aisle_extension := 0.0) -> Node3D:
	var root := Node3D.new()
	var dark := _wood(WOOD_DARK)
	var wood := _wood(Color("#b08a5e"))
	Build.box(root, Vector3(3.0, 0.9, 0.6), Vector3(0, 0.45, 0), dark)
	Build.box(root, Vector3(3.2, 0.07, 0.76), Vector3(0, 0.93, 0), wood)
	for i in 4:
		Build.box(root, Vector3(0.6, 0.6, 0.05), Vector3(-1.05 + i * 0.7, 0.45, 0.31), _wood(Color("#8a6444")))
	# 櫃台上的橫躺酒桶與酒杯
	Build.box(root, Vector3(0.56, 0.46, 0.5), Vector3(-1.1, 1.2, 0), _wood(Color("#8d6540")))
	Build.box(root, Vector3(0.06, 0.52, 0.56), Vector3(-1.25, 1.2, 0), Mats.flat(IRON, 0.5))
	Build.box(root, Vector3(0.06, 0.52, 0.56), Vector3(-0.95, 1.2, 0), Mats.flat(IRON, 0.5))
	for i in 3:
		Build.box(root, Vector3(0.1, 0.13, 0.1), Vector3(0.1 + i * 0.36, 1.03, 0.14), paint(Color("#c98c3a")))
		Build.box(root, Vector3(0.11, 0.03, 0.11), Vector3(0.1 + i * 0.36, 1.105, 0.14), paint(Color.WHITE))
	# 後方酒架。旅店留出能繞進吧台的工作走道，市集和藥劑屋維持一體櫃。
	var rack := root
	if aisle_extension > 0:
		rack = Node3D.new()
		rack.position.z = -aisle_extension
		root.add_child(rack)
	for side: float in [-1.0, 1.0]:
		Build.box(rack, Vector3(0.12, 2.4, 0.12), Vector3(side * 1.6, 1.2, -0.95), dark)
	Build.box(rack, Vector3(3.2, 0.9, 0.4), Vector3(0, 0.45, -0.95), dark)
	var bottles := [Color("#3f9a8f"), Color("#9a5ac0"), Color("#d8473a"), Color("#f2d24a"), Color("#4a6fc0")]
	for row in 2:
		Build.box(rack, Vector3(3.2, 0.06, 0.34), Vector3(0, 1.3 + row * 0.45, -0.95), wood)
		for i in 9:
			var h := 0.18 + 0.06 * ((i + row) % 3)
			Build.box(rack, Vector3(0.1, h, 0.1), Vector3(-1.36 + i * 0.34, 1.33 + row * 0.45 + h * 0.5, -0.93), paint(bottles[(i + row * 2) % bottles.size()]))
	Build.box(rack, Vector3(3.4, 0.1, 0.14), Vector3(0, 2.4, -0.95), dark)
	if indoor:
		var kettle := Mats.metal(Color("#bf7650"))
		Build.box(root, Vector3(0.26, 0.23, 0.26), Vector3(1.17, 1.08, 0), kettle)
		Build.box(root, Vector3(0.16, 0.06, 0.16), Vector3(1.17, 1.23, 0), paint(GOLD))
		Build.box(root, Vector3(0.09, 0.23, 0.09), Vector3(1.35, 1.16, 0), kettle, Vector3(0, 0, -40))
		var steam := AmbientLife.smoke(Vector3(1.42, 1.27, 0))
		steam.lifetime = 1.6
		steam.preprocess = 1.6
		(steam.draw_pass_1 as BoxMesh).size = Vector3.ONE * 0.065
		root.add_child(steam)
	else:
		var shade := awning(3.5, Color("#c8473a"), CREAM, 1.15)
		shade.position = Vector3(0, 2.46, -1.0)
		root.add_child(shade)
	var sign := shop_sign("tavern")
	sign.position = Vector3(0, 0.45, 0.24)
	root.add_child(sign)
	for side: int in [-1, 1]:
		Build.box(rack, Vector3(0.18, 0.22, 0.18), Vector3(side * 1.6, 2.0, -0.82 if aisle_extension > 0 else -0.6), Mats.lamp_glow())
	Build.warm_light(root, Vector3(0, 1.9, 0.3), 2.6, 7.5)
	if aisle_extension > 0:
		Build.collider(root, Vector3(3.2, 1.1, 0.76), Vector3(0, 0.55, 0))
		Build.collider(rack, Vector3(3.3, 2.4, 0.4), Vector3(0, 1.2, -0.95))
	else:
		Build.collider(root, Vector3(3.3, 1.6, 1.7), Vector3(0, 0.8, -0.45))
	return root


## 市集攤位：木桌、四根柱子、條紋棚與幾箱貨。面朝 +Z。
static func market_stall(color_a: Color, color_b: Color, seed_value: int) -> Node3D:
	var rng := _rng(seed_value, 1933)
	var root := Node3D.new()
	var dark := _wood(WOOD_DARK)
	Build.box(root, Vector3(2.3, 0.1, 1.0), Vector3(0, 0.82, 0), _wood(Color("#b08a5e")))
	Build.box(root, Vector3(2.2, 0.5, 0.06), Vector3(0, 0.55, 0.45), cloth(color_a, 0.008))
	for sx: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.1, 1.9, 0.1), Vector3(sx * 1.15, 0.95, 0.5), dark)
		Build.box(root, Vector3(0.1, 2.3, 0.1), Vector3(sx * 1.15, 1.15, -0.5), dark)
	var shade := awning(2.7, color_a, color_b, 1.35)
	shade.position = Vector3(0, 2.32, -0.62)
	root.add_child(shade)
	var goods := [Color("#d8473a"), Color("#f0a030"), Color("#7ab648"), Color("#f2d24a"), Color("#9a5ac0")]
	for i in 3:
		var x := -0.75 + i * 0.75
		Build.box(root, Vector3(0.6, 0.2, 0.6), Vector3(x, 0.97, 0.05), _wood(Color("#a58258")), Vector3(-14, 0, 0))
		var color: Color = goods[(seed_value + i) % goods.size()]
		for k in 6:
			Build.box(root, Vector3(0.14, 0.13, 0.14), Vector3(x - 0.17 + (k % 3) * 0.17, 1.1 - (k / 3) * 0.03, -0.06 + (k / 3) * 0.2 + rng.randf_range(-0.02, 0.02)), paint(color.darkened(rng.randf() * 0.12)))
	# 攤位旁的麻袋與木箱
	Build.box(root, Vector3(0.44, 0.5, 0.4), Vector3(1.55, 0.25, 0.2), paint(Color("#c8b088")))
	Build.box(root, Vector3(0.3, 0.12, 0.28), Vector3(1.55, 0.54, 0.2), paint(Color("#b89c70")))
	Build.box(root, Vector3(0.5, 0.5, 0.5), Vector3(-1.6, 0.25, 0.1), _wood(Color("#a58258")), Vector3(0, 18, 0))
	Build.collider(root, Vector3(2.4, 1.6, 1.1), Vector3(0, 0.8, 0))
	return root


## 手推車：兩個八角輪、車斗與把手，載著乾草或木桶。
static func cart(seed_value: int) -> Node3D:
	var root := Node3D.new()
	var wood := _wood(Color("#a07a50"))
	var dark := _wood(WOOD_DARK)
	Build.box(root, Vector3(1.5, 0.1, 0.84), Vector3(0, 0.56, 0), wood)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(1.5, 0.3, 0.06), Vector3(0, 0.76, side * 0.42), wood)
		Build.box(root, Vector3(0.66, 0.66, 0.08), Vector3(-0.1, 0.36, side * 0.5), dark)
		Build.box(root, Vector3(0.66, 0.66, 0.08), Vector3(-0.1, 0.36, side * 0.5), dark, Vector3(0, 0, 45))
		Build.box(root, Vector3(0.16, 0.16, 0.12), Vector3(-0.1, 0.36, side * 0.52), paint(GOLD))
		Build.box(root, Vector3(1.0, 0.07, 0.07), Vector3(1.2, 0.5, side * 0.34), dark, Vector3(0, 0, -10))
	Build.box(root, Vector3(0.06, 0.3, 0.84), Vector3(-0.75, 0.76, 0), wood)
	Build.box(root, Vector3(0.08, 0.5, 0.08), Vector3(0.7, 0.26, 0), dark)
	if seed_value % 2 == 0:
		var hay := paint(Color("#e8c85a"))
		Build.box(root, Vector3(1.3, 0.34, 0.7), Vector3(-0.05, 0.84, 0), hay)
		Build.box(root, Vector3(0.9, 0.24, 0.56), Vector3(-0.1, 1.1, 0.02), paint(Color("#f0d67a")), Vector3(0, 8, 0))
	else:
		Build.box(root, Vector3(0.5, 0.6, 0.5), Vector3(-0.35, 0.92, 0), _wood(Color("#8d6540")))
		Build.box(root, Vector3(0.46, 0.4, 0.44), Vector3(0.3, 0.82, 0.05), paint(Color("#c8b088")))
	Build.collider(root, Vector3(1.6, 1.2, 1.0), Vector3(0, 0.6, 0))
	return root


# ---------------------------------------------------------------------------
# 城門與城牆
# ---------------------------------------------------------------------------

## 砂岩方石：同樣借淺色磚紋染色（brick 貼圖偏深灰紫，染不出砂岩色）。
static func _castle_brick() -> StandardMaterial3D:
	return Mats.tri("roof", SANDSTONE, 0.95, 0.5)


static func _castle_stone() -> StandardMaterial3D:
	return Mats.tri("stone_wall", Color("#d8ccb4"), 0.95, 1.4)


## 一排城垛：沿 local X，中心在原點。
static func _merlons(parent: Node3D, length: float, y: float, z: float) -> void:
	var trim := paint(SAND_TRIM)
	var n := maxi(1, int(length / 1.1))
	var step := length / n
	for i in n:
		Build.box(parent, Vector3(step * 0.56, 0.5, 0.3), Vector3(-length * 0.5 + (i + 0.5) * step, y + 0.25, z), trim)


## 城牆：沿 local X，正面朝 +Z。牆頂有走道與城垛。
static func castle_wall(length: float, height: float = 4.0) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(length, height, 1.2), Vector3(0, height * 0.5, 0), _castle_brick())
	Build.box(root, Vector3(length, 0.6, 1.44), Vector3(0, 0.3, 0), _castle_stone())
	Build.box(root, Vector3(length, 0.16, 1.36), Vector3(0, height - 0.45, 0), paint(SAND_TRIM))
	Build.box(root, Vector3(length, 0.3, 1.5), Vector3(0, height, 0), paint(SAND_TRIM))
	_merlons(root, length, height + 0.15, 0.6)
	_merlons(root, length, height + 0.15, -0.6)
	Build.collider(root, Vector3(length, 5.0, 1.3), Vector3(0, 2.5, 0))
	return root


## 方形城樓：石基、磚身、外挑的垛口與箭孔。原點在地面中心。
static func castle_tower(size: float = 3.2, height: float = 6.4) -> Node3D:
	var root := Node3D.new()
	var trim := paint(SAND_TRIM)
	var dark := paint(Color("#3a3038"))
	Build.box(root, Vector3(size, height, size), Vector3(0, height * 0.5, 0), _castle_brick())
	Build.box(root, Vector3(size + 0.3, 0.8, size + 0.3), Vector3(0, 0.4, 0), _castle_stone())
	Build.box(root, Vector3(size + 0.16, 0.16, size + 0.16), Vector3(0, height * 0.55, 0), trim)
	Build.box(root, Vector3(size + 0.5, 0.5, size + 0.5), Vector3(0, height - 0.1, 0), trim)
	for k in 4:
		var face := Node3D.new()
		face.rotation.y = PI * 0.5 * k
		root.add_child(face)
		_merlons(face, size + 0.5, height + 0.15, size * 0.5 + 0.1)
		if k < 2:
			# 正面與右側看得到：箭孔、一扇亮燈的小窗
			Build.box(face, Vector3(0.16, 0.8, 0.06), Vector3(-size * 0.22, height * 0.34, size * 0.5 + 0.01), dark)
			Build.box(face, Vector3(0.16, 0.8, 0.06), Vector3(size * 0.22, height * 0.34, size * 0.5 + 0.01), dark)
			Build.box(face, Vector3(0.62, 0.84, 0.08), Vector3(0, height * 0.76, size * 0.5 + 0.02), trim)
			Build.box(face, Vector3(0.44, 0.66, 0.1), Vector3(0, height * 0.76, size * 0.5 + 0.03), Mats.lamp_glow())
			Build.box(face, Vector3(0.05, 0.66, 0.11), Vector3(0, height * 0.76, size * 0.5 + 0.035), dark)
	Build.collider(root, Vector3(size + 0.2, 6.0, size + 0.2), Vector3(0, 3.0, 0))
	return root


## 城門：兩座城樓夾著門樓，階梯狀拱門、對開木門、半升的鐵柵、盾徽與兩盞門燈。
## 原點在門洞地面中央，正面朝 +Z，整體寬約 11 公尺。
static func castle_gate() -> Node3D:
	var root := Node3D.new()
	var brick := _castle_brick()
	var stone := _castle_stone()
	var trim := paint(SAND_TRIM)
	var iron := Mats.flat(IRON, 0.6)
	var open_w := 3.2
	var open_h := 3.1
	var house_w := 4.7
	var house_h := 5.0
	var depth := 1.8
	# 門樓：兩側門墩 + 門洞上方的牆
	for side: float in [-1.0, 1.0]:
		var pier_w := (house_w - open_w) * 0.5
		var px := side * (open_w * 0.5 + pier_w * 0.5)
		Build.box(root, Vector3(pier_w, house_h, depth), Vector3(px, house_h * 0.5, 0), brick)
		Build.box(root, Vector3(pier_w + 0.16, 0.7, depth + 0.2), Vector3(px, 0.35, 0), stone)
		# 階梯狀的拱肩
		Build.box(root, Vector3(0.5, 0.5, depth), Vector3(side * (open_w * 0.5 - 0.25), open_h - 0.25, 0), trim)
		Build.box(root, Vector3(0.3, 0.26, depth), Vector3(side * (open_w * 0.5 - 0.65), open_h - 0.13, 0), trim)
		Build.box(root, Vector3(0.22, open_h - 0.5, 0.16), Vector3(side * (open_w * 0.5 + 0.02), (open_h - 0.5) * 0.5, depth * 0.5 + 0.02), trim)
		# 門燈
		Build.box(root, Vector3(0.07, 0.07, 0.4), Vector3(side * 2.05, 2.5, depth * 0.5 + 0.2), iron)
		Build.box(root, Vector3(0.22, 0.28, 0.22), Vector3(side * 2.05, 2.28, depth * 0.5 + 0.36), Mats.lamp_glow())
		Build.box(root, Vector3(0.28, 0.05, 0.28), Vector3(side * 2.05, 2.45, depth * 0.5 + 0.36), iron)
		Build.warm_light(root, Vector3(side * 2.05, 2.2, depth * 0.5 + 0.8), 2.8, 8.5)
	Build.box(root, Vector3(open_w, house_h - open_h, depth), Vector3(0, (house_h + open_h) * 0.5, 0), brick)
	Build.box(root, Vector3(open_w + 0.5, 0.3, depth + 0.12), Vector3(0, open_h + 0.15, 0), trim)
	Build.box(root, Vector3(house_w + 0.3, 0.4, depth + 0.3), Vector3(0, house_h, 0), trim)
	_merlons(root, house_w + 0.3, house_h + 0.2, depth * 0.5)
	_merlons(root, house_w + 0.3, house_h + 0.2, -depth * 0.5)
	# 對開木門與鐵件
	Build.box(root, Vector3(open_w, open_h, 0.2), Vector3(0, open_h * 0.5, -0.2), _wood(Color("#7a5636")))
	Build.box(root, Vector3(0.06, open_h, 0.22), Vector3(0, open_h * 0.5, -0.2), _wood(TIMBER))
	for i in 3:
		Build.box(root, Vector3(open_w, 0.12, 0.24), Vector3(0, 0.5 + i * 0.95, -0.2), iron)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.14, 0.2, 0.26), Vector3(side * 0.3, 1.35, -0.2), paint(GOLD))
	# 半升的鐵柵：只露出下緣一截
	var bars := 7
	for i in bars:
		var x := -open_w * 0.5 + (i + 0.5) * (open_w / bars)
		Build.box(root, Vector3(0.09, 0.7, 0.09), Vector3(x, open_h - 0.6, 0.35), iron)
		Build.box(root, Vector3(0.12, 0.12, 0.12), Vector3(x, open_h - 1.0, 0.35), iron, Vector3(0, 0, 45))
	Build.box(root, Vector3(open_w, 0.1, 0.1), Vector3(0, open_h - 0.5, 0.35), iron)
	# 盾徽
	var front := depth * 0.5
	Build.box(root, Vector3(1.0, 1.0, 0.1), Vector3(0, 4.1, front + 0.04), paint(GOLD), Vector3(0, 0, 45))
	Build.box(root, Vector3(0.74, 0.74, 0.12), Vector3(0, 4.1, front + 0.05), paint(Color("#b8473a")), Vector3(0, 0, 45))
	Build.box(root, Vector3(0.3, 0.3, 0.14), Vector3(0, 4.1, front + 0.06), paint(GOLD), Vector3(0, 0, 45))
	# 兩座城樓略往前凸
	for side: float in [-1.0, 1.0]:
		var tower := castle_tower(3.2, 6.4)
		tower.position = Vector3(side * (house_w * 0.5 + 1.6), 0, 0.4)
		root.add_child(tower)
		var flag := hanging_banner(Color("#b8473a"), 2.2, 0.8)
		flag.position = Vector3(side * (house_w * 0.5 + 1.6), 4.3, 0.4 + 1.6 + 0.04)
		root.add_child(flag)
	Build.collider(root, Vector3(house_w, 6.0, depth), Vector3(0, 3.0, 0))
	return root


## 回村門兩端共用一對花叢，沿兩側退開，留出傳送門和祭壇的視線。
static func waygate_shrubs(w: GameWorld, gate: Vector2, inward: Vector2) -> void:
	var spring := w.def.season == "spring"
	var axis := inward.orthogonal()
	for side: float in [-1, 1]:
		var foot := gate + axis * side * 2.1
		w.place(TreeBuilder.bush(71, 1.0, Color.WHITE if spring else leaf_tint,
			"leaves_blossom" if spring else leaf_tex, leaf_snow), foot)
		w.place(TreeBuilder.bush(72, 0.62, leaf_tint, leaf_tex, leaf_snow), foot + inward * 0.82)


## 兩側沿同一條土路排列，靠近木拱的螢菇最密，離開約十公尺後融入樹林。
static func falls_trail(w: GameWorld, action: String) -> void:
	street_gate(w, action, 0.0, Color("#419b9b"), true)
	var gate: Vector2 = w.def.interactions[action]
	var inward := Vector2.UP if gate.y > 0 else Vector2.DOWN
	for i in 3:
		var side := -1.0 if i % 2 == 0 else 1.0
		var point := gate + inward * (3.6 + i * 3.2) + Vector2(side * 2.2, 0)
		w.place(SetPieces.mushrooms(34 + i, true), point)
		w.place(TreeBuilder.bush(54 + i, 0.95, leaf_tint, leaf_tex, leaf_snow), point + Vector2(side * 0.9, 0.6))


## 市街路口背向鏡頭的一側立門燈，近側保留相同寬度的矮花槽，走過時不會擋住角色。
static func _street_lantern(color: Color) -> Node3D:
	var root := lantern_post(3.15)
	var timber := _wood(WOOD_DARK)
	var flag := hanging_banner(color, 1.42, 0.59)
	flag.position = Vector3(0, 2.31, 0.055)
	root.add_child(flag)
	Build.box(root, Vector3(0.82, 0.12, 0.63), Vector3(0, 3.15, 0.13), timber)
	Build.box(root, Vector3(0.89, 0.125, 0.66), Vector3(0, 3.25, 0.13), Mats.tri("roof", SceneDef.ROOF_BROWN))
	if leaf_snow:
		Build.box(root, Vector3(0.84, 0.08, 0.62), Vector3(0, 3.35, 0.13), Mats.tri("snow"))
	Build.box(root, Vector3(0.29, 0.42, 0.29), Vector3(0, 0.3, 0), timber)
	Build.box(root, Vector3(0.315, 0.055, 0.315), Vector3(0, 0.495, 0), paint(GOLD))
	return root


## 東西相通的街口共用一座門。東口掛燈，西口沿用旗色箍住矮石墩。
static func street_gate(w: GameWorld, action: String, yaw: float, color := Color("#d55738"), split_beam := false) -> void:
	var point: Vector2 = w.def.interactions[action]
	var low := w.def.exit_normal(action) == Vector2.LEFT
	if not low and not split_beam:
		w.place(SetPieces.timber_arch(3.8, w.def.season == "winter"), point, yaw)
	var axis := Vector2.RIGHT.rotated(-deg_to_rad(yaw))
	var forward := Vector2.DOWN.rotated(-deg_to_rad(yaw))
	var inward := -forward if point.dot(forward) > 0 else forward
	var bush_tex := leaf_tex if w.def.supports_seasons else "leaves"
	var bush_tint := leaf_tint if w.def.supports_seasons else Color("#bedf91")
	for side: float in [-1, 1]:
		var post := point + axis * side * 1.9
		if low:
			var marker := bollard()
			Build.box(marker, Vector3(0.264, 0.15, 0.264), Vector3(0, 0.34, 0), paint(color))
			Build.box(marker, Vector3(0.272, 0.035, 0.272), Vector3(0, 0.413, 0), paint(GOLD))
			if leaf_snow:
				Build.box(marker, Vector3(0.29, 0.06, 0.29), Vector3(0, 0.565, 0), Mats.tri("snow"))
			w.place(marker, post, yaw)
		elif split_beam:
			if post.y < point.y:
				w.place(_street_lantern(color), post)
			else:
				var flower_box := planter(1.08, 14, true)
				Build.collider(flower_box, Vector3(1.08, 0.43, 0.38), Vector3(0, 0.215, 0))
				w.place(flower_box, post)
		else:
			w.place(hanging_banner(color, 1.45, 0.48), post + forward * 0.16, yaw, 2.7)
		# 兩端各露一小段對岸景物，低矮灌木讓開鏡頭。
		for i in 3:
			var verge := post - inward * (2.4 + i * 2.25) + axis * side * (0.55 + 0.6 * (i % 2))
			w.place(TreeBuilder.bush(i + 81, 1.15, bush_tint, bush_tex, w.def.season == "winter"), verge)
			w.place(PropBuilder.rock(i + 37, 0.85), verge + inward * 0.75)
		if action in ["go_plaza", "go_falls", "go_forest"]:
			w.place(SetPieces.mushrooms(83, true), post + inward * 1.15 + axis * side * 0.35)


static func riverside(w: GameWorld) -> void:
	var z := w.def.river_center()
	var sign_z := float(w.def.river_side)
	var width := w.def.world_size
	w.add_child(SetPieces.water_fill(Rect2(-width * 0.5, z - 4, width, 8), -0.32, Vector2(0.42, 0)))
	for crossing: Rect2 in w.def.bridges:
		var x := crossing.get_center().x
		# 兩岸用同一條分界作橋心。板縫、扶手與橋柱完全對齊，近岸橋頭仍壓岸 0.3 m。
		var middle := crossing.get_center()
		for action: String in w.def.interactions:
			if w.def.is_walk_exit(action) and crossing.has_point(w.def.interactions[action]):
				middle = w.def.exit_point(action)
				break
		var span := crossing.size.y + 0.6 + absf(middle.y - z) * 2
		w.place(SetPieces.plank_bridge(span, crossing.size.x, w.def.season == "winter"), middle, 90.0)
		for side: float in [-1, 1]:
			w.place(lantern_post(), Vector2(x + side * 2.25, z - sign_z * 4.6))
			w.place(banner_post(Color("#389a9b")), Vector2(x + side * 2.25, middle.y + sign_z * (span * 0.5 + 0.3)))
	# 對岸間歇露出屋頂與樹林，水邊碎石錯開直線。
	var rng := _rng(112, 94)
	for i in range(-int(w.def.play_half.x), int(w.def.play_half.x), 3):
		var x := i + rng.randf_range(-0.6, 0.6)
		var margin := 100.0
		for bridge: Rect2 in w.def.bridges:
			margin = minf(margin, absf(x - bridge.get_center().x))
		if margin < 3.1:
			continue
		var p := Vector2(x, z + sign_z * rng.randf_range(5.8, 8.2))
		if i % 2 == 0:
			w.conifer(p, rng.randf_range(0.8, 1.25), w.def.backdrop["tree_tint_a"], w.def.season == "winter")
		else:
			w.place(PropBuilder.rock(i + 90, 0.8), p)
		w.place(PropBuilder.rock(i + 75, rng.randf_range(0.35, 0.9)), Vector2(x, z - sign_z * rng.randf_range(3.1, 3.8)), i * 13.0, -0.45)


static func townhouse(pos: Vector2, seed_value: int, plaster: Color, roof: Color, floors := 1, yaw := 0.0) -> Dictionary:
	return {"pos": pos, "rot": yaw, "w": 4.8, "d": 3.8, "base_h": 1.8, "wall_h": 1.6 * floors,
		"roof_h": 2.15, "gable_front": seed_value % 3 != 0, "cols": 3, "floors": floors,
		"roof_tint": roof, "plaster": plaster, "seed": seed_value}


static func clock_tower(snowy := false) -> Node3D:
	var root := castle_tower(3.0, 4.5)
	var trim := Mats.tri("planks", TIMBER)
	var slate := Mats.tri("roof", Color("#36757a"))
	var snow := Mats.tri("snow") if snowy else null
	Build.box(root, Vector3(2.45, 2.3, 2.45), Vector3(0, 5.5, 0), paint(CREAM))
	for k in 4:
		var face := Node3D.new()
		face.rotation.y = k * PI / 2.0
		root.add_child(face)
		Build.box(face, Vector3(1.68, 1.68, 0.15), Vector3(0, 5.75, 1.25), trim)
		Build.box(face, Vector3(1.44, 1.44, 0.1), Vector3(0, 5.75, 1.34), paint(Color("#ffdda0")))
		for tick in 12:
			var a := tick * TAU / 12
			Build.box(face, Vector3(0.06, 0.15, 0.04), Vector3(-sin(a) * 0.57, 5.75 + cos(a) * 0.57, 1.41), trim, Vector3(0, 0, tick * 30))
		Build.box(face, Vector3(0.09, 0.55, 0.05), Vector3(0.18, 5.91, 1.42), trim, Vector3(0, 0, -48))
		Build.box(face, Vector3(0.1, 0.44, 0.05), Vector3(-0.15, 5.84, 1.42), trim, Vector3(0, 0, 60))
	for i in 7:
		var size := 3.5 - i * 0.48
		Build.box(root, Vector3(size, 0.32, size), Vector3(0, 6.8 + i * 0.32, 0), slate)
		if snowy:
			Build.box(root, Vector3(size + 0.03, 0.1, size + 0.03), Vector3(0, 7.01 + i * 0.32, 0), snow)
	for side: float in [-1, 1]:
		var x := 1.43 * side
		# 兩座尖塔改守對角，西塔往北退，讓出看向村莊橋頭的斜俯視線。
		var z := 1.36 * side
		Build.box(root, Vector3(0.64, 2.2, 0.64), Vector3(x, 5.77, z), paint(SAND_TRIM))
		Build.box(root, Vector3(0.28, 0.72, 0.08), Vector3(x, 5.93, z + side * 0.33), Mats.lamp_glow())
		for i in 4:
			var w := 0.94 - i * 0.21
			Build.box(root, Vector3(w, 0.32, w), Vector3(x, 7.04 + i * 0.32, z), slate)
		Build.box(root, Vector3(0.1, 0.63, 0.1), Vector3(x, 8.43, z), Mats.metal(GOLD))
	Build.box(root, Vector3(0.16, 0.95, 0.16), Vector3(0, 9.15, 0), Mats.metal(GOLD))
	# 夜晚從山道仍能辨認鐘面和指針。
	Build.warm_light(root, Vector3(0, 6.0, 2.52), 1.4, 3.3)
	return root


## 山道缺口下的遠景只露屋脊和鐘面，塔身沿用廣場實際尺寸與朝向。
static func clock_valley() -> Node3D:
	var root := Node3D.new()
	var tower := clock_tower()
	tower.position = Vector3(-1.0, 0, 0.3)
	root.add_child(tower)
	Build.box(root, Vector3(17, 0.5, 22), Vector3(0, -0.24, -4.5), Mats.tri("cobble"))
	# 兩岸退成階狀，遠處的樹梢遮住台地切口。
	var rock := Mats.tri("stone_wall", Color("#7e8586"))
	var moss := Mats.tri("grass_ground", Color("#87ab8b"))
	for i in 9:
		var x := (i - 4) * 1.9
		var h := 3.8 + 0.65 * (i * 5 % 4)
		var z := -12.9 + (i * 7 % 3)
		Build.box(root, Vector3(1.94, h, 6.2), Vector3(x, h * 0.5, z), rock)
		Build.box(root, Vector3(1.94, 0.27, 6.23), Vector3(x, h, z), moss)
		var pine := TreeBuilder.conifer(531 + i, 0.8 + i % 4 * 0.16, Color("#87a89a"))
		pine.position = Vector3(x, h, z + 1.2)
		root.add_child(pine)
	for s: float in [-1, 1]:
		for i in 6:
			var h := 3.5 + 0.55 * ((i * 7 + int(s)) % 5)
			var p := Vector3(s * 7.9, h, -7.5 + i * 2.4)
			Build.box(root, Vector3(1.8, h, 2.5), p - Vector3.UP * h * 0.5, rock)
			var tree := TreeBuilder.broadleaf(422 + i, 0.85, Color("#ffd68a"), "leaves_autumn")
			tree.position = p
			root.add_child(tree)
	for i in 8:
		var x := (4.0 + 1.05 * (i % 3)) * (1 if i % 2 else -1)
		var z := -5.0 + floori(i / 2.0) * 3.16
		var h := 2.9 + (i % 3) * 0.56
		Build.box(root, Vector3(3.7, h, 2.8), Vector3(x, h / 2, z), paint(SANDSTONE))
		Build.prism(root, Vector3(3.96, 1.92, 3.08), Vector3(x, h + 0.95, z),
			Mats.tri("roof", Color("#a15349") if i % 3 else Color("#455575")))
		Build.box(root, Vector3(0.5, 1.48, 0.52), Vector3(x + 1, h + 1.31, z), Mats.tri("brick"))
		for dx: float in [-1.1, 0, 1.1]:
			Build.box(root, Vector3(0.51, 0.72, 0.1), Vector3(x + dx, h - 0.8, z + 1.4), Mats.lamp_glow())
	for i in 9:
		var h := 0.4 if i % 3 else 0.9
		Build.box(root, Vector3(1.88, h, 0.52), Vector3((i - 4) * 1.88, 7.4 + h * 0.5, 6.22), rock)
		if i % 3 == 0:
			Build.box(root, Vector3(1.94, 0.12, 0.55), Vector3((i - 4) * 1.88, 7.4 + h, 6.22), moss)
	return root

## 染坊把根窟的燈花做成銅片燈。相同的花瓣輪廓一路延伸到山口。
static func seed_lantern(size: float = 1.0, bloom := false) -> Node3D:
	var root := Node3D.new()
	var cup := Mats.metal(Color("#b37241"))
	var light := Mats.emissive(Color("#ffbb53"), 2.1)
	var tip := Mats.emissive(Color("#ffe4a2"), 1.55)
	Build.box(root, Vector3(0.34, 0.48, 0.34) * size, Vector3.ZERO, light, Vector3(0, 45, 0))
	Build.box(root, Vector3(0.22, 0.25, 0.22) * size, Vector3(0, -0.26, 0) * size, tip)
	Build.box(root, Vector3(0.27, 0.15, 0.27) * size, Vector3(0, 0.3, 0) * size, cup)
	for i in 6:
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / 6
		root.add_child(arm)
		var outer := cloth(Color("#d94e57") if i % 2 else Color("#f2855a"), 0.025) if bloom else null
		var petal: Material = outer if bloom else cup
		Build.box(arm, Vector3(0.18, 0.09, 0.36) * size, Vector3(0, 0.19, 0.23) * size, petal, Vector3(27, 0, 0))
		if bloom:
			Build.box(arm, Vector3(0.23, 0.13, 0.36) * size, Vector3(0, 0.1, 0.49) * size, petal)
			Build.box(arm, Vector3(0.13, 0.11, 0.23) * size, Vector3(0, 0.15, 0.74) * size, cloth(Color("#ffd896")), Vector3(-28, 0, 0))
			Build.box(arm, Vector3(0.025, 0.42, 0.025) * size, Vector3(0, -0.15, 0.41) * size, cup)
			Build.box(arm, Vector3.ONE * 0.07 * size, Vector3(0, -0.38, 0.41) * size, tip)
		else:
			Build.box(arm, Vector3(0.035, 0.46, 0.045) * size, Vector3(0, -0.07, 0.26) * size, cup, Vector3(20, 0, 0))
	# 照到橋面與樹皮，避免夜間只剩漂浮的亮點。小花蕊只在附近染色。
	var reach := 5.6 if bloom else 7.8
	Build.warm_light(root, Vector3(0, -0.43 * size, 0), (1.45 if bloom else 2.65) * size, reach * size)
	return root


static func seed_post(height := 2.6) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(0.42, 0.42, 0.42), Vector3(0, 0.21, 0), Mats.tri("stone_wall"))
	Build.box(root, Vector3(0.15, height, 0.15), Vector3(0, height * 0.5, 0), _wood(WOOD_DARK))
	Build.box(root, Vector3(0.14, 0.14, 1.15), Vector3(0, height, 0.34), _wood())
	Build.box(root, Vector3(0.045, 0.22, 0.045), Vector3(0, height - 0.13, 0.71), Mats.metal(GOLD))
	var lamp := seed_lantern()
	lamp.position = Vector3(0, height - 0.57, 0.71)
	root.add_child(lamp)
	Build.collider(root, Vector3(0.34, height, 0.34), Vector3(0, height * 0.5, 0))
	return root


## 長布上留出菱形防染紋。整幅共用風動材質，末端裁成不同長度的穗子。
static func dye_rack(pattern: int, snow: bool) -> Node3D:
	var root := Node3D.new()
	var dyes := [Color("#2052a1"), Color("#c03857"), Color("#11a197"), Color("#692c78"), Color("#ee8237")]
	for x: float in [-2.35, 2.35]:
		Build.box(root, Vector3(0.13, 3.45, 0.13), Vector3(x, 1.725, 0), _wood(WOOD_DARK))
		Build.box(root, Vector3(0.24, 0.2, 0.24), Vector3(x, 3.37, 0), Mats.metal(GOLD))
	Build.box(root, Vector3(5.1, 0.11, 0.16), Vector3(0, 3.17, 0), _wood())
	if snow:
		Build.box(root, Vector3(5.1, 0.06, 0.16), Vector3(0, 3.255, 0), Mats.tri("snow"))
	var trim := cloth(CREAM)
	for i in 5:
		var x := (i - 2) * 0.88
		var dye: Color = dyes[(i + pattern) % 5]
		var h := 1.75 + 0.19 * ((i * 5 + pattern) % 4)
		Build.box(root, Vector3(0.79, h, 0.055), Vector3(x, 3.18 - h * 0.5, 0.08), cloth(dye))
		Build.box(root, Vector3(0.79, 0.09, 0.068), Vector3(x, 3.36 - h, 0.08), trim)
		Build.box(root, Vector3(0.38, 0.38, 0.066), Vector3(x, 2.56, 0.08), trim, Vector3(0, 0, 45))
		Build.box(root, Vector3(0.23, 0.23, 0.075), Vector3(x, 2.56, 0.08), cloth(dye), Vector3(0, 0, 45))
		for j in 5:
			Build.box(root, Vector3(0.115, 0.13, 0.05), Vector3(x + (j - 2) * 0.155, 3.13 - h, 0.08), cloth(dye.darkened(0.2)))
	Build.collider(root, Vector3(4.8, 2.7, 0.23), Vector3(0, 1.35, 0))
	return root


## 水車與風輪共用木軸，沿當地 Y 軸運轉。轉輪自行合批，不把整座工坊一起帶動。
static func mill_rotor(wind: bool, radius: float) -> Node3D:
	var root := Node3D.new()
	var rotor := Node3D.new()
	rotor.set_script(preload("res://src/world/spin.gd"))
	rotor.set("speed", 0.48 if wind else -0.34)
	rotor.rotation_degrees.x = 90
	root.add_child(rotor)
	var bronze := Mats.metal(Color("#db9647"))
	var timber := _wood(Color("#854937"))
	var spokes := 5 if wind else 16
	var step := TAU / spokes
	for i in spokes:
		var arm := Node3D.new()
		arm.rotation.y = step * i
		rotor.add_child(arm)
		if wind:
			Build.box(arm, Vector3(radius, 0.15, 0.115), Vector3(radius * 0.5, 0, 0), timber)
			# 五支彎羽，迎風側銅條、背風側靛藍帆片、乳白尾羽。
			for j in 7:
				var t := j / 6.0
				var x := radius * (0.24 + t * 0.66)
				var width := radius * (0.10 + 0.14 * sin(PI * t))
				var z := 0.06 + width * 0.5 + t * t * radius * 0.12
				var sail := paint(Color("#fff1c8") if j >= 5 else (Color("#e85e37") if j == 4 else Color("#158698")))
				Build.box(arm, Vector3(radius * 0.122, 0.08, width), Vector3(x, 0, z), sail, Vector3(-14, 0, 0))
				Build.box(arm, Vector3(radius * 0.122, 0.12, 0.065), Vector3(x, 0.04, z - width * 0.5), bronze)
		else:
			var chord := 2.0 * radius * tan(step * 0.5)
			for side: float in [-1, 1]:
				var y := 0.42 * side
				Build.box(arm, Vector3(0.23, 0.15, chord), Vector3(radius, y, 0), timber)
				Build.box(arm, Vector3(0.06, 0.18, chord * 0.99), Vector3(radius - 0.055, y, 0), bronze)
				if i % 2 == 0:
					Build.box(arm, Vector3(radius, 0.15, 0.15), Vector3(radius * 0.5, y, 0), timber)
				Build.box(arm, Vector3(0.105, 0.21, 0.105), Vector3(radius, y, 0), bronze)
			Build.box(arm, Vector3(0.54, 1.06, 0.085), Vector3(radius, 0, 0), _wood())
	Build.box(rotor, Vector3(0.8, 1.2, 0.8), Vector3.ZERO, timber, Vector3(0, 45, 0))
	Build.box(rotor, Vector3(0.52, 1.33, 0.52), Vector3.ZERO, bronze)
	Build.box(rotor, Vector3(0.26, 1.39, 0.26), Vector3.ZERO, Mats.emissive(Color("#ffb843"), 1.65), Vector3(0, 45, 0))
	rotor.add_to_group("mill_rotors")
	return root


## 嵌在石橋兩頭的舊水閘銅輪。固定齒距，輪面貼地讓角色能踩過整片機構。
static func sluice_inlay(teeth: int) -> Node3D:
	var root := Node3D.new()
	# 細緻的淺色紋理，火盆熄滅後也看得出銅面和內緣的色差。
	var bronze := Mats.tri("snow", Color("#dfb060"), 0.44, 0.75)
	var rim := Mats.tri("snow", Color("#fff5ae"), 0.44, 0.75)
	var edge := Mats.tri("snow", Color("#916339"), 0.44, 0.75)
	var iron := Mats.metal(Color("#37303a"))
	var r := teeth * 0.125
	var step := TAU / teeth
	var outer := r - 0.16
	var inner := outer - 0.32
	var half := tan(step * 0.5)
	# 鐵製底座、輪輻、內圈與齒面。交界處的高低差留給斜光。
	for i in teeth:
		var arm := Node3D.new()
		arm.rotation.y = i * step
		root.add_child(arm)
		var lip := 0.006 * (i % 2)
		# 底板橫跨相對兩齒，交疊板面分層，避免轉動視角時爭深度。
		if i * 2 < teeth:
			Build.box(arm, Vector3(outer * 2, 0.04, outer * 2 * half), Vector3(0, 0.002 * i - 0.016, 0), iron)
		Build.box(arm, Vector3(0.32, 0.098, outer * 2 * half), Vector3(outer - 0.16, lip + 0.018, 0), bronze)
		Build.box(arm, Vector3(0.06, 0.099, inner * 2 * half), Vector3(inner, lip + 0.043, 0), rim)
		Build.box(arm, Vector3(0.047, 0.09, outer * 2 * half), Vector3(outer - 0.03, lip + 0.034, 0), rim)
		Build.box(arm, Vector3(0.31, 0.096, 0.31), Vector3(r - 0.022, 0.012, 0), bronze)
		if i % 2 == 0:
			Build.box(arm, Vector3(inner, 0.08, 0.24), Vector3(inner * 0.5, 0.008, 0), edge)
			Build.box(arm, Vector3(inner, 0.05, 0.16), Vector3(inner * 0.5, 0.039, 0), bronze)
			Build.box(arm, Vector3(0.095, 0.11, 0.095), Vector3(outer - 0.17, 0.039, 0), edge)
	for i in 2:
		var turn := Vector3(0, 45 * i, 0)
		Build.box(root, Vector3(0.86, 0.11, 0.86), Vector3(0, 0.025 + 0.005 * i, 0), rim, turn)
		Build.box(root, Vector3(0.68, 0.11, 0.68), Vector3(0, 0.04 + 0.005 * i, 0), edge, turn)
		Build.box(root, Vector3(0.53, 0.11, 0.53), Vector3(0, 0.06 + 0.005 * i, 0), bronze, turn)
	return root


## 水閘落水口。整座藏在兩公尺寬的河槽內，兩側留給沿岸動線。
static func sluice_spout() -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("roof", Color("#dad7cc"), 0.72, 1.2)
	var trim := Mats.tri("brick", Color("#ac9d92"))
	var brass := Mats.tri("snow", Color("#f4b54c"), 0.44, 0.75)
	var iron := Mats.metal(Color("#39333b"))
	Build.box(root, Vector3(1.9, 2.72, 1.1), Vector3(0, 0.53, 0), trim)
	Build.box(root, Vector3(1.42, 1.22, 0.16), Vector3(0, 0.93, 0.5), iron)
	for side: float in [-1, 1]:
		var x := side * 0.8
		Build.box(root, Vector3(0.37, 2.35, 1.4), Vector3(x, 0.54, 0), stone)
		Build.box(root, Vector3(0.34, 0.22, 0.30), Vector3(x * 0.66, 1.48, 0.58), stone)
		for h: float in [0.12, 1.58]:
			Build.box(root, Vector3(0.38, 0.12, 1.48), Vector3(x, h, 0), brass)
	Build.box(root, Vector3(1.99, 0.26, 1.5), Vector3(0, 1.81, 0), stone)
	Build.box(root, Vector3(0.28, 0.58, 0.42), Vector3(0, 1.7, 0.65), brass)
	var lamp := seed_lantern(0.78)
	lamp.position = Vector3(0, 1.74, 1.04)
	root.add_child(lamp)
	for i in range(-2, 3):
		Build.box(root, Vector3(0.072, 1.26, 0.11), Vector3(i * 0.24, 1.02, 0.64), iron)
	Build.box(root, Vector3(1.46, 0.13, 0.4), Vector3(0, 0.53, 0.69), brass)
	Build.collider(root, Vector3(1.9, 1.9, 1.4), Vector3(0, 0.95, 0))
	var curtain := Build.box(root, Vector3(1.16, 0.81, 0.18), Vector3(0, 0.06, 0.82), Mats.waterfall())
	curtain.set_instance_shader_parameter("curtain_height", 0.81)
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(AmbientLife.splash(Vector3(0, -0.16, 1.04), 1.12))
	return root


## 錯落的砌石渠岸，方塊在河面邊緣往下延伸，轉折和橋面由場景留空。
static func canal_coping(length: float) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("roof", Color("#c9bab2"), 0.72, 1.2)
	var moss := Mats.tri("roof", Color("#8b9993"), 0.72, 1.2)
	var n := maxi(1, roundi(length / 1.28))
	var span := length / n
	for i in n:
		var h := 0.47 + 0.019 * (i % 3)
		var x := (i + 0.5) * span - length * 0.5
		Build.box(root, Vector3(span - 0.025, h, 0.31), Vector3(x, h * 0.5 - 0.38, 0), moss if i % 5 == 2 else stone)
	return root


## 斷開的方柱。豎槽和掉到一旁的同色石料連成一段，散石貼地保留走位。
static func sluice_pier(key: int) -> Node3D:
	var root := Node3D.new()
	var rng := _rng(key, 7919)
	var stone := Mats.tri("roof", Color("#cebca6"), 0.72, 1.2)
	var trim := Mats.tri("snow", Color("#b6aaa4"), 0.8, 1.3)
	var dark := Mats.tri("brick", Color("#817275"))
	var h := rng.randf_range(0.95, 1.52)
	Build.box(root, Vector3(1.34, 0.22, 1.34), Vector3(0, 0.11, 0), stone)
	Build.box(root, Vector3(1.17, 0.16, 1.17), Vector3(0, 0.3, 0), trim)
	Build.box(root, Vector3(1.05, 0.14, 1.05), Vector3(0, 0.45, 0), dark)
	Build.box(root, Vector3(0.81, h, 0.81), Vector3(0, 0.52 + h * 0.5, 0), stone)
	for side: float in [-1, 1]:
		for n in range(-1, 2):
			var rib := h + rng.randf_range(-0.04, 0.22)
			Build.box(root, Vector3(0.14, rib, 0.1), Vector3(n * 0.31, 0.52 + rib * 0.5, 0.41 * side), trim)
			Build.box(root, Vector3(0.1, rib, 0.14), Vector3(0.41 * side, 0.52 + rib * 0.5, n * 0.31), trim)
	Build.collider(root, Vector3(1.27, h + 0.6, 1.27), Vector3(0, h * 0.5 + 0.3, 0))
	for i in 15:
		var x := rng.randf_range(-0.65, 1.68)
		var z := rng.randf_range(0.74, 1.26)
		var size := rng.randf_range(0.12, 0.39)
		Build.box(root, Vector3(size, size * 0.6, size * 0.75), Vector3(x, size * 0.18, z), trim if i % 4 == 0 else stone,
			Vector3(rng.randf_range(-22, 18), rng.randf_range(0, 80), -10))
	return root
