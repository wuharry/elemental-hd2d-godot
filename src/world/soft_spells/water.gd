class_name SoftWater
extends SoftSpell
## 水：有厚度的水柱、撞開的水膜、皇冠水花與濕痕。形狀來自液體模擬的序列幀，背景透過水折射。

const HUE := Color(0.24, 0.72, 1.0)
const SOOT := Color(0.12, 0.38, 0.54)
## 水柱受的重力。比真實世界重一點，弧線才看得出來。
const FALL := 13.0
const RANGE_TIME := 0.42

var _lances: Array[Dictionary] = []


static func looks() -> Dictionary:
	return {
		"water_jet": SoftFx.Look.new({"kind": SoftFx.Kind.JET, "hue": HUE, "soot": SOOT, "heat": Vector2(0.62, 0.5), "opacity": 1.0,
			"fade_in": 0.06, "fade_out": 0.72, "erode": 0.9, "gravity": FALL, "aligned": true, "sway": 0.28, "stretch": 0.035,
			"frames": Vector2(1, 15), "contact": 0.12}),
		"water_burst": SoftFx.Look.new({"kind": SoftFx.Kind.BURST, "hue": HUE, "soot": SOOT, "heat": Vector2(0.8, 0.5), "opacity": 1.0,
			"fade_out": 0.6, "erode": 0.8, "gravity": 2.5, "spin": 0.3, "frames": Vector2(1, 15), "contact": 0.05}),
		"water_crown": SoftFx.Look.new({"kind": SoftFx.Kind.CROWN, "hue": HUE, "soot": SOOT, "heat": Vector2(0.75, 0.45), "opacity": 1.0,
			"fade_out": 0.55, "erode": 0.9, "frames": Vector2(0.5, 11), "contact": 0.0, "upright": true}),
		"water_spout": SoftFx.Look.new({"kind": SoftFx.Kind.SPOUT, "hue": HUE, "soot": SOOT, "heat": Vector2(0.75, 0.45), "opacity": 1.0,
			"fade_out": 0.7, "erode": 0.8, "frames": Vector2(1, 11), "contact": 0.0, "upright": true}),
		"water_drop": SoftFx.Look.new({"kind": SoftFx.Kind.DROP, "hue": HUE, "soot": SOOT, "heat": Vector2(0.85, 0.7), "opacity": 1.0,
			"fade_out": 0.8, "gravity": FALL, "drag": 0.4, "aligned": true, "stretch": 0.16, "contact": 0.0}),
		"water_head": SoftFx.Look.new({"kind": SoftFx.Kind.JET, "vital": true, "hue": HUE, "soot": SOOT, "heat": Vector2(0.75, 0.75), "opacity": 1.0,
			"fade_out": 0.9, "aligned": true, "sway": 0.0, "stretch": 0.004, "frames": Vector2(3, 3.6), "contact": 0.0}),
		"water_orb": SoftFx.Look.new({"kind": SoftFx.Kind.DROP, "hue": HUE, "soot": SOOT, "heat": Vector2(0.9, 0.9), "opacity": 1.0,
			"fade_out": 0.9, "aligned": true, "stretch": 0.02, "contact": 0.0}),
		# 從身上滴下來的水珠，慢慢掛長再落地。
		"water_drip": SoftFx.Look.new({"kind": SoftFx.Kind.DROP, "hue": HUE, "soot": SOOT, "heat": Vector2(1.0, 0.8), "opacity": 1.0,
			"fade_in": 0.08, "fade_out": 0.92, "gravity": FALL, "aligned": true, "stretch": 0.10, "contact": 0.0}),
		"water_mist": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": Color(0.24, 0.46, 0.68), "heat": Vector2(0.16, 0.10), "opacity": 0.24, "cover": 1.0,
			"fade_in": 0.1, "fade_out": 0.2, "erode": 0.4, "drag": 2.2, "gravity": 0.6, "wander": 1.0, "spin": 0.4,
			"frames": Vector2(4, 15), "contact": 0.4}),
		"water_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(0.55, 0.86, 1.0), "heat": Vector2(1.3, 0.9), "fade_out": 0.4, "contact": 0.0}),
		"water_glow": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.5, 0.2), "opacity": 0.4, "fade_out": 0.1, "contact": 0.0}),
		"wet": SoftFx.Look.new({"kind": SoftFx.Kind.WET, "soot": Color(0.012, 0.030, 0.045), "heat": Vector2.ZERO, "opacity": 0.66, "cover": 1.0,
			"fade_in": 0.02, "fade_out": 0.6, "frames": Vector2(0, 1), "contact": 0.0}),
	}


func light() -> Color:
	return Color("#7fd0ff")


func idle() -> bool:
	return _lances.is_empty()


func muzzle(at: Vector3, dir: Vector3) -> void:
	for i in _some(9.0):
		var from := _sphere() * _r(0.35, 0.6)
		var time := _r(0.09, 0.16)
		s.puff("water_orb", at + from, -from / time + dir * 1.5, time, 0.09, 0.05)
	s.puff("water_flare", at + dir * 0.06, dir, 0.075, 0.75, 0.5)
	s.puff("water_burst", at + dir * 0.1, dir * 1.6, 0.26, 0.9, 1.3)
	for i in _some(6.0):
		s.puff("water_drop", at, (dir + _sphere() * 0.7) * _r(1.8, 3.6) + Vector3.UP * 1.2, _r(0.3, 0.5), _r(0.05, 0.08), 0.03)
	s.ripple(true, at, dir * 1.5, 0.2, 0.4, 1.4, 0.5)
	s.fx.flash(at, light(), 1.6, 3.2, 0.2)


## 沿著 ray 飛 distance 公尺、從 height 高處落到地面需要的初速。
static func lob(ray: Vector3, distance: float, height: float, seconds: float) -> Vector3:
	return ray * distance / seconds + Vector3.UP * ((0.12 - height) / seconds + 0.5 * FALL * seconds)


## 水柱：由杖尖甩出一道連續的弧，越遠越散，末端砸在判定距離上。
func spray(origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, delta: float, power: float) -> void:
	var last := reaches.size() - 1
	if last < 0:
		return
	const NOZZLE := 0.5
	var mouth := origin + dir * NOZZLE - Vector3.UP * 0.04
	if _opens(origin):
		stream(self, mouth, dir, reaches, half_angle, power, HUE, 1.0)
		# 第一幀沿路先排好水舌，3 幀內整道水柱就看得到。
		var ahead := _some(9.0 * power)
		for i in ahead:
			var share := (i + rng.randf()) / ahead
			squirt(self, "water_jet", mouth, dir, reaches, half_angle * (0.2 + 0.7 * share), power, share, share * 0.05)
	for i in _n(34.0 * power * delta):
		squirt(self, "water_jet", mouth, dir, reaches, half_angle, power, 0.0, 0.0)
	for i in _n(110.0 * delta):
		var ray := _spread(dir, reaches, half_angle * 1.1)
		var pace := _r(0.34, 0.5)
		s.puff("water_drop", mouth + _sphere() * 0.06, lob(ray, maxf(_reach * _r(0.55, 1.0) - NOZZLE, 0.1), mouth.y, pace) + _sphere() * 0.7,
			pace, _r(0.045, 0.10), 0.05)
	for i in _n(17.0 * power * delta):
		_land(origin, dir, reaches, half_angle, power)
	for i in _n(16.0 * delta):
		var ray := _spread(dir, reaches, half_angle)
		s.puff("water_mist", origin + ray * _reach * _r(0.6, 1.0) - Vector3.UP * (origin.y - 0.3), ray * 1.2 + Vector3.UP * _r(0.5, 1.3), _r(0.5, 0.9), 0.6, _r(1.4, 2.0))
	s.fx.hold_light(1, origin + dir * float(reaches[last / 2]) * 0.6 + Vector3.UP * 0.3, light(), 1.1 + _r(-0.1, 0.1), 4.4, 0.2)


## 三道連續的水柱：中間一道粗，兩側各一道細的把扇形補滿。泥漿共用，所以寫成靜態。
static func stream(who: SoftSpell, mouth: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, power: float, hue: Color, wide: float) -> void:
	var last := reaches.size() - 1
	for lane: float in [0.0, -0.5, 0.5]:
		var ray := dir.rotated(Vector3.UP, lane * half_angle)
		var reach := maxf(reaches[clampi(roundi((lane * 0.5 + 0.5) * last), 0, last)] - 0.5, 0.2)
		var pace := RANGE_TIME * clampf(reach / 5.0, 0.45, 1.0)
		var v := lob(ray, reach * (0.86 if lane != 0.0 else 0.92), mouth.y, pace)
		var path := PackedVector3Array()
		for k in 15:
			var t := pace * k / 14.0
			path.append(mouth + v * t - Vector3.UP * 0.5 * FALL * t * t)
		who.s.arc(path, (0.62 if lane == 0.0 else 0.36) * power * wide, hue, 1.0, 0.58, SoftFx.Ribbon.LIQUID, Vector2(0.42, 1.25), 0.07, true)


## 一截水舌，沿著同一道弧線飛；share 是出手當下已經走了多遠。
static func squirt(who: SoftSpell, look: String, mouth: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, power: float,
		share: float, delay: float) -> void:
	var ray := who._spread(dir, reaches, half_angle)
	var reach := maxf(who._reach * who._r(0.86, 1.0) - 0.5, 0.2)
	var pace := RANGE_TIME * clampf(reach / 5.0, 0.45, 1.0)
	var v := lob(ray, reach, mouth.y, pace)
	var gone := pace * share
	who.s.puff(look, mouth + v * gone - Vector3.UP * 0.5 * FALL * gone * gone, v - Vector3.UP * FALL * gone, maxf(pace - gone, 0.12),
		who._r(0.8, 1.0) * power * (1.0 + share), who._r(1.9, 2.5) * power, 1.0, delay)


## 落點：打在牆上是一片攤開的水膜，落在地上是小皇冠與濕痕。
func _land(origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, power: float) -> void:
	var ray := _spread(dir, reaches, half_angle)
	var open: float = reaches[0]
	for reach in reaches:
		open = maxf(open, reach)
	if _reach < open - 0.4:
		s.puff("water_burst", origin + ray * (_reach - 0.12) + Vector3.UP * _r(-0.4, 0.2), -ray * 0.5, _r(0.3, 0.42), 0.9, _r(1.5, 2.0) * power)
		return
	var at := origin + ray * _reach * _r(0.82, 1.0)
	at.y = 0.0
	s.puff("water_crown", at, Vector3.ZERO, _r(0.32, 0.46), 0.6, _r(1.1, 1.7) * power)
	if rng.randf() < 0.4:
		s.puff("wet", at, Vector3.ZERO, _r(1.4, 1.9), _r(1.2, 1.8) * power, _r(1.3, 1.9) * power)


## 命中：水柱撞開成一片水膜，地面掀起皇冠與中心水柱，水滴拋出去落下，留一灘濕痕。
func hit(at: Vector3, power: float) -> void:
	s.puff("water_flare", at, Vector3.ZERO, 0.07, 1.5 * power, 1.0 * power)
	s.puff("water_burst", at, Vector3.UP * 0.6, _r(0.34, 0.42), 1.5 * power, 3.2 * power)
	s.puff("water_burst", at + _sphere() * 0.15, Vector3.UP * 1.0, _r(0.4, 0.5), 0.9 * power, 2.3 * power, 1.0, 0.03)
	for i in _some(20.0 * power):
		var out := (_ring(1.0) + Vector3.UP * _r(0.5, 1.5)).normalized()
		s.puff("water_drop", at + out * 0.15, out * _r(2.2, 4.8) * power + Vector3.UP * 0.8, _r(0.4, 0.75), _r(0.06, 0.13), 0.05)
	for i in _some(4.0 * power):
		s.puff("water_mist", at + _sphere() * 0.3, _dome() * _r(0.6, 1.4), _r(0.5, 0.9), 0.7, _r(1.4, 2.0) * power)
	s.ripple(true, at, Vector3.ZERO, 0.24, 0.6, 2.6 * power, 0.7)
	if at.y < 1.6:
		var foot := Vector3(at.x, 0.0, at.z)
		s.puff("water_crown", foot, Vector3.ZERO, _r(0.5, 0.6), 1.3 * power, 3.0 * power)
		s.puff("water_spout", foot, Vector3.ZERO, _r(0.6, 0.72), 1.6 * power, 2.4 * power, 1.0, 0.05)
		s.puff("wet", foot, Vector3.ZERO, 1.9, 2.3 * power, 2.5 * power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.4 * power, 4.2, 0.3)


## 飛行的水球：一團被風拉長的水，後面甩出水絲與水滴。
func trail(head: Vector3, dir: Vector3, delta: float, step: float) -> void:
	var travel := dir * step / maxf(delta, 0.001)
	# 亂數固定，水球每幀接著上一幀晃，不會閃成一堆不同的水團。
	s.puff("water_head", head - dir * 0.12, travel, 0.045, 1.5, 1.5).seed = 0.5
	s.puff("water_glow", head, travel, 0.05, 1.3, 1.1)
	for i in _n(30.0 * delta):
		s.puff("water_jet", head - dir * _r(0.1, step + 0.2), dir * _r(3.0, 6.0) + _sphere() * 0.5, _r(0.2, 0.32), 0.8, _r(0.9, 1.3))
	for i in _n(46.0 * delta):
		s.puff("water_drop", head - dir * _r(0.0, step + 0.2), dir * _r(0.5, 3.5) + _sphere() * 1.1, _r(0.35, 0.6), _r(0.05, 0.10), 0.04)
	for i in _n(10.0 * delta):
		s.puff("water_mist", head - dir * 0.3, _sphere() * 0.3, _r(0.35, 0.55), 0.4, _r(0.7, 1.0))


## 高壓水束：一道繃直的水，外層被剝成水霧，命中端持續噴濺。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	var path := PackedVector3Array()
	var count := clampi(ceili(span / 0.4) + 1, 3, 26)
	for k in count:
		path.append(start.lerp(end, float(k) / (count - 1)))
	s.arc(path, 0.5 * power, HUE, 1.0, 0.46, SoftFx.Ribbon.LIQUID, Vector2(0.55, 1.15), 0.05, true)
	_lances.append({"a": start, "b": end, "age": 0.0, "power": power})
	var ahead := _some(span * 1.6)
	for i in ahead:
		var t := (i + rng.randf()) / ahead
		s.puff("water_jet", start + dir * span * t, dir * 9.0 * (1.0 - 0.6 * t), _r(0.2, 0.32), 0.8 * power, _r(1.3, 1.8) * power, 1.0, t * span / 100.0)
	s.fx.flash(start.lerp(end, 0.5) + Vector3.UP * 0.2, light(), 1.6, minf(span * 0.5 + 2.0, 5.0), 0.4)


func tick(delta: float) -> void:
	for i in range(_lances.size() - 1, -1, -1):
		var lance := _lances[i]
		var start: Vector3 = lance["a"]
		var end: Vector3 = lance["b"]
		var span := start.distance_to(end)
		var dir := (end - start) / maxf(span, 0.01)
		var gone := smoothstep(0.25, 0.42, float(lance["age"]))
		for k in _n(5.0 * span * (1.0 - gone) * delta):
			var t := _r(gone, 0.8)
			s.puff("water_jet", start + dir * span * t, dir * _r(7.0, 10.0) * (1.0 - t * 0.7), _r(0.16, 0.26), 0.7, _r(1.1, 1.6))
		for k in _n(14.0 * span * delta):
			var t := _r(gone, 1.0)
			s.puff("water_drop", start + dir * span * t, dir * _r(1.0, 4.0) + _across(dir) * _r(0.8, 2.2), _r(0.35, 0.6), _r(0.05, 0.09), 0.04)
		for k in _n(16.0 * delta):
			s.puff("water_burst", end - dir * 0.1 + _sphere() * 0.1, -dir * 0.6, _r(0.22, 0.32), 0.7, _r(1.5, 2.2) * float(lance["power"]))
		for k in _n(3.0 * span * delta):
			s.puff("water_mist", start + dir * span * _r(gone, 1.0), dir * 0.8 + _sphere() * 0.4, _r(0.4, 0.7), 0.5, _r(0.9, 1.3))
		lance["age"] = float(lance["age"]) + delta
		if float(lance["age"]) >= 0.42:
			_lances.remove_at(i)


## 全身濕透：水珠沿著輪廓往下滴，落地濺起一小圈水花，腳下的濕痕跟著人走。
## 粒子快用完時先讓給出招；clock 是呼叫端的物理時間，掉格時疏密才不會變。
func soak_body(feet: Vector3, height: float, drift: Vector3, clock: float, delta: float) -> void:
	if _crowded():
		return
	var phase := _phase(feet)
	for beat in range(_beat(12.0, clock - delta, phase), _beat(12.0, clock, phase)):
		var side := 1.0 if beat % 2 == 0 else -1.0
		var from := feet + s.right * side * _r(0.06, 0.36) - s.behind * _r(0.05, 0.28) + Vector3.UP * height * _r(0.35, 0.95)
		var fall := sqrt(2.0 * from.y / FALL)
		var size := _r(0.05, 0.085)
		s.puff("water_drip", from, drift * 0.5, fall, size, size)
		if beat % 3 == 0:
			var land := from + drift * 0.5 * fall
			s.puff("water_crown", Vector3(land.x, 0.0, land.z), Vector3.ZERO, 0.26, 0.14, _r(0.28, 0.40), 1.0, fall)
	for beat in range(_beat(1.1, clock - delta, phase), _beat(1.1, clock, phase)):
		s.puff("wet", feet, Vector3.ZERO, 2.6, 1.15, 1.35)


## 範圍水花：水從中心湧起，貼地往外推到判定半徑為止。
func pulse(center: Vector3, radius: float) -> void:
	var foot := Vector3(center.x, 0.0, center.z)
	s.puff("wet", foot, Vector3.ZERO, 2.0, radius * 2.3, radius * 2.5)
	s.puff("water_spout", foot, Vector3.ZERO, 0.8, radius * 1.5, radius * 2.0)
	s.puff("water_crown", foot, Vector3.ZERO, 0.6, radius * 1.1, radius * 2.3)
	# 拋出去的水要多而碎、遠近高低都不同；幾大條等間隔排開會像章魚腳。
	for i in _some(20.0):
		var way := _ring(1.0)
		var time := _r(0.28, 0.52)
		var from := foot + way * radius * _r(0.15, 0.45) + Vector3.UP * 0.2
		var land := foot + way * radius * _r(0.6, 0.97)
		s.puff("water_jet", from, (land - from) / time + Vector3.UP * 0.5 * FALL * time, time, _r(0.35, 0.6), _r(0.7, 1.1), 1.0, _r(0.0, 0.08))
		if i % 3 == 0:
			s.puff("water_crown", land, Vector3.ZERO, _r(0.34, 0.5), 0.35, _r(0.6, 1.0), 1.0, time)
	for i in _some(30.0):
		var out := (_ring(1.0) + Vector3.UP * _r(0.8, 2.4)).normalized()
		s.puff("water_drop", foot + out * 0.3, out * _r(2.2, 5.0), _r(0.5, 0.9), _r(0.05, 0.12), 0.04)
	s.fx.flash(center + Vector3.UP * 0.7, light(), 1.8, radius + 2.4, 0.35)
