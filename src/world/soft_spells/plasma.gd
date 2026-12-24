class_name SoftPlasma
extends SoftFusion
## 電漿：白熱的芯外面纏著一股橘火、一股紫電，沿線不斷跳出短電弧、往下滴熔融的火花。
## 命中是一團粉白的電漿爆開，火舌與電弧一起往外竄，地面留下焦痕。

const HUE := Color(0.94, 0.42, 1.0)
const FIRE := Color(1.0, 0.42, 0.10)
const VOLT := Color(0.58, 0.32, 1.0)
const CORE := Color(1.0, 0.66, 0.94)
## 光束維持多久，之後由杖尖往命中端收掉。
const HOLD := 0.44

var _beams: Array[Dictionary] = []


static func looks() -> Dictionary:
	var made := SoftFusion.standard("plasma", HUE, Color(1.0, 0.80, 1.0))
	made.merge({
		# 滴落的熔融火花：橘白色、有重量，落地彈一下。
		"plasma_drip": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(1.0, 0.50, 0.16), "heat": Vector2(1.8, 0.5), "fade_out": 0.6,
			"drag": 0.7, "gravity": 12.0, "aligned": true, "stretch": 0.28, "contact": 0.03, "bounce": true}),
		"plasma_spark": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.72, 0.44, 1.0), "heat": Vector2(1.7, 0.5), "fade_out": 0.5,
			"drag": 1.6, "gravity": 3.0, "wander": 6.0, "aligned": true, "stretch": 0.22, "contact": 0.03}),
		"plasma_ball": SoftFx.Look.new({"kind": SoftFx.Kind.BLAST, "vital": true, "hue": HUE, "soot": Color(0.10, 0.04, 0.12), "heat": Vector2(1.9, 1.4), "opacity": 0.95, "cover": 0.8,
			"fade_out": 0.3, "frames": Vector2(2, 6), "contact": 0.05}),
		# 火舌：亮處是粉白，退燒後轉成橘紅。
		"plasma_lick": SoftFx.Look.new({"kind": SoftFx.Kind.FLAME, "hue": Color(1.0, 0.40, 0.30), "soot": Color(0.09, 0.04, 0.07), "heat": Vector2(1.3, 0.4), "opacity": 0.9, "cover": 0.7,
			"fade_out": 0.45, "erode": 0.6, "drag": 4.2, "gravity": -3.5, "wander": 4.0, "aligned": true, "frames": Vector2(2, 15)}),
		"plasma_haze": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": Color(0.13, 0.09, 0.16), "heat": Vector2(0.12, 0.0), "opacity": 0.36, "cover": 1.0,
			"fade_in": 0.12, "fade_out": 0.2, "erode": 0.45, "drag": 1.6, "gravity": -0.9, "wander": 1.6, "spin": 0.7,
			"frames": Vector2(4, 15), "contact": 0.4}),
		"plasma_scorch": SoftFx.Look.new({"kind": SoftFx.Kind.SCORCH, "hue": Color(1.0, 0.36, 0.52), "heat": Vector2(1.05, -0.5), "cover": 1.0, "fade_in": 0.02, "fade_out": 0.55, "contact": 0.0}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "plasma"
	hue = HUE
	pair = [Elements.Type.FIRE, Elements.Type.LIGHTNING]


func light() -> Color:
	return Color("#ffa6f2")


func idle() -> bool:
	return super() and _beams.is_empty()


## 光束：白芯筆直，火與電各一股繞著它捲；兩端收在杖尖與命中點。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	var count := clampi(ceili(span * 4.5), 8, 34)
	var line := PackedVector3Array()
	for k in count + 1:
		line.append(start.lerp(end, float(k) / count))
	s.arc(_straight(start, end), 0.50 * power, CORE, 1.25, HOLD, SoftFx.Ribbon.RAY, Vector2(0.8, 1.0), 0.04, true)
	s.arc(_straight(start, end), 1.8 * power, HUE, 0.36, HOLD, SoftFx.Ribbon.HALO, Vector2(0.9, 1.1))
	var turns := maxf(span * 0.46, 0.8)
	var flame := s.arc(line.duplicate(), 0.66 * power, FIRE, 0.9, HOLD, SoftFx.Ribbon.STREAM, Vector2(0.7, 1.05), 0.05, true)
	flame.coil = Vector3(0.20 * power, turns, 3.0)
	var volt := s.arc(line.duplicate(), 0.34 * power, VOLT, 1.05, HOLD, SoftFx.Ribbon.ARC, Vector2(0.9, 1.0), 0.05, true)
	volt.coil = Vector3(0.24 * power, turns, 3.0)
	volt.phase = 0.5
	_beams.append({"a": start, "b": end, "age": 0.0, "power": power})
	for i in _some(span * 2.4):
		var t := rng.randf()
		s.puff("plasma_drip", start + dir * span * t + _across(dir) * 0.1, dir * _r(0.5, 2.5) + _across(dir) * _r(0.4, 1.6) + Vector3.UP * _r(0.0, 1.2), _r(0.45, 0.85), _r(0.05, 0.085), 0.02, 1.0, t * 0.05)
	for i in _some(span * 0.9):
		s.puff("plasma_haze", start.lerp(end, rng.randf()) + _sphere() * 0.1, _sphere() * 0.3 + Vector3.UP * 0.25, _r(0.5, 0.9), 0.35, _r(0.8, 1.2), 1.0, _r(0.05, 0.2))
	s.ripple(false, start.lerp(end, 0.4), dir + Vector3.UP * 0.6, 0.5, 1.0, 2.0, 0.8)
	s.fx.flash(start.lerp(end, 0.45) + Vector3.UP * 0.2, light(), 2.8, minf(span * 0.5 + 2.2, 5.4), 0.4)


func tick(delta: float) -> void:
	super(delta)
	for i in range(_beams.size() - 1, -1, -1):
		var b := _beams[i]
		var start: Vector3 = b["a"]
		var end: Vector3 = b["b"]
		var span := start.distance_to(end)
		var dir := (end - start) / maxf(span, 0.01)
		var power: float = b["power"]
		# 收掉的那一段不再冒東西。
		var gone := smoothstep(0.55, 1.0, float(b["age"]) / HOLD)
		# 從芯跳出去又彎回來的短電弧，每格都是新的。
		for k in _n(26.0 * minf(span * 0.3, 1.6) * (1.0 - gone) * delta):
			var from := start + dir * span * _r(gone, 0.96)
			var out := _across(dir)
			var tip := from + dir * _r(0.3, 0.8) + out * _r(0.25, 0.55) * power
			s.arc(_fracture(PackedVector3Array([from, tip]), 0.12, 2), 0.14 * power, VOLT, _r(0.8, 1.1), _r(0.05, 0.09), SoftFx.Ribbon.ARC, Vector2(1.0, 0.2))
		for k in _n(20.0 * span * 0.3 * (1.0 - gone) * delta):
			var from := start + dir * span * _r(gone, 1.0)
			s.puff("plasma_drip", from, dir * _r(0.5, 2.0) + _across(dir) * _r(0.3, 1.4), _r(0.45, 0.8), _r(0.05, 0.08), 0.02)
		for k in _n(14.0 * span * 0.3 * (1.0 - gone) * delta):
			s.puff("plasma_spark", start + dir * span * _r(gone, 1.0), _across(dir) * _r(1.0, 2.6) + dir * _r(1.0, 3.0), _r(0.2, 0.4), 0.05, 0.02)
		# 命中端被持續灌注，直到光束收完。照時間補，不照幀數：120 格時不會亮一倍。
		for k in _n(60.0 * delta):
			s.puff("plasma_ball", end - dir * 0.06, Vector3.ZERO, 0.05, _r(0.8, 1.2) * power, 0.6)
		var flicker := 0.75 + 0.25 * sin(s.time * 53.0) + _r(-0.1, 0.1)
		s.fx.hold_light(7, start.lerp(end, 0.3) + Vector3.UP * 0.1, light(), 2.4 * flicker * (1.0 - gone), minf(span * 0.4 + 2.2, 5.0), 0.12)
		s.fx.hold_light(8, end + Vector3.UP * 0.15, Color("#ffb37a"), 2.6 * flicker, 4.4, 0.14)
		b["age"] = float(b["age"]) + delta
		if float(b["age"]) >= HOLD:
			_beams.remove_at(i)


## 命中：白閃一格，電漿團脹開、火舌與電弧外竄，熔融的火花落地彈跳；六幀內退掉，留下焦痕與薄煙。
func hit(at: Vector3, power: float) -> void:
	s.puff("plasma_flare", at, Vector3.ZERO, 0.08, 2.4 * power, 1.5 * power)
	s.puff("plasma_ball", at, Vector3.ZERO, 0.16, 1.1 * power, 2.0 * power)
	s.puff("plasma_glow", at, Vector3.ZERO, 0.28, 3.2 * power, 2.0 * power, 1.1)
	for i in _some(6.0 * power):
		var out := _dome()
		s.puff("plasma_lick", at + out * 0.15, out * _r(3.4, 6.4) * power, _r(0.18, 0.3), 0.5, _r(0.8, 1.15) * power)
	for i in _some(6.0 * power):
		var tip := at + (_sphere() + Vector3.UP * 0.3).normalized() * _r(0.8, 1.5) * power
		tip.y = maxf(tip.y, 0.08)
		s.arc(_fracture(PackedVector3Array([at, tip]), 0.2, 3), 0.20 * power, VOLT, _r(0.9, 1.2), _r(0.08, 0.16), SoftFx.Ribbon.ARC, Vector2(1.0, 0.1), 0.02)
	for i in _some(24.0 * power):
		s.puff("plasma_drip", at, _dome() * _r(2.0, 5.6) * power + Vector3.UP * 1.6, _r(0.5, 1.0), _r(0.05, 0.09), 0.02)
	for i in _some(10.0 * power):
		s.puff("plasma_spark", at, _sphere() * _r(2.0, 5.0) * power, _r(0.2, 0.45), 0.05, 0.02)
	for i in _some(3.0 * power):
		s.puff("plasma_haze", at + _sphere() * 0.25, Vector3.UP * _r(0.6, 1.2) + _sphere() * 0.5, _r(0.7, 1.1), 0.5, _r(0.9, 1.3) * power, 1.0, _r(0.06, 0.2))
	s.ripple(true, at, Vector3.ZERO, 0.26, 0.8, 3.4 * power, power)
	s.ripple(false, at + Vector3.UP * 0.4, Vector3.UP * 0.8, 0.8, 1.2, 2.2, 0.9)
	if at.y < 1.6:
		s.puff("plasma_scorch", at, Vector3.ZERO, 2.2, 1.5 * power, 1.6 * power)
		s.puff("plasma_ground", at, Vector3.ZERO, 0.45, 3.2 * power, 2.6 * power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 3.8 * power, 5.0, 0.4)
