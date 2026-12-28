class_name SetPieces
extends RefCounted
## 各場景共用的大型零件：河、瀑布、橋、石柱、火盆、齒輪、水晶、蘑菇、帳篷、遺跡。
## 規則同 PropBuilder：只用方塊與三角柱、材質只從 Mats 拿、尺寸寫進 mesh.size（BLUEPRINT A3、A6）。

const IRON := Color("#26262c")
const Water := preload("res://src/world/water_surface.gd")
const RiverBed := preload("res://src/world/river_bed.gd")


static func water_mat(flow: Vector2 = Vector2.ZERO, deep: Color = Color("#123038"), shallow: Color = Color("#2a5c60")) -> ShaderMaterial:
	return Water.material(flow, deep, shallow)


## 填滿空洞的水：在空洞範圍底下鋪一大片水面與河床。rect 要蓋住整條河（空洞以外的部分會被地面擋住）。
static func water_fill(rect: Rect2, level: float, flow: Vector2, deep: Color = Color("#123038"), shallow: Color = Color("#2a5c60"), natural_bed := false, sun_glints := false) -> Node3D:
	var root := Node3D.new()
	var c := rect.get_center()
	var mat := water_mat(flow, deep, shallow)
	mat.set_shader_parameter("sun_glints", sun_glints)
	Water.add_surface(root, [rect], level, 0.1, mat)
	Water.add_reflections(root, [rect], level, true)
	var bed_center := level - 1.4 if natural_bed else level - 1.0
	Build.box(root, Vector3(rect.size.x, 0.4, rect.size.y), Vector3(c.x, bed_center, c.y), Mats.tri("dirt", Color("#6a6258")))
	if natural_bed:
		root.ready.connect(RiverBed.build.bind(root, rect, level), CONNECT_ONE_SHOT)
	return root


## 瀑布：原點在底部中央，面朝 +Z。meta "splash" 是水花位置（local）。
static func waterfall(width: float, height: float, top_tex: String = "grass_ground", curtain_width: float = 0.0) -> Node3D:
	var root := Node3D.new()
	# 瀑谷東半幅由水閘控制。其他瀑布一律鋪滿。
	var span := curtain_width if curtain_width > 0.0 else width
	var fall := Build.box(root, Vector3(span, height, 0.3), Vector3((span - width) * 0.5, height * 0.5, 0), Mats.waterfall())
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 瀑布頂與兩側的岩石，後面墊一整塊崖壁
	var rock := Mats.tri("stone_wall", Color("#9a968c"), 0.95, 1.5)
	Build.box(root, Vector3(width + 4.0, height, 3.0), Vector3(0, height * 0.5, -1.7), rock)
	Build.box(root, Vector3(width + 4.2, 0.3, 3.2), Vector3(0, height + 0.1, -1.7), Mats.tri(top_tex))
	Build.box(root, Vector3(1.2, height + 0.6, 1.4), Vector3(-width * 0.5 - 0.5, (height + 0.6) * 0.5, -0.4), rock)
	Build.box(root, Vector3(1.4, height + 0.2, 1.4), Vector3(width * 0.5 + 0.6, (height + 0.2) * 0.5, -0.4), rock)
	Build.box(root, Vector3(0.8, 0.5, 0.8), Vector3(-width * 0.2, height + 0.1, -0.3), rock)
	root.set_meta("splash", Vector3(0, 0.1, 0.3))
	return root


## 木板橋：沿 local X 方向。橋面略高於地面，兩側有欄杆。
static func plank_bridge(length: float, width: float, snow: bool = false) -> Node3D:
	var root := Node3D.new()
	var wood := Mats.tri("planks", Color("#9a7650"))
	var dark := Mats.tri("planks", Color("#6b4a2e"))
	var n := int(length / 0.42)
	for i in n:
		var x := -length * 0.5 + (i + 0.5) * (length / n)
		Build.box(root, Vector3(length / n - 0.04, 0.12, width), Vector3(x, 0.03, 0), wood if i % 3 != 0 else dark)
	for side in [-1.0, 1.0]:
		Build.box(root, Vector3(length, 0.2, 0.2), Vector3(0, -0.12, side * (width * 0.5 - 0.1)), dark)
		Build.box(root, Vector3(length, 0.1, 0.08), Vector3(0, 0.85, side * (width * 0.5 - 0.05)), dark)
		if snow:
			var frost := Mats.tri("snow")
			Build.box(root, Vector3(length, 0.05, 0.12), Vector3(0, 0.925, side * (width * 0.5 - 0.05)), frost)
			for i in n:
				var lip := 0.08 + 0.04 * ((i * 7 + 1) % 5)
				var x := -length * 0.5 + (i + 0.5) * (length / n)
				Build.box(root, Vector3(length / n - 0.02, 0.05, lip), Vector3(x, 0.115, side * (width - lip) * 0.5), frost)
		var posts := int(length / 1.6) + 1
		for i in posts:
			var x := -length * 0.5 + i * (length / maxf(posts - 1, 1))
			Build.box(root, Vector3(0.14, 1.0, 0.14), Vector3(x, 0.45, side * (width * 0.5 - 0.05)), dark)
		Build.collider(root, Vector3(length, 1.6, 0.3), Vector3(0, 0.8, side * (width * 0.5 + 0.1)))
	return root


## 吊橋：木板之間有縫，兩側是下垂的繩子，兩端各有一對掛燈的柱子。沿 local X 方向。
static func rope_bridge(length: float, width: float, snow: bool = false, alpine: bool = false) -> Node3D:
	var root := Node3D.new()
	var wood := Mats.tri("planks", Color("#8f6c48"))
	var dark := Mats.tri("planks", Color("#5e4129"))
	var rope := Mats.flat(Color("#b89a6a"))
	var frost := Mats.tri("snow") if snow else null
	var n := int(length / 0.5)
	for i in n:
		var x := -length * 0.5 + (i + 0.5) * (length / n)
		Build.box(root, Vector3(length / n - 0.1, 0.1, width - 0.2), Vector3(x, 0.02, 0), wood if i % 4 != 1 else dark)
		if snow:
			for side: float in [-1.0, 1.0]:
				var lip := 0.08 + 0.04 * ((i * 7 + int(side) + 1) % 4)
				Build.box(root, Vector3(length / n - 0.1, 0.05, lip), Vector3(x, 0.095, side * (width - 0.2 - lip) * 0.5), frost)
	for side in [-1.0, 1.0]:
		var z: float = side * (width * 0.5 - 0.05)
		Build.box(root, Vector3(length, 0.08, 0.08), Vector3(0, -0.06, side * (width * 0.5 - 0.2)), rope)
		Build.collider(root, Vector3(length, 1.6, 0.3), Vector3(0, 0.8, side * (width * 0.5 + 0.1)))
		if alpine:
			continue
		# 扶手繩：分成小段排成下垂的弧線
		var segs := int(length / 0.6)
		for i in segs:
			var t := (i + 0.5) / segs
			var sag := 0.55 * (1.0 - pow(2.0 * t - 1.0, 2.0))
			var x := -length * 0.5 + t * length
			Build.box(root, Vector3(length / segs + 0.02, 0.07, 0.07), Vector3(x, 1.15 - sag, z), rope)
			if i % 2 == 0:
				Build.box(root, Vector3(0.04, 1.1 - sag, 0.04), Vector3(x, (1.1 - sag) * 0.5, z), rope)
		for end in [-1.0, 1.0]:
			var px: float = end * (length * 0.5 + 0.2)
			Build.box(root, Vector3(0.26, 1.7, 0.26), Vector3(px, 0.85, z), dark)
			Build.box(root, Vector3(0.36, 0.1, 0.36), Vector3(px, 1.72, z), dark)
	if alpine:
		root.add_child(PropBuilder.alpine_rigging(length, width))
	# 兩端各一盞掛燈
	for end in [-1.0, 1.0]:
		var lx: float = end * (length * 0.5 + 0.2)
		Build.box(root, Vector3(0.2, 0.26, 0.2), Vector3(lx, 1.95, width * 0.5 - 0.05), Mats.lamp_glow())
		Build.box(root, Vector3(0.28, 0.05, 0.28), Vector3(lx, 2.1, width * 0.5 - 0.05), Mats.flat(IRON))
		Build.warm_light(root, Vector3(lx, 1.9, width * 0.5 + 0.2), 2.6, 8.0)
	return root


## 石板橋：一整塊石板加矮護欄。沿 local X 方向。
static func stone_bridge(length: float, width: float) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("flagstone", Color("#b0acb8"), 0.9, 1.3)
	var trim := Mats.tri("stone_wall", Color("#8a8690"), 0.95, 1.4)
	Build.box(root, Vector3(length, 0.3, width), Vector3(0, -0.07, 0), stone)
	for side in [-1.0, 1.0]:
		Build.box(root, Vector3(length, 0.3, 0.24), Vector3(0, 0.2, side * (width * 0.5 - 0.12)), trim)
		Build.collider(root, Vector3(length, 1.6, 0.3), Vector3(0, 0.8, side * (width * 0.5 + 0.1)))
	return root


static func pillar(height: float) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#9d99a6"), 0.95, 1.4)
	var brick := Mats.tri("brick", Color("#b4a8ac"), 0.95, 1.3)
	Build.box(root, Vector3(1.5, 0.4, 1.5), Vector3(0, 0.2, 0), stone)
	Build.box(root, Vector3(1.2, 0.3, 1.2), Vector3(0, 0.55, 0), stone)
	Build.box(root, Vector3(0.9, height - 1.4, 0.9), Vector3(0, 0.7 + (height - 1.4) * 0.5, 0), brick)
	Build.box(root, Vector3(1.2, 0.3, 1.2), Vector3(0, height - 0.55, 0), stone)
	Build.box(root, Vector3(1.5, 0.4, 1.5), Vector3(0, height - 0.2, 0), stone)
	Build.collider(root, Vector3(1.4, 4.0, 1.4), Vector3(0, 2.0, 0))
	return root


## 斷掉的石柱。
static func broken_pillar(pillar_seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = pillar_seed * 7907
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#9d99a6"), 0.95, 1.4)
	var brick := Mats.tri("brick", Color("#b4a8ac"), 0.95, 1.3)
	var h := rng.randf_range(0.8, 1.8)
	Build.box(root, Vector3(1.4, 0.4, 1.4), Vector3(0, 0.2, 0), stone)
	Build.box(root, Vector3(0.9, h, 0.9), Vector3(0, 0.4 + h * 0.5, 0), brick)
	Build.box(root, Vector3(0.9, 0.8, 0.9), Vector3(rng.randf_range(1.0, 1.6), 0.4, rng.randf_range(-0.6, 0.6)), brick, Vector3(0, rng.randf() * 60.0, 78))
	Build.box(root, Vector3(0.4, 0.3, 0.4), Vector3(-0.9, 0.15, 0.7), stone, Vector3(0, 30, 0))
	Build.collider(root, Vector3(1.3, 3.0, 1.3), Vector3(0, 1.5, 0))
	return root


## 火盆：石座 + 鐵盆 + 會閃的火光。meta "fire" 讓 GameWorld 加上火焰粒子。
static func brazier(interactive := false) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#9d99a6"))
	Build.box(root, Vector3(0.7, 0.3, 0.7), Vector3(0, 0.15, 0), stone)
	Build.box(root, Vector3(0.36, 0.7, 0.36), Vector3(0, 0.65, 0), stone)
	var iron := Mats.metal(Color("#4a4650"))
	Build.box(root, Vector3(0.9, 0.24, 0.9), Vector3(0, 1.12, 0), iron)
	Build.box(root, Vector3(1.06, 0.08, 1.06), Vector3(0, 1.26, 0), iron)
	var body := Build.collider(root, Vector3(0.9, 2.0, 0.9), Vector3(0, 1.0, 0))
	var fire_at := Vector3(0, 1.35, 0)
	var glow := Build.hearth(root, body, fire_at, 0.65) if interactive else root
	Build.box(glow, Vector3(0.7, 0.1, 0.7), Vector3(0, 1.27, 0), Mats.emissive(Color("#ff7a1e"), 1.5 if interactive else 3.5))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.8, 0)
	light.light_color = Color("#ff9440")
	light.omni_range = 11.0
	light.omni_attenuation = 1.3
	light.shadow_enabled = true
	light.shadow_blur = 2.5
	# 雙拋物面陰影只畫 2 面（立方體要畫 6 面）；方塊幾何看不出差別，地下城 draw call 少很多
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.light_volumetric_fog_energy = 0.5
	light.set_script(load("res://src/world/flicker_light.gd"))
	light.set("base_energy", 4.2)
	glow.add_child(light)
	if not interactive:
		root.set_meta("fire", fire_at)
	return root


## 壁掛火把：原點貼牆，朝 +Z 伸出。
static func wall_torch() -> Node3D:
	var root := Node3D.new()
	var iron := Mats.flat(IRON, 0.5)
	Build.box(root, Vector3(0.1, 0.1, 0.5), Vector3(0, 0, 0.25), iron)
	Build.box(root, Vector3(0.14, 0.5, 0.14), Vector3(0, 0.15, 0.5), Mats.tri("planks", Color("#6b4a2e")))
	Build.box(root, Vector3(0.2, 0.22, 0.2), Vector3(0, 0.5, 0.5), Mats.emissive(Color("#ffb040"), 4.0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.6, 0.9)
	light.light_color = Color("#ffa050")
	light.omni_range = 8.0
	light.omni_attenuation = 1.4
	light.light_volumetric_fog_energy = 0.5
	light.set_script(load("res://src/world/flicker_light.gd"))
	light.set("base_energy", 2.6)
	light.set("flicker", 0.18)
	root.add_child(light)
	root.set_meta("fire", Vector3(0, 0.6, 0.5))
	return root


## 齒輪：平躺在 local XZ 平面，繞 local Y 軸轉。要掛牆上就把整個節點繞 X 轉 90 度。
static func gear(radius: float, thick: float, tint: Color, speed: float) -> Node3D:
	var root := Node3D.new()
	root.set_script(load("res://src/world/spin.gd"))
	root.set("speed", speed)
	var metal := Mats.metal(tint)
	var dark := Mats.metal(tint.darkened(0.35))
	# 兩片正方形錯開 45 度疊成八角盤
	var side := radius * 1.5
	Build.box(root, Vector3(side, thick, side), Vector3.ZERO, metal)
	Build.box(root, Vector3(side, thick, side), Vector3.ZERO, metal, Vector3(0, 45, 0))
	Build.box(root, Vector3(radius * 0.5, thick + 0.16, radius * 0.5), Vector3.ZERO, dark)
	Build.box(root, Vector3(radius * 1.7, thick + 0.06, radius * 0.16), Vector3.ZERO, dark)
	Build.box(root, Vector3(radius * 0.16, thick + 0.06, radius * 1.7), Vector3.ZERO, dark)
	var teeth := maxi(8, int(radius * 5.0))
	for i in teeth:
		var a := TAU * i / teeth
		Build.box(root, Vector3(radius * 0.3, thick, radius * 0.24), Vector3(cos(a) * radius, 0, sin(a) * radius), metal, Vector3(0, -rad_to_deg(a), 0))
	return root


## 發光水晶叢。這是自然／魔法光，可以是冷色（BLUEPRINT A8 只規定人造火光要暖色）。
static func crystals(crystal_seed: int, color: Color, s: float = 1.0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = crystal_seed * 6007
	var root := Node3D.new()
	var mat := Mats.emissive(color, 2.2)
	for i in 3 + rng.randi() % 3:
		var h := rng.randf_range(0.5, 1.4) * s
		var w := rng.randf_range(0.14, 0.3) * s
		Build.box(root, Vector3(w, h, w), Vector3(rng.randf_range(-0.4, 0.4) * s, h * 0.42, rng.randf_range(-0.4, 0.4) * s), mat, Vector3(rng.randf_range(-22, 22), rng.randf() * 90.0, rng.randf_range(-22, 22)))
	Build.box(root, Vector3(0.9 * s, 0.24, 0.8 * s), Vector3(0, 0.1, 0), Mats.tri("stone_wall", Color("#8a8690")), Vector3(0, rng.randf() * 90.0, 0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.9 * s, 0)
	light.light_color = color
	# 自然／魔法光可以是冷色，但必須登記在 magic_lights，風格測試才會放行（BLUEPRINT A8）
	light.add_to_group("magic_lights")
	light.light_energy = 1.6
	light.omni_range = 5.5 * s
	light.omni_attenuation = 1.5
	light.light_volumetric_fog_energy = 0.4
	root.add_child(light)
	return root


## 蘑菇叢。glow = true 時菇傘會發微光。
static func mushrooms(mush_seed: int, glow: bool) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = mush_seed * 5003
	var root := Node3D.new()
	var stem := Mats.flat(Color("#efe6d0"))
	var cap: Material = Mats.emissive(Color("#62e6d2"), 1.4) if glow else Mats.flat(Color("#c8403a"))
	var dot := Mats.flat(Color("#fff6e6"))
	for i in 3 + rng.randi() % 3:
		var h := snappedf(rng.randf_range(0.16, 0.42), 0.03125)
		var w := snappedf(rng.randf_range(0.2, 0.44), 0.03125)
		var p := Vector3(rng.randf_range(-0.45, 0.45), 0, rng.randf_range(-0.45, 0.45))
		Build.box(root, Vector3(0.09, h, 0.09), p + Vector3(0, h * 0.5, 0), stem)
		Build.box(root, Vector3(w, 0.12, w), p + Vector3(0, h + 0.05, 0), cap)
		Build.box(root, Vector3(w * 0.6, 0.07, w * 0.6), p + Vector3(0, h + 0.14, 0), cap)
		if not glow:
			Build.box(root, Vector3(0.06, 0.03, 0.06), p + Vector3(w * 0.2, h + 0.12, w * 0.15), dot)
	return root


static func tent(tint: Color) -> Node3D:
	var root := Node3D.new()
	var cloth := Mats.flat(tint, 0.95)
	Build.prism(root, Vector3(2.6, 1.7, 3.0), Vector3(0, 0.85, 0), cloth)
	Build.prism(root, Vector3(1.0, 1.1, 0.06), Vector3(0, 0.55, 1.52), Mats.flat(Color("#2a2420")))
	var pole := Mats.tri("planks", Color("#6b4a2e"))
	Build.box(root, Vector3(0.1, 1.9, 0.1), Vector3(0, 0.95, 1.5), pole)
	Build.box(root, Vector3(0.1, 1.9, 0.1), Vector3(0, 0.95, -1.5), pole)
	Build.box(root, Vector3(2.9, 0.06, 0.2), Vector3(0, 0.03, 1.4), cloth)
	Build.collider(root, Vector3(2.4, 2.0, 2.8), Vector3(0, 1.0, 0))
	return root


## 殘破的石拱門 + 一盞小神龕燈。
static func ruin_arch(snow: bool = false) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#b0ab9c"), 0.95, 1.5)
	var cover: Material = Mats.tri("snow") if snow else Mats.foliage(Color("#d8e8b0"), 0.0)
	Build.box(root, Vector3(0.9, 3.0, 0.9), Vector3(-1.6, 1.5, 0), stone)
	Build.box(root, Vector3(0.9, 2.2, 0.9), Vector3(1.6, 1.1, 0), stone)
	Build.box(root, Vector3(2.8, 0.7, 0.9), Vector3(-0.7, 3.3, 0), stone)
	Build.box(root, Vector3(1.0, 0.6, 0.8), Vector3(2.3, 0.3, 0.9), stone, Vector3(0, 24, 12))
	Build.box(root, Vector3(0.6, 0.4, 0.6), Vector3(1.2, 0.2, 1.3), stone, Vector3(0, 50, 0))
	Build.box(root, Vector3(1.0, 0.16, 1.0), Vector3(-1.6, 3.04, 0), cover)
	Build.box(root, Vector3(1.4, 0.14, 1.0), Vector3(-0.2, 3.7, 0), cover)
	Build.box(root, Vector3(1.0, 0.14, 1.0), Vector3(1.6, 2.24, 0), cover)
	# 神龕
	Build.box(root, Vector3(0.7, 0.8, 0.6), Vector3(0, 0.4, -0.2), stone)
	Build.box(root, Vector3(0.9, 0.12, 0.8), Vector3(0, 0.86, -0.2), stone)
	Build.box(root, Vector3(0.22, 0.28, 0.22), Vector3(0, 1.06, -0.2), Mats.lamp_glow())
	Build.warm_light(root, Vector3(0, 1.3, 0.3), 2.4, 7.0)
	Build.collider(root, Vector3(0.9, 3.0, 0.9), Vector3(-1.6, 1.5, 0))
	Build.collider(root, Vector3(0.9, 3.0, 0.9), Vector3(1.6, 1.5, 0))
	return root


## 一對石門借同一個紫色門環識別。門框有碰撞，中央與嵌在地上的踏石可穿行。
static func waygate() -> Node3D:
	var root := Node3D.new()
	root.name = "Waygate"
	var basalt := Mats.tri("brick", Color("#6d637b"))
	var rim := Mats.tri("flagstone", Color("#afa6b2"))
	var bronze := Mats.metal(Color("#b18750"))
	var rune := Mats.emissive(Color("#a783fa"), 1.45)
	for side: int in [-1, 1]:
		var x := side * 1.27
		Build.box(root, Vector3(0.76, 0.25, 0.88), Vector3(x, 0.125, 0), basalt)
		Build.box(root, Vector3(0.48, 1.83, 0.58), Vector3(x, 1.16, 0), basalt)
		Build.box(root, Vector3(0.54, 0.1, 0.66), Vector3(x, 0.59, 0), bronze)
		Build.box(root, Vector3(0.1, 0.79, 0.04), Vector3(x, 1.25, 0.30), rune)
		Build.box(root, Vector3(0.68, 0.22, 0.76), Vector3(x, 2.10, 0), rim)
		Build.box(root, Vector3(0.53, 0.86, 0.63), Vector3(side * 1.02, 2.43, 0), basalt, Vector3(0, 0, side * 40))
		Build.collider(root, Vector3(0.66, 2.2, 0.76), Vector3(x, 1.1, 0))
	Build.box(root, Vector3(1.70, 0.35, 0.66), Vector3(0, 2.73, 0), rim)
	Build.box(root, Vector3(0.32, 0.32, 0.72), Vector3(0, 2.72, 0), bronze, Vector3(0, 0, 45))

	# 稜角門環保留中空輪廓。每段連接橢圓上的相鄰兩個頂點。
	for i in 12:
		var a := Vector2.from_angle(TAU * i / 12.0) * Vector2(0.98, 1.22)
		var b := Vector2.from_angle(TAU * (i + 1) / 12.0) * Vector2(0.98, 1.22)
		var mid := (a + b) * 0.5
		Build.box(root, Vector3(a.distance_to(b) * 0.92, 0.07, 0.10), Vector3(mid.x, 1.35 + mid.y, 0.20),
			rune, Vector3(0, 0, rad_to_deg((b - a).angle())))
	for i in 3:
		Build.box(root, Vector3(0.90 - i * 0.14, 0.048, 0.16), Vector3(0, 0.024, 0.35 + i * 0.34), rim)
	var fx := preload("res://src/world/waygate_fx.gd").new()
	fx.name = "PortalFX"
	fx.position = Vector3(0, 1.35, 0)
	root.add_child(fx)
	return root


## 六座祭壇共用的連續石座。
static func element_altar_base(width: float) -> Node3D:
	var root := Node3D.new()
	root.name = "ElementAltarBase"
	var stone := Mats.tri("flagstone", Color("#918b9b"))
	Build.box(root, Vector3(width, 0.12, 1.65), Vector3(0, 0.06, 0), stone)
	Build.box(root, Vector3(width - 0.12, 0.10, 1.38), Vector3(0, 0.17, 0), stone)
	Build.collider(root, Vector3(width, 0.20, 1.63), Vector3(0, 0.10, 0))
	return root


static func element_altar(element: int) -> Node3D:
	var root := Node3D.new()
	root.name = "ElementAltar_%d" % element
	var stone := Mats.tri("flagstone", Color("#918b9b"))
	var trim := Mats.metal(Color("#be995e"))
	Build.box(root, Vector3(1.39, 0.10, 1.22), Vector3(0, 0.27, 0), stone)
	Build.box(root, Vector3(1.21, 0.58, 1.06), Vector3(0, 0.61, 0), Mats.tri("brick", Color("#716882")))
	Build.box(root, Vector3(1.37, 0.05, 1.17), Vector3(0, 0.92, 0), trim)
	Build.box(root, Vector3(1.49, 0.10, 1.26), Vector3(0, 0.98, 0), stone)
	Build.collider(root, Vector3(1.37, 1.03, 1.22), Vector3(0, 0.515, 0))
	Build.box(root, Vector3(0.66, 0.59, 0.06), Vector3(0, 0.61, 0.55), trim)
	Build.box(root, Vector3(0.59, 0.53, 0.02), Vector3(0, 0.61, 0.585), Mats.flat(Color("#292338")))
	# 碑面沿用 HUD 元素圖示，近看也能以輪廓辨識。
	var glyph := Sprite3D.new()
	glyph.texture = preload("res://assets/ui/element_icons.png")
	glyph.hframes = Elements.ICON_ORDER.size()
	glyph.frame = Elements.ICON_ORDER.find(element)
	glyph.pixel_size = 1.0 / 32.0
	glyph.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glyph.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	glyph.position = Vector3(0, 0.61, 0.60)
	root.add_child(glyph)
	Build.box(root, Vector3(0.54, 0.09, 0.54), Vector3(0, 1.08, 0), trim, Vector3(0, 45, 0))
	var fx := preload("res://src/world/element_altar_fx.gd").new(element)
	fx.name = "ElementFX"
	fx.position = Vector3(0, 1.13, 0)
	root.add_child(fx)
	return root


static func fallen_log(length: float, snow: bool = false) -> Node3D:
	var root := Node3D.new()
	var bark := Mats.tri("bark")
	Build.box(root, Vector3(length, 0.6, 0.6), Vector3(0, 0.3, 0), bark)
	Build.box(root, Vector3(0.06, 0.44, 0.44), Vector3(length * 0.5, 0.3, 0), Mats.flat(Color("#c9a26b")))
	if snow:
		var frost := Mats.tri("snow")
		Build.box(root, Vector3(length * 0.9, 0.1, 0.62), Vector3(0, 0.65, 0), frost)
		Build.box(root, Vector3(length * 0.42, 0.06, 0.48), Vector3(-length * 0.15, 0.73, 0), frost)
	else:
		Build.box(root, Vector3(length * 0.5, 0.1, 0.5), Vector3(-length * 0.15, 0.62, 0), Mats.foliage(Color("#d8e8b0"), 0.0))
	Build.box(root, Vector3(0.2, 0.2, 0.7), Vector3(length * 0.2, 0.45, 0.3), bark, Vector3(20, 0, 0))
	Build.collider(root, Vector3(length, 1.2, 0.6), Vector3(0, 0.6, 0))
	return root


## 疊石堆（路標）。
static func cairn(cairn_seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = cairn_seed * 4001
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#b4bac8"), 0.95, 1.4)
	var y := 0.0
	var w := 0.7
	for i in 4:
		var h := rng.randf_range(0.2, 0.32)
		Build.box(root, Vector3(w, h, w * rng.randf_range(0.8, 1.0)), Vector3(rng.randf_range(-0.05, 0.05), y + h * 0.5, 0), stone, Vector3(0, rng.randf() * 90.0, 0))
		y += h
		w *= 0.74
	Build.box(root, Vector3(0.5, 0.08, 0.5), Vector3(0, y + 0.03, 0), Mats.tri("snow"))
	return root


## 冰錐叢：半透亮的冰柱，會反光。
static func ice_spikes(spike_seed: int, s: float = 1.0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = spike_seed * 3001
	var root := Node3D.new()
	var ice: StandardMaterial3D = Mats.tri("ice", Color.WHITE, 0.12, 0.6)
	for i in 4 + rng.randi() % 3:
		var h := rng.randf_range(0.6, 2.2) * s
		var w := rng.randf_range(0.2, 0.5) * s
		Build.box(root, Vector3(w, h, w), Vector3(rng.randf_range(-0.7, 0.7) * s, h * 0.42, rng.randf_range(-0.6, 0.6) * s), ice, Vector3(rng.randf_range(-16, 16), rng.randf() * 90.0, rng.randf_range(-16, 16)))
	return root


## 雪堆：幾塊低矮、互相錯位的雪方塊疊成一座雪丘（置中疊高會像白色階梯金字塔）。
static func snow_mound(mound_seed: int, s: float = 1.0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = mound_seed * 2003
	var root := Node3D.new()
	var snow := Mats.tri("snow")
	var w := rng.randf_range(1.4, 2.4) * s
	var d := rng.randf_range(1.0, 1.8) * s
	Build.box(root, Vector3(w, 0.18, d), Vector3(0, 0.07, 0), snow)
	for i in 3 + rng.randi() % 3:
		var bw := snappedf(rng.randf_range(0.35, 0.7) * w, 0.125)
		var bd := snappedf(rng.randf_range(0.35, 0.7) * d, 0.125)
		var bh := snappedf(rng.randf_range(0.12, 0.3) * s, 0.0625)
		var off := Vector3(rng.randf_range(-0.3, 0.3) * w, 0.14 + bh * 0.5 + (0.12 if i > 2 else 0.0), rng.randf_range(-0.3, 0.3) * d)
		Build.box(root, Vector3(bw, bh, bd), off, snow, Vector3(0, rng.randf_range(-20, 20), 0))
	return root


## 掛在牆上的旗幟：原點貼牆，面朝 +Z。
static func banner(color: Color, height: float = 3.0) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(1.5, 0.12, 0.12), Vector3(0, 0, 0.12), Mats.tri("planks", Color("#6b4a2e")))
	Build.box(root, Vector3(1.2, height, 0.05), Vector3(0, -height * 0.5, 0.1), Mats.flat(color, 0.95))
	Build.box(root, Vector3(1.2, 0.16, 0.06), Vector3(0, -height + 0.3, 0.11), Mats.flat(Color("#e8bd4c"), 0.6))
	Build.box(root, Vector3(0.4, 0.4, 0.06), Vector3(0, -height * 0.45, 0.11), Mats.flat(Color("#e8bd4c"), 0.6), Vector3(0, 0, 45))
	return root


## 階梯狀石台（祭壇）。
static func dais(size: float) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("flagstone", Color("#c0bcc8"), 0.9, 1.3)
	var trim := Mats.tri("stone_wall", Color("#9d99a6"), 0.95, 1.4)
	Build.box(root, Vector3(size, 0.25, size), Vector3(0, 0.125, 0), trim)
	Build.box(root, Vector3(size - 1.0, 0.25, size - 1.0), Vector3(0, 0.375, 0), stone)
	Build.box(root, Vector3(1.2, 0.9, 1.2), Vector3(0, 0.95, 0), trim)
	Build.box(root, Vector3(1.5, 0.16, 1.5), Vector3(0, 1.46, 0), stone)
	Build.collider(root, Vector3(size - 0.6, 2.0, size - 0.6), Vector3(0, 1.0, 0))
	return root



## 鐵柵收在門楣下，兩側門柱有碰撞，中央通行到牆／崖壁的換區線。原點貼牆、面朝 +Z。
static func portcullis_gate(width: float, height: float, open_back := false) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#9d99a6"), 0.95, 1.4)
	var iron := Mats.metal(Color("#4a4650"))
	if not open_back:
		Build.box(root, Vector3(width + 0.4, height + 0.2, 0.3), Vector3(0, (height + 0.2) * 0.5, 0.0), Mats.flat(Color("#050507"), 1.0))
	Build.box(root, Vector3(width + 1.6, 0.9, 0.9), Vector3(0, height + 0.45, 0.3), stone)
	Build.box(root, Vector3(1.0, 0.7, 1.0), Vector3(0, height + 0.5, 0.38), Mats.tri("brick", Color("#c0b0b4"), 0.95, 1.3))
	var bars := int(width / 0.45)
	for i in bars:
		var x := -width * 0.5 + (i + 0.5) * (width / bars)
		Build.box(root, Vector3(0.1, 0.82, 0.1), Vector3(x, height - 0.41, 0.35), iron)
	Build.box(root, Vector3(width, 0.12, 0.12), Vector3(0, height - 0.52, 0.38), iron)
	for x in [-width * 0.5 - 0.4, width * 0.5 + 0.4]:
		Build.box(root, Vector3(0.8, height + 0.6, 0.9), Vector3(x, (height + 0.6) * 0.5, 0.3), stone)
		Build.box(root, Vector3(0.9, 0.3, 1.1), Vector3(x, 0.15, 0.4), stone)
		Build.collider(root, Vector3(0.9, height + 0.6, 1.1), Vector3(x, (height + 0.6) * 0.5, 0.4))
	return root


## 一叢蠟燭：放在地上或石台上。暖光，跟路燈一樣由 TimeOfDay 的 lamps 控制亮度。
static func candles(candle_seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = candle_seed * 9001
	var root := Node3D.new()
	var wax := Mats.flat(Color("#efe4c8"))
	var flame := Mats.emissive(Color("#ffc060"), 4.0)
	for i in 3 + rng.randi() % 3:
		var h := snappedf(rng.randf_range(0.12, 0.38), 0.03125)
		var p := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.25, 0.25))
		Build.box(root, Vector3(0.09, h, 0.09), p + Vector3(0, h * 0.5, 0), wax)
		Build.box(root, Vector3(0.05, 0.07, 0.05), p + Vector3(0, h + 0.04, 0), flame)
	Build.box(root, Vector3(0.8, 0.04, 0.6), Vector3(0, 0.02, 0), Mats.flat(Color("#d8ccb0")))
	Build.warm_light(root, Vector3(0, 0.6, 0.2), 1.6, 4.5)
	return root


## 從天花板垂下的鐵鏈：原點在頂端，往下 length 公尺，最下面掛一個鉤子。
static func chain(length: float) -> Node3D:
	var root := Node3D.new()
	var iron := Mats.metal(Color("#3e3b44"))
	var links := int(length / 0.22)
	for i in links:
		var y := -0.11 - i * 0.22
		if i % 2 == 0:
			Build.box(root, Vector3(0.12, 0.2, 0.04), Vector3(0, y, 0), iron)
		else:
			Build.box(root, Vector3(0.04, 0.2, 0.12), Vector3(0, y, 0), iron)
	var bottom := -links * 0.22
	Build.box(root, Vector3(0.06, 0.24, 0.06), Vector3(0.0, bottom - 0.1, 0), iron)
	Build.box(root, Vector3(0.2, 0.06, 0.06), Vector3(0.07, bottom - 0.22, 0), iron)
	return root


## 石棺：棺身 + 錯開一點的棺蓋 + 蓋上的浮雕條。
static func sarcophagus(lid_offset: float) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#a8a4b0"), 0.95, 1.4)
	var lid := Mats.tri("flagstone", Color("#bcb8c4"), 0.9, 1.3)
	Build.box(root, Vector3(1.1, 0.7, 2.2), Vector3(0, 0.35, 0), stone)
	Build.box(root, Vector3(1.24, 0.14, 2.36), Vector3(0.0, 0.07, 0), stone)
	Build.box(root, Vector3(1.2, 0.2, 2.3), Vector3(lid_offset, 0.8, lid_offset * 0.6), lid, Vector3(0, lid_offset * 14.0, 0))
	Build.box(root, Vector3(0.3, 0.08, 1.4), Vector3(lid_offset, 0.94, lid_offset * 0.6), Mats.flat(Color("#e8bd4c"), 0.6), Vector3(0, lid_offset * 14.0, 0))
	Build.collider(root, Vector3(1.2, 1.4, 2.3), Vector3(0, 0.7, 0))
	return root


## 地上的水窪：薄薄一層反光水面。
static func puddle(size: Vector2) -> Node3D:
	var root := Node3D.new()
	var half := size * 0.5
	var second_size := size * Vector2(0.5, 0.4)
	var second_center := half * Vector2(0.6, -0.5)
	Water.add_surface(root, [Rect2(-half, size), Rect2(second_center - second_size * 0.5, second_size)],
		0.022, 0.02, water_mat(Vector2.ZERO, Color("#151a26"), Color("#2c3646")))
	Water.share_reflection(root, [Rect2(-half, size), Rect2(second_center - second_size * 0.5, second_size)], 0.022)
	return root


## 牆上的苔蘚：貼在牆面（面朝 +Z）的幾塊葉子方塊，不隨風晃。
static func wall_moss(moss_seed: int, width: float) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = moss_seed * 7001
	var root := Node3D.new()
	var mats := [Mats.foliage(Color("#b8d090"), 0.0), Mats.foliage(Color("#90b078"), 0.0)]
	var x := -width * 0.5
	while x < width * 0.5:
		var w := snappedf(rng.randf_range(0.375, 0.875), 0.125)
		var h := snappedf(rng.randf_range(0.25, 1.5), 0.125)
		Build.box(root, Vector3(w, h, 0.125), Vector3(x + w * 0.5, h * 0.5, 0.06), mats[rng.randi() % 2])
		x += w
	return root


# ---------------------------------------------------------------------------
# 冒險主線零件：霜林古道、寒崖前庭、熔岩礦坑
# ---------------------------------------------------------------------------

## 木拱掛燈：兩根木柱、橫梁與斜撐，梁下掛一盞暖燈。路從中間穿過（沿 local Z 走）。
static func timber_arch(width: float = 3.4, snow: bool = false, split_beam: bool = false, low: bool = false) -> Node3D:
	var root := Node3D.new()
	var dark := Mats.tri("planks", Color("#6b4a2e"))
	var wood := Mats.tri("planks", Color("#9a7650"))
	for side: float in [-1.0, 1.0]:
		var x := side * width * 0.5
		Build.box(root, Vector3(0.5, 0.3, 0.5), Vector3(x, 0.15, 0), Mats.tri("stone_wall"))
		Build.collider(root, Vector3(0.4, 3.0, 0.4), Vector3(x, 1.5, 0))
		# 森林端保留整道木門，古道端只留箍鐵的里程樁。燈立在遠側，近樁不高過腰。
		if low:
			var iron := Mats.flat(IRON)
			var h := 1.26 if side > 0 else 0.78
			Build.box(root, Vector3(0.30, h, 0.30), Vector3(x, h * 0.5, 0), dark)
			Build.box(root, Vector3(0.34, 0.1, 0.34), Vector3(x, h - 0.18, 0), iron)
			Build.box(root, Vector3(0.40, 0.08, 0.40), Vector3(x, h + 0.04, 0), wood)
			if side > 0:
				Build.box(root, Vector3(0.28, 0.32, 0.28), Vector3(x, h + 0.24, 0), Mats.lamp_glow())
				Build.box(root, Vector3(0.42, 0.08, 0.42), Vector3(x, h + 0.44, 0), iron)
				Build.warm_light(root, Vector3(x, h + 0.24, 0), 3.0, 9.0)
			continue
		Build.box(root, Vector3(0.26, 3.2, 0.26), Vector3(x, 1.6, 0), dark)
		Build.box(root, Vector3(1.0, 0.16, 0.16), Vector3(x - side * 0.4, 2.75, 0), dark, Vector3(0, 0, side * 42.0))
	if low:
		return root
	# 瀑谷兩端留出中央視線，掛燈移到側樑，進森林時不會遮住角色。
	var length := 1.45 if split_beam else width + 1.0
	var offset := (width + 1.0 - length) * 0.5
	for i in (2 if split_beam else 1):
		var x := offset if i == 1 else -offset
		Build.box(root, Vector3(length, 0.26, 0.3), Vector3(x, 3.2, 0), wood)
		Build.box(root, Vector3(length - 0.6, 0.14, 0.5), Vector3(x, 3.4, 0), Mats.tri("roof", SceneDef.ROOF_BROWN))
		if snow:
			Build.box(root, Vector3(length - 0.54, 0.11, 0.55), Vector3(x, 3.525, 0), Mats.tri("snow"))
	var lamp_x := -offset + 0.42 if split_beam else 0.0
	Build.box(root, Vector3(0.04, 0.4, 0.04), Vector3(lamp_x, 2.86, 0), Mats.flat(IRON))
	Build.box(root, Vector3(0.26, 0.3, 0.26), Vector3(lamp_x, 2.52, 0), Mats.lamp_glow())
	Build.box(root, Vector3(0.34, 0.06, 0.34), Vector3(lamp_x, 2.7, 0), Mats.flat(IRON))
	Build.warm_light(root, Vector3(lamp_x, 2.4, 0.3), 3.0, 9.0)
	return root


## 稜角山隘石門（半毀）：遠側門墩完整、近側門墩只剩半截，橫梁斷在半空，不擋住鏡頭看路。
## 路沿 local X 穿過；原點在門洞地面中央。snow = true 時頂面積雪。
static func pass_arch(snow: bool = true, low: bool = false, near_course: float = 1.1) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#a8a6b4"), 0.95, 1.5)
	var block := Mats.tri("brick", Color("#c4bcc4"), 0.95, 1.3)
	var cap: Material = Mats.tri("snow") if snow else Mats.tri("flagstone", Color("#c0bcc8"))
	Build.collider(root, Vector3(2.4, 5.0, 2.0), Vector3(0, 2.5, -3.0))
	Build.collider(root, Vector3(2.4, 2.4, 2.0), Vector3(0, 1.2, 3.0))
	# 通往雪原的兩條路沿用原門墩足跡。靠近鏡頭的殘牆留下缺口，露出身後的石板路。
	if low:
		for z: float in [-3.0, 3.0]:
			var h := 0.82 if z < 0 else 0.46
			Build.box(root, Vector3(2.52, h, 2.1), Vector3(0, h * 0.5, z), stone)
			Build.box(root, Vector3(2.56, 0.12, 2.14), Vector3(0, h + 0.06, z), cap)
			var dx := 0.52 if z < 0 else -0.52
			Build.box(root, Vector3(1.24, 0.48, 1.66), Vector3(dx, h + 0.24, z), block)
			Build.box(root, Vector3(1.30, 0.12, 1.72), Vector3(dx, h + 0.54, z), cap)
		return root
	# 遠側（-Z）門墩：階梯狀往上收
	Build.box(root, Vector3(2.6, 1.0, 2.2), Vector3(0, 0.5, -3.0), stone)
	Build.box(root, Vector3(2.0, 3.4, 1.7), Vector3(0, 2.7, -3.0), block)
	Build.box(root, Vector3(2.4, 0.4, 2.0), Vector3(0, 4.6, -3.0), stone)
	Build.box(root, Vector3(2.5, 0.14, 2.1), Vector3(0, 4.87, -3.0), cap)
	# 斷掉的橫梁：只伸出一半，末端兩塊錯落的碎石
	Build.box(root, Vector3(1.8, 0.8, 2.6), Vector3(0, 4.0, -1.0), block)
	Build.box(root, Vector3(1.9, 0.12, 2.6), Vector3(0, 4.46, -1.0), cap)
	Build.box(root, Vector3(1.4, 0.6, 0.9), Vector3(0, 3.9, 0.6), block, Vector3(0, 0, 8))
	# 近側（+Z）門墩：雪原西口只留一層磚，從雪地回望仍看得見角色。
	Build.box(root, Vector3(2.6, 1.0, 2.2), Vector3(0, 0.5, 3.0), stone)
	Build.box(root, Vector3(2.0, near_course, 1.7), Vector3(0, 1.0 + near_course * 0.5, 3.0), block)
	Build.box(root, Vector3(2.1, 0.12, 1.8), Vector3(0, 1.06 + near_course, 3.0), cap)
	Build.box(root, Vector3(1.2, 0.7, 0.9), Vector3(-1.9, 0.35, 4.2), block, Vector3(0, 30, 14))
	Build.box(root, Vector3(0.8, 0.5, 0.7), Vector3(1.6, 0.25, 4.6), block, Vector3(0, 60, 0))
	return root


## 岩壁：一排高低錯落的岩塊，正面朝 +Z、沿 local X。用來封住地平線或當洞窟的壁。
static func rock_cliff(length: float, height: float, cliff_seed: int, tint: Color = Color("#8e96aa"), snow: bool = false) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = cliff_seed * 9173 + 5
	var root := Node3D.new()
	var mats := [Mats.tri("stone_wall", tint, 0.95, 1.5), Mats.tri("stone_wall", tint.darkened(0.18), 0.95, 1.5)]
	var top: Material = Mats.tri("snow") if snow else null
	var x := -length * 0.5
	var i := 0
	while x < length * 0.5:
		var w := minf(snappedf(rng.randf_range(2.0, 4.0), 0.5), length * 0.5 - x)
		var h := snappedf(height * rng.randf_range(0.7, 1.0), 0.25)
		var out := snappedf(rng.randf_range(0.0, 0.75), 0.25)
		Build.box(root, Vector3(w, h, 3.0), Vector3(x + w * 0.5, h * 0.5, -1.5 + out), mats[i % 2])
		# 岩腳多一階，打斷筆直的牆腳
		var step_h := snappedf(rng.randf_range(0.5, 1.5), 0.25)
		Build.box(root, Vector3(w * 0.7, step_h, 1.0), Vector3(x + w * 0.45, step_h * 0.5, out + 0.4), mats[(i + 1) % 2])
		if snow:
			Build.box(root, Vector3(w + 0.1, 0.16, 3.1), Vector3(x + w * 0.5, h + 0.06, -1.5 + out), top)
			Build.box(root, Vector3(w * 0.7, 0.1, 1.0), Vector3(x + w * 0.45, step_h + 0.04, out + 0.4), top)
		x += w
		i += 1
	Build.collider(root, Vector3(length, 6.0, 3.6), Vector3(0, 3.0, -1.0))
	return root


## 只投影子、不顯示的頂板：蓋在洞窟上方，讓陽光照不進來。原點在頂板中心。
static func shadow_roof(size: Vector2) -> Node3D:
	var root := Node3D.new()
	var slab := Build.box(root, Vector3(size.x, 0.5, size.y), Vector3.ZERO, Mats.flat(Color.BLACK))
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return root


## 浮在水面的方塊薄冰。
static func ice_floes(floe_seed: int, area: Vector2) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = floe_seed * 2713 + 3
	var root := Node3D.new()
	var ice: StandardMaterial3D = Mats.tri("ice", Color.WHITE, 0.1, 0.5)
	for i in int(area.x * area.y * 0.35):
		var s := snappedf(rng.randf_range(0.5, 1.25), 0.125)
		Build.box(root, Vector3(s, 0.08, s * rng.randf_range(0.6, 1.0)),
			Vector3(rng.randf_range(-0.5, 0.5) * area.x, 0.0, rng.randf_range(-0.5, 0.5) * area.y), ice, Vector3(0, rng.randf_range(0, 90), 0))
	return root


## 岩壁上的裂隙：一道深色的縫，兩側長著水晶。原點貼壁、面朝 +Z。光由 crystals() 提供。
static func fissure(height: float = 3.6) -> Node3D:
	var root := Node3D.new()
	var dark := Mats.flat(Color("#07060c"), 1.0)
	var rock := Mats.tri("stone_wall", Color("#6e7088"), 0.95, 1.5)
	Build.box(root, Vector3(1.0, height, 0.3), Vector3(0, height * 0.5, 0.05), dark)
	Build.box(root, Vector3(0.6, height * 0.5, 0.3), Vector3(0.3, height * 1.0, 0.05), dark, Vector3(0, 0, -18))
	Build.box(root, Vector3(0.7, height * 0.9, 0.5), Vector3(-0.85, height * 0.45, 0.2), rock, Vector3(0, 0, -6))
	Build.box(root, Vector3(0.7, height * 0.7, 0.5), Vector3(0.9, height * 0.35, 0.2), rock, Vector3(0, 0, 8))
	return root


## 方塊礦軌：兩條鐵軌加枕木，沿 local X。
static func mine_rail(length: float) -> Node3D:
	var root := Node3D.new()
	var iron := Mats.metal(Color("#6a6670"))
	var tie := Mats.tri("planks", Color("#5e4129"))
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(length, 0.1, 0.08), Vector3(0, 0.13, side * 0.38), iron)
	var n := int(length / 0.6)
	for i in n:
		Build.box(root, Vector3(0.2, 0.08, 1.1), Vector3(-length * 0.5 + (i + 0.5) * (length / n), 0.04, 0), tie)
	return root


## 方塊礦車：鐵皮車斗、四個方輪，載著礦石（glow = true 時礦石發暖光）。停在礦軌上，車身沿 local X。
static func mine_cart(cart_seed: int, glow: bool = false) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = cart_seed * 3301 + 1
	var root := Node3D.new()
	var iron := Mats.metal(Color("#58545e"))
	var band := Mats.metal(Color("#8a6a48"))
	Build.box(root, Vector3(1.3, 0.1, 0.8), Vector3(0, 0.42, 0), iron)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(1.3, 0.55, 0.08), Vector3(0, 0.72, side * 0.4), iron)
		Build.box(root, Vector3(0.08, 0.55, 0.8), Vector3(side * 0.65, 0.72, 0), iron)
		for end: float in [-1.0, 1.0]:
			Build.box(root, Vector3(0.34, 0.34, 0.1), Vector3(end * 0.4, 0.3, side * 0.38), band)
	Build.box(root, Vector3(1.4, 0.08, 0.9), Vector3(0, 0.98, 0), band)
	var ore: Material = Mats.emissive(Color("#ff8a2e"), 1.6) if glow else Mats.tri("stone_wall", Color("#7a7488"))
	for i in 5:
		var s := snappedf(rng.randf_range(0.25, 0.45), 0.0625)
		Build.box(root, Vector3(s, s, s), Vector3(rng.randf_range(-0.4, 0.4), 1.0 + s * 0.3, rng.randf_range(-0.2, 0.2)), ore if i % 2 == 0 else Mats.tri("stone_wall", Color("#5a5666")), Vector3(rng.randf_range(0, 40), rng.randf_range(0, 90), 0))
	Build.collider(root, Vector3(1.4, 1.4, 0.9), Vector3(0, 0.7, 0))
	return root


## 礦坑木支架：兩根柱子、橫梁與斜撐；lantern = true 時梁下掛一盞油燈。沿 local X 展開。
static func timber_support(width: float = 3.0, height: float = 3.2, lantern: bool = false) -> Node3D:
	var root := Node3D.new()
	var dark := Mats.tri("planks", Color("#5e4129"))
	var wood := Mats.tri("planks", Color("#8f6c48"))
	for side: float in [-1.0, 1.0]:
		var x := side * width * 0.5
		Build.box(root, Vector3(0.28, height, 0.28), Vector3(x, height * 0.5, 0), dark)
		Build.box(root, Vector3(0.9, 0.16, 0.16), Vector3(x - side * 0.36, height - 0.42, 0), dark, Vector3(0, 0, side * 45.0))
		Build.collider(root, Vector3(0.4, 3.0, 0.4), Vector3(x, 1.5, 0))
	Build.box(root, Vector3(width + 0.8, 0.3, 0.34), Vector3(0, height + 0.1, 0), wood)
	if lantern:
		Build.box(root, Vector3(0.04, 0.36, 0.04), Vector3(0.5, height - 0.22, 0.1), Mats.flat(IRON))
		Build.box(root, Vector3(0.24, 0.28, 0.24), Vector3(0.5, height - 0.54, 0.1), Mats.lamp_glow())
		Build.box(root, Vector3(0.3, 0.05, 0.3), Vector3(0.5, height - 0.38, 0.1), Mats.flat(IRON))
		Build.warm_light(root, Vector3(0.5, height - 0.7, 0.4), 3.0, 9.0)
	return root


## 黑曜紅符文門：階梯黑曜石基座、稜角多重門拱與發紅光的符文段落（對照 ref3 概念圖，純方塊＋三角柱 A3）。
## 原點貼牆或崖邊、面朝 +Z。
static func rune_gate(width: float = 3.8, height: float = 4.6) -> Node3D:
	var root := Node3D.new()
	var obsidian := Mats.tri("brick", Color("#342e42"), 0.35, 1.2)
	var basalt := Mats.tri("stone_wall", Color("#464056"), 0.75, 1.3)
	var slab := Mats.tri("flagstone", Color("#221e2c"), 0.3, 1.0)
	var rune := Mats.emissive(Color("#ff4626"), 3.1)
	var rune_gold := Mats.emissive(Color("#ff9838"), 2.4)
	# 三階黑曜石台座
	for step in 3:
		var sw := width + 2.6 - step * 0.45
		var sd := 2.2 - step * 0.42
		Build.box(root, Vector3(sw, 0.18, sd), Vector3(0, 0.09 + step * 0.18, sd * 0.5), basalt if step == 0 else obsidian)
		Build.box(root, Vector3(sw * 0.65, 0.05, 0.06), Vector3(0, 0.16 + step * 0.18, sd + 0.02), rune_gold)
	var base_y := 0.54
	# 封死的深淵門芯
	Build.box(root, Vector3(width, height, 0.34), Vector3(0, base_y + height * 0.5, 0.22), slab)
	for side: float in [-1.0, 1.0]:
		var x := side * (width * 0.5 + 0.55)
		Build.box(root, Vector3(1.36, 0.5, 1.36), Vector3(x, base_y + 0.25, 0.55), basalt)
		Build.box(root, Vector3(1.06, height + 0.3, 1.06), Vector3(x, base_y + (height + 0.3) * 0.5, 0.5), obsidian)
		Build.box(root, Vector3(0.96, 1.3, 0.96), Vector3(side * (width * 0.5 + 0.12), base_y + height + 0.6, 0.5), obsidian, Vector3(0, 0, side * 38.0))
		# 柱面分段紅符文（模擬概念圖兩側的發光符文列）
		for r_idx in 5:
			var ry := base_y + 0.75 + r_idx * (height * 0.16)
			Build.box(root, Vector3(0.24, 0.22, 0.06), Vector3(x, ry, 1.05), rune if r_idx % 2 == 0 else rune_gold)
			Build.box(root, Vector3(0.12, 0.08, 0.07), Vector3(x + side * 0.1, ry + 0.08, 1.06), obsidian)
	Build.box(root, Vector3(width + 0.8, 0.95, 1.08), Vector3(0, base_y + height + 1.15, 0.5), obsidian)
	# 拱頂三枚發光符文印記與門芯裂紋
	for top_i in [-1, 0, 1]:
		Build.box(root, Vector3(0.28, 0.28, 0.07), Vector3(top_i * 0.85, base_y + height + 1.15, 1.06), rune, Vector3(0, 0, 45))
	Build.box(root, Vector3(0.76, 0.76, 0.08), Vector3(0, base_y + height * 0.62, 0.41), rune, Vector3(0, 0, 45))
	Build.box(root, Vector3(0.44, 0.44, 0.1), Vector3(0, base_y + height * 0.62, 0.42), slab, Vector3(0, 0, 45))
	Build.box(root, Vector3(width * 0.62, 0.08, 0.05), Vector3(0, base_y + height * 0.25, 0.41), rune_gold)
	var light := OmniLight3D.new()
	light.position = Vector3(0, base_y + height * 0.58, 1.8)
	light.light_color = Color("#ff5a34")
	light.light_energy = 2.6
	light.omni_range = 9.5
	light.omni_attenuation = 1.35
	light.light_volumetric_fog_energy = 0.4
	root.add_child(light)
	Build.collider(root, Vector3(width + 2.6, 5.5, 2.2), Vector3(0, 2.75, 0.9))
	return root


## 覆苔藤蔓雙石柱列（LONG GONE／ref1 風格）：兩根石柱配殘缺橫梁與垂落方塊藤蔓。沿 local X 展開。
static func vine_colonnade(col_seed: int, span: float = 4.2, height: float = 4.4, snow: bool = false) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = col_seed * 6133 + 17
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#9fa29c"), 0.95, 1.4)
	var brick := Mats.tri("brick", Color("#b2aea8"), 0.95, 1.3)
	var moss := Mats.foliage(Color("#c2d6e0"), 0.012, "leaves_winter") if snow else Mats.foliage(Color("#9ec478"), 0.012)
	var vine_dark := Mats.foliage(Color("#91a4b4"), 0.018, "leaves_winter") if snow else Mats.foliage(Color("#6f9e58"), 0.018)
	var cover: Material = Mats.tri("snow") if snow else moss
	for side: float in [-1.0, 1.0]:
		var x := side * span * 0.5
		var ph := height if side < 0 else height * rng.randf_range(0.76, 0.94)
		Build.box(root, Vector3(1.36, 0.36, 1.36), Vector3(x, 0.18, 0), stone)
		Build.box(root, Vector3(0.92, ph - 0.7, 0.92), Vector3(x, 0.36 + (ph - 0.7) * 0.5, 0), brick)
		Build.box(root, Vector3(1.28, 0.34, 1.28), Vector3(x, ph - 0.17, 0), stone)
		Build.box(root, Vector3(1.34, 0.14, 1.34), Vector3(x, ph + 0.06, 0), cover)
		Build.collider(root, Vector3(1.3, 3.6, 1.3), Vector3(x, 1.8, 0))
	# 殘斷橫梁與垂掛藤蔓條
	var lintel_w := span * 0.72
	var lintel_x := -span * 0.5 + lintel_w * 0.5 - 0.3
	Build.box(root, Vector3(lintel_w, 0.58, 0.96), Vector3(lintel_x, height + 0.28, 0), stone)
	Build.box(root, Vector3(lintel_w + 0.1, 0.16, 1.02), Vector3(lintel_x, height + 0.64, 0), cover)
	for i in 7:
		var vx := -span * 0.5 - 0.2 + i * (lintel_w / 6.5)
		var vh := snappedf(rng.randf_range(0.75, 2.25), 0.125)
		var vz := rng.randf_range(-0.46, 0.46)
		Build.box(root, Vector3(0.125, vh, 0.125), Vector3(vx, height - vh * 0.5 + 0.1, vz), moss if i % 2 == 0 else vine_dark)
	return root


## 裝飾性覆雪／石砌階梯台座（不改變 y = 0 可行走平面，擺在路側或崖壁前做出高低差視覺層次，S10）。
static func decorative_stairs(width: float, steps: int = 6, snow: bool = false) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("flagstone", Color("#aba8b6"), 0.9, 1.3)
	var wall := Mats.tri("stone_wall", Color("#8a8898"), 0.95, 1.4)
	var snow_mat: Material = Mats.tri("snow") if snow else null
	var rise := 0.28
	var run := 0.48
	for i in steps:
		var depth := (steps - i) * run
		var y := rise * (i + 0.5)
		var z := -i * run - depth * 0.5
		Build.box(root, Vector3(width, rise, depth), Vector3(0, y, z), stone)
		if snow and i % 2 == 1:
			Build.box(root, Vector3(width * 0.86, 0.08, run * 0.85), Vector3(0, rise * (i + 1) + 0.03, -i * run - run * 0.5), snow_mat)
	for side: float in [-1.0, 1.0]:
		var sx := side * (width * 0.5 + 0.24)
		var total_h := rise * steps + 0.36
		var total_d := steps * run
		Build.box(root, Vector3(0.48, total_h, total_d), Vector3(sx, total_h * 0.5, -total_d * 0.5), wall)
		if snow:
			Build.box(root, Vector3(0.54, 0.12, total_d + 0.08), Vector3(sx, total_h + 0.05, -total_d * 0.5), snow_mat)
	Build.collider(root, Vector3(width + 0.96, 3.0, steps * run), Vector3(0, 1.5, -steps * run * 0.5))
	return root


## 地底神殿正門石雕壁面（對照 ref2 右側磚石浮雕門廊）：包在鐵柵門外圍，面朝 +Z。
static func temple_facade(width: float = 11.0, height: float = 6.8) -> Node3D:
	var root := Node3D.new()
	var brick := Mats.tri("brick", Color("#9e8c88"), 0.92, 1.3)
	var stone := Mats.tri("stone_wall", Color("#847a82"), 0.95, 1.4)
	var trim := Mats.tri("flagstone", Color("#b8aca8"), 0.88, 1.2)
	var gate_clear := 4.4
	var wing := (width - gate_clear) * 0.5
	for side: float in [-1.0, 1.0]:
		var wx := side * (gate_clear * 0.5 + wing * 0.5)
		Build.box(root, Vector3(wing, height, 0.9), Vector3(wx, height * 0.5, 0.45), brick)
		# 雙壁柱與壁龕凹槽
		for p_off: float in [-wing * 0.34, wing * 0.34]:
			Build.box(root, Vector3(0.75, height + 0.3, 1.25), Vector3(wx + p_off, (height + 0.3) * 0.5, 0.62), stone)
			Build.box(root, Vector3(0.95, 0.45, 1.4), Vector3(wx + p_off, 0.225, 0.7), trim)
			Build.box(root, Vector3(0.95, 0.36, 1.4), Vector3(wx + p_off, height * 0.68, 0.7), trim)
	# 門洞上方的厚重橫楣與浮雕冠頂
	Build.box(root, Vector3(width + 0.8, 1.2, 1.3), Vector3(0, height - 0.4, 0.65), stone)
	Build.box(root, Vector3(width + 1.2, 0.36, 1.5), Vector3(0, height + 0.36, 0.75), trim)
	Build.box(root, Vector3(gate_clear + 1.6, 0.7, 1.45), Vector3(0, height + 0.88, 0.72), brick)
	for i in 7:
		var dentil_x := -width * 0.42 + i * (width * 0.84 / 6.0)
		Build.box(root, Vector3(0.45, 0.28, 0.3), Vector3(dentil_x, height - 0.85, 1.35), trim)
	return root


## 發光礦石碎堆：散在礦軌與岩壁旁，強化礦坑敘事與暖橘點綴。
static func ore_pile(ore_seed: int, glow: bool = true) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = ore_seed * 4903 + 11
	var root := Node3D.new()
	var rock := Mats.tri("stone_wall", Color("#666072"), 0.95, 1.4)
	var ember := Mats.emissive(Color("#ff7e28"), 2.2) if glow else Mats.tri("brick", Color("#8a6858"))
	for i in 6:
		var s := snappedf(rng.randf_range(0.25, 0.625), 0.0625)
		var p := Vector3(rng.randf_range(-0.65, 0.65), s * 0.4, rng.randf_range(-0.55, 0.55))
		Build.box(root, Vector3(s, s * 0.8, s), p, ember if (i % 2 == 1 and glow) else rock,
			Vector3(rng.randf_range(-18, 18), rng.randf() * 90.0, rng.randf_range(-18, 18)))
	return root


## 谷底的像素熔岩面：發光的熔岩加深色岩殼與幾道更亮的裂縫。原點在面中心，沿 local X 為長邊。
static func lava_floor(size: Vector2, lava_seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = lava_seed * 4447 + 9
	var root := Node3D.new()
	Build.box(root, Vector3(size.x, 0.3, size.y), Vector3(0, -0.15, 0), Mats.emissive(Color("#f25c1e"), 1.65))
	var crust := Mats.tri("stone_wall", Color("#32262c"), 0.9, 1.4)
	var hot := Mats.emissive(Color("#ffb838"), 2.8)
	for i in int(size.x * size.y * 0.28):
		var s := snappedf(rng.randf_range(0.5, 1.75), 0.125)
		var p := Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0.03, rng.randf_range(-0.5, 0.5) * size.y)
		Build.box(root, Vector3(s, 0.1, s * rng.randf_range(0.5, 1.0)), p, crust, Vector3(0, rng.randf_range(0, 90), 0))
	for i in int(size.x * 0.65):
		var p := Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0.02, rng.randf_range(-0.4, 0.4) * size.y)
		Build.box(root, Vector3(rng.randf_range(0.7, 1.8), 0.06, 0.125), p, hot, Vector3(0, rng.randf_range(-30, 30), 0))
	return root


## 熔岩由下往上打的暖紅光：不投影子、會微微閃動。
static func lava_light(light_range: float = 13.0, energy: float = 5.0) -> Node3D:
	var root := Node3D.new()
	var light := OmniLight3D.new()
	light.light_color = Color("#ff6a24")
	light.omni_range = light_range
	light.omni_attenuation = 1.1
	light.light_volumetric_fog_energy = 0.5
	light.set_script(load("res://src/world/flicker_light.gd"))
	light.set("base_energy", energy)
	light.set("flicker", 0.1)
	root.add_child(light)
	return root


## 兩端共用銅包角、菱形燈與一座可升起的柵門。活動件獨立於靜態拱門。
static func shortcut(def: SceneDef, machine: ShortcutMachine) -> Node3D:
	var root := Node3D.new()
	var lift := def.shortcut_id in WorldRoutes.HOISTS
	var lower_end := not (def.id in WorldRoutes.UPPER_ENDS)
	var brass := Mats.metal(Color("#ffd182"))
	var wrought := Mats.metal(Color("#654457"))
	var trim := Mats.tri("roof", Color("#ac9a80") if lift else Color("#91b5b5"))
	var stone := Mats.tri("stone_wall", Color("#978389") if lift else Color("#798a95"))
	var snow := def.season == "winter" or def.id == "frost_belfry"
	var tall := 3.12 if lift else 3.55
	for sign_x: float in [-1, 1]:
		var x := sign_x * 1.54
		Build.box(root, Vector3(0.62, tall, 0.72), Vector3(x, tall * 0.5, -0.14), stone)
		Build.collider(root, Vector3(0.7, 3, 0.88), Vector3(x, 1.5, -0.14))
		for y: float in [0.22, tall - 0.34]:
			Build.box(root, Vector3(0.8, 0.44, 0.84), Vector3(x, y, -0.14), trim)
			Build.box(root, Vector3(0.84, 0.08, 0.87), Vector3(x, y + 0.12, -0.14), brass)
		Build.box(root, Vector3(0.35, tall - 0.94, 0.12), Vector3(x, tall * 0.49, 0.24), wrought)
		var lamp := Vector3(x, 1.64, 0.48)
		Build.box(root, Vector3(0.32, 0.48, 0.32), lamp, Mats.emissive(Color("#ffb445"), 2.5))
		for dy: float in [-0.28, 0.28]:
			Build.box(root, Vector3(0.44, 0.12, 0.45), lamp + Vector3.UP * dy, brass)
		for dx: float in [-0.145, 0.145]:
			Build.box(root, Vector3(0.045, 0.48, 0.045), lamp + Vector3(dx, 0, 0.15), wrought)
		Build.warm_light(root, lamp + Vector3(0, 0, 0.22), 2.3, 4.8)
	Build.box(root, Vector3(3.96, 0.44, 1.02), Vector3(0, tall, -0.22), trim)
	Build.box(root, Vector3(4.12, 0.15, 1.14), Vector3(0, tall + 0.27, -0.22), stone)
	if snow:
		Build.box(root, Vector3(4.16, 0.12, 1.17), Vector3(0, tall + 0.39, -0.22), Mats.tri("snow"))
	for i in range(-3, 4):
		Build.box(machine.bars, Vector3(0.105, 2.7, 0.12), Vector3(0.34 * i, 1.35, 0.09), wrought)
	for y: float in [0.4, 1.78, 2.57]:
		Build.box(machine.bars, Vector3(2.56, 0.12, 0.15), Vector3(0, y, 0.1), brass)
	Build.box(machine.bars, Vector3(0.57, 0.57, 0.18), Vector3(0, 1.1, 0.18), brass, Vector3(0, 0, 45))
	Build.box(machine.bars, Vector3(0.15, 0.28, 0.1), Vector3(0, 1.1, 0.28), wrought)
	machine.lock_body = Build.collider(root, Vector3(2.55, 2.7, 0.36), Vector3(0, 1.35, 0.18))
	machine.wheel = gear(0.51, 0.18, Color("#e8ad63"), 0.0)
	machine.wheel.rotation_degrees.x = 90
	machine.wheel.position = Vector3(0, tall, 0.35) if lift else Vector3(1.56, 0.89, 0.52)
	var hub := machine.wheel.position
	Build.box(root, Vector3(0.27, 0.27, 0.56), hub - Vector3(0, 0, 0.22), wrought)
	machine.add_child(machine.wheel)
	Build.box(machine.signal_lamp, Vector3(0.31, 0.31, 0.19), hub + Vector3(0, 0, 0.24), Mats.emissive(Color("#fff1a5"), 2.2), Vector3(0, 0, 45))
	if lift:
		_hoist(root, machine, lower_end, brass, wrought)
	else:
		_wet_stairs(root, machine, lower_end, def.id, trim, stone)
	machine.setup(def)
	root.add_child(machine)
	return root


static func _hoist(root: Node3D, machine: ShortcutMachine, underground: bool, brass: Material, iron: Material) -> void:
	var timber := Mats.tri("planks", Color("#b57e59"))
	var recess := Mats.tri("brick", Color("#403953"))
	# 井道向下延伸，吊籠與載重鏈在玩家登上後同步升降。
	Build.box(root, Vector3(3.84, 8.8, 0.24), Vector3(0, -1.26, -1.95), recess)
	Build.box(root, Vector3(3.9, 0.26, 1.92), Vector3(0, -5.6, -1), iron)
	for s: float in [-1, 1]:
		Build.box(root, Vector3(0.4, 8.4, 1.8), Vector3(s * 1.72, -1.12, -1.03), recess)
		Build.box(root, Vector3(0.14, 8.4, 0.14), Vector3(s * 1.45, -1.1, -0.8), brass)
		Build.box(machine.cage, Vector3(0.15, 2.42, 0.13), Vector3(s * 1.02, 1.24, -0.4), brass)
		for y: float in [0.18, 0.84, 2.32]:
			Build.box(machine.cage, Vector3(0.13, 0.12, 1.5), Vector3(s * 1.02, y, -0.95), iron)
		# 黃銅長鏈上穿天花板。鐘樓一端繞過短絞盤。
		var length := 26 if underground else 10
		for i in range(-1, length + 1):
			var width := 0.08 if i % 2 else 0.18
			var link := Vector3(s * 0.79, 2.54 + i * 0.29, -0.77)
			Build.box(machine.chains, Vector3(width, 0.3, 0.25 - width), link, brass)
		Build.box(root, Vector3(0.52, 0.5, 0.54), Vector3(s * 0.79, 2.58 + length * 0.29, -0.77), iron)
		if not underground:
			Build.box(root, Vector3(0.24, 0.24, 1.26), Vector3(s * 0.79, 5.48, -1.42), brass)
	if not underground:
		Build.box(root, Vector3(2.28, 0.14, 0.22), Vector3(0, 5.48, -0.77), brass)
	for i in 6:
		Build.box(machine.cage, Vector3(2.24, 0.18, 0.255), Vector3(0, -0.034, -0.26 - i * 0.264), timber)
	Build.box(machine.cage, Vector3(2.32, 0.14, 0.15), Vector3(0, 0, -0.115), brass)
	Build.box(machine.cage, Vector3(2.26, 0.16, 1.5), Vector3(0, 2.4, -0.96), timber)
	for i in range(-3, 4):
		Build.box(machine.cage, Vector3(0.08, 2.45, 0.08), Vector3(i * 0.34, 1.18, -1.66), brass)
	for y: float in [0.73, 2.29]:
		Build.box(machine.cage, Vector3(2.2, 0.11, 0.16), Vector3(0, y, -1.64), brass)
	Build.warm_light(root, Vector3(0, 1.74, -0.72), 1.45, 3.2)
	if underground:
		for i in 3:
			Build.box(root, Vector3(4.0 - i * 0.45, 0.28, 1.25), Vector3(0, 3.35 + i * 0.28, -1.51), recess)


static func _wet_stairs(root: Node3D, machine: ShortcutMachine, lower_end: bool, scene_id: String, trim: Material, stone: Material) -> void:
	var wet := Mats.tri("flagstone", Color("#accbd2"), 0.26, 1.3)
	var recess := Mats.tri("brick", Color("#373a50"))
	Build.box(root, Vector3(2.98, 5.45, 0.3), Vector3(0, 0.98, -2.75), recess)
	# 寒崖石拱左側是晶窟步道，改從右槽排水。瀑谷、古墓與根窟仍從左槽落水。
	var river_pier := scene_id == "falls"
	var side := 1.0 if scene_id == "cavern_entry" else -1.0
	machine.stream_offset = side * 3.0
	var height := 6.42 if river_pier else 3.54
	var sheet := Build.box(machine.stream, Vector3(2.58, height, 0.18), Vector3(0, height / 2, 0.43), Mats.waterfall())
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.set_instance_shader_parameter("curtain_height", height)
	Build.box(root, Vector3(6.0, 0.25, 2.6), Vector3(side * 1.46, height + 0.06, -0.76), trim)
	Build.box(root, Vector3(0.42, height, 0.72), Vector3(side * 4.42, height / 2, -0.06), stone)
	for x: float in [side * 4.42, side * 1.52, side * -1.4]:
		Build.box(root, Vector3(0.51, 0.41, 2.74), Vector3(x, height + 0.1, -0.76), stone)
		Build.box(root, Vector3(0.57, 0.11, 2.8), Vector3(x, height + 0.14, -0.76), Mats.metal(Color("#d99c54")))
	for i in 3:
		Build.box(root, Vector3(1.22 + 0.24 * i, 0.24, 0.78), Vector3(side * 1.52, height - 0.6 + 0.2 * i, -0.07), stone)
	if river_pier:
		# 位於河道上方的半截石棧與橋墩。範圍對應 falls 的第三塊 bridges。
		Build.box(root, Vector3(4.08, 0.9, 3.0), Vector3(0.5, -0.52, 1.5), stone)
		Build.box(root, Vector3(3.18, 2.76, 2.1), Vector3(0, 5.0, -0.95), stone)
		for i in 6:
			Build.box(root, Vector3(4.02, 0.12, 0.49), Vector3(0.5, -0.028, i * 0.5 + 0.25), wet)
		for p in [Vector3(-1.36, 0.19, 1.56), Vector3(-1.36, 0.19, 2.82), Vector3(-0.24, 0.19, 2.82)]:
			Build.box(root, Vector3(0.35, 0.52, 0.35), p, trim)
			Build.collider(root, Vector3(0.35, 1.0, 0.35), p)
		root.add_child(AmbientLife.splash(Vector3(-2.96, -0.25, 0.51), 2.25))
	else:
		Build.box(root, Vector3(3.02, 0.19, 1.06), Vector3(machine.stream_offset, 0.08, 0.2), wet)
		root.add_child(AmbientLife.drips(Vector3(machine.stream_offset, 2.95, 0.48), Vector3(2.15, 0.1, 0.2)))
	for i in 8:
		var y := (i + 0.5) * (0.21 if lower_end else -0.21)
		Build.box(root, Vector3(2.64, 0.23, 0.32), Vector3(0, y - 0.11, -0.16 - i * 0.32), wet)
		Build.box(root, Vector3(2.64, 0.045, 0.055), Vector3(0, y - 0.025, -0.02 - i * 0.32), trim)
	for s: float in [-1, 1]:
		Build.box(root, Vector3(0.38, 5.45, 2.6), Vector3(s * 1.4, 1, -1.52), stone)
	Build.warm_light(root, Vector3(0, 1.6, -1.36), 2.25, 3.8)


## 道旁的山泉槽，用一對銅扣標出每節的流向。
static func aqueduct(length: int, icy: bool) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#899da7"))
	var brass := Mats.metal(Color("#eabe75"))
	var lip := Mats.tri("snow", Color("#d5e2f4")) if icy else Mats.tri("roof", Color("#8bb6b6"))
	Build.box(root, Vector3(length, 0.24, 0.84), Vector3(0, 0.57, 0), stone)
	Build.box(root, Vector3(length, 0.09, 0.64), Vector3(0, 0.74, 0), Mats.tri("snow", Color("#489ea7"), 0.19))
	for z: float in [-0.42, 0.42]:
		Build.box(root, Vector3(length, 0.32, 0.18), Vector3(0, 0.78, z), stone)
		Build.box(root, Vector3(length, 0.08, 0.2), Vector3(0, 0.96, z), lip)
	for i in 3:
		var x := (i - 1) * (length * 0.5 - 0.3)
		Build.box(root, Vector3(0.53, 0.52, 0.82), Vector3(x, 0.26, 0), stone)
		for offset: float in [-0.1, 0.1]:
			Build.box(root, Vector3(0.09, 0.58, 1.09), Vector3(x + offset, 0.75, 0), brass)
	Build.collider(root, Vector3(length, 1.0, 1.0), Vector3(0, 0.5, 0))
	return root


## 村井和井底共用紅布銅扣，金色折線朝下。布條綁在井架旁，避免遮住水面。
static func _well_mark(root: Node3D, pos: Vector3) -> void:
	var cloth := Mats.flat(Color("#a02239"))
	var brass := Mats.metal(Color("#ffb65a"))
	Build.box(root, Vector3(0.58, 0.84, 0.06), pos, cloth)
	Build.box(root, Vector3(0.74, 0.08, 0.1), pos + Vector3.UP * 0.42, brass)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.33, 0.09, 0.05), pos + Vector3(side * 0.113, 0.02, 0.05),
				brass, Vector3(0, 0, side * 45))
	Build.box(root, Vector3.ONE * 0.13, pos + Vector3(0, 0.15, 0.06), brass, Vector3(0, 0, 45))


static func sewer_hatch() -> Node3D:
	var root := Node3D.new()
	var iron := Mats.metal(Color("#383643"))
	var brass := Mats.metal(Color("#cc925a"))
	var lip := Mats.tri("flagstone", Color("#c1af9e"))
	Build.box(root, Vector3(2.25, 0.1, 1.25), Vector3(0, 0, 1.3), lip)
	Build.box(root, Vector3(1.66, 0.05, 1.02), Vector3(0, 0.055, 1.3), Mats.flat(Color("#110f20")))
	for i in range(-3, 4):
		Build.box(root, Vector3(0.08, 0.085, 1.0), Vector3(i * 0.22, 0.09, 1.3), iron)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(1.78, 0.1, 0.105), Vector3(0, 0.1, 1.3 + side * 0.5), brass)
		Build.box(root, Vector3(0.105, 0.1, 1.0), Vector3(0.83 * side, 0.1, 1.3), brass)
	Build.box(root, Vector3(0.09, 1.42, 0.09), Vector3(-1.06, 0.71, 0.84), iron)
	_well_mark(root, Vector3(-1.06, 1.11, 0.88))
	Build.box(root, Vector3(0.18, 0.21, 0.18), Vector3(-1.06, 1.68, 0.84), Mats.lamp_glow())
	Build.box(root, Vector3(0.27, 0.08, 0.27), Vector3(-1.06, 1.81, 0.84), iron)
	Build.warm_light(root, Vector3(-1.06, 1.57, 1.09), 1.8, 4.4)
	return root


## 上方井道。兩道銅圈固定梯子，入口前方留出站位。
static func well_ladder() -> Node3D:
	var root := Node3D.new()
	var iron := Mats.metal(Color("#50475b"))
	var brass := Mats.metal(Color("#d6934b"))
	var masonry := Mats.tri("stone_wall", Color("#939aab"))
	Build.box(root, Vector3(2.2, 6.8, 0.5), Vector3(0, 3.35, 0), Mats.flat(Color("#100f1c")))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.56, 6.5, 0.95), Vector3(side * 1.36, 3.25, 0), masonry)
		Build.box(root, Vector3(0.13, 6.3, 0.17), Vector3(side * 0.53, 3.15, 0.58), iron)
		for h: float in [0.38, 2.4, 4.7]:
			Build.box(root, Vector3(0.75, 0.24, 1.14), Vector3(side * 1.36, h, 0), brass)
	for i in 16:
		Build.box(root, Vector3(1.12, 0.105, 0.13), Vector3(0, 0.2 + i * 0.39, 0.59), brass)
	_well_mark(root, Vector3(-1.36, 1.59, 0.49))
	Build.box(root, Vector3(0.34, 0.42, 0.3), Vector3(1.36, 1.58, 0.64), Mats.lamp_glow())
	Build.box(root, Vector3(0.48, 0.09, 0.44), Vector3(1.36, 1.82, 0.64), iron)
	Build.warm_light(root, Vector3(0.48, 1.7, 1.44), 2.6, 5.2)
	Build.collider(root, Vector3(3.28, 3, 1.36), Vector3(0, 1.5, 0))
	return root


## 石砌排水拱。逐層收窄，水從柵底兩道槽口落入明渠。
static func culvert() -> Node3D:
	var root := Node3D.new()
	var iron := Mats.metal(Color("#4c4547"))
	var copper := Mats.metal(Color("#b66f3a"))
	var stone := Mats.tri("stone_wall", Color("#a4adba"))
	var rim := Mats.tri("brick", Color("#9a7771"))
	var shadow := Mats.flat(Color("#080916"))
	Build.box(root, Vector3(4.3, 3.3, 0.32), Vector3(0, 1.1, 0), shadow)
	for i in range(-4, 5):
		var h := 4.35 - i * i * 0.085
		Build.box(root, Vector3(0.46, h, 0.32), Vector3(i * 0.46, h / 2 - 0.4, 0.04), shadow)
		Build.box(root, Vector3(0.47, 0.65 if i else 0.88, 0.72), Vector3(i * 0.46, h - 0.1, 0.14), stone if i else rim)
		Build.box(root, Vector3(0.11, h, 0.12), Vector3(i * 0.46, h / 2 - 0.4, 0.26), iron)
	for h: float in [0.4, 1.9]:
		Build.box(root, Vector3(4.6, 0.14, 0.16), Vector3(0, h, 0.29), copper)
	for side: int in [-1, 1]:
		var x := side * 2.36
		Build.box(root, Vector3(0.62, 3.2, 0.86), Vector3(x, 1.2, 0), stone)
		Build.collider(root, Vector3(0.62, 3.2, 0.86), Vector3(x, 1.2, 0))
		for h: float in [0.2, 2.65]:
			Build.box(root, Vector3(0.82, 0.36, 1.0), Vector3(x, h, 0), rim)
		Build.box(root, Vector3(0.82, 0.42, 0.9), Vector3(side * 1.15, 0.41, 0.58), copper)
		Build.box(root, Vector3(0.59, 0.3, 0.05), Vector3(side * 1.15, 0.41, 1.04), shadow)
		Build.box(root, Vector3(0.54, 0.84, 0.17), Vector3(side * 1.15, 0.05, 1.12), Mats.waterfall())
	return root


## 方管束沿牆轉折，鐵箍與接頭留住暖光。
static func drain_pipes(span: float) -> Node3D:
	var root := Node3D.new()
	var copper := Mats.metal(Color("#b57045"))
	var dark := Mats.metal(Color("#424957"))
	for i in 2:
		var y := i * 0.47
		var width := 0.36 - i * 0.13
		Build.box(root, Vector3(span, width, width), Vector3(0, y, 0), copper)
		for j in 5:
			var x := (j - 2) * (span - 0.3) / 4
			Build.box(root, Vector3(0.16, width + 0.092, width + 0.092), Vector3(x, y, 0), dark)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.36, 1.6, 0.36), Vector3(side * (span / 2 - 0.18), -0.78, 0), copper)
	return root


## 藤蔓之下浮起的菱形結界。內外兩處用同一組圖案引導回程。
static func ward() -> Node3D:
	var root := Node3D.new()
	var veil := Build.quad(root, Vector2(2.04, 2.5), Vector3(0, 1.42, 0), Mats.waygate_veil())
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crystal := Mats.emissive(Color("#9fe9ff"), 1.25)
	var gold := Mats.emissive(Color("#ffc984"), 1.05)
	for side: int in [-1, 1]:
		for h: int in [-1, 1]:
			Build.box(root, Vector3(0.045, 1.73, 0.06), Vector3(side * 0.56, 1.43 + h * 0.67, 0.06),
				crystal, Vector3(0, 0, side * h * 40))
		for i in 3:
			Build.box(root, Vector3(0.12, 0.12, 0.12), Vector3(side * (1.39 - absf(i - 1) * 0.13), 0.98 + i * 0.46, 0.05),
				gold, Vector3(0, 0, 45))
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.2, 0.4)
	glow.light_color = Color("#80aaff")
	glow.omni_range = 4.6
	glow.light_energy = 1.8
	glow.light_volumetric_fog_energy = 0.2
	glow.add_to_group("magic_lights")
	root.add_child(glow)
	return root


## 工坊的手抄本與庭院的銅扣匣使用同一種層架。
static func cabinet(seed_value: int, books: bool) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var frame := Mats.tri("planks", Color("#985839") if books else Color("#674749"))
	var trim := Mats.metal(Color("#d29a62"))
	var colors := ["#a54246", "#54797a", "#e6ad6b", "#73638d", "#588568"] if books else ["#51353e", "#393641", "#673a35"]
	Build.box(root, Vector3(2.6, 3.4, 0.15), Vector3(0, 1.7, -0.3), Mats.flat(Color("#241828")))
	Build.collider(root, Vector3(2.65, 3.4, 0.84), Vector3(0, 1.7, 0))
	for x: float in [-1.26, 1.26]:
		Build.box(root, Vector3(0.15, 3.56, 0.83), Vector3(x, 1.78, 0), frame)
		for y: float in [0.27, 3.31]:
			Build.box(root, Vector3(0.19, 0.13, 0.87), Vector3(x, y, 0), trim)
	for i in 6:
		var y := 0.19 + i * 0.65
		Build.box(root, Vector3(2.7, 0.1, 0.83), Vector3(0, y, 0), frame)
		if i == 5:
			break
		var count := 14 if books else 4
		var width := 2.37 / count
		for j in count:
			if books and rng.randf() < 0.13:
				continue
			var x := -1.185 + (j + 0.5) * width
			var height := rng.randf_range(0.31, 0.53) if books else 0.49
			var mat := Mats.flat(Color(colors[rng.randi() % colors.size()]))
			Build.box(root, Vector3(width - 0.018, height, 0.48), Vector3(x, y + 0.05 + height * 0.5, 0.09), mat)
			if not books or j % 3 == 0:
				Build.box(root, Vector3(width * 0.66, 0.06, 0.04), Vector3(x, y + 0.23, 0.34), trim)
	return root


## 地毯四邊是雙線織帶，中央的菱形和入口的識別呼應。
static func runner(length: float, color: Color) -> Node3D:
	var root := Node3D.new()
	var trim := Mats.flat(Color("#cd9e63"))
	Build.box(root, Vector3(3.5, 0.024, length), Vector3(0, 0.025, 0), TownPieces.paint(color))
	for side: int in [-1, 1]:
		for x: float in [1.4, 1.58]:
			Build.box(root, Vector3(0.058, 0.012, length - 0.1), Vector3(x * side, 0.041, 0), trim)
		for z: int in [-1, 1]:
			Build.box(root, Vector3(0.08, 0.012, 1.24), Vector3(side * 0.43, 0.041, z * 0.43), trim, Vector3(0, -45 * side * z, 0))
	return root


## 把照亮交談區的兩組蠟燭和工作台放在同一個座標系。
static func station(merchant: bool) -> Node3D:
	var root := TrainingProps.court() if merchant else TrainingProps.workshop()
	for side: int in [-1, 1]:
		var wax := candles((90 if merchant else 19) + side)
		wax.position = Vector3(2.81 * side, 0, -0.09) if merchant else Vector3(1.47 * side, 0, -0.06)
		root.add_child(wax)
	return root


static func study_table() -> Node3D:
	var root := TownPieces.long_table(3.4, 77)
	var tome := TrainingProps.book()
	tome.position = Vector3(0.33, 0.91, 0)
	tome.rotation_degrees.y = -62
	root.add_child(tome)
	var wax := candles(19)
	wax.position = Vector3(-1.17, 0.88, 0)
	root.add_child(wax)
	return root


static func book_crate() -> Node3D:
	var root := PropBuilder.crate(0.7)
	var tome := TrainingProps.book()
	tome.position.y = 0.73
	tome.rotation_degrees.y = 27
	root.add_child(tome)
	return root

## 水車的木軸橫跨染渠，輪架的腳落在渠內，木槳浸入水面。
static func dye_mill() -> Node3D:
	var root := Node3D.new()
	var wood := Mats.tri("planks", Color("#72412d"))
	var iron := Mats.metal(Color("#af7140"))
	var stone := Mats.tri("brick", Color("#968484"))
	for side: float in [-1, 1]:
		var x := side * 2.55
		Build.box(root, Vector3(0.85, 1.48, 1.55), Vector3(x, -0.1, 0), stone)
		Build.box(root, Vector3(0.48, 3.6, 0.58), Vector3(x, 2.38, -0.96), wood)
		Build.box(root, Vector3(0.62, 0.28, 0.69), Vector3(x, 3.7, -0.96), iron)
		Build.box(root, Vector3(1.05, 0.23, 1.06), Vector3(x, 4.24, -0.96), wood)
		var lamp := TownPieces.seed_lantern(0.84)
		lamp.position = Vector3(x, 3.52, -0.19)
		root.add_child(lamp)
		Build.box(root, Vector3(0.06, 0.5, 0.06), Vector3(x, 3.97, -0.19), iron)
	Build.box(root, Vector3(5.8, 0.44, 0.35), Vector3(0, 1.82, -0.94), wood)
	Build.box(root, Vector3(0.38, 0.38, 1.55), Vector3(0, 1.82, -0.4), iron)
	var wheel := TownPieces.mill_rotor(false, 2.08)
	wheel.position.y = 1.82
	root.add_child(wheel)
	return root


## 風峽裡從谷底升起的斷岩。外層短岩架讓岸邊到水面有可見落差。
static func basalt_needle(key: int, height: float, width: float, snow := false) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = key * 1723
	var rock := Mats.tri("stone_wall", Color("#616183"), 0.9, 1.5)
	var face := Mats.tri("stone_wall", Color("#8b7080"), 0.9, 1.4)
	var cover := Mats.tri("snow") if snow else Mats.tri("grass_ground", Color("#86b7ae"))
	for i in 9:
		var a := i * TAU / 8.0
		var h := height if i == 0 else height * rng.randf_range(0.4, 0.94)
		var xz := Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * width * 0.38
		var size := width * (0.8 if i == 0 else rng.randf_range(0.29, 0.49))
		Build.box(root, Vector3(size, h, size), xz + Vector3.UP * h * 0.5, rock if i % 3 else face)
		Build.box(root, Vector3(size + 0.05, 0.12, size + 0.05), xz + Vector3.UP * h, cover)
	Build.collider(root, Vector3(width, height, width), Vector3.UP * height * 0.5)
	return root


static func wind_tower(radius: float) -> Node3D:
	var root := Node3D.new()
	var dark := Mats.tri("planks", Color("#563444"))
	var brass := Mats.metal(Color("#df944b"))
	var h := radius + 0.75
	for side: float in [-1, 1]:
		Build.box(root, Vector3(0.32, h + 0.3, 0.38), Vector3(0.52 * side, h * 0.5, 0), dark, Vector3(0, 0, side * 12))
		Build.box(root, Vector3(0.62, 0.55, 0.68), Vector3(side * 0.76, 0.23, 0), brass)
	for i in 3:
		Build.box(root, Vector3(1.84 - 0.42 * i, 0.18, 0.44), Vector3(0, 0.65 + i * h * 0.32, 0), brass)
	Build.box(root, Vector3(0.36, 0.36, 1.54), Vector3(0, h, 0.24), dark)
	var wheel := TownPieces.mill_rotor(true, radius)
	wheel.position = Vector3(0, h, 0.87)
	root.add_child(wheel)
	return root


## 根窟的巨根從石岸斜長到水道上方。花托的六瓣就是染坊燈罩的原形。
static func lantern_root(side: int, size: float, key: int) -> Node3D:
	var root := Node3D.new()
	var bark := Mats.tri("bark", Color("#57405b"))
	var ridge := Mats.tri("bark", Color("#976364"))
	var moss := Mats.foliage(Color("#5bbfa9"), 0.014)
	var rng := RandomNumberGenerator.new()
	rng.seed = key * 1211
	for i in 10:
		var t := i / 9.0
		var w := (1.56 - t * 1.18) * size
		var p := Vector3(side * 4.3 * t * t, 5.65 * (1.0 - pow(1.0 - t, 2)), 0.32 * sin(PI * t)) * size
		var tilt := Vector3(0, 0, -side * 85.0 * t)
		Build.box(root, Vector3(w, size * 1.42, w), p, bark, tilt)
		Build.box(root, Vector3(w * 0.28, size * 1.28, 0.14), p + Vector3(0, 0, w * 0.5), ridge, tilt)
		if i >= 5:
			Build.box(root, Vector3(w * 0.84, size * 1.22, w * 0.93), p + Vector3(0, w * 0.34, 0), moss, tilt)
		if i in [5, 7, 9]:
			var length := [1.25, 2.35, 1.76][(i - 5) >> 1] as float
			var stem := Vector3(p.x, p.y - length * size * 0.5, p.z + w * 0.37)
			Build.box(root, Vector3(0.055, length * size, 0.055), stem, ridge)
			var blossom := TownPieces.seed_lantern((1.45 if i == 7 else 0.83) * size, true)
			blossom.position = stem - Vector3.UP * (length * 0.5 + 0.2) * size
			root.add_child(blossom)
		if i > 4:
			for strand in 3:
				var drop := rng.randf_range(0.38, 1.7) * size
				var off := Vector3(rng.randf_range(-0.42, 0.42), -drop * 0.5, rng.randf_range(-0.32, 0.12))
				Build.box(root, Vector3(0.09, drop, 0.08), p + off, moss)
	for i in 7:
		var a := i * TAU / 7
		var foot := Vector3(cos(a), 0.18, sin(a)) * size
		Build.box(root, Vector3(1.6, 0.46, 0.52) * size, foot, bark, Vector3(0, -rad_to_deg(a), -18))
	Build.collider(root, Vector3(1.45, 3.0, 1.45) * size, Vector3.UP * size * 1.5)
	return root


## 靠鏡頭側的花門留空，避免玩家走到門下時被深色背板蓋住。
static func root_door(open_back := false) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("brick", Color("#806783"))
	var copper := Mats.metal(Color("#c78154"))
	if not open_back:
		Build.box(root, Vector3(3.1, 3.25, 0.15), Vector3(0, 1.55, 0), Mats.flat(Color("#140e23")))
	for side: float in [-1, 1]:
		Build.box(root, Vector3(0.52, 3.3, 0.6), Vector3(side * 1.58, 1.62, 0.12), stone)
		Build.box(root, Vector3(0.66, 0.21, 0.69), Vector3(side * 1.58, 2.72, 0.12), copper)
		Build.collider(root, Vector3(0.52, 3.3, 0.6), Vector3(side * 1.58, 1.62, 0.12))
		var lamp := TownPieces.seed_lantern(0.84, true)
		lamp.position = Vector3(side * 1.58, 2.08, 0.55)
		root.add_child(lamp)
	Build.box(root, Vector3(4.1, 0.55, 0.75), Vector3(0, 3.23, 0.06), stone)
	Build.box(root, Vector3(2.7, 0.22, 0.82), Vector3(0, 3.6, 0.06), copper)
	return root


# ---------------------------------------------------------------------------
# 星環楔石主殿（Nexus）與三大黑魂式閉環戰區專用純方塊零件（BLUEPRINT A1–A8 / S3）
# ---------------------------------------------------------------------------

## 《惡魔靈魂》式元素拱心石碑（Archstone Monolith）：
## 雙階石座＋稜角方塊碑身＋三角柱碑冠＋四領域專屬材質附著（青苔／霜冰／盤根／黑曜）。
## ActiveGlow 子樹掛載 spin(0) 避開靜態合批，點亮當下即刻浮現符文光紋與魔法燈。
static func archstone(arch_key: String, active: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Archstone_" + arch_key
	var stone_col := Color("#8d9896")
	var trim_col := Color("#b0b8ba")
	var rune_col := Color("#46ebbf")
	var magic_light := true
	match arch_key:
		WorldRoutes.ARCH_FOREST:
			stone_col = Color("#82948b")
			trim_col = Color("#a8bcb2")
			rune_col = Color("#42ebbf")
		WorldRoutes.ARCH_BELFRY:
			stone_col = Color("#98acc6")
			trim_col = Color("#ccdcf2")
			rune_col = Color("#74dcff")
		WorldRoutes.ARCH_CRYPT:
			stone_col = Color("#796e8c")
			trim_col = Color("#9d90b2")
			rune_col = Color("#b87aff")
		WorldRoutes.ARCH_FOUNDRY:
			stone_col = Color("#3e364a")
			trim_col = Color("#584c64")
			rune_col = Color("#ff5628")
			magic_light = false

	var stone := Mats.tri("stone_wall", stone_col, 0.9, 1.4)
	var trim := Mats.tri("flagstone", trim_col, 0.85, 1.25)
	var bronze := Mats.metal(Color("#c49655"))
	var groove := Mats.flat(Color("#1f1b2b"))

	# 雙層階梯碑座與主碑體（固定碰撞尺寸，不受季節影響）
	Build.box(root, Vector3(2.2, 0.24, 1.76), Vector3(0, 0.12, 0), trim)
	Build.box(root, Vector3(1.78, 0.22, 1.42), Vector3(0, 0.35, 0), stone)
	Build.box(root, Vector3(1.24, 2.48, 0.72), Vector3(0, 1.70, 0), stone)
	Build.box(root, Vector3(1.36, 0.12, 0.82), Vector3(0, 0.56, 0), bronze)
	Build.box(root, Vector3(0.98, 0.42, 0.64), Vector3(0, 3.15, 0), trim)
	Build.prism(root, Vector3(0.96, 0.52, 0.62), Vector3(0, 3.62, 0), stone)
	Build.collider(root, Vector3(1.96, 3.4, 1.52), Vector3(0, 1.7, 0))

	# 沉睡時仍可見的深色碑面凹槽紋路
	Build.box(root, Vector3(0.11, 1.82, 0.05), Vector3(0, 1.76, 0.365), groove)
	for ry: float in [1.18, 1.78, 2.38]:
		Build.box(root, Vector3(0.56, 0.09, 0.05), Vector3(0, ry, 0.365), groove, Vector3(0, 0, 32))
		Build.box(root, Vector3(0.56, 0.09, 0.05), Vector3(0, ry, 0.365), groove, Vector3(0, 0, -32))
	Build.box(root, Vector3(0.32, 0.32, 0.06), Vector3(0, 2.66, 0.37), groove, Vector3(0, 0, 45))
	# 沉睡時頂端仍微透一顆領域母題色晶核，點亮後整面符文槽與魔法燈全數綻放
	Build.box(root, Vector3(0.20, 0.20, 0.07), Vector3(0, 2.66, 0.375), Mats.emissive(rune_col, 1.05), Vector3(0, 0, 45))

	# 各領域代表性方塊地貌附著（不用貼圖光影，純立體方塊敘事）
	match arch_key:
		WorldRoutes.ARCH_FOREST:
			var moss := Mats.foliage(Color("#8cc87c"), 0.01)
			Build.box(root, Vector3(0.62, 0.16, 0.74), Vector3(-0.36, 2.98, 0.04), moss)
			Build.box(root, Vector3(0.14, 0.88, 0.14), Vector3(-0.56, 2.52, 0.36), moss)
			Build.box(root, Vector3(0.14, 0.62, 0.14), Vector3(0.48, 2.66, 0.36), moss)
		WorldRoutes.ARCH_BELFRY:
			var ice: StandardMaterial3D = Mats.tri("ice", Color.WHITE, 0.12, 0.6)
			for side: int in [-1, 1]:
				Build.box(root, Vector3(0.28, 1.15, 0.28), Vector3(side * 0.74, 0.92, 0.14), ice, Vector3(8, 22 * side, -side * 14))
				Build.box(root, Vector3(0.22, 0.74, 0.22), Vector3(side * 0.56, 0.72, 0.44), ice, Vector3(-12, 15, side * 18))
		WorldRoutes.ARCH_CRYPT:
			var bark := Mats.tri("bark", Color("#5f4564"))
			for side: int in [-1, 1]:
				Build.box(root, Vector3(0.22, 1.65, 0.22), Vector3(side * 0.64, 1.24, 0.18), bark, Vector3(6, 0, -side * 14))
				Build.box(root, Vector3(0.18, 0.95, 0.18), Vector3(side * 0.42, 2.28, 0.32), bark, Vector3(0, 0, side * 24))
		WorldRoutes.ARCH_FOUNDRY:
			var obsidian := Mats.tri("brick", Color("#282233"), 0.35, 1.2)
			for side: int in [-1, 1]:
				Build.box(root, Vector3(0.36, 0.86, 0.36), Vector3(side * 0.72, 0.84, 0.16), obsidian, Vector3(0, 18 * side, -side * 8))

	# 點亮後的發光符文層（spin speed = 0 讓 MeshBatcher 保留此動態子樹，方便共鳴當下即時點亮）
	var glow := Node3D.new()
	glow.name = "ActiveGlow"
	glow.set_script(load("res://src/world/spin.gd"))
	glow.set("speed", 0.0)
	glow.add_to_group("archstone_glow_" + arch_key)
	glow.visible = active
	var rune := Mats.emissive(rune_col, 2.8)
	var rune_hi := Mats.emissive(rune_col.lightened(0.35), 3.4)
	Build.box(glow, Vector3(0.08, 1.76, 0.06), Vector3(0, 1.76, 0.38), rune)
	for ry: float in [1.18, 1.78, 2.38]:
		Build.box(glow, Vector3(0.50, 0.07, 0.06), Vector3(0, ry, 0.38), rune, Vector3(0, 0, 32))
		Build.box(glow, Vector3(0.50, 0.07, 0.06), Vector3(0, ry, 0.38), rune, Vector3(0, 0, -32))
	Build.box(glow, Vector3(0.28, 0.28, 0.08), Vector3(0, 2.66, 0.39), rune_hi, Vector3(0, 0, 45))
	for side: int in [-1, 1]:
		Build.box(glow, Vector3(0.07, 1.54, 0.06), Vector3(side * 0.44, 1.66, 0.37), rune)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.85, 0.95)
	light.light_color = rune_col
	light.light_energy = 2.2
	light.omni_range = 6.2
	light.omni_attenuation = 1.4
	light.light_volumetric_fog_energy = 0.35
	if magic_light:
		light.add_to_group("magic_lights")
	glow.add_child(light)
	root.add_child(glow)
	return root


## 星環楔石主殿中央「星盤楔火盆」：八角疊石銅箍火爐，帶暖琥珀搖曳陰影光與火焰粒子錨點。
static func nexus_hearth() -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#938f9e"), 0.9, 1.4)
	var slab := Mats.tri("flagstone", Color("#b6b0be"), 0.82, 1.3)
	var bronze := Mats.metal(Color("#c9944c"))
	var iron := Mats.metal(Color("#443f4c"))
	var wood := Mats.tri("bark", Color("#5c3e2c"))
	var ember := Mats.emissive(Color("#ff7e24"), 3.6)

	for angle: float in [0.0, 45.0]:
		Build.box(root, Vector3(2.36, 0.22, 2.36), Vector3(0, 0.11, 0), slab, Vector3(0, angle, 0))
		Build.box(root, Vector3(1.88, 0.24, 1.88), Vector3(0, 0.34, 0), stone, Vector3(0, angle, 0))
		Build.box(root, Vector3(1.56, 0.34, 1.56), Vector3(0, 0.63, 0), iron, Vector3(0, angle, 0))
		Build.box(root, Vector3(1.68, 0.10, 1.68), Vector3(0, 0.82, 0), bronze, Vector3(0, angle, 0))
	for i in 8:
		var a := TAU * i / 8.0
		Build.box(root, Vector3(0.22, 0.26, 0.22), Vector3(cos(a) * 0.92, 0.92, sin(a) * 0.92), bronze, Vector3(0, -rad_to_deg(a), 0))
	Build.box(root, Vector3(1.18, 0.14, 1.18), Vector3(0, 0.84, 0), ember)
	for i in 4:
		Build.box(root, Vector3(1.05, 0.16, 0.18), Vector3(0, 0.98, 0), wood, Vector3(18 if i % 2 == 0 else -18, i * 45.0, 0))

	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.75, 0)
	light.light_color = Color("#ff9844")
	light.omni_range = 14.0
	light.omni_attenuation = 1.25
	light.shadow_enabled = true
	light.shadow_blur = 2.4
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.light_volumetric_fog_energy = 0.45
	light.set_script(load("res://src/world/flicker_light.gd"))
	light.set("base_energy", 4.6)
	root.add_child(light)
	root.set_meta("fire", Vector3(0, 1.08, 0))
	Build.collider(root, Vector3(2.2, 1.8, 2.2), Vector3(0, 0.9, 0))
	return root


## 階梯疊澀方塊石拱門（Corbelled Arch，嚴守 A3 無圓弧）：路沿 local Z 穿過，雙側配暖色銅掛燈。
static func corbel_arch(width: float = 3.6, height: float = 3.8, snow: bool = false, tint: Color = Color("#9fa0ae"), low: bool = false) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", tint, 0.94, 1.4)
	var brick := Mats.tri("brick", tint.lightened(0.08), 0.92, 1.3)
	var bronze := Mats.metal(Color("#c29252"))
	var cover: Material = Mats.tri("snow") if snow else Mats.foliage(Color("#9ec47c"), 0.01)
	for side: float in [-1.0, 1.0]:
		var x := side * (width * 0.5 + 0.52)
		Build.box(root, Vector3(1.26, 0.36, 1.26), Vector3(x, 0.18, 0), stone)
		Build.collider(root, Vector3(1.16, 3.6, 1.16), Vector3(x, 1.8, 0))
		# 路的另一端有完整的拱門時，這端的石座只托銅燈，讓視線穿過門洞。
		if low:
			Build.box(root, Vector3(0.90, 0.32, 0.90), Vector3(x, 0.52, 0), brick)
			Build.box(root, Vector3(0.68, 0.08, 0.68), Vector3(x, 0.72, 0), bronze)
			Build.box(root, Vector3(0.44, 0.36, 0.44), Vector3(x, 0.94, 0), Mats.lamp_glow())
			Build.box(root, Vector3(0.68, 0.10, 0.68), Vector3(x, 1.17, 0), bronze)
			Build.box(root, Vector3(0.60, 0.10, 0.60), Vector3(x, 1.27, 0), cover)
			Build.warm_light(root, Vector3(x, 0.94, 0), 2.5, 7.5)
			continue
		Build.box(root, Vector3(0.96, height - 0.36, 0.98), Vector3(x, 0.36 + (height - 0.36) * 0.5, 0), brick)
		for step in 3:
			var sx := x - side * (0.28 + step * 0.26)
			var sy := height - 0.72 + step * 0.32
			Build.box(root, Vector3(0.68, 0.32, 0.92), Vector3(sx, sy, 0), stone)
		var lx := x + side * 0.12
		Build.box(root, Vector3(0.12, 0.12, 0.46), Vector3(lx, 2.36, 0.62), bronze)
		Build.box(root, Vector3(0.24, 0.30, 0.24), Vector3(lx, 2.08, 0.78), Mats.lamp_glow())
		Build.box(root, Vector3(0.32, 0.07, 0.32), Vector3(lx, 2.26, 0.78), bronze)
		Build.warm_light(root, Vector3(lx, 2.02, 0.96), 2.5, 7.5)
	if low:
		return root
	Build.box(root, Vector3(width + 2.3, 0.56, 1.08), Vector3(0, height + 0.28, 0), stone)
	Build.box(root, Vector3(width + 2.5, 0.18, 1.18), Vector3(0, height + 0.65, 0), brick)
	Build.box(root, Vector3(width + 2.36, 0.14, 1.14), Vector3(0, height + 0.80, 0), cover)
	return root


## 霜鐘斷崖棧道的殘破方塊石鐘樓（對照 loop2 概念圖）：四隅石墩、垛口女牆、橫梁與八角疊塊青銅古鐘。
static func belfry_tower(snow: bool = true) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#959eb2"), 0.94, 1.4)
	var brick := Mats.tri("brick", Color("#aeb4c4"), 0.92, 1.3)
	var wood := Mats.tri("planks", Color("#6a4a30"))
	var bronze := Mats.metal(Color("#c98c46"))
	var iron := Mats.metal(Color("#403e4a"))
	var frost := Mats.tri("snow") if snow else null

	Build.box(root, Vector3(4.8, 1.85, 4.4), Vector3(0, 0.925, 0), brick)
	Build.box(root, Vector3(5.06, 0.22, 4.66), Vector3(0, 1.92, 0), stone)
	Build.box(root, Vector3(1.5, 1.5, 0.24), Vector3(0, 0.75, 2.16), Mats.flat(Color("#0c0c14")))
	for i in range(-2, 3):
		Build.box(root, Vector3(0.08, 1.5, 0.08), Vector3(i * 0.28, 0.75, 2.24), iron)
	for y_bar: float in [0.45, 1.15]:
		Build.box(root, Vector3(1.44, 0.09, 0.09), Vector3(0, y_bar, 2.25), iron)
	var handwheel := gear(0.36, 0.14, Color("#d49b54"), 0.0)
	handwheel.rotation_degrees.x = 90.0
	handwheel.position = Vector3(-1.15, 0.96, 2.28)
	root.add_child(handwheel)

	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Build.box(root, Vector3(0.88, 2.95, 0.88), Vector3(sx * 1.78, 3.50, sz * 1.58), stone)
			Build.box(root, Vector3(0.96, 0.44, 0.96), Vector3(sx * 1.78, 5.42, sz * 1.58), brick)
			if snow:
				Build.box(root, Vector3(0.98, 0.12, 0.98), Vector3(sx * 1.78, 5.70, sz * 1.58), frost)
	Build.box(root, Vector3(4.56, 0.42, 4.16), Vector3(0, 5.02, 0), stone)
	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.76, 0.36, 0.76), Vector3(0, 5.40, side * 1.58), brick)
		Build.box(root, Vector3(0.76, 0.36, 0.76), Vector3(side * 1.78, 5.40, 0), brick)
	if snow:
		Build.box(root, Vector3(4.3, 0.10, 3.9), Vector3(0, 5.26, 0), frost)

	Build.box(root, Vector3(3.6, 0.28, 0.32), Vector3(0, 4.62, 0), wood)
	Build.box(root, Vector3(0.20, 0.36, 0.20), Vector3(0, 4.32, 0), iron)
	for angle: float in [0.0, 45.0]:
		Build.box(root, Vector3(0.74, 0.34, 0.74), Vector3(0, 4.02, 0), bronze, Vector3(0, angle, 0))
		Build.box(root, Vector3(0.96, 0.52, 0.96), Vector3(0, 3.60, 0), bronze, Vector3(0, angle, 0))
		Build.box(root, Vector3(1.22, 0.22, 1.22), Vector3(0, 3.24, 0), bronze, Vector3(0, angle, 0))
	Build.box(root, Vector3(0.18, 0.38, 0.18), Vector3(0, 3.04, 0), iron)
	Build.collider(root, Vector3(4.8, 5.0, 4.4), Vector3(0, 2.5, 0))
	return root


## 灰燼熔爐的懸吊熔鐵坩堝龍門架（對照 loop4 概念圖）：木鐵混構支架、咬合八角銅齒輪、鐵鏈與發光方塊熔鐵桶。
static func forge_crucible() -> Node3D:
	var root := Node3D.new()
	var timber := Mats.tri("planks", Color("#593e2a"))
	var iron := Mats.metal(Color("#484452"))
	var bronze_col := Color("#c48a3e")
	var molten := Mats.emissive(Color("#ff8424"), 3.2)

	for side: float in [-1.0, 1.0]:
		Build.box(root, Vector3(0.46, 4.6, 0.46), Vector3(side * 1.9, 2.3, 0), timber)
		Build.box(root, Vector3(0.66, 0.36, 0.66), Vector3(side * 1.9, 0.18, 0), iron)
	Build.box(root, Vector3(4.4, 0.38, 0.44), Vector3(0, 4.5, 0), timber)
	var g_main := gear(1.25, 0.28, bronze_col, 0.26)
	g_main.rotation_degrees.x = 90.0
	g_main.position = Vector3(-1.25, 3.85, 0.32)
	root.add_child(g_main)
	var g_sub := gear(0.78, 0.26, Color("#8a909e"), -0.42)
	g_sub.rotation_degrees.x = 90.0
	g_sub.position = Vector3(0.55, 3.85, 0.32)
	root.add_child(g_sub)

	for s: float in [-0.42, 0.42]:
		var ch := chain(1.55)
		ch.position = Vector3(s, 4.32, 0)
		root.add_child(ch)
	Build.box(root, Vector3(1.36, 1.08, 1.24), Vector3(0, 2.28, 0), iron)
	Build.box(root, Vector3(1.48, 0.14, 1.36), Vector3(0, 2.76, 0), Mats.metal(bronze_col))
	Build.box(root, Vector3(1.12, 0.14, 1.02), Vector3(0, 2.78, 0), molten)
	Build.warm_light(root, Vector3(0, 2.1, 0.65), 3.2, 8.5)
	Build.collider(root, Vector3(4.3, 4.0, 1.4), Vector3(0, 2.0, 0))
	return root


## 跨熔岩溝的方格鐵格柵橋（沿 local X 跨越，讓下方橘紅熔岩光透過方格縫隙照上來，對照 loop4 概念圖）。
static func iron_grate_bridge(length: float, width: float) -> Node3D:
	var root := Node3D.new()
	var iron := Mats.metal(Color("#504c5a"))
	var trim := Mats.metal(Color("#7e6650"))
	for side: float in [-1.0, 1.0]:
		var z := side * (width * 0.5 - 0.12)
		Build.box(root, Vector3(length, 0.24, 0.22), Vector3(0, -0.04, z), iron)
		Build.box(root, Vector3(length, 0.10, 0.12), Vector3(0, 0.72, z), trim)
		for p_idx in 3:
			var px := (p_idx - 1) * (length * 0.5 - 0.18)
			Build.box(root, Vector3(0.18, 0.82, 0.18), Vector3(px, 0.36, z), iron)
		Build.collider(root, Vector3(length, 1.6, 0.28), Vector3(0, 0.8, side * (width * 0.5 + 0.08)))
	var bars_x := maxi(4, int(length / 0.42))
	for i in bars_x:
		var bx := -length * 0.5 + (i + 0.5) * (length / bars_x)
		Build.box(root, Vector3(0.10, 0.08, width - 0.24), Vector3(bx, 0.02, 0), iron)
	var bars_z := maxi(3, int((width - 0.3) / 0.42))
	for j in bars_z:
		var bz := -(width - 0.36) * 0.5 + (j + 0.5) * ((width - 0.36) / bars_z)
		Build.box(root, Vector3(length - 0.12, 0.06, 0.08), Vector3(0, 0.01, bz), trim)
	return root


## 方塊鍛鐵砧座（灰燼熔爐環境敘事擺件）。
static func anvil() -> Node3D:
	var root := Node3D.new()
	var wood := Mats.tri("bark", Color("#4e382a"))
	var iron := Mats.metal(Color("#565464"))
	Build.box(root, Vector3(0.76, 0.46, 0.68), Vector3(0, 0.23, 0), wood)
	Build.box(root, Vector3(0.64, 0.14, 0.52), Vector3(0, 0.53, 0), iron)
	Build.box(root, Vector3(0.42, 0.22, 0.36), Vector3(0, 0.71, 0), iron)
	Build.box(root, Vector3(0.96, 0.20, 0.46), Vector3(-0.06, 0.92, 0), iron)
	Build.prism(root, Vector3(0.36, 0.18, 0.34), Vector3(0.56, 0.91, 0), iron, Vector3(0, 0, -90))
	Build.collider(root, Vector3(1.2, 1.2, 0.72), Vector3(0.05, 0.6, 0))
	return root


## 沿溪舊木柵，以斜撐和綁繩補強，沿用一般木柵的碰撞。
static func braced_fence(length: float, snow: bool, bank: Dictionary = {}) -> Node3D:
	var root := PropBuilder.fence(length)
	var brace := Mats.tri("planks", Color("#6b4a2e"))
	var rope := Mats.flat(Color("#bf9659"))
	var panels := maxi(1, int(length / 1.5))
	var span := length / panels
	var tilt := rad_to_deg(atan2(0.54, span))
	for i in panels + 1:
		var x := i * span - length * 0.5
		Build.box(root, Vector3(0.17, 0.06, 0.17), Vector3(x, 0.72, 0), rope)
		if i < panels:
			Build.box(root, Vector3(Vector2(span, 0.54).length(), 0.12, 0.07),
				Vector3(x + span * 0.5, 0.45, 0.075), brace, Vector3(0, 0, tilt if i % 2 == 0 else -tilt))
	if snow:
		Build.box(root, Vector3(length, 0.06, 0.12), Vector3(0, 0.7, 0), Mats.tri("snow"))
	if bank.is_empty():
		return root
	# 內側的柵欄架在矮土埂上，側面和頂面沿用當季地表材質。
	var ridge := Node3D.new()
	root.position.y = 0.52
	ridge.add_child(root)
	var side := Mats.tri(bank.side, bank.side_tint, 0.95, 1.4)
	var top := Mats.tri(bank.base, bank.base_tint)
	Build.collider(ridge, Vector3(length, 0.52, 1.0), Vector3(0, 0.26, -0.23))
	for i in panels:
		var x := (i + 0.5) * span - length * 0.5
		var depth := 0.95 + 0.12 * (i % 2)
		Build.box(ridge, Vector3(span, 0.44, depth), Vector3(x, 0.22, -0.23), side)
		Build.box(ridge, Vector3(span, 0.09, depth + 0.08), Vector3(x, 0.48, -0.23), top)
		Build.box(ridge, Vector3(span * 0.52, 0.21, 0.22), Vector3(x + 0.18, 0.105, 0.27), side)
	return ridge


## 原點在淺灘水面。草葉出水，蒲棒高過岸上的草，自然河床仍看得見。
static func reed_bed(key: int, stem_tint: Color, snow: bool) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = key * 2311
	var stem := Mats.flat(stem_tint.darkened(0.22))
	var ear := Mats.tri("bark", Color("#d59854"))
	var stone := Mats.tri("stone_wall", Color("#9a968c"), 0.95, 1.5)
	for side: float in [-1.0, 1.0]:
		var base := Vector3(0.14 * side, 0, 0.43 * side)
		Build.box(root, Vector3(0.56, 0.48, 0.47), base - Vector3.UP * 0.16, stone, Vector3(0, side * rng.randf_range(8, 32), 0))
		if snow:
			Build.box(root, Vector3(0.39, 0.06, 0.35), base + Vector3.UP * 0.11, Mats.tri("snow"))
	for i in 13:
		var p := Vector3(rng.randf_range(-0.19, 0.19), 0, rng.randf_range(-0.41, 0.41))
		var h := rng.randf_range(0.28, 0.73)
		if i % 4 == 0:
			Build.box(root, Vector3(0.04, h + 0.58, 0.04), p + Vector3.UP * (h * 0.5 - 0.03), stem)
			Build.box(root, Vector3(0.085, 0.21, 0.085), p + Vector3.UP * (h + 0.22), ear)
		else:
			Build.prism(root, Vector3(0.14, h + 0.42, 0.065), p + Vector3.UP * (h * 0.5 - 0.21), stem,
				Vector3(rng.randf_range(-21, 21), rng.randf_range(0, 180), rng.randf_range(-24, 24)))
	return root
