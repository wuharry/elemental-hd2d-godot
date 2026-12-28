extends Node
## 播放器掛在 Main 下，換區或換季重建 GameWorld 時保留播放進度。
const Village := preload("res://src/world/scenes/village_scene.gd")
const Forest := preload("res://src/world/scenes/forest_scene.gd")
const Dungeon := preload("res://src/world/scenes/dungeon_scene.gd")
const Falls := preload("res://src/world/scenes/falls_scene.gd")
const Quay := preload("res://src/world/scenes/dye_quay_scene.gd")
const Dyeworks := preload("res://src/world/scenes/dyeworks_scene.gd")
const Hollow := preload("res://src/world/scenes/root_hollow_scene.gd")
const CLIPS := {
	"water": preload("res://assets/audio/quay_water.ogg"),
	"wheel": preload("res://assets/audio/quay_wheel.ogg"),
	"wind": preload("res://assets/audio/gorge_wind.ogg"),
	"air": preload("res://assets/audio/hollow_air.ogg"),
	"drips": preload("res://assets/audio/hollow_drips.ogg"),
	"birds": preload("res://assets/audio/canopy_birds.ogg"),
	"leaves": preload("res://assets/audio/leaf_rustle.ogg"),
	"crickets": preload("res://assets/audio/summer_crickets.ogg"),
	"rain": preload("res://assets/audio/forest_rain.ogg"),
	"roar": preload("res://assets/audio/falls_roar.ogg"),
	"stove": preload("res://assets/audio/inn_stove.ogg"),
}
# 峰值留給腳步、機關和警戒鈴。下方位置權重在線性音量上插值。
const TRIM_DB := {
	"water": -11.0, "wheel": -10.0, "wind": -6.5, "air": -10.0, "drips": -10.0,
	"birds": -8.0, "leaves": -10.0, "crickets": -12.0, "rain": -10.0, "roar": -8.0,
	"stove": -8.0,
}
const SEASON := {
	"spring": {"birds": 1.0, "leaves": 0.65, "crickets": 0.25, "wind": 0.0},
	"summer": {"birds": 0.78, "leaves": 0.8, "crickets": 1.0, "wind": 0.0},
	"autumn": {"birds": 0.43, "leaves": 1.0, "crickets": 0.35, "wind": 0.16},
	"winter": {"birds": 0.16, "leaves": 0.09, "crickets": 0.0, "wind": 0.32},
}
const BIRD_ACTIVITY := {"morning": 1.0, "day": 0.78, "dusk": 0.35, "night": 0.0}
const CRICKET_ACTIVITY := {"morning": 0.0, "day": 0.0, "dusk": 0.46, "night": 1.0}
const SHRINE_GATE := {"birds": 0.85, "leaves": 0.78, "water": 0.18}
# 每條路只定義一次，兩端共用。季節不同的山口與洞口朝風、水、洞響過渡。
const CROSSINGS := [
	["village", "market", {"birds": 0.59, "leaves": 0.68}],
	["village", "plaza", {"birds": 0.44, "leaves": 0.42, "water": 0.69}],
	["market", "plaza", {"water": 0.64}],
	["plaza", "falls", {"birds": 0.54, "leaves": 0.54, "water": 0.51}],
	["falls", "forest", {"birds": 0.63, "leaves": 0.86, "water": 0.34, "roar": 0.36}],
	["market", "dye_quay", {"water": 0.55}],
	["dye_quay", "wind_gorge", {"water": 0.54, "wind": 0.52}],
	["wind_gorge", "root_hollow", {"wind": 0.48, "air": 0.72, "drips": 0.27}],
	["root_hollow", "sewer", {"air": 0.61, "drips": 0.44}],
	["wind_gorge", "storm_terrace", {"wind": 0.79}],
	["forest", "astral_nexus", {"wind": 0.56, "water": 0.25}],
	["forest", "frost_pass", {"wind": 0.42, "air": 0.11}],
	["frost_pass", "snow", {"wind": 0.68}],
	["frost_pass", "frost_belfry", {"wind": 0.86}],
	["snow", "frost_belfry", {"wind": 0.91}],
	["snow", "cavern_entry", {"wind": 0.55, "air": 0.36}],
	["cavern_entry", "prism_vault", {"air": 0.69, "drips": 0.32}],
	["prism_vault", "root_hollow", {"air": 0.82, "drips": 0.44}],
	["cavern_entry", "dungeon", {"air": 0.7, "drips": 0.22}],
	["dungeon", "sunken_crypt", {"air": 0.82, "drips": 0.58, "water": 0.32}],
	["dungeon", "lava_mine", {"air": 0.76, "stove": 0.35}],
	["root_hollow", "sunken_crypt", {"air": 0.82, "drips": 0.58, "water": 0.32}],
]
const SILENCE := 0.0001

var _voices: Dictionary[String, AudioStreamPlayer] = {}
var _neighbors := {}


func _init() -> void:
	var stove: AudioStreamOggVorbis = CLIPS.stove
	stove.loop = true
	for edge: Array in CROSSINGS:
		for i in 2:
			if not _neighbors.has(edge[i]):
				_neighbors[edge[i]] = {}
			_neighbors[edge[i]]["go_" + edge[1 - i]] = edge[2]


func update_mix(scene: SceneDef, position: Vector3, delta: float, sky: TimeOfDay = null) -> void:
	var targets := _levels(scene, Vector2(position.x, position.z), sky)
	# 旅店每層只啟用一座爐。依實際爐火位置衰減，包含玩家登上迴廊的高度。
	if scene.id == "tavern" or scene.id in SceneDef.GUEST_ROOMS:
		var stove := get_tree().get_first_node_in_group("interactive_hearths") as Build.HearthGlow
		if stove and stove.is_visible_in_tree():
			var distance := position.distance_to(stove.to_global(stove.source))
			targets.stove = lerpf(0.95, 0.15, smoothstep(1.4, 10.5, distance))
	if _voices.is_empty() and targets.is_empty():
		return
	# 同步載入地形後的首幀可能很長，限制單幀增益變化，避免硬切。
	var blend := 1.0 - exp(-3.0 * minf(delta, 0.05))
	for key: String in CLIPS:
		var target: float = targets.get(key, 0.0) * db_to_linear(TRIM_DB[key])
		var voice: AudioStreamPlayer = _voices.get(key)
		if not voice:
			if target <= SILENCE:
				continue
			voice = AudioStreamPlayer.new()
			voice.stream = CLIPS[key]
			voice.volume_linear = SILENCE
			add_child(voice)
			_voices[key] = voice
			voice.play()
		# 澆水時跟著爐光快速收掉爆裂聲。重燃仍使用正常的淡入。
		var snuff := key == "stove" and target == 0.0
		var gain := lerpf(voice.volume_linear, target, 1.0 - exp(-24.0 * delta) if snuff else blend)
		if gain <= SILENCE:
			voice.stop()
			voice.queue_free()
			_voices.erase(key)
		else:
			voice.volume_linear = gain


func _levels(scene: SceneDef, at: Vector2, sky: TimeOfDay = null) -> Dictionary:
	var mix := {}
	match scene.id:
		"village":
			var fountain := 1.0 - smoothstep(2.0, 10.0, at.distance_to(Village.FOUNTAIN))
			var river := 1.0 - smoothstep(4.0, 15.0, absf(at.y - scene.river_center()))
			var trees := smoothstep(8.0, 26.0, at.length())
			mix = {"birds": 0.8, "leaves": lerpf(0.32, 0.77, trees), "water": maxf(0.47 * fountain, 0.64 * river)}
			_gate(mix, at, scene.interactions.to_altar, SHRINE_GATE)
		"forest":
			var bank := _river_distance(at)
			var cascade := 1.0 - smoothstep(3.0, 17.0, at.distance_to(Forest.WATERFALL))
			mix = {"birds": 1.0, "leaves": 1.0, "roar": 0.65 * cascade,
				"water": 0.83 * (1.0 - smoothstep(Forest.RIVER_HALF, 13.0, bank))}
			# 往村莊從傳送門出發，來程則落在土祭壇，兩端都要保留門口的聲音。
			var approach := Geometry2D.get_closest_point_to_segment(at, scene.interactions.to_village,
				scene.element_altars[Elements.Type.EARTH])
			_gate(mix, at, approach, SHRINE_GATE, 7.5)
		"snow":
			# 只在兩座跨谷橋附近迎風，往兩岸屋舍走就聽不見。
			var gap := INF
			for bridge: Rect2 in scene.bridges:
				gap = minf(gap, at.distance_to(bridge.get_center()))
			if gap < 15.0:
				mix.wind = 0.82 * (1.0 - smoothstep(1.8, 15.0, gap))
		"dungeon":
			# 主渠沿東西向穿過第一座石橋，兩道副渠在上游匯入。
			var channel := absf(at.y - scene.bridges[0].get_center().y)
			for side: Rect2 in Dungeon.SIDE_CHANNELS:
				var nearest := Vector2(side.get_center().x, clampf(at.y, side.position.y, side.end.y))
				channel = minf(channel, at.distance_to(nearest))
			if channel < 4.0:
				mix.water = 0.62 * (1.0 - smoothstep(1.0, 4.0, channel))
			for mouth: Vector2 in Dungeon.SLUICES:
				var gap := at.distance_to(mouth)
				if gap < 6.5:
					mix.roar = 0.38 * (1.0 - smoothstep(1.25, 6.5, gap))
		"astral_nexus":
			var hearth := 1.0 - smoothstep(2.5, 13.0, at.length())
			mix = {"wind": lerpf(0.66, 0.38, hearth), "water": 0.34 * hearth}
		"frost_belfry":
			var west_rim := 1.0 - smoothstep(4.0, 22.0, at.distance_to(Vector2(-28.0, -4.0)))
			mix = {"wind": lerpf(0.52, 0.96, west_rim)}
		"sunken_crypt":
			mix = {"air": 0.88, "drips": 0.62, "water": 0.45}
		"falls":
			var pool := at.distance_to(Falls.WATERFALL)
			var downstream := smoothstep(4.0, 25.0, pool)
			mix = {"roar": lerpf(1.0, 0.07, downstream), "birds": lerpf(0.32, 0.83, downstream),
				"leaves": lerpf(0.38, 0.9, downstream),
				"water": 0.68 * (1.0 - smoothstep(Falls.CHANNEL.size.x * 0.5, 15.0, absf(at.x)))}
		"dye_quay":
			mix.water = lerpf(1.0, 0.42, smoothstep(3.0, 18.0, absf(at.x)))
			mix.wheel = 1.0 - smoothstep(4.0, 17.0, at.distance_to(Quay.MILL))
		"dyeworks":
			var mill := 1.0 - smoothstep(1.6, 11.0, at.distance_to(Dyeworks.MILL))
			mix = {"water": lerpf(0.2, 0.62, mill), "wheel": lerpf(0.24, 0.74, mill)}
		"wind_gorge":
			var shelter := smoothstep(5.0, 20.0, absf(at.x))
			mix.wind = lerpf(1.0, 0.54, shelter)
			mix.water = lerpf(0.26, 0.0, shelter)
		"root_hollow":
			mix.air = 1.0
			mix.drips = lerpf(1.0, 0.22, smoothstep(4.0, 15.0, at.distance_to(Hollow.DRIP_CENTER)))
	var closest := ""
	var gap := INF
	for action: String in _neighbors.get(scene.id, {}):
		if scene.interactions.has(action):
			var distance := at.distance_to(scene.interactions[action])
			if distance < gap:
				gap = distance
				closest = action
	# 重疊路口只採用最近的一個，避免另一條路覆蓋橋頭。
	var reach := 7.5 if scene.id == "sewer" else 12.0
	if gap < reach:
		var shared: Dictionary = _neighbors[scene.id][closest]
		var gate: Vector2 = scene.interactions[closest]
		var inner := 4.8 if scene.river_side != 0 and scene.on_bridge(gate) else 3.1
		# 門樓和真正分界有一小段距離，門外這幾步不應再淡回原場景。
		if scene.is_walk_exit(closest):
			gate = Geometry2D.get_closest_point_to_segment(at, gate, scene.exit_point(closest))
		_gate(mix, at, gate, shared, reach, inner)
	if scene.supports_seasons and (sky or not mix.is_empty()):
		_apply_weather(mix, scene.season, sky)
	return mix


func _river_distance(at: Vector2) -> float:
	var distance := INF
	for i in Forest.RIVER.size() - 1:
		var closest := Geometry2D.get_closest_point_to_segment(at, Forest.RIVER[i], Forest.RIVER[i + 1])
		distance = minf(distance, at.distance_to(closest))
	return distance


## 自然時鐘下沿用天空的混合進度。手動驗收仍可直接聽各時段的音量。
func _activity(levels: Dictionary, sky: TimeOfDay) -> float:
	if sky and sky.cycle_active:
		return lerpf(levels[sky.cycle_from], levels[sky.cycle_to], sky.cycle_weight)
	return levels[sky.current if sky else "day"]


## 四季區共用實際雨雪強度。保留橋頭與山口的風，鳥蟲只出現在有林葉聲的地方。
func _apply_weather(mix: Dictionary, season: String, sky: TimeOfDay) -> void:
	var profile: Dictionary = SEASON[season]
	var rain := sky.rain_intensity if sky else 0.0
	var snow := sky.snow_intensity if sky else 0.0
	if mix.has("leaves"):
		var calm := 1.0 - maxf(rain, snow)
		mix.crickets = mix.leaves * profile.crickets * _activity(CRICKET_ACTIVITY, sky) * calm
		mix.birds *= profile.birds * _activity(BIRD_ACTIVITY, sky) * calm
		mix.leaves *= profile.leaves * (1.0 - 0.48 * rain)
	mix.wind = maxf(mix.get("wind", 0.0), profile.wind + snow * 0.32)
	mix.rain = rain
	if mix.has("roar"):
		mix.roar *= 1.0 + rain * 0.12 - snow * 0.2


## 門兩面共用同一組音量。越靠近門越聽得到下一區。
func _gate(mix: Dictionary, at: Vector2, point: Vector2, shared: Dictionary, reach := 12.0, inner := 2.8) -> void:
	var weight := 1.0 - smoothstep(inner, reach, at.distance_to(point))
	if weight <= 0.0:
		return
	for key: String in CLIPS:
		mix[key] = lerpf(mix.get(key, 0.0), shared.get(key, 0.0), weight)
