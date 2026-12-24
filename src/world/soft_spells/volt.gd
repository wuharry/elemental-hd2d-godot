class_name SoftVolt
extends SoftSpell
## 雷：折斷的電弧、在表面爬行的短弧、電漿團與電離霧。

const HUE := Color(0.42, 0.26, 1.0)

var _bolts: Array[Dictionary] = []
var _crawls: Array[Dictionary] = []


static func looks() -> Dictionary:
	return {
		"volt_glow": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.8, 0.35), "opacity": 0.6, "fade_out": 0.1, "contact": 0.0}),
		"volt_breath": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.95, 0.95), "opacity": 0.7, "fade_in": 0.45, "fade_out": 0.5, "contact": 0.0}),
		"volt_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(0.62, 0.5, 1.0), "heat": Vector2(1.7, 1.2), "fade_out": 0.4, "contact": 0.0}),
		"volt_core": SoftFx.Look.new({"kind": SoftFx.Kind.BLAST, "vital": true, "hue": HUE, "soot": Color(0.07, 0.05, 0.16), "heat": Vector2(1.9, 1.6), "opacity": 0.95, "cover": 0.85,
			"fade_out": 0.3, "frames": Vector2(3, 5), "contact": 0.05}),
		"volt_spark": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.5, 0.34, 1.0), "heat": Vector2(1.7, 0.6), "fade_out": 0.55,
			"drag": 1.2, "gravity": 11.0, "aligned": true, "stretch": 0.30, "contact": 0.03, "bounce": true}),
		"volt_haze": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": Color(0.15, 0.13, 0.22), "heat": Vector2.ZERO, "opacity": 0.34, "cover": 1.0,
			"fade_in": 0.12, "fade_out": 0.2, "erode": 0.4, "drag": 1.6, "gravity": -0.9, "wander": 1.6, "spin": 0.7,
			"frames": Vector2(4, 15), "contact": 0.4}),
		"volt_ground": SoftFx.Look.new({"kind": SoftFx.Kind.GROUND_GLOW, "hue": HUE, "heat": Vector2(0.7, 0.3), "opacity": 0.6, "fade_out": 0.05, "contact": 0.0}),
	}


func light() -> Color:
	return Color("#a48cff")


func idle() -> bool:
	return _bolts.is_empty() and _crawls.is_empty()


func tick(delta: float) -> void:
	_tick_bolts(delta)
	_tick_crawls(delta)


## 地雷漏電：寶石一明一暗，細小的電弧偶爾跳到旁邊的地上。
func smolder(gem: Vector3, clock: float, delta: float) -> void:
	if _crowded():
		return
	var phase := _phase(gem)
	for beat in range(_beat(0.9, clock - delta, phase), _beat(0.9, clock, phase)):
		s.puff("volt_breath", gem, Vector3.ZERO, 1.1, 0.9, 1.1)
	for beat in range(_beat(3.0, clock - delta, phase), _beat(3.0, clock, phase)):
		var ground := gem + _ring(_r(0.22, 0.4))
		ground.y = 0.04
		s.arc(_creep(gem, ground, 0.35, 3), 0.045, HUE, _r(1.0, 1.5), _r(0.08, 0.14), SoftFx.Ribbon.ARC, Vector2(1.0, 0.4))


func muzzle(at: Vector3, dir: Vector3) -> void:
	for i in _some(9.0):
		var from := _sphere() * _r(0.35, 0.62)
		var time := _r(0.09, 0.16)
		s.puff("volt_spark", at + from, -from / time + dir * 1.5, time, 0.055, 0.03, 1.0)
	s.puff("volt_flare", at + dir * 0.06, dir * 1.0, 0.075, 0.95, 0.6)
	s.puff("volt_glow", at, dir * 1.4, 0.22, 1.5, 0.8)
	s.ripple(true, at, dir * 1.5, 0.2, 0.4, 1.6, 0.55)
	for i in 4:
		var tip := at + (_sphere() * 0.7 + dir * 0.5) * _r(0.4, 0.75)
		s.arc(_fracture(PackedVector3Array([at, tip]), 0.12, 3), 0.13, HUE, 0.9, _r(0.07, 0.14), SoftFx.Ribbon.ARC, Vector2(1.0, 0.15))
	s.fx.flash(at, light(), 2.2, 3.4, 0.2)


func cast_circle(feet: Vector3) -> void:
	super(feet)
	s.puff("volt_ground", feet, Vector3.ZERO, 0.3, 2.0, 2.4, 0.8)


## 一道閃電分四次回擊。大彎固定、小折每次重生，亮度忽明忽暗；最後一擊留下碎開的殘光。
const STRIKES := [[0.0, 1.3], [0.075, 0.85], [0.14, 1.15], [0.25, 0.9]]

## power 小於 1 的是連鎖跳電，比主電弧細。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var spine := _fracture(PackedVector3Array([start, end]), minf(span * 0.10, 0.55), 2 if span < 2.5 else 3)
	_bolts.append({"spine": spine, "age": 0.0, "next": 0, "span": span, "power": power})
	var middle := start.lerp(end, 0.45)
	s.puff("volt_haze", middle, Vector3.UP * 0.2, 0.7, minf(span * 0.3, 1.2), minf(span * 0.5, 1.9), 1.0, 0.06)
	for i in _some(span * 1.1):
		s.puff("volt_haze", start.lerp(end, rng.randf()) + _sphere() * 0.1, _sphere() * 0.35 + Vector3.UP * 0.2, _r(0.5, 0.9), 0.35, _r(0.8, 1.2), 1.0, _r(0.02, 0.12))


func _tick_bolts(delta: float) -> void:
	for i in range(_bolts.size() - 1, -1, -1):
		var b := _bolts[i]
		var index: int = b["next"]
		if index < STRIKES.size() and float(b["age"]) >= float(STRIKES[index][0]):
			_discharge(b["spine"], float(STRIKES[index][1]), index, float(b["span"]), float(b["power"]))
			b["next"] = index + 1
			if index + 1 >= STRIKES.size():
				_bolts.remove_at(i)
				continue
		b["age"] = float(b["age"]) + delta


func _discharge(spine: PackedVector3Array, energy: float, index: int, span: float, power: float) -> void:
	var first := index == 0
	var final := index == STRIKES.size() - 1
	var bent := PackedVector3Array(spine)
	for k in range(1, bent.size() - 1):
		bent[k] += _sphere() * 0.055 * minf(span * 0.3, 1.0) * float(index)
	var layers := 1 if span < 1.2 else (3 if span > 4.0 else 2)
	if s.profile.is_mobile:
		layers = maxi(layers - 1, 1)
	var path := _fracture(bent, minf(span * 0.03, 0.13), layers)
	var hold := 0.14 if first else 0.12
	var grow := 0.03 if first else 0.0
	s.arc(bent, 1.15 * power, HUE, 0.42 * energy, hold * 1.3, SoftFx.Ribbon.HALO, Vector2(1.0, 0.8), grow)
	s.arc(path, 0.46 * power, HUE, energy, hold, SoftFx.Ribbon.ARC, Vector2(1.1, 0.7), grow)
	# 細絲離開主幹再併回來，讓通道看起來是一束而不是一條。
	var strand := PackedVector3Array(bent)
	for k in range(1, strand.size() - 1):
		strand[k] += _across((spine[spine.size() - 1] - spine[0]).normalized()) * minf(0.26, span * 0.07)
	s.arc(_fracture(strand, minf(span * 0.03, 0.13), layers), 0.2, HUE, energy * 0.7, hold * 1.25, SoftFx.Ribbon.ARC, Vector2(0.9, 0.6), grow)
	if final:
		# 殘電：同一條通道留下的餘光，由白退成紫，再碎成幾段。
		s.arc(path, 0.34, HUE, 0.72, 0.36, SoftFx.Ribbon.ARC, Vector2(0.9, 0.7))
		s.arc(bent, 0.95, HUE, 0.34, 0.3, SoftFx.Ribbon.HALO, Vector2(1.0, 0.8))
	if span > 1.4:
		var forks := _some((6.0 if first else 3.0) * power)
		for k in forks:
			var at := rng.randi_range(1, path.size() - 3)
			var root := path[at]
			var ahead := (path[mini(at + 2, path.size() - 1)] - root).normalized()
			var tip := root + (ahead * _r(0.5, 0.95) + _across(ahead) * _r(0.55, 1.0)).normalized() * _r(0.6, 1.6) * minf(span * 0.25, 1.0)
			tip.y = maxf(tip.y, 0.1)
			var twig := _fracture(PackedVector3Array([root, tip]), 0.16, 3)
			s.arc(twig, 0.22, HUE, energy * 0.85, hold * _r(0.8, 1.2), SoftFx.Ribbon.ARC, Vector2(1.0, 0.08), grow * 1.6)
			if first and k < 2:
				var split := twig[twig.size() / 2]
				s.arc(_fracture(PackedVector3Array([split, split + (_sphere() + ahead) * _r(0.2, 0.5)]), 0.07, 2), 0.14, HUE, energy * 0.7,
					hold * 0.8, SoftFx.Ribbon.ARC, Vector2(0.9, 0.05), grow)
	for i in _some(3.0 if first else 1.5):
		s.puff("volt_spark", path[rng.randi_range(0, path.size() - 1)], _sphere() * _r(0.8, 2.2), _r(0.25, 0.5), 0.05, 0.02)
	# 兩盞燈沿弧跳動，地面與角色跟著回擊一明一暗。
	var glow := light()
	s.fx.hold_light(3, path[path.size() / 4] + Vector3.UP * 0.1, glow, 2.6 * energy, minf(span * 0.4 + 2.2, 5.0), 0.13)
	s.fx.hold_light(4, path[path.size() * 3 / 4] + Vector3.UP * 0.1, glow, 2.6 * energy, minf(span * 0.4 + 2.2, 5.0), 0.15)


## 命中：白閃、短弧在目標表面爬行、火花落地彈跳。地面不留痕（簡報 4.1）。
func hit(at: Vector3, power: float) -> void:
	s.puff("volt_flare", at, Vector3.ZERO, 0.085, 2.1 * power, 1.3 * power)
	s.puff("volt_glow", at, Vector3.ZERO, 0.2, 2.3 * power, 1.5 * power)
	_crawls.append({"at": at, "radius": 0.62 * power, "left": 5 if power > 0.7 else 3, "wait": 0.0, "power": power})
	for i in _some(15.0 * power):
		s.puff("volt_spark", at, _dome() * _r(1.6, 4.6) * power + Vector3.UP * 1.1, _r(0.35, 0.75), _r(0.045, 0.075), 0.02)
	for i in _some(3.0 * power):
		s.puff("volt_haze", at + _sphere() * 0.2, Vector3.UP * _r(0.4, 0.9) + _sphere() * 0.3, _r(0.7, 1.1), 0.5, _r(1.1, 1.5) * power, 1.2, _r(0.04, 0.16))
	s.ripple(true, at, Vector3.ZERO, 0.22, 0.6, 2.7 * power, 0.8 * power)
	if at.y < 1.6:
		s.puff("volt_ground", at, Vector3.ZERO, 0.36, 3.0 * power, 2.4 * power)
	s.fx.flash(at, light(), 4.0 * power, 4.6, 0.3)


func _tick_crawls(delta: float) -> void:
	for i in range(_crawls.size() - 1, -1, -1):
		var c := _crawls[i]
		c["wait"] = float(c["wait"]) - delta
		if float(c["wait"]) > 0.0:
			continue
		var at: Vector3 = c["at"]
		var radius: float = c["radius"]
		var left: int = c["left"]
		var fade := 0.55 + 0.12 * left
		for k in 3:
			# 沿著目標外殼走：兩端都在球面上，中間往外鼓。
			var from := _sphere() * radius * 0.8
			var to := (from + _sphere() * radius * 1.5).limit_length(radius)
			var bulge := (from + to).normalized() * radius * 1.05
			var path := PackedVector3Array([at + from, at + bulge, at + to])
			for n in path.size():
				path[n].y = maxf(path[n].y, 0.08)
			s.arc(_fracture(path, 0.12, 2), 0.2, HUE, fade, _r(0.05, 0.10), SoftFx.Ribbon.ARC, Vector2(0.6, 0.25))
		if at.y < 1.6 and left >= 3:
			for k in 2:
				var foot := Vector3(at.x, 0.1, at.z) + _ring(0.1)
				s.arc(_creep(foot, foot + _ring(_r(0.7, 1.25) * radius * 1.7), 0.16, 3), 0.17, HUE, fade * 0.9, _r(0.06, 0.12),
					SoftFx.Ribbon.ARC, Vector2(1.0, 0.1))
		s.fx.hold_light(5, at, light(), 1.7 * fade, 3.2, 0.09)
		c["left"] = left - 1
		c["wait"] = _r(0.045, 0.085)
		if left <= 1:
			_crawls.remove_at(i)


## 飛行的雷球：小弧從頭部往四周舔，沿途往地面漏電，後面留一段電離霧。
func trail(head: Vector3, dir: Vector3, delta: float, step: float) -> void:
	var travel := dir * step / maxf(delta, 0.001)
	s.puff("volt_glow", head, travel, 0.05, 1.7, 1.4, 0.75)
	# 電漿團每幀換一張、換一個角度，本體自己就在翻騰。
	s.puff("volt_core", head, travel, 0.04, 1.15, 1.05)
	s.puff("volt_flare", head, travel, 0.03, 0.8, 0.6, 0.8)
	for i in _n(120.0 * delta):
		var out := _sphere()
		var from := head + out * 0.12
		var tip := head + out * _r(0.35, 0.75) - dir * _r(0.0, 0.45)
		s.arc(_fracture(PackedVector3Array([from, tip]), 0.15, 3), 0.19, HUE, 1.0, _r(0.04, 0.09), SoftFx.Ribbon.ARC, Vector2(1.0, 0.1)).drift = travel
	for i in _n(20.0 * delta):
		var foot := Vector3(head.x, 0.08, head.z) + dir * _r(-0.4, 0.5) + _ring(_r(0.1, 0.4))
		var leak := s.arc(_fracture(PackedVector3Array([head, foot]), 0.18, 3), 0.17, HUE, 0.85, _r(0.05, 0.09), SoftFx.Ribbon.ARC, Vector2(0.9, 0.3))
		leak.drift = travel
		leak.anchored = true
		s.puff("volt_ground", foot, Vector3.ZERO, 0.14, 0.9, 0.6, 0.9)
	for i in _n(26.0 * delta):
		s.puff("volt_haze", head - dir * _r(0.1, step + 0.3), _sphere() * 0.25, _r(0.35, 0.6), 0.5, 1.0)
	for i in _n(22.0 * delta):
		s.puff("volt_spark", head - dir * _r(0.0, step), -dir * _r(0.3, 1.6) + _sphere() * 1.4, _r(0.25, 0.5), 0.05, 0.02)


## 引爆：電弧貼著地面竄到判定半徑為止，不另外畫圈。
func pulse(center: Vector3, radius: float) -> void:
	var floor_at := Vector3(center.x, 0.0, center.z)
	s.puff("volt_ground", center, Vector3.ZERO, 0.45, radius * 2.6, radius * 2.2)
	s.ripple(true, center + Vector3.UP * 0.4, Vector3.ZERO, 0.32, 0.8, radius * 2.4, 0.8)
	var spokes := _some(9.0)
	for i in spokes:
		var way := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.3, 0.3)) * TAU / spokes)
		var creep := _creep(floor_at + way * 0.12, floor_at + way * radius * _r(0.8, 1.0), 0.22, 4)
		s.arc(creep, 0.27, HUE, 1.15, _r(0.16, 0.3), SoftFx.Ribbon.ARC, Vector2(1.1, 0.25), 0.06)
		# 第二波從輻條末端往兩旁跳，走出判定範圍的外緣。
		var from := creep[creep.size() - 1]
		var side := floor_at + way.rotated(Vector3.UP, _r(0.45, 0.8) * (1.0 if i % 2 == 0 else -1.0)) * radius
		s.arc(_creep(from, side, 0.2, 3), 0.2, HUE, 0.95, _r(0.1, 0.18), SoftFx.Ribbon.ARC, Vector2(0.8, 0.2), 0.03).age = -_r(0.05, 0.16)
	_kick_dust(floor_at)
	s.fx.flash(center + Vector3.UP * 0.7, light(), 2.4, radius + 2.4, 0.4)
