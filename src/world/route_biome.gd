extends RefCounted
## 路面和植被使用同一扇門、同一側向距離。只讀鄰區定義，不建立第二套世界節點。

const REACH := 11.0
const CORE := 4.5
const WIDTH := 7.5
const CACHE := &"route_biomes"
const MAX_EXITS := 4
const LAYERS := ["base", "dirt", "path"]
const TILES := ["grass_ground", "grass_ground_spring", "grass_ground_autumn", "snow",
	"dirt", "cobble", "brick", "flagstone", "stone_wall"]
static var _colors: Texture2DArray
static var _normals: Texture2DArray


static func blend(inward: float, side: float) -> float:
	return (1.0 - smoothstep(0.0, REACH, absf(inward))) * (1.0 - smoothstep(CORE, WIDTH, absf(side)))


static func half_width(def: SceneDef, action: String, other: SceneDef) -> float:
	var a := def.path_info(def.exit_point(action)).y
	var b := other.path_info(other.exit_point("go_" + def.id)).y
	return (a + b) * 0.25


## GroundBuilder.material 先在主執行緒建立，之後取樣執行緒只讀這一份。
## 直接在主執行緒呼叫花草或地面取樣時也能走相同的初始化。
static func routes(def: SceneDef) -> Array[Dictionary]:
	if def.has_meta(CACHE):
		return def.get_meta(CACHE)
	var edges: Array[Dictionary] = []
	if not Thread.is_main_thread():
		return edges
	for action: String in def.interactions:
		if not def.is_walk_exit(action):
			continue
		var target := action.trim_prefix("go_")
		if target not in Scenes.LIST:
			continue
		var other := Scenes.make(target, def.world_season)
		var back := "go_" + def.id
		if not other.is_walk_exit(back):
			continue
		edges.append({
			"action": action, "gate": def.exit_point(action), "normal": def.exit_normal(action),
			"other": other, "other_gate": other.exit_point(back), "other_normal": other.exit_normal(back),
			"half_width": half_width(def, action, other),
		})
	def.set_meta(CACHE, edges)
	return edges


## 重用原始 64×64 貼圖與法線。所有區共用兩份陣列，避免每個出口重傳六張貼圖。
static func _tiles(normal: bool) -> Texture2DArray:
	var images: Array[Image] = []
	for name: String in TILES:
		var tex := Mats.normal_or_flat(name) if normal else Mats.tex(name)
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		if img.get_size() == Vector2i.ONE:
			img.resize(64, 64, Image.INTERPOLATE_NEAREST)
		img.convert(Image.FORMAT_RGBA8)
		if not img.has_mipmaps():
			img.generate_mipmaps(normal)
		images.append(img)
	var atlas := Texture2DArray.new()
	var err := atlas.create_from_images(images)
	assert(err == OK)
	return atlas


static func configure(mat: ShaderMaterial, def: SceneDef) -> void:
	var edges := routes(def)
	if edges.is_empty():
		return
	assert(edges.size() <= MAX_EXITS)
	if not _colors:
		_colors = _tiles(false)
		_normals = _tiles(true)
	var gates := PackedVector4Array()
	var targets := PackedVector4Array()
	var layers := PackedVector4Array()
	var settings := PackedVector4Array()
	gates.resize(MAX_EXITS)
	targets.resize(MAX_EXITS)
	settings.resize(MAX_EXITS)
	layers.resize(MAX_EXITS * LAYERS.size())
	for i in edges.size():
		var edge := edges[i]
		var other: SceneDef = edge.other
		var g := other.ground
		gates[i] = Vector4(edge.gate.x, edge.gate.y, edge.normal.x, edge.normal.y)
		targets[i] = Vector4(edge.other_gate.x, edge.other_gate.y, edge.other_normal.x, edge.other_normal.y)
		# 兩端都用按 ID 排序後的第一區決定斑塊與濕地的像素座標。
		settings[i] = Vector4(edge.half_width, 1.0 if def.id < other.id else -1.0,
			g.get("base_roughness", 1.0), g.get("path_roughness", 0.78))
		for j in LAYERS.size():
			var key: String = LAYERS[j]
			var tile := TILES.find(g[key])
			assert(tile >= 0)
			var tint := (g[key + "_tint"] as Color).srgb_to_linear()
			layers[i * LAYERS.size() + j] = Vector4(tint.r, tint.g, tint.b, tile)
	mat.set_shader_parameter("route_colors", _colors)
	mat.set_shader_parameter("route_normals", _normals)
	mat.set_shader_parameter("route_gates", gates)
	mat.set_shader_parameter("route_targets", targets)
	mat.set_shader_parameter("route_layers", layers)
	mat.set_shader_parameter("route_settings", settings)
	mat.set_shader_parameter("route_extent", Vector3(REACH, CORE, WIDTH))


## 風峽和根窟有兩條垂直的通道相接，優先沿各自路心延伸。權重相當的窄帶露出本區地表。
static func _priority(inward: float, side: float) -> float:
	return blend(inward, side) / (1.0 + 9.0 * side * side)


## 只走訪路口前的小矩形。投影對面的路肩，保留霜林、鐘樓等區域的局部積雪分布。
static func paint_mask(img: Image, def: SceneDef) -> void:
	var edges := routes(def)
	var res := img.get_width()
	var center := Vector2.ONE * res * 0.5
	var ppm := res / def.world_size
	for i in edges.size():
		var edge := edges[i]
		var gate: Vector2 = edge.gate
		var n: Vector2 = edge.normal
		var other: SceneDef = edge.other
		var back: Vector2 = edge.other_normal
		var strip := Rect2(gate - n * REACH, n * (REACH + 1.0)).abs()
		var pad := n.orthogonal().abs() * WIDTH
		var lo := Vector2i(((strip.position - pad) * ppm + center).floor()).max(Vector2i.ZERO)
		var hi := Vector2i(((strip.end + pad) * ppm + center).ceil()).min(Vector2i.ONE * res)
		for y in range(lo.y, hi.y):
			for x in range(lo.x, hi.x):
				var p := (Vector2(x + 0.5, y + 0.5) - center) / ppm
				if def.is_void(p) or def.on_bridge(p) or def.in_pond(p):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
					continue
				var side := (p - gate).dot(n.orthogonal())
				var inward := (gate - p).dot(n)
				var sample := img.get_pixel(x, y)
				var marker := i
				var strength := 1.0
				if sample.a > 0.0:
					var index := roundi(sample.a * 255.0) >> 6
					var prev := edges[index]
					var d: Vector2 = p - prev.gate
					var a := _priority(d.dot(prev.normal), d.dot(prev.normal.orthogonal()))
					var b := _priority(inward, side)
					strength = smoothstep(0.0, 0.7, absf(a - b) / maxf(maxf(a, b), 0.000001))
					if a > b:
						marker = index
				if marker == i:
					var q: Vector2 = edge.other_gate - back * absf(inward) - back.orthogonal() * side
					sample.b = other.dirt_at(q)
				# A 高兩位記路口，低六位記交叉處強度。零留給非路口。
				sample.a = ((marker << 6) + 1 + roundi(strength * 62.0)) / 255.0
				img.set_pixel(x, y, sample)
