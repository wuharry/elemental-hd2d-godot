class_name GroundBuilder
extends RefCounted
## 地面：核心區切成 1 公尺的格子，跳過空洞（河、裂谷、水道），其餘合併成大方塊鋪上去。
## 方塊有厚度，所以空洞邊緣看得到岸壁。外圍依場景設定加台地或牆當背景。

const CELL := 1.0
const THICKNESS := 8.0
const Biome := preload("res://src/world/route_biome.gd")


static func steps(root: Node3D, def: SceneDef, mat: ShaderMaterial) -> Array[Callable]:
	var plan: Array[Callable] = [_floor.bind(root, def, mat), _perimeter.bind(root, def), _void_colliders.bind(root, def)]
	match def.backdrop.get("kind", "none"):
		"terraces":
			# 每層接續同一顆亂數種子，分幀不改樹形及位置。
			var rng := RandomNumberGenerator.new()
			rng.seed = 777
			for layer in 3:
				plan.append(_terrace.bind(root, def, rng, layer))
		"walls":
			plan.append(_walls.bind(root, def))
	return plan


static func _floor(root: Node3D, def: SceneDef, mat: ShaderMaterial) -> void:
	# --- 核心區：逐列找出「不是空洞」的連續區段，上下相同的區段合併成一塊 ---
	var half := int(def.world_size * 0.5)
	var open: Dictionary = {}   # "x0:x1" → 起始列 z
	for zi in range(-half, half + 1):
		var runs: Array = []
		if zi < half:
			var start := -half
			var inside := false
			for xi in range(-half, half + 1):
				var solid := xi < half and not def.is_void(Vector2(xi + 0.5, zi + 0.5) * CELL)
				if solid and not inside:
					start = xi
					inside = true
				elif not solid and inside:
					runs.append("%d:%d" % [start, xi])
					inside = false
		# 這一列沒有延續下去的區段，在這裡收尾成方塊
		for key in open.keys():
			if not runs.has(key):
				_slab(root, key, int(open[key]), zi, mat, def.ponds)
				open.erase(key)
		for key in runs:
			if not open.has(key):
				open[key] = zi

	# --- 外圍一圈大地 ---
	if def.outer_ground:
		var h := def.world_size * 0.5
		var far := maxf(110.0, h + 52.0)
		_box(root, Rect2(-far, -far, far * 2.0, far - h), mat)
		_box(root, Rect2(-far, h, far * 2.0, far - h), mat)
		_box(root, Rect2(-far, -h, far - h, h * 2.0), mat)
		_box(root, Rect2(h, -h, far - h, h * 2.0), mat)

	# --- 可走的平面 + 地形邊界 + 空洞的隱形牆 ---
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	root.add_child(floor_body)


static func material(def: SceneDef) -> ShaderMaterial:
	var g: Dictionary = def.ground
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	for layer in ["base", "dirt", "path", "side"]:
		var name: String = g[layer]
		mat.set_shader_parameter(layer + "_tex", Mats.tex(name))
		mat.set_shader_parameter(layer + "_n", Mats.normal_or_flat(name))
		mat.set_shader_parameter(layer + "_tint", g[layer + "_tint"])
	mat.set_shader_parameter("world_size", def.world_size)
	mat.set_shader_parameter("texel_scale", Mats.TEXEL_SCALE)
	mat.set_shader_parameter("path_roughness", g.get("path_roughness", 0.78))
	mat.set_shader_parameter("base_roughness", g.get("base_roughness", 1.0))
	Biome.configure(mat, def)
	return mat


static func _slab(root: Node3D, key: String, z0: int, z1: int, mat: Material, ponds: Array) -> void:
	var parts := key.split(":")
	var x0 := int(parts[0])
	var x1 := int(parts[1])
	# 池塘不走一公尺的空洞格：透明水面下依原始輪廓精確挖除草地。
	for area: Rect2 in Build.subtract_rects(Rect2(x0 * CELL, z0 * CELL, (x1 - x0) * CELL, (z1 - z0) * CELL), ponds):
		_box(root, area, mat)


static func _box(root: Node3D, r: Rect2, mat: Material) -> void:
	var c := r.get_center()
	var mi := Build.box(root, Vector3(r.size.x, THICKNESS, r.size.y), Vector3(c.x, -THICKNESS * 0.5, c.y), mat)
	# 鄰區會繞門口轉向。交給 shader 原區座標，遮罩與鋪磚才會一起轉。
	mi.set_instance_shader_parameter("slab_center", c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 活動範圍內的空洞擋起來（橋面除外），角色才不會走到水上或裂谷上。
static func _void_colliders(root: Node3D, def: SceneDef) -> void:
	var hx := int(def.play_half.x) + 1
	var hz := int(def.play_half.y) + 1
	for zi in range(-hz, hz):
		var start := 0
		var inside := false
		for xi in range(-hx, hx + 1):
			var p := Vector2(xi + 0.5, zi + 0.5) * CELL
			var blocked := xi < hx and def.is_void(p) and not def.on_bridge(p)
			if blocked and not inside:
				start = xi
				inside = true
			elif not blocked and inside:
				inside = false
				var w := (xi - start) * CELL
				var barrier := Build.collider(root, Vector3(w, 4.0, CELL), Vector3(start * CELL + w * 0.5, 2.0, (zi + 0.5) * CELL))
				# 只限制角色走入水／裂谷；空氣中的法術不撞這道隱形牆。
				barrier.set_meta("spell_passthrough", true)


## R = 路面、G = 裸土與踩踏、B = 鄰區路肩的土層、A = 路口與交叉處強度（0 表示原地表）。
## 踩踏只發生在路面以內，那裡裸土必為 1，所以 G 的下半段記裸土、上半段記踩踏，線性過濾也不會混淆。
static func mask_image(def: SceneDef) -> Image:
	var res := 384 if def.world_size > 100.0 else 256
	var img := Image.create(res, res, false, Image.FORMAT_RGBA8)
	for y in res:
		for x in res:
			var p := Vector2((x + 0.5) / res - 0.5, (y + 0.5) / res - 0.5) * def.world_size
			img.set_pixel(x, y, Color(def.path_at(p), (def.dirt_at(p) + def.wear_at(p)) * 0.5, 0.0, 0.0))
	Biome.paint_mask(img, def)
	return img


## 背景台地：畫面深處一層一層墊高，上面種針葉林，擋住地平線。
static func _terrace(root: Node3D, def: SceneDef, rng: RandomNumberGenerator, layer: int) -> void:
	var b: Dictionary = def.backdrop
	var cliff := Mats.tri("stone_wall", b["cliff_tint"], 0.95, 1.5)
	var top := Mats.tri(b["top"])
	var snow: bool = b.get("snow", false)
	var z_push := maxf(0.0, def.play_half.y - 19.0) + (4.0 if def.river_side < 0 else 0.0)
	var x_span := maxf(70.0, def.play_half.x + 42.0)
	var steps := [
		{"z": -27.0 - z_push, "h": 2.0, "depth": 10.0},
		{"z": -35.0 - z_push, "h": 4.5, "depth": 12.0},
		{"z": -46.0 - z_push, "h": 8.0, "depth": 20.0},
	]
	var st: Dictionary = steps[layer]
	var z: float = st["z"]
	var h: float = st["h"]
	var depth: float = st["depth"]
	# 分段錯開，邊緣才不會是一條直線
	var x := -x_span
	while x < x_span:
		var seg := rng.randf_range(7.0, 14.0)
		var zo := snappedf(rng.randf_range(-1.5, 1.5), 0.5)
		var ho := snappedf(rng.randf_range(-0.5, 0.5), 0.25)
		Build.box(root, Vector3(seg, h + ho, depth), Vector3(x + seg * 0.5, (h + ho) * 0.5, z + zo - depth * 0.5), cliff)
		Build.box(root, Vector3(seg + 0.2, 0.3, depth + 0.2), Vector3(x + seg * 0.5, h + ho + 0.1, z + zo - depth * 0.5), top)
		for i in int(seg * 0.5):
			var tint: Color = (b["tree_tint_a"] as Color).lerp(b["tree_tint_b"], rng.randf())
			var tree := TreeBuilder.conifer(rng.randi(), rng.randf_range(1.2, 1.9), tint, snow)
			tree.position = Vector3(x + rng.randf() * seg, h + ho + 0.2, z + zo - rng.randf_range(1.0, depth - 1.0))
			root.add_child(tree)
		x += seg


## 室內的牆：後牆與兩側牆，每隔一段有壁柱；鏡頭那一側不蓋牆。
## 天花板只投影子不顯示，中間留一個洞讓「太陽」變成一道天光。
static func _walls(root: Node3D, def: SceneDef) -> void:
	var b: Dictionary = def.backdrop
	var wall := Mats.tri(b.get("wall", "brick"), b.get("wall_tint", Color.WHITE), 0.95, 1.4)
	var trim := Mats.tri("stone_wall", b.get("trim_tint", Color("#8a8690")), 0.95, 1.4)
	var hx: float = def.play_half.x
	var hz: float = def.play_half.y
	var h: float = b.get("height", 9.0)
	# 北門讓開牆腳與壁柱，靠鏡頭的東門連矮牆也留出缺口。
	var north_doors: Array[Rect2] = []
	var east_doors: Array[Rect2] = []
	for action: String in def.interactions:
		if not def.is_walk_exit(action):
			continue
		var gate := def.exit_point(action)
		match def.exit_normal(action):
			Vector2.UP:
				north_doors.append(Rect2(gate.x - 2.0, -hz, 4.0, 1.0))
			Vector2.RIGHT:
				east_doors.append(Rect2(hx, gate.y - 1.5, 2.0, 3.0))
	Build.box(root, Vector3(hx * 2.0 + 4.0, h, 2.0), Vector3(0, h * 0.5, -hz - 1.0), wall)
	Build.box(root, Vector3(2.0, h, hz * 2.0 + 2.0), Vector3(-hx - 1.0, h * 0.5, 0), wall)
	# 斜俯視時東牆在鏡頭前。通路貼著東岸的房間可把牆切低，仍由上半截投下陰影。
	var east_h: float = b.get("east_height", h)
	for piece in Build.subtract_rects(Rect2(hx, -hz - 1.0, 2.0, hz * 2.0 + 2.0), east_doors):
		Build.box(root, Vector3(2.0, east_h, piece.size.y), Vector3(hx + 1.0, east_h * 0.5, piece.get_center().y), wall)
	if east_h < h:
		var upper := Build.box(root, Vector3(2.0, h - east_h, hz * 2.0 + 2.0), Vector3(hx + 1.0, (east_h + h) * 0.5, 0), wall)
		upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	Build.collider(root, Vector3(hx * 2.0 + 4.0, h, 2.0), Vector3(0, h * 0.5, -hz - 1.0))
	for side: float in [-1.0, 1.0]:
		Build.collider(root, Vector3(2.0, h, hz * 2.0 + 2.0), Vector3(side * (hx + 1.0), h * 0.5, 0))
	# 牆腳與壁柱
	for piece in Build.subtract_rects(Rect2(-hx, -hz, hx * 2.0, 0.4), north_doors):
		Build.box(root, Vector3(piece.size.x, 0.6, 0.4), Vector3(piece.get_center().x, 0.3, -hz + 0.2), trim)
	for x in range(-int(hx) + 3, int(hx), 6):
		if north_doors.any(func(r: Rect2) -> bool: return absf(r.get_center().x - x) < 3.0):
			continue
		Build.box(root, Vector3(1.0, h, 0.6), Vector3(x, h * 0.5, -hz + 0.3), trim)
		Build.box(root, Vector3(1.3, 0.5, 0.9), Vector3(x, 0.25, -hz + 0.45), trim)
		Build.box(root, Vector3(1.3, 0.4, 0.9), Vector3(x, 4.4, -hz + 0.45), trim)
	# 只投影子的天花板：四塊圍出一個天窗
	var hole: Rect2 = b.get("skylight", Rect2(-3, -6, 6, 5))
	var top_y := h + 1.0
	var mat := Mats.flat(Color.BLACK)
	var big := maxf(80.0, maxf(hx, hz) + 52.0)
	var pieces := [
		Rect2(-big, -big, big * 2.0, big + hole.position.y),
		Rect2(-big, hole.end.y, big * 2.0, big - hole.end.y),
		Rect2(-big, hole.position.y, big + hole.position.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, big - hole.end.x, hole.size.y),
	]
	for r in pieces:
		var rect: Rect2 = r
		var c := rect.get_center()
		var mi := Build.box(root, Vector3(rect.size.x, 0.5, rect.size.y), Vector3(c.x, top_y, c.y), mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## 同一個尺寸建立可見岩層和碰撞。河道與裂谷留給 _void_colliders，鏡頭側壓低。
static func _perimeter(root: Node3D, def: SceneDef) -> void:
	var room: bool = def.backdrop.get("kind") == "walls"
	var stone := Mats.tri("stone_wall", def.backdrop.get("cliff_tint", Color("#93898a")))
	var cap := Mats.tri("flagstone" if room else def.backdrop.get("top", "grass_ground"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(def.id + "_rim")
	for normal: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		var tangent := Vector2(absf(normal.y), absf(normal.x))
		var limit := int(tangent.dot(def.play_half))
		var extent := def.play_half.dot(normal.abs())
		# 只為真正通往外緣的道路和橋留缺口，崖壁內的洞門由各自的造景處理。
		var openings: Array[int] = []
		for action: String in def.interactions:
			if not def.is_walk_exit(action) or def.exit_normal(action) != normal:
				continue
			var gate := def.exit_point(action)
			if extent - normal.dot(gate) <= CELL:
				openings.append(roundi(tangent.dot(gate)) - 2)
		var i := -limit
		while i < limit:
			var reach := rng.randi_range(3, 7)
			var crossing := false
			for start in openings:
				if i < start:
					reach = mini(reach, start - i)
				elif i < start + 4:
					crossing = true
					reach = start + 4 - i
					break
			var span := 0
			var origin := normal * extent + tangent * i
			while span < reach and i + span < limit:
				var p := origin + tangent * (span + 0.5) + normal * 0.5
				if def.is_void(p) and not def.on_bridge(p):
					break
				span += 1
			if span == 0:
				i += 1
				continue
			i += span
			if crossing:
				# 路面延伸過門。換區線後只留保護碰撞，避免翻滾或擊退使角色越界。
				if not room or normal == Vector2.DOWN:
					var end := origin + tangent * (span * 0.5) + normal * 0.08
					var size := tangent * span + normal.abs() * 0.16
					Build.collider(root, Vector3(size.x, 2.0, size.y), Vector3(end.x, 1.0, end.y))
				continue
			var low := normal.y > 0
			var height := rng.randf_range(0.55, 0.82) if low else rng.randf_range(1.15, 2.35)
			var depth := rng.randf_range(1.5, 3.5)
			var center := origin + tangent * (span * 0.5) + normal * (depth * 0.5)
			var size := tangent * span + normal.abs() * depth
			var pos := Vector3(center.x, height * 0.5, center.y)
			var dims := Vector3(size.x, height, size.y)
			if room and normal.y <= 0:
				# 已有背牆與側牆。
				continue
			Build.box(root, dims, pos, stone)
			Build.box(root, Vector3(size.x, 0.14, size.y), Vector3(center.x, height + 0.07, center.y), cap)
			Build.collider(root, dims, pos)
			# 拱門附近讓出斜俯視鏡頭到玩家之間的視線。
			var near_gate := false
			for gate: Vector2 in def.interactions.values():
				if center.distance_squared_to(gate) < 81.0:
					near_gate = true
					break
			if not room and not low and not near_gate and span >= 3:
				var tree := TreeBuilder.conifer(rng.randi(), rng.randf_range(0.65, 1.2), def.backdrop["tree_tint_b"], def.backdrop.get("snow", false))
				tree.position = Vector3(center.x, height + 0.14, center.y)
				root.add_child(tree)
