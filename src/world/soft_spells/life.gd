class_name SoftLife
extends SoftSpell
## 生命：種子般的綠光與葉片順著弧線飄向目標，命中時往上綻開。沒有直線，也沒有衝擊波。

const HUE := Color(0.26, 1.0, 0.36)
const PALE := Color(0.66, 1.0, 0.42)
## 三道風各自往旁邊與上方彎多少（佔全長比例）。
const BOWS := [Vector2(0.10, 0.10), Vector2(-0.17, 0.05), Vector2(0.24, -0.03)]

var _winds: Array[Dictionary] = []


static func looks() -> Dictionary:
	return {
		"leaf": SoftFx.Look.new({"kind": SoftFx.Kind.LEAF, "hue": Color(0.42, 1.0, 0.30), "soot": Color(0.20, 0.52, 0.12), "heat": Vector2(0.85, 0.55), "cover": 1.0,
			"fade_in": 0.08, "fade_out": 0.7, "drag": 1.7, "gravity": 0.9, "wander": 5.0, "spin": 2.4, "tumble": 7.5, "contact": 0.0}),
		"leaf_drift": SoftFx.Look.new({"kind": SoftFx.Kind.LEAF, "hue": Color(0.42, 1.0, 0.30), "soot": Color(0.20, 0.52, 0.12), "heat": Vector2(0.9, 0.9), "cover": 1.0,
			"fade_in": 0.05, "fade_out": 0.9, "aligned": true, "tumble": 9.0, "contact": 0.0}),
		"seed": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "vital": true, "hue": HUE, "heat": Vector2(1.5, 1.2), "opacity": 1.0, "fade_in": 0.05, "fade_out": 0.88,
			"aligned": true, "stretch": 0.13, "contact": 0.0}),
		"seed_halo": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.7, 0.5), "opacity": 0.55, "fade_in": 0.05, "fade_out": 0.88, "contact": 0.0}),
		"spore": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": PALE, "heat": Vector2(1.35, 0.4), "fade_in": 0.05, "fade_out": 0.5,
			"drag": 1.5, "gravity": -1.0, "wander": 5.0, "aligned": true, "stretch": 0.05, "contact": 0.03}),
		"life_breath": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.85, 0.85), "opacity": 0.65, "fade_in": 0.45, "fade_out": 0.5, "contact": 0.0}),
		"life_glow": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.62, 0.3), "opacity": 0.5, "fade_in": 0.1, "fade_out": 0.2, "contact": 0.0}),
		"life_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(0.72, 1.0, 0.56), "heat": Vector2(1.2, 0.8), "fade_out": 0.4, "contact": 0.0}),
		"grove": SoftFx.Look.new({"kind": SoftFx.Kind.GROVE, "hue": HUE, "heat": Vector2(0.82, 0.6), "opacity": 0.8, "fade_out": 0.45, "frames": Vector2(0, 1), "contact": 0.0}),
	}


func light() -> Color:
	return Color("#9dffa0")


func idle() -> bool:
	return _winds.is_empty()


## 治療地雷：寶石一明一暗，光點緩緩往上飄。
func smolder(gem: Vector3, clock: float, delta: float) -> void:
	if _crowded():
		return
	var phase := _phase(gem)
	for beat in range(_beat(0.9, clock - delta, phase), _beat(0.9, clock, phase)):
		s.puff("life_breath", gem, Vector3.ZERO, 1.1, 0.9, 1.1)
	for beat in range(_beat(2.0, clock - delta, phase), _beat(2.0, clock, phase)):
		s.puff("spore", gem + _ring(0.15), Vector3.UP * _r(0.3, 0.7), _r(0.8, 1.3), 0.06, 0.02)


func muzzle(at: Vector3, dir: Vector3) -> void:
	for i in _some(8.0):
		var from := _sphere() * _r(0.35, 0.6)
		var time := _r(0.10, 0.18)
		s.puff("seed", at + from, -from / time + dir * 1.0, time, 0.09, 0.05)
	s.puff("life_flare", at + dir * 0.06, dir, 0.08, 0.8, 0.5)
	s.puff("life_glow", at, dir * 1.0, 0.34, 1.6, 1.1)
	for i in _some(5.0):
		s.puff("leaf", at, (dir + _sphere() * 0.8) * _r(1.0, 2.4) + Vector3.UP * 0.8, _r(0.6, 1.0), 0.12, 0.20)
	s.fx.flash(at, light(), 1.8, 3.4, 0.26)


func cast_circle(feet: Vector3) -> void:
	for i in _some(5.0):
		s.puff("spore", feet + _ring(_r(0.3, 0.6)) + Vector3.UP * 0.1, Vector3.UP * _r(0.8, 1.6), _r(0.5, 0.9), 0.05, 0.02)
	s.puff("life_glow", feet + Vector3.UP * 0.2, Vector3.ZERO, 0.4, 1.4, 1.8, 0.8)


## 三道彎度不同的風，種子與葉片乘著它走。出手當格整條弧就排滿，不用等它慢慢飄過去。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	var side := dir.cross(Vector3.UP).normalized()
	for lane in BOWS.size():
		var bow: Vector2 = BOWS[lane]
		var by := start.lerp(end, 0.48) + side * span * bow.x + Vector3.UP * (0.30 + span * bow.y)
		var path := PackedVector3Array()
		for k in 15:
			var u := k / 14.0
			path.append(start.lerp(by, u).lerp(by.lerp(end, u), u))
		s.arc(path, (1.1 if lane == 0 else 0.8) * power, HUE if lane < 2 else PALE, 0.85, 0.62, SoftFx.Ribbon.WISP, Vector2(0.35, 0.9), 0.09, true)
		_winds.append({"a": start, "by": by, "b": end, "age": 0.0, "span": span, "power": power})
		var ahead := _some(span * 1.1)
		for i in ahead:
			_seed(start, by, end, (i + rng.randf()) / ahead, power)
	s.fx.flash(start.lerp(end, 0.5) + Vector3.UP * 0.4, light(), 1.8, minf(span * 0.5 + 2.0, 5.0), 0.55)


## 一顆種子（偶爾帶一片葉子）由弧線的 share 處走到終點。
func _seed(from: Vector3, by: Vector3, to: Vector3, share: float, power: float) -> void:
	var whole := 0.50
	var left := maxf(whole * (1.0 - share), 0.05)
	# 弧線的後半段仍是同一種弧線，重算起點與轉折點就好。
	var here := from.lerp(by, share).lerp(by.lerp(to, share), share)
	var turn := by.lerp(to, share)
	var off := _sphere() * 0.09
	var size := _r(0.09, 0.15) * power
	s.waft("seed", here + off, turn + off, to + off * 0.4, left, size, size * 0.7, 1.0, share * 0.05)
	s.waft("seed_halo", here + off, turn + off, to + off * 0.4, left, size * 5.0, size * 3.4, 1.0, share * 0.05)
	if rng.randf() < 0.75:
		off = _sphere() * 0.26
		s.waft("leaf_drift", here + off, turn + off * 1.4, to + off * 0.6, left, _r(0.24, 0.36) * power, _r(0.26, 0.38) * power, 1.0, share * 0.05)


func tick(delta: float) -> void:
	for i in range(_winds.size() - 1, -1, -1):
		var w := _winds[i]
		var start: Vector3 = w["a"]
		var by: Vector3 = w["by"]
		var end: Vector3 = w["b"]
		if float(w["age"]) < 0.2:
			for k in _n(9.0 * delta * float(w["span"]) * 0.5):
				_seed(start, by, end, 0.0, float(w["power"]))
		for k in _n(2.4 * float(w["span"]) * delta):
			var u := rng.randf()
			s.puff("spore", start.lerp(by, u).lerp(by.lerp(end, u), u) + _sphere() * 0.1, _sphere() * 0.5 + Vector3.UP * 0.4, _r(0.5, 1.0), 0.05, 0.02)
		w["age"] = float(w["age"]) + delta
		if float(w["age"]) >= 0.5:
			_winds.remove_at(i)


## 抵達：葉片與光點往上綻開，腳下一圈藤蔓光環就是治療範圍。
func hit(at: Vector3, power: float) -> void:
	s.puff("life_flare", at, Vector3.ZERO, 0.08, 1.3 * power, 0.9 * power)
	s.puff("life_glow", at, Vector3.UP * 0.3, 0.6, 1.6 * power, 2.8 * power)
	_bloom(Vector3(at.x, maxf(at.y - 0.3, 0.1), at.z), 0.25, 11.0 * power, 15.0 * power)
	if at.y < 1.6:
		s.puff("grove", at, Vector3.ZERO, 0.95, 3.1, 3.22)
	s.fx.flash(at + Vector3.UP * 0.3, light(), 2.2 * power, 4.4, 0.6)


## 由下往上的旋升：葉片繞著中心轉，不往四面炸開。
func _bloom(at: Vector3, inner: float, leaves: float, spores: float) -> void:
	for i in _some(leaves):
		var out := _ring(1.0)
		s.puff("leaf", at + out * inner, out * _r(0.5, 1.5) + out.cross(Vector3.UP) * _r(0.8, 1.8) + Vector3.UP * _r(1.8, 3.6), _r(0.9, 1.5), 0.16, _r(0.26, 0.40),
			1.0, _r(0.0, 0.10))
	for i in _some(spores):
		var out := _ring(1.0)
		s.puff("spore", at + out * inner * _r(0.4, 1.6), out.cross(Vector3.UP) * _r(0.4, 1.2) + Vector3.UP * _r(0.8, 2.4), _r(0.7, 1.4), _r(0.05, 0.09), 0.02, 1.0, _r(0.0, 0.2))


## 範圍治療：整圈的地面一起往上冒。
func pulse(center: Vector3, radius: float) -> void:
	var foot := Vector3(center.x, 0.1, center.z)
	s.puff("grove", center, Vector3.ZERO, 1.1, radius * 2.32, radius * 2.4)
	_bloom(foot, radius * 0.6, 14.0, 18.0)
	s.puff("life_glow", foot + Vector3.UP * 0.4, Vector3.UP * 0.3, 0.7, radius * 1.4, radius * 2.0)
	s.fx.flash(center + Vector3.UP * 0.7, light(), 2.0, radius + 2.4, 0.6)
