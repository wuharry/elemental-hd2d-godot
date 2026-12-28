class_name SceneDef
extends RefCounted
## 一個場景的定義：資料（路、屋、地面材質）+ populate() 擺放。
## 所有場景都繼承這個，並且只能用共用零件（Mats／Build／*Builder／AmbientLife）組出來，
## 這樣新場景自動沿用同一套像素密度、幾何語彙、光影與鏡頭（BLUEPRINT 第 2–4 節）。
## 座標：X 向右、Z 朝鏡頭（負 Z 是畫面深處）、單位公尺、底層地面在 y = 0。

const SEASONS := ["spring", "summer", "autumn", "winter"]
const SEASON_LABELS := {"spring": "春", "summer": "夏", "autumn": "秋", "winter": "冬"}

const ROOF_BROWN := Color("#6a5146")
const ROOF_DARK := Color("#54433c")
const ROOF_SLATE := Color("#56627a")
const ROOF_RED := Color("#93503c")
const ROOF_SNOW := Color("#e9eef8")

var id := ""
var title := ""
var season := "summer"
## 固定氣候區仍要知道相鄰地圖的季節，供交界地表與野花取樣。
var world_season := "summer"
var supports_seasons := false
var world_size := 96.0
var player_start := Vector3.ZERO
## 小房間可限制鏡頭跟隨的範圍，保留原有鏡距、視角與景深。
var camera_limit := Vector2.INF
## 玩家可站立並觸發互動的位置（XZ，公尺），也供場景擺件與傳送落點共用。
var interactions: Dictionary = {}
## 樓上房門沿用門前站位，狹窄的迴廊不能再往外退 2.65 m。
var landing_heights: Dictionary[String, float] = {}
## 狹窄入口可指定沿路往場內的方向，其他入口預設朝出生點。
var entry_directions: Dictionary[String, Vector2] = {}
## 崖壁、洞口等邊界早於矩形外框的地方，指定實際門檻。interactions 保留造景和回程站位。
var walk_thresholds: Dictionary[String, Vector2] = {}
## 捷徑的門檻（面朝 +Z），互動與落地在門外。吊籠井下挖，仍保留防墜碰撞。
var shortcut_id := ""
var threshold := Vector2.ZERO
var shortcut_target := ""
var shortcut_open := false
var shaft := Rect2()
## 拱心石碑／遠征界碑座標（key -> 碑座中心 XZ；玩家站在 +Z 1.45m 處互動）。
var archstones: Dictionary[String, Vector2] = {}
var archstones_open: Dictionary[String, bool] = {}
## 元素 ID → 祭壇前的可互動站位（XZ）。
var element_altars: Dictionary[int, Vector2] = {}
## 訓練場資料；由 SpellRuntime 建立有狀態的木樁與控制台。
var training_targets: Array[Vector2] = []
var training_turret := Vector2.INF
## 場景元素環境互動點（水窪導電／結冰、引路火盆點燃／熄滅、魔晶霜簇破除、木箱引燃、熔岩裂口凝殼），由 SpellRuntime 管理動態狀態。
var env_props: Array[Dictionary] = []
## 遭遇以 kind、pos、level、facing 定義。預設獨行站崗，僅具名群組能指定巡邏、通報與後備。
var encounters: Array[Dictionary] = []
## 玩家可走的範圍（中心 0,0）。
var play_half := Vector2(30.0, 17.0)

## 路：每條是 {pts: 折線, width: 路寬}。
var paths: Array = []
## 裸土圓：{c: 中心, r: 半徑}
var dirt_spots: Array = []
## 房屋設定（HouseBuilder.build 的參數 + pos／rot）。GameWorld 會自動蓋。
var houses: Array = []
## 水池：Rect2(x, z, 寬, 深)。不長草、不能走。
var ponds: Array = []
## 架在空洞（河、裂谷、水道）上的橋面：Rect2。橋面範圍內可以走。
var bridges: Array = []

## 地面三層 + 側面的貼圖與色調。貼圖名稱對應 assets/textures/。
var ground := {
	"base": "grass_ground", "base_tint": Color.WHITE,
	"dirt": "dirt", "dirt_tint": Color.WHITE,
	"path": "cobble", "path_tint": Color.WHITE,
	"side": "stone_wall", "side_tint": Color("#a8a294"),
}
## 花草數量與草色（三個顏色之間依位置混合）。
var grass_count := 42000
var flower_count := 7000
var grass_tints := [Color("#9cc67c"), Color("#dcf0b4"), Color("#f0e69a")]
## 草叢圖集（assets/textures/ 裡 32x16、兩格的那種）。秋季用 grass_tuft_autumn、雪地用 grass_tuft_frost。
var grass_atlas := "grass_tuft"
## 花朵圖集（assets/textures/ 裡 64x16、四格）。
var flower_atlas := "flowers"
## 外圍背景：terraces（台地 + 針葉林）、walls（室內牆）、none。
var backdrop := {"kind": "terraces", "cliff_tint": Color("#a8a294"), "top": "grass_ground", "tree_tint_a": Color("#9fc08a"), "tree_tint_b": Color("#6f9a72"), "snow": false}
## 核心區以外要不要鋪地（室內場景不鋪，外面就是一片黑）。
var outer_ground := true
## 會動的東西的開關與數量（BLUEPRINT A10：每個場景至少要有四種）。
var ambient := {"dust": true, "fireflies": true, "clouds": true, "birds": 5, "snow": false}
## 場景的光影微調以 id 對應 TimeOfDay.PRESETS.scene_overrides，不在這裡另放數值。


const GUEST_ROOMS := ["inn_west", "inn_middle", "inn_east"]
const SHOPS := ["tavern", "tailor", "apothecary", "bakery", "dyeworks", "clocktower"] + GUEST_ROOMS


## 一般路口和橋直接走過去。店屋、井梯、職業結界、符文門及已開通的機關仍由玩家操作。
func is_walk_exit(action: String) -> bool:
	if not action.begins_with("go_") or not interactions.has(action):
		return false
	var target := action.trim_prefix("go_")
	const MANUAL := ["workshop", "shadow_court", "ash_foundry"] + SHOPS
	return target != shortcut_target and id not in MANUAL and target not in MANUAL \
		and not (id == "village" and target == "sewer" or id == "sewer" and target == "village")


func exit_normal(action: String) -> Vector2:
	if walk_thresholds.has(action):
		return -entry_directions[action].normalized()
	var gate: Vector2 = interactions[action]
	var gap := play_half - gate.abs()
	return Vector2(signf(gate.x), 0) if gap.x < gap.y else Vector2(0, signf(gate.y))


func exit_point(action: String) -> Vector2:
	if walk_thresholds.has(action):
		return walk_thresholds[action]
	var gate: Vector2 = interactions[action]
	var normal := exit_normal(action)
	# 留下角色碰撞半徑與一步的餘量，避免必須頂著邊界才會觸發。
	return gate + normal * (play_half.dot(normal.abs()) - 0.65 - gate.dot(normal))


func define_shortcut(key: String, edge: Vector2, inward := Vector2.DOWN) -> void:
	shortcut_id = key
	threshold = edge
	var ends: Array = WorldRoutes.LINKS[key]
	assert(id in ends)
	shortcut_target = ends[1] if id == ends[0] else ends[0]
	entry_directions["go_" + shortcut_target] = inward
	if key in WorldRoutes.HOISTS:
		shaft = Rect2(edge - Vector2(2, 2), Vector2(4, 2))


func define_archstone(key: String, stone_pos: Vector2, inward := Vector2.DOWN) -> void:
	assert(WorldRoutes.ARCHSTONES.has(key))
	archstones[key] = stone_pos
	entry_directions["warp_" + key] = inward
	entry_directions["attune_" + key] = inward
	entry_directions["warp_nexus"] = inward


func apply_routes(routes: WorldRoutes) -> void:
	if not shortcut_id.is_empty():
		var point := threshold + Vector2(0, 0.85)
		var unlock := "unlock_" + shortcut_id
		var travel := "go_" + shortcut_target
		interactions.erase(unlock)
		interactions.erase(travel)
		shortcut_open = routes != null and routes.is_open(shortcut_id)
		if shortcut_open:
			interactions[travel] = point
		elif id == WorldRoutes.LINKS[shortcut_id][0]:
			interactions[unlock] = point
	for key: String in archstones:
		var stand := archstones[key] + Vector2(0, 1.45)
		var active := routes != null and routes.is_open(key)
		archstones_open[key] = active
		if id == "astral_nexus":
			interactions.erase("warp_" + key)
			interactions.erase("inspect_" + key)
			interactions[("warp_" if active else "inspect_") + key] = stand
		else:
			interactions.erase("attune_" + key)
			interactions.erase("warp_nexus")
			interactions["warp_nexus" if active else ("attune_" + key)] = stand


## 套用季節設定（支援四季的場景覆寫此函式）。預設保持夏季基準。
func apply_season(season_name: String) -> void:
	if SEASONS.has(season_name):
		season = season_name


## 這個點是不是空洞（河、裂谷、水道、室外）。空洞不鋪地、不能走、不長草。
func is_void(p: Vector2) -> bool:
	return shaft.has_point(p) or (river_side != 0 and absf(p.y - river_center()) < 4.0)


## 南北兩岸共用八公尺寬河道。走過橋心後，在可走邊界前換區。
var river_side := 0


func river_center() -> float:
	return river_side * (play_half.y - 1.0)


func river_crossing(action: String, x: float) -> void:
	var center := Vector2(x, river_center())
	bridges.append(Rect2(center - Vector2(2, 4), Vector2(4, 8)))
	interactions[action] = center - Vector2(0, river_side * 0.6)


## 擺放這個場景特有的東西。用 world 提供的 place／tree／scatter 等方法。
func populate(_world: GameWorld) -> void:
	pass


## 大場景可按原本的擺放順序切段，預載時才分到不同幀。
func placement_steps() -> Array[Callable]:
	return [populate]


## 地面遮罩和花草會取樣數十萬次。格子只篩掉範圍外的物件，格內仍用原座標算精確距離。
class TerrainCell:
	var roads: Array[Dictionary] = []
	var soil: Array[Dictionary] = []
	var buildings: Array[Dictionary] = []


const CELL_SIZE := 4.0
const DIRT_REACH := 1.3
const HOUSE_MARGIN := 0.4
var _terrain: Dictionary[Vector2i, TerrainCell] = {}
var _terrain_ready := false
var _sample_pos := Vector2.INF
var _sample_cell: TerrainCell
var _sample_path := 0.0
var _sample_dirt := 0.0
var _sample_wear := 0.0


## 路徑、裸土與房屋定案後建立。重新編排這三份資料時也要重建。
func prepare_terrain() -> void:
	_terrain.clear()
	_sample_pos = Vector2.INF
	for path: Dictionary in paths:
		var pts: Array = path["pts"]
		var width: float = path["width"]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var segment := {"pts": [a, b], "width": width}
			for cell in _cells_in(Rect2(a, b - a).abs().grow(width * 0.5 + DIRT_REACH)):
				cell.roads.append(segment)
	for spot: Dictionary in dirt_spots:
		_index_soil(spot["c"], spot["r"] - 0.8, spot["r"] + 0.4)
	for h: Dictionary in houses:
		var c: Vector2 = h["pos"]
		var half := Vector2(h["w"] * 0.5 + HOUSE_MARGIN + 0.2, h["d"] * 0.5 + HOUSE_MARGIN + 0.2)
		for cell in _cells_in(Rect2(c, Vector2.ZERO).grow(half.length())):
			cell.buildings.append(h)
		if not h.get("shed", false):
			var door := c + Vector2(0, h["d"] * 0.5 + 0.9).rotated(-deg_to_rad(h["rot"]))
			_index_soil(door, 0.5, 1.6)
	_terrain_ready = true


func _index_soil(center: Vector2, inner: float, outer: float) -> void:
	var spot := {"c": center, "inner": inner, "outer": outer}
	for cell in _cells_in(Rect2(center, Vector2.ZERO).grow(outer)):
		cell.soil.append(spot)


func _cells_in(bounds: Rect2) -> Array[TerrainCell]:
	var cells: Array[TerrainCell] = []
	# 粗篩保留 1 mm 餘裕，避免向量運算捨入後略過剛好貼在格線上的邊緣。
	bounds = bounds.grow(0.001)
	var start := Vector2i((bounds.position / CELL_SIZE).floor())
	var end := Vector2i((bounds.end / CELL_SIZE).floor())
	for y in range(start.y, end.y + 1):
		for x in range(start.x, end.x + 1):
			var key := Vector2i(x, y)
			if not _terrain.has(key):
				_terrain[key] = TerrainCell.new()
			cells.append(_terrain[key])
	return cells


## 到最近一條路中心線的距離，以及那條路的寬度。遠離道路的樹木擺放仍需全圖最近距離。
func path_info(p: Vector2, roads: Array = paths) -> Vector2:
	var best := 1e9
	var best_w := 2.0
	for path: Dictionary in roads:
		var pts: Array = path["pts"]
		var w: float = path["width"]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var ab := b - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d := p.distance_to(a + ab * t) - w * 0.5
			if d < best:
				best = d
				best_w = w
	return Vector2(best + best_w * 0.5, best_w)


## 遮罩的紅綠兩層、草的生長資格與密度都會連續查同一點。每個 SceneDef 只留上一次取樣。
func _sample_ground(p: Vector2) -> void:
	if not _terrain_ready:
		prepare_terrain()
	_sample_pos = p
	_sample_cell = _terrain.get(Vector2i((p / CELL_SIZE).floor()))
	_sample_path = 0.0
	_sample_dirt = 0.0
	_sample_wear = 0.0
	if not _sample_cell:
		return
	if not _sample_cell.roads.is_empty():
		var info := path_info(p, _sample_cell.roads)
		_sample_path = 1.0 - smoothstep(info.y * 0.5 - 0.5, info.y * 0.5 + 0.5, info.x)
		_sample_dirt = 1.0 - smoothstep(info.y * 0.5 + 0.2, info.y * 0.5 + DIRT_REACH, info.x)
		_sample_wear = clampf(1.0 - info.x / (info.y * 0.5), 0.0, 1.0)
	for spot in _sample_cell.soil:
		_sample_dirt = maxf(_sample_dirt, 1.0 - smoothstep(spot["inner"], spot["outer"], p.distance_to(spot["c"])))


## 路面覆蓋率 0..1（1 = 路中央）。
func path_at(p: Vector2) -> float:
	if _sample_pos != p:
		_sample_ground(p)
	return _sample_path


## 裸土覆蓋率 0..1：路的兩側 + 裸土圓 + 每間屋子門口。
func dirt_at(p: Vector2) -> float:
	if _sample_pos != p:
		_sample_ground(p)
	return _sample_dirt


## 路面踩踏程度 0..1：路中央走的人最多，越靠路緣越少。
func wear_at(p: Vector2) -> float:
	if _sample_pos != p:
		_sample_ground(p)
	return _sample_wear


func in_pond(p: Vector2, margin: float = 0.0) -> bool:
	for r in ponds:
		if (r as Rect2).grow(margin).has_point(p):
			return true
	return false


func in_house(p: Vector2, margin: float = HOUSE_MARGIN) -> bool:
	if houses.is_empty():
		return false
	var candidates := houses
	if margin <= HOUSE_MARGIN:
		if _sample_pos != p:
			_sample_ground(p)
		if not _sample_cell:
			return false
		candidates = _sample_cell.buildings
	for h: Dictionary in candidates:
		var c: Vector2 = h["pos"]
		var half := Vector2(h["w"] * 0.5 + margin + 0.2, h["d"] * 0.5 + margin + 0.2)
		var local := (p - c).rotated(deg_to_rad(h["rot"]))
		if absf(local.x) < half.x and absf(local.y) < half.y:
			return true
	return false


func on_bridge(p: Vector2) -> bool:
	for r in bridges:
		if (r as Rect2).has_point(p):
			return true
	return false


## 空洞邊緣往外 margin 公尺內也算（花草不要長到懸在半空）。
func near_void(p: Vector2, margin: float) -> bool:
	return is_void(p) or is_void(p + Vector2(margin, 0)) or is_void(p - Vector2(margin, 0)) or is_void(p + Vector2(0, margin)) or is_void(p - Vector2(0, margin))


## 這個點能不能長花草。場景可以覆寫（例如地下城只在苔蘚區長）。
func can_grow(p: Vector2) -> bool:
	if dirt_at(p) > 0.45 or in_pond(p, 0.35) or in_house(p) or near_void(p, 0.3):
		return false
	return true


## 這個點的草有多密（0..1）。預設靠近路與裸土就稀疏；場景可以覆寫。
func grow_density(p: Vector2) -> float:
	return 1.0 - clampf(dirt_at(p) * 1.6, 0.0, 1.0)
