class_name SoftEarth
extends SoftSpell
## 土：碎石有真正的網格與重量，塵土受場景光，地面留下龜裂。泥漿用液體的序列幀，改成不透光。

const DUST := Color(0.25, 0.185, 0.130)
const MUD := Color(0.115, 0.072, 0.045)
const GLOW := Color(1.0, 0.60, 0.22)
## 泥漿受的重力。比真實世界重一點，弧線才看得出來。
const FALL := 13.0
const RANGE_TIME := 0.42


static func looks() -> Dictionary:
	return {
		"earth_dust": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "soot": DUST, "heat": Vector2.ZERO, "opacity": 0.62, "cover": 1.0,
			"fade_in": 0.08, "fade_out": 0.25, "erode": 0.45, "drag": 2.8, "gravity": -0.5, "wander": 1.0, "spin": 0.5,
			"frames": Vector2(3, 15), "contact": 0.4}),
		"earth_burst": SoftFx.Look.new({"kind": SoftFx.Kind.BLAST, "soot": DUST, "heat": Vector2.ZERO, "opacity": 0.78, "cover": 1.0,
			"fade_out": 0.15, "erode": 0.9, "drag": 3.2, "gravity": -0.6, "frames": Vector2(3, 14), "contact": 0.4, "upright": true}),
		"earth_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(1.0, 0.76, 0.42), "heat": Vector2(1.2, 0.8), "fade_out": 0.4, "contact": 0.0}),
		"earth_spark": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": GLOW, "heat": Vector2(1.2, 0.3), "fade_out": 0.5,
			"drag": 1.6, "gravity": 9.0, "aligned": true, "stretch": 0.16, "contact": 0.03, "bounce": true}),
		"crack": SoftFx.Look.new({"kind": SoftFx.Kind.CRACK, "hue": GLOW, "soot": Color(0.030, 0.020, 0.014), "heat": Vector2(0.36, -1.6), "opacity": 0.92, "cover": 1.0,
			"fade_out": 0.62, "frames": Vector2(0, 1), "contact": 0.0}),
		"mud_jet": SoftFx.Look.new({"kind": SoftFx.Kind.JET, "hue": MUD, "soot": MUD, "heat": Vector2(0.10, 0.10), "opacity": 1.0, "cover": 1.0,
			"fade_in": 0.06, "fade_out": 0.75, "erode": 0.9, "gravity": FALL, "aligned": true, "sway": 0.28, "stretch": 0.03,
			"frames": Vector2(1, 15), "contact": 0.12}),
		"mud_crown": SoftFx.Look.new({"kind": SoftFx.Kind.CROWN, "hue": MUD, "soot": MUD, "heat": Vector2(0.10, 0.10), "opacity": 1.0, "cover": 1.0,
			"fade_out": 0.6, "erode": 0.8, "frames": Vector2(1, 11), "contact": 0.0, "upright": true}),
		"mud_drop": SoftFx.Look.new({"kind": SoftFx.Kind.DROP, "hue": MUD, "soot": MUD, "heat": Vector2(0.10, 0.10), "opacity": 1.0, "cover": 1.0,
			"fade_out": 0.85, "gravity": FALL, "drag": 0.4, "aligned": true, "stretch": 0.12, "contact": 0.0}),
		"mud_stain": SoftFx.Look.new({"kind": SoftFx.Kind.WET, "soot": Color(0.040, 0.025, 0.015), "heat": Vector2.ZERO, "opacity": 0.85, "cover": 1.0,
			"fade_in": 0.02, "fade_out": 0.6, "frames": Vector2(0, 1), "contact": 0.0}),
	}


func light() -> Color:
	return Color("#ffc885")


func muzzle(at: Vector3, dir: Vector3) -> void:
	for i in _some(8.0):
		var from := _sphere() * _r(0.35, 0.6)
		var time := _r(0.09, 0.16)
		s.puff("earth_spark", at + from, -from / time + dir * 1.5, time, 0.05, 0.03)
	s.puff("earth_flare", at + dir * 0.06, dir, 0.07, 0.8, 0.5)
	for i in _some(5.0):
		s.puff("earth_dust", at + _sphere() * 0.1, (dir + _sphere() * 0.7) * _r(1.4, 3.0), _r(0.4, 0.7), 0.4, _r(0.9, 1.3))
	for i in _some(4.0):
		_chunk(at, (dir + _sphere() * 0.8) * _r(1.6, 3.2) + Vector3.UP * 1.4, _r(0.05, 0.10), _r(0.5, 0.8))
	s.ripple(true, at, dir * 1.5, 0.2, 0.4, 1.5, 0.5)
	s.fx.flash(at, light(), 1.3, 3.0, 0.18)


func _chunk(at: Vector3, velocity: Vector3, size: float, seconds: float, delay := 0.0) -> SoftFx.Shard:
	var c := s.shard(SoftFx.Solid.ROCK, at, velocity, _sphere(), Vector3(size, size * _r(0.7, 1.3), size * _r(0.6, 1.0)), seconds, delay)
	c.spin = _r(4.0, 13.0)
	c.gravity = 17.0
	c.slide = 6.5
	c.heat = 0.35
	return c


## 飛行的石塊：石塊本體照舊，後面拖著塵土，一路掉小石子。
func trail(head: Vector3, dir: Vector3, delta: float, step: float) -> void:
	for i in _n(30.0 * delta):
		s.puff("earth_dust", head - dir * _r(0.1, step + 0.3) + _sphere() * 0.12, dir * _r(0.4, 1.6) + _sphere() * 0.35, _r(0.5, 0.95), 0.45, _r(0.9, 1.4))
	for i in _n(15.0 * delta):
		_chunk(head + _sphere() * 0.15, dir * _r(1.0, 3.5) + _sphere() * 0.8, _r(0.045, 0.09), _r(0.5, 0.9))


## 命中：石塊崩開，大小碎石往上往外拋、落地彈一次停住；塵土翻起，地面龜裂。
func hit(at: Vector3, power: float) -> void:
	s.puff("earth_flare", at, Vector3.ZERO, 0.07, 1.7 * power, 1.1 * power)
	for i in 2:
		s.puff("earth_burst", at + _sphere() * 0.15, Vector3.UP * 0.7 + _sphere() * 0.5, _r(0.42, 0.6), 1.2 * power, _r(2.0, 2.5) * power, 1.0, i * 0.03)
	for i in _some(17.0 * power):
		var big := rng.randf()
		# 大塊飛得慢、落得近，小塊噴得遠。
		var size := lerpf(0.07, 0.32, big * big) * power
		_chunk(at + _sphere() * 0.15, _dome() * _r(1.8, 3.0) * (1.7 - big * 0.8) + Vector3.UP * _r(1.4, 3.8), size, _r(1.1, 1.9))
	for i in _some(9.0 * power):
		s.puff("earth_spark", at, _dome() * _r(2.0, 5.0), _r(0.25, 0.5), 0.05, 0.02)
	for i in _some(6.0 * power):
		s.puff("earth_dust", at + _sphere() * 0.3, _dome() * _r(1.0, 2.6), _r(0.7, 1.3), 0.6, _r(1.2, 1.8) * power, 1.0, _r(0.0, 0.08))
	s.ripple(true, at, Vector3.ZERO, 0.26, 0.7, 3.2 * power, power)
	if at.y < 1.6:
		var foot := Vector3(at.x, 0.0, at.z)
		s.puff("crack", foot, Vector3.ZERO, 2.0, 2.4 * power, 2.45 * power)
		_kick_dust(foot)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 1.2 * power, 4.2, 0.20)


## 碎石射線：一串石頭夾著塵土往前掃，像砂石從管口噴出去。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	var count := _some(span * 5.5 * power)
	for i in count:
		# 出手當下沿線就排滿，後面再補四分之一秒。
		var t := (i + rng.randf()) / count
		var late := t if i % 2 == 0 else 0.0
		var pace := _r(13.0, 18.0)
		var wait := _r(0.0, 0.24) if i % 2 == 1 else 0.0
		var c := _chunk(start + dir * span * late + _across(dir) * _r(0.02, 0.16), dir * pace + _across(dir) * 0.5, _r(0.08, 0.20) * power,
			maxf(span * (1.0 - late) / pace, 0.04), wait)
		c.gravity = 0.0
		c.heat = 0.8
	for i in _some(span * 4.0):
		var t := rng.randf()
		s.puff("earth_dust", start + dir * span * t + _across(dir) * 0.08, dir * _r(4.0, 8.0) + _across(dir) * _r(0.2, 0.9), _r(0.4, 0.8), 0.45, _r(1.0, 1.5) * power, 1.0, _r(0.0, 0.25))
	for i in _some(span * 2.0):
		s.puff("earth_spark", start + dir * span * rng.randf(), dir * _r(5.0, 10.0) + _across(dir) * 1.4, _r(0.2, 0.4), 0.05, 0.02)
	s.fx.flash(start.lerp(end, 0.4) + Vector3.UP * 0.2, light(), 1.5, minf(span * 0.5 + 2.0, 5.0), 0.36)


## 泥漿：由杖尖甩出一道連續的弧，越遠越散，末端砸在判定距離上。又稠又重，不透光。
func spray(origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, delta: float, power: float) -> void:
	var last := reaches.size() - 1
	if last < 0:
		return
	var mouth := origin + dir * 0.5 - Vector3.UP * 0.04
	if _opens(origin):
		_stream(mouth, dir, reaches, half_angle, power)
		# 第一幀沿路先排好泥舌，3 幀內整道泥柱就看得到。
		var ahead := _some(10.0 * power)
		for i in ahead:
			var share := (i + rng.randf()) / ahead
			_squirt(mouth, dir, reaches, half_angle * (0.2 + 0.7 * share), power, share, share * 0.05)
	for i in _n(34.0 * power * delta):
		_squirt(mouth, dir, reaches, half_angle, power, 0.0, 0.0)
	for i in _n(90.0 * delta):
		var ray := _spread(dir, reaches, half_angle * 1.1)
		var pace := _r(0.34, 0.5)
		s.puff("mud_drop", mouth + _sphere() * 0.06, _lob(ray, maxf(_reach * _r(0.5, 1.0) - 0.5, 0.1), mouth.y, pace) + _sphere() * 0.7, pace, _r(0.06, 0.13), 0.06)
	for i in _n(14.0 * power * delta):
		var ray := _spread(dir, reaches, half_angle)
		var at := origin + ray * _reach * _r(0.8, 1.0)
		at.y = 0.0
		s.puff("mud_crown", at, Vector3.ZERO, _r(0.32, 0.46), 0.6, _r(1.1, 1.6) * power)
		if rng.randf() < 0.45:
			s.puff("mud_stain", at, Vector3.ZERO, _r(1.6, 2.2), _r(1.2, 1.8) * power, _r(1.3, 1.9) * power)


## 沿著 ray 飛 distance 公尺、從 height 高處落到地面需要的初速。
func _lob(ray: Vector3, distance: float, height: float, seconds: float) -> Vector3:
	return ray * distance / seconds + Vector3.UP * ((0.12 - height) / seconds + 0.5 * FALL * seconds)


## 三道連續的泥柱：中間一道粗，兩側各一道細的把扇形補滿。
func _stream(mouth: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, power: float) -> void:
	var last := reaches.size() - 1
	for lane: float in [0.0, -0.5, 0.5]:
		var ray := dir.rotated(Vector3.UP, lane * half_angle)
		var reach := maxf(reaches[clampi(roundi((lane * 0.5 + 0.5) * last), 0, last)] - 0.5, 0.2)
		var pace := RANGE_TIME * clampf(reach / 5.0, 0.45, 1.0)
		var v := _lob(ray, reach * (0.86 if lane != 0.0 else 0.92), mouth.y, pace)
		var path := PackedVector3Array()
		for k in 15:
			var t := pace * k / 14.0
			path.append(mouth + v * t - Vector3.UP * 0.5 * FALL * t * t)
		s.arc(path, (0.62 if lane == 0.0 else 0.36) * power * 0.86, MUD, 1.0, 0.58, SoftFx.Ribbon.LIQUID, Vector2(0.42, 1.25), 0.07, true)


## 一截泥舌，沿著同一道弧線飛；share 是出手當下已經走了多遠。
func _squirt(mouth: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, power: float, share: float, delay: float) -> void:
	var ray := _spread(dir, reaches, half_angle)
	var reach := maxf(_reach * _r(0.86, 1.0) - 0.5, 0.2)
	var pace := RANGE_TIME * clampf(reach / 5.0, 0.45, 1.0)
	var v := _lob(ray, reach, mouth.y, pace)
	var gone := pace * share
	s.puff("mud_jet", mouth + v * gone - Vector3.UP * 0.5 * FALL * gone * gone, v - Vector3.UP * FALL * gone, maxf(pace - gone, 0.12),
		_r(0.8, 1.0) * power * (1.0 + share), _r(1.9, 2.5) * power, 1.0, delay)


## 隆起：地面裂開，石筍由內往外頂出來，最外圈就是判定半徑。
func pulse(center: Vector3, radius: float) -> void:
	var foot := Vector3(center.x, 0.0, center.z)
	s.puff("crack", foot, Vector3.ZERO, 2.0, radius * 2.1, radius * 2.15)
	for band: Vector2 in [Vector2(0.42, 5.0), Vector2(0.86, 9.0)]:
		var count := _some(band.y)
		for i in count:
			var out := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.3, 0.3)) * TAU / count)
			var tall := _r(0.45, 0.8) * (1.2 - band.x * 0.5)
			var c := s.shard(SoftFx.Solid.ROCK, foot + out * radius * band.x - Vector3.UP * 0.08, Vector3.ZERO, Vector3.UP + out * _r(0.3, 0.7),
				Vector3(tall * 0.5, tall, tall * 0.42), _r(0.7, 1.0), band.x * 0.10)
			c.grow = 0.07
			c.heat = 0.8
			s.puff("earth_dust", foot + out * radius * band.x + Vector3.UP * 0.2, out * _r(0.8, 1.8) + Vector3.UP * 0.8, _r(0.7, 1.2), 0.5, _r(1.1, 1.6), 1.0, band.x * 0.08)
	for i in _some(12.0):
		_chunk(foot + _ring(_r(0.2, radius * 0.7)) + Vector3.UP * 0.2, _dome() * 1.6 + Vector3.UP * _r(2.4, 4.6), _r(0.07, 0.22), _r(1.0, 1.6))
	_kick_dust(foot)
	s.ripple(true, center + Vector3.UP * 0.4, Vector3.ZERO, 0.3, 0.8, radius * 2.3, 0.9)
	s.fx.flash(center + Vector3.UP * 0.7, light(), 1.6, radius + 2.4, 0.3)


func raise(at: Vector3) -> void:
	super(at)
	for i in _some(10.0):
		_chunk(at + _ring(0.4) + Vector3.UP * 0.2, _dome() * 1.8 + Vector3.UP * _r(1.4, 3.0), _r(0.07, 0.18), _r(0.9, 1.4))
	s.puff("crack", at, Vector3.ZERO, 1.8, 2.0, 2.05)
