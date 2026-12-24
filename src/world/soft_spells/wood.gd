class_name SoftWood
extends SoftFusion
## 木：泥土翻開，兩股藤蔓繞著樹幹往上長，長到樹冠的那一格葉片綻開、慢慢飄落。
## 纏住敵人時，藤蔓貼著地面爬過去圈住對方的腳，不是一條直線。
## 樹的本體是世界物件（fusion_structure.gd），這裡只畫它長出來的過程與纏人的藤蔓。

const Structure := preload("res://src/world/fusion_structure.gd")
const HUE := Color(0.36, 1.0, 0.34)
const PALE := Color(0.74, 1.0, 0.46)
const SOIL := Color(0.20, 0.135, 0.085)
## 樹冠離地多高。
const CROWN := 1.3
## 藤蔓的光帶活多久、每次續纏把年齡撥回哪裡。半秒續一次，亮度在九成五與六成之間起伏，像藤蔓一下一下收緊；
## 不再續之後花一秒淡掉。
const VINE_LIFE := 1.3
const VINE_HELD := 0.3

## 沒給編號的目標，腳邊離多近算同一個。
const SAME_SPOT := 0.3

## 正在纏的連結：樹腳、目標（編號與腳邊）、最後一次更新的時間與它的三條光帶。同一條只在第一次長出來，之後原地續著。
var _vines: Array[Dictionary] = []


static func looks() -> Dictionary:
	var made := SoftFusion.standard("wood", HUE, Color(0.72, 1.0, 0.56))
	made.merge({
		"wood_leaf": SoftFx.Look.new({"kind": SoftFx.Kind.LEAF, "hue": Color(0.42, 1.0, 0.30), "soot": Color(0.20, 0.52, 0.12), "heat": Vector2(0.85, 0.55), "cover": 1.0,
			"fade_in": 0.08, "fade_out": 0.7, "drag": 1.7, "gravity": 0.9, "wander": 5.0, "spin": 2.4, "tumble": 7.5, "contact": 0.0}),
		"wood_spore": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": PALE, "heat": Vector2(1.35, 0.4), "fade_in": 0.05, "fade_out": 0.5,
			"drag": 1.5, "gravity": -1.0, "wander": 5.0, "aligned": true, "stretch": 0.05, "contact": 0.03}),
		"wood_soil": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "soot": SOIL, "heat": Vector2.ZERO, "opacity": 0.6, "cover": 1.0,
			"fade_in": 0.08, "fade_out": 0.25, "erode": 0.45, "drag": 2.8, "gravity": -0.4, "wander": 1.0, "spin": 0.5,
			"frames": Vector2(3, 15), "contact": 0.4}),
		# 翻開的土：只有裂縫，不發光。
		"wood_crack": SoftFx.Look.new({"kind": SoftFx.Kind.CRACK, "hue": HUE, "soot": Color(0.030, 0.021, 0.013), "heat": Vector2(0.30, -1.0), "opacity": 0.9, "cover": 1.0,
			"fade_out": 0.6, "frames": Vector2(0, 1), "contact": 0.0}),
		"wood_ring": SoftFx.Look.new({"kind": SoftFx.Kind.GROVE, "hue": HUE, "heat": Vector2(0.80, 0.55), "opacity": 0.8, "fade_out": 0.5, "frames": Vector2(0, 1), "contact": 0.0}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "wood"
	hue = HUE
	pair = [Elements.Type.WATER, Elements.Type.EARTH]


func light() -> Color:
	return Color("#a8ff9c")


func idle() -> bool:
	return super() and _vines.is_empty()


func tick(delta: float) -> void:
	super(delta)
	for i in range(_vines.size() - 1, -1, -1):
		if s.time - float(_vines[i]["seen"]) > 0.8:
			_vines.remove_at(i)


func _clod(at: Vector3, velocity: Vector3, size: float, seconds: float) -> void:
	var c := s.shard(SoftFx.Solid.ROCK, at, velocity, _sphere(), Vector3(size, size * _r(0.7, 1.2), size * _r(0.6, 1.0)), seconds)
	c.spin = _r(4.0, 12.0)
	c.gravity = 17.0
	c.slide = 7.0


## 長出來：土先翻開，藤蔓繞著樹幹一路捲上去，到頂才綻開。
func raise(at: Vector3) -> void:
	var rise: float = Structure.WOOD_RISE
	var foot := Vector3(at.x, 0.0, at.z)
	s.puff("wood_crack", foot, Vector3.ZERO, 2.2, 2.2, 2.25)
	s.puff("wood_ground", foot, Vector3.ZERO, rise + 0.2, 1.0, 2.6, 0.8)
	for i in _some(10.0):
		var out := _ring(1.0)
		_clod(foot + out * 0.3 + Vector3.UP * 0.1, out * _r(1.0, 2.6) + Vector3.UP * _r(2.0, 4.2), _r(0.06, 0.15), _r(0.9, 1.3))
	for i in _some(7.0):
		var out := _ring(1.0)
		s.puff("wood_soil", foot + out * 0.3 + Vector3.UP * 0.15, out * _r(1.2, 2.4) + Vector3.UP * 0.5, _r(0.6, 1.0), 0.5, _r(1.1, 1.5))
	# 頂開地面的根：一圈往外斜的土石楔子。
	var roots := _some(5.0)
	for i in roots:
		var out := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.25, 0.25)) * TAU / roots)
		var tall := _r(0.26, 0.42)
		var c := s.shard(SoftFx.Solid.ROCK, foot + out * 0.42 - Vector3.UP * 0.06, Vector3.ZERO, Vector3.UP + out * _r(0.9, 1.4),
			Vector3(tall * 0.55, tall, tall * 0.5), _r(1.0, 1.4), i * 0.012)
		c.grow = 0.08
	var trunk := PackedVector3Array()
	for k in 15:
		trunk.append(foot + Vector3.UP * lerpf(0.04, CROWN + 0.15, k / 14.0))
	for strand in 2:
		for band: Vector2 in [Vector2(0.30, 0.58), Vector2(0.80, 0.40)]:
			var vine := s.arc(trunk.duplicate(), band.x, HUE if strand == 0 else PALE, band.y, rise + 0.55,
				SoftFx.Ribbon.STREAM if band.x < 0.5 else SoftFx.Ribbon.WISP, Vector2(1.0, 0.35), rise, true)
			vine.coil = Vector3(0.40, 1.7, 0.5)
			vine.phase = strand * 0.5
	for i in _some(8.0):
		var out := _ring(1.0)
		s.puff("wood_spore", foot + out * 0.4 + Vector3.UP * _r(0.1, 0.6), out.cross(Vector3.UP) * _r(0.8, 1.6) + Vector3.UP * _r(1.6, 3.0), _r(0.4, 0.7), 0.06, 0.02, 1.0, _r(0.0, rise))
	_after(rise * 0.88, _unfurl.bind(foot))


## 長到頂的那一格：葉片由樹冠綻開，之後慢慢飄落。
func _unfurl(foot: Vector3) -> void:
	var crown := foot + Vector3.UP * CROWN
	s.puff("wood_flare", crown, Vector3.ZERO, 0.085, 1.7, 1.1)
	s.puff("wood_glow", crown, Vector3.UP * 0.2, 0.5, 1.8, 2.8, 0.9)
	for i in _some(18.0):
		var out := _dome()
		s.puff("wood_leaf", crown + out * 0.25, out * _r(1.6, 3.6) + Vector3.UP * _r(0.6, 1.8), _r(1.1, 2.0), 0.16, _r(0.24, 0.36), 1.0, _r(0.0, 0.06))
	for i in _some(14.0):
		s.puff("wood_spore", crown + _sphere() * 0.3, _dome() * _r(0.8, 2.2) + Vector3.UP * 0.6, _r(0.6, 1.2), _r(0.05, 0.08), 0.02, 1.0, _r(0.0, 0.15))
	s.ripple(true, crown, Vector3.ZERO, 0.26, 0.5, 2.6, 0.5)
	s.fx.flash(crown, light(), 2.0, 4.2, 0.4)


## 纏住：藤蔓貼地蜿蜒過去，在目標腳邊繞一圈，沿途冒出葉片。
func bind(from: Vector3, to: Vector3, who: int) -> void:
	var root := Vector3(from.x, 0.0, from.z)
	var feet := Vector3(to.x, 0.0, to.z)
	var vine := {}
	for known_vine in _vines:
		if (known_vine["from"] as Vector3).distance_squared_to(root) > 0.01 or int(known_vine["who"]) != who:
			continue
		# 有編號就認編號；沒有的只能認位置，而且要夠近，不然擠在一起的兩隻會搶同一條藤。
		if who != 0 or (known_vine["to"] as Vector3).distance_squared_to(feet) < SAME_SPOT * SAME_SPOT:
			vine = known_vine
	var known := not vine.is_empty()
	if known:
		vine["seen"] = s.time
		# 目標沒動、帶子還在：續著原本那幾條。每個目標固定佔三條光帶，纏再多隻也不會把雷電的名額擠掉。
		var held: Array = vine["arcs"]
		var alive := not held.is_empty() and held.all(func(a: SoftFx.Arc) -> bool: return a.age < a.life - 0.1)
		if alive and (vine["to"] as Vector3).distance_squared_to(feet) < 0.02:
			for a: SoftFx.Arc in held:
				a.renew(VINE_HELD)
			for i in _some(3.0):
				s.puff("wood_spore", feet + _ring(0.4) + Vector3.UP * 0.1, Vector3.UP * _r(0.5, 1.1), _r(0.5, 0.9), 0.05, 0.02)
			return
		# 目標被推開了：舊的那幾條很快收掉，照新位置重拉。
		for a: SoftFx.Arc in held:
			a.age = maxf(a.age, a.life - 0.2)
		vine["to"] = feet
	else:
		# 同一條藤每次重拉都走同一個彎，不會換一個形狀。
		vine = {"from": root, "to": feet, "who": who, "seen": s.time, "bends": Vector2(_r(0.16, 0.26), -_r(0.16, 0.26)), "arcs": []}
		_vines.append(vine)
	var span := root.distance_to(feet)
	if span < 0.2:
		return
	var bends: Vector2 = vine["bends"]
	var dir := root.direction_to(feet)
	var side := dir.cross(Vector3.UP)
	# 第一次由樹腳長過去，之後原地續著，不會每半秒重射一次。
	var grow := 0.0 if known else 0.16
	var count := clampi(ceili(span * 5.0), 8, 22)
	var made: Array[SoftFx.Arc] = []
	for strand in 2:
		# 光帶快用完時只留主藤，細的那股讓出來。
		if strand == 1 and s.arc_count() > SoftFx.MAX_ARCS * 2 / 3:
			break
		var path := PackedVector3Array()
		var sway := bends[strand]
		for k in count + 1:
			var u := float(k) / count
			var bend := sin(u * PI * (2.0 + strand)) * sway * sin(u * PI)
			path.append(root + dir * span * u + side * bend + Vector3.UP * (0.07 + 0.05 * absf(sin(u * 9.0 + strand))))
		made.append(s.arc(path, 0.20 if strand == 0 else 0.13, HUE if strand == 0 else PALE, 0.58, VINE_LIFE, SoftFx.Ribbon.STREAM, Vector2(1.0, 0.7), grow, false))
	# 圈住腳的那一圈。
	var loop := PackedVector3Array()
	for k in 17:
		var turn := k * TAU / 16.0
		loop.append(feet + Vector3(cos(turn), 0.0, sin(turn)) * 0.46 + Vector3.UP * (0.10 + 0.06 * sin(turn * 3.0)))
	var ring := s.arc(loop, 0.18, HUE, 0.6, VINE_LIFE, SoftFx.Ribbon.STREAM, Vector2.ONE, 0.0, false)
	ring.age = -grow
	made.append(ring)
	vine["arcs"] = made
	if known:
		for i in _some(3.0):
			s.puff("wood_spore", feet + _ring(0.4) + Vector3.UP * 0.1, Vector3.UP * _r(0.5, 1.1), _r(0.5, 0.9), 0.05, 0.02)
		return
	s.puff("wood_ring", feet, Vector3.ZERO, 0.9, 1.25, 1.3, 1.0, grow)
	for i in _some(span * 2.2):
		var u := rng.randf()
		s.puff("wood_leaf", root + dir * span * u + side * _r(-0.2, 0.2) + Vector3.UP * 0.1, Vector3.UP * _r(0.8, 1.8) + _sphere() * 0.6, _r(0.7, 1.2), 0.10, _r(0.18, 0.26), 1.0, u * grow)
	for i in _some(6.0):
		var out := _ring(1.0)
		s.puff("wood_leaf", feet + out * 0.4 + Vector3.UP * 0.15, out * _r(0.6, 1.4) + Vector3.UP * _r(1.2, 2.4), _r(0.8, 1.3), 0.12, _r(0.2, 0.3), 1.0, grow)
	s.fx.flash(feet + Vector3.UP * 0.3, light(), 1.4, 3.0, 0.3)


func hit(at: Vector3, power: float) -> void:
	s.puff("wood_flare", at, Vector3.ZERO, 0.08, 1.5 * power, 1.0 * power)
	s.puff("wood_glow", at, Vector3.UP * 0.2, 0.4, 1.8 * power, 2.4 * power)
	for i in _some(12.0 * power):
		var out := _dome()
		s.puff("wood_leaf", at + out * 0.15, out * _r(1.6, 3.4) * power + Vector3.UP * _r(0.5, 1.6), _r(0.9, 1.5), 0.14, _r(0.22, 0.34))
	for i in _some(12.0 * power):
		s.puff("wood_spore", at, _dome() * _r(1.0, 2.8) * power + Vector3.UP * 0.6, _r(0.5, 1.0), _r(0.05, 0.08), 0.02)
	s.ripple(true, at, Vector3.ZERO, 0.24, 0.6, 2.4 * power, 0.5 * power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.0 * power, 4.0, 0.36)
