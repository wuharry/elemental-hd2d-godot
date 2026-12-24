class_name SoftMist
extends SoftFusion
## 霧：貼著地面翻滾的冷霧，中心濃、邊緣稀，整團慢慢旋轉；霧的外緣就是遮蔽半徑。
## 角色只淹到腰，頭露在外面，玩家才找得到自己。

const HUE := Color(0.58, 0.80, 1.0)
## 霧一半靠場景光、一半靠本身的冷光：全靠場景光，黃昏的霧會變成一團塵土；冷光太強，洞窟裡又會變成一團發亮的白色。
const SHADE := Color(0.17, 0.25, 0.37)
## 光束驅散等提前結束時，場上的霧在這段時間內散完。
const CLEAR := 0.3
## 霧底比霧層暗：雪地曝光很高，淡色的霧鋪上去看不出來，要靠這一層把地面壓成藍灰色，範圍才認得出來。
const FLOOR := Color(0.07, 0.12, 0.22)

## 場上每團霧的中心、半徑、預定結束時間與上次補霧的時間。
var _banks: Array[Dictionary] = []
## 補霧的序號：位置照黃金角一路排下去，任何時刻都鋪得均勻，不會東一團西一團。
var _turn := 0


static func looks() -> Dictionary:
	var made := SoftFusion.standard("mist", HUE, Color(0.88, 0.96, 1.0))
	made.merge({
		# 貼地的霧底：一張圖鋪滿整個遮蔽範圍，外緣就是半徑。
		"mist_floor": SoftFx.Look.new({"kind": SoftFx.Kind.HAZE, "hue": HUE, "soot": FLOOR, "heat": Vector2(0.30, 0.30), "opacity": 0.78, "cover": 1.0,
			"fade_in": 0.0, "fade_out": 0.9, "frames": Vector2(0, 1), "contact": 0.0}),
		# 霧層：壓扁的雲片疊在霧底上面，淹到角色腰部。不旋轉，才不會立起來。
		"mist_body": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": SHADE, "heat": Vector2(0.30, 0.24), "opacity": 0.34, "cover": 1.0,
			"fade_in": 0.2, "fade_out": 0.6, "erode": 0.35, "drag": 0.6, "wander": 0.3, "upright": true, "squat": 0.5,
			"frames": Vector2(3, 9), "contact": 0.5}),
		"mist_edge": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": SHADE, "heat": Vector2(0.26, 0.20), "opacity": 0.27, "cover": 1.0,
			"fade_in": 0.25, "fade_out": 0.55, "erode": 0.4, "drag": 0.6, "wander": 0.4, "upright": true, "squat": 0.5,
			"frames": Vector2(4, 11), "contact": 0.5}),
		# 落成時由中心往外滾開的那一圈，出現得快。
		"mist_roll": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": SHADE, "heat": Vector2(0.40, 0.22), "opacity": 0.5, "cover": 1.0,
			"fade_in": 0.06, "fade_out": 0.4, "erode": 0.4, "drag": 3.0, "wander": 0.5, "upright": true, "squat": 0.55,
			"frames": Vector2(2, 12), "contact": 0.5}),
		"mist_wisp": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": SHADE, "heat": Vector2(0.26, 0.14), "opacity": 0.22, "cover": 1.0,
			"fade_in": 0.25, "fade_out": 0.4, "erode": 0.7, "drag": 0.9, "gravity": -0.7, "wander": 1.0, "spin": 0.5,
			"frames": Vector2(7, 15), "contact": 0.4}),
		"mist_glint": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.84, 0.95, 1.0), "heat": Vector2(1.1, 0.3), "fade_in": 0.2, "fade_out": 0.5,
			"drag": 0.8, "gravity": 0.15, "wander": 1.4, "contact": 0.03}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "mist"
	hue = HUE
	pair = [Elements.Type.WATER, Elements.Type.ICE]


func light() -> Color:
	return Color("#cfe6ff")


func idle() -> bool:
	return super() and _banks.is_empty()


## 落成：一圈霧由中心貼地滾到遮蔽半徑，沒有爆點。
func hit(at: Vector3, power: float) -> void:
	var foot := Vector3(at.x, 0.0, at.z)
	var reach := 2.4 * power
	s.puff("mist_glow", foot + Vector3.UP * 0.5, Vector3.ZERO, 0.3, 1.6 * power, 2.6 * power, 0.6)
	var count := _some(10.0 * power)
	for i in count:
		var out := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.3, 0.3)) * TAU / count)
		var time := _r(0.8, 1.1)
		s.puff("mist_roll", foot + out * 0.2 + Vector3.UP * _r(0.2, 0.34), out * _launch(reach * _r(0.4, 0.62), 3.0, time), time, 0.9, _r(1.9, 2.4), 1.0, _r(0.0, 0.05))
	for i in _some(8.0 * power):
		s.puff("mist_glint", foot + _ring(_r(0.2, reach * 0.7)) + Vector3.UP * _r(0.3, 1.0), _sphere() * 0.4, _r(0.6, 1.1), _r(0.04, 0.06), 0.02, 1.0, _r(0.0, 0.2))
	s.ripple(true, foot + Vector3.UP * 0.4, Vector3.ZERO, 0.3, 0.6, reach * 1.6, 0.5)
	s.fx.flash(at + Vector3.UP * 0.4, light(), 1.2 * power, reach + 1.5, 0.3)


## 記下這團霧存在多久，並把地面弄濕。回傳 true：像素雲片不用再畫。
func zone_floor(center: Vector3, radius: float, seconds: float) -> bool:
	_banks.append({"at": center, "radius": radius, "until": s.time + seconds, "fed": s.time})
	# 圖框比半徑大一點：霧緣的絮狀邊落在 0.93 的位置。
	s.puff("mist_floor", center, Vector3.ZERO, seconds, radius * 2.15, radius * 2.15)
	return true


## 每幀補霧。壽命不超過這團霧剩下的時間，霧散的時刻才會跟遮蔽結束對上。
func zone_ambient(center: Vector3, radius: float, delta: float) -> void:
	var left := 2.4
	for bank in _banks:
		if (bank["at"] as Vector3).distance_squared_to(center) < 0.01:
			bank["fed"] = s.time
			left = float(bank["until"]) - s.time
	if left <= 0.1 or radius < 0.3:
		return
	var area := radius * radius / 5.76
	# 粒子快用完時霧先讓給出招：霧團減半保住輪廓，零星的絮與光點不補。
	var spare := not _crowded()
	for i in _n((7.0 if spare else 3.5) * area * delta):
		_turn += 1
		# 黃金角排點，半徑取平方根：面積上均勻。雲片的中心往內收半個寬度，霧緣才不會超出半徑。
		var share := sqrt(fposmod(_turn * 0.618034, 1.0))
		var out := Vector3.RIGHT.rotated(Vector3.UP, _turn * 2.399963)
		var size := _r(2.0, 2.5) * (1.1 - 0.35 * share) * minf(radius / 2.4, 1.2)
		var at := center + out * maxf(radius * share - size * 0.40, 0.0) + Vector3.UP * _r(0.30, 0.46)
		s.puff("mist_body" if share < 0.7 else "mist_edge", at, out.cross(Vector3.UP) * _r(0.16, 0.34) + out * _r(-0.08, 0.08),
			minf(_r(2.6, 3.4), left), size, size * _r(1.1, 1.25))
	if not spare:
		return
	for i in _n(3.0 * area * delta):
		var at := center + _ring(radius * _r(0.0, 0.7)) + Vector3.UP * _r(0.5, 0.8)
		s.puff("mist_wisp", at, Vector3.UP * _r(0.2, 0.5) + _ring(0.3), minf(_r(1.2, 1.8), left), 0.7, _r(1.2, 1.6))
	for i in _n(5.0 * area * delta):
		var at := center + _ring(radius * sqrt(rng.randf()) * 0.9) + Vector3.UP * _r(0.25, 1.05)
		s.puff("mist_glint", at, _ring(0.3) + Vector3.UP * _r(-0.1, 0.25), minf(_r(0.8, 1.4), left), _r(0.035, 0.055), 0.02)


func tick(delta: float) -> void:
	super(delta)
	for i in range(_banks.size() - 1, -1, -1):
		var bank := _banks[i]
		if s.time >= float(bank["until"]):
			_banks.remove_at(i)
		elif s.time - float(bank["fed"]) > 0.25 and float(bank["until"]) - s.time > 0.5:
			# 還沒到時間卻沒人補霧：被光束驅散或整個清場了，場上剩下的霧要跟著散。
			_clear(bank["at"], float(bank["radius"]))
			_banks.remove_at(i)


## 讓這一團霧剩下的粒子很快散完。只動霧自己的外觀，旁邊的火煙與塵土照舊。
func _clear(center: Vector3, radius: float) -> void:
	var mine: Array[SoftFx.Look] = []
	for look_name: String in ["mist_floor", "mist_body", "mist_edge", "mist_roll", "mist_wisp", "mist_glint"]:
		mine.append(SoftFx._looks[look_name])
	for i in s.live:
		var m: SoftFx.Mote = s._motes[i]
		if m.look in mine and Vector2(m.at.x - center.x, m.at.z - center.z).length() < radius + 1.0 and m.life - m.age > CLEAR:
			m.life = maxf(m.age, 0.0) + CLEAR
