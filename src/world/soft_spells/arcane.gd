class_name SoftArcane
extends SoftSpell
## 奧術：兩股能量帶互相纏繞前進，紫到紅；命中先往內塌再彈開，符文碎片旋轉飄散。

const VIOLET := Color(0.56, 0.20, 1.0)
const RUBY := Color(1.0, 0.13, 0.36)

var _weaves: Array[Dictionary] = []


static func looks() -> Dictionary:
	return {
		"rune_violet": SoftFx.Look.new({"kind": SoftFx.Kind.RUNE, "hue": Color(0.62, 0.26, 1.0), "heat": Vector2(0.82, 0.5), "fade_in": 0.10, "fade_out": 0.5, "erode": 0.9,
			"drag": 3.0, "gravity": -0.5, "spin": 2.6, "contact": 0.0}),
		"rune_ruby": SoftFx.Look.new({"kind": SoftFx.Kind.RUNE, "hue": Color(1.0, 0.18, 0.42), "heat": Vector2(0.82, 0.5), "fade_in": 0.10, "fade_out": 0.5, "erode": 0.9,
			"drag": 3.0, "gravity": -0.5, "spin": 2.6, "contact": 0.0}),
		"arcane_mote": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.86, 0.30, 0.95), "heat": Vector2(1.5, 0.4), "fade_out": 0.5,
			"drag": 1.8, "gravity": -0.7, "wander": 4.0, "aligned": true, "stretch": 0.10, "contact": 0.03}),
		"arcane_pull": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.80, 0.34, 1.0), "heat": Vector2(0.8, 1.6), "fade_out": 0.9,
			"aligned": true, "stretch": 0.12, "contact": 0.0}),
		"arcane_glow": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": VIOLET, "heat": Vector2(0.85, 0.4), "opacity": 0.65, "fade_out": 0.1, "contact": 0.0}),
		"arcane_heart": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "vital": true, "hue": RUBY, "heat": Vector2(1.3, 0.8), "opacity": 0.9, "fade_out": 0.3, "contact": 0.0}),
		"arcane_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(0.94, 0.52, 1.0), "heat": Vector2(1.6, 1.1), "fade_out": 0.4, "contact": 0.0}),
		"arcane_ground": SoftFx.Look.new({"kind": SoftFx.Kind.GROUND_GLOW, "hue": VIOLET, "heat": Vector2(0.65, 0.3), "opacity": 0.55, "fade_out": 0.05, "contact": 0.0}),
	}


func light() -> Color:
	return Color("#d58bff")


func idle() -> bool:
	return _weaves.is_empty()


func _rune(at: Vector3, velocity: Vector3, seconds: float, size: float, delay := 0.0) -> void:
	s.puff("rune_violet" if rng.randf() < 0.55 else "rune_ruby", at, velocity, seconds, size * 0.7, size, 1.0, delay)


func muzzle(at: Vector3, dir: Vector3) -> void:
	for i in _some(10.0):
		var from := _sphere() * _r(0.4, 0.7)
		var time := _r(0.09, 0.16)
		s.puff("arcane_pull", at + from, -from / time + dir * 1.2, time, 0.07, 0.03)
	s.puff("arcane_flare", at + dir * 0.06, dir, 0.075, 1.0, 0.6)
	s.puff("arcane_heart", at, dir * 1.2, 0.24, 1.1, 0.5)
	s.puff("arcane_glow", at, dir * 1.2, 0.3, 1.8, 1.0)
	# 幾枚符文圍著杖尖亮起，隨即被帶往前方。
	var side := dir.cross(Vector3.UP).normalized()
	for i in 5:
		var out := side.rotated(dir, i * TAU / 5.0 + 0.3)
		_rune(at + out * 0.38, out * 0.5 + dir * _r(0.8, 1.6), _r(0.4, 0.6), 0.30)
	s.ripple(true, at, dir * 1.5, 0.2, 0.4, 1.6, 0.55)
	s.fx.flash(at, light(), 2.2, 3.4, 0.22)


func cast_circle(feet: Vector3) -> void:
	super(feet)
	s.puff("arcane_ground", feet, Vector3.ZERO, 0.35, 2.0, 2.4, 0.8)


## 光束：紫、紅兩股繞著同一條軸往前捲，兩端收在杖尖與命中點。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	var count := clampi(ceili(span * 4.5), 8, 34)
	var line := PackedVector3Array()
	for k in count + 1:
		line.append(start.lerp(end, float(k) / count))
	var turns := maxf(span * 0.42, 0.8)
	for strand in 2:
		var hue := VIOLET if strand == 0 else RUBY
		var other := RUBY if strand == 0 else VIOLET
		var a := s.arc(line.duplicate(), 0.62 * power, hue, 0.84, 0.46, SoftFx.Ribbon.STREAM, Vector2(0.7, 1.05), 0.05, true)
		# 外面裹一層被甩開的細絲，亮底的雪地上靠它撐出紫紅色。
		var veil := s.arc(line.duplicate(), 1.05 * power, hue, 0.80, 0.44, SoftFx.Ribbon.WISP, Vector2(0.6, 1.0), 0.05, true)
		for band: SoftFx.Arc in [a, veil]:
			band.coil = Vector3(0.21 * power, turns, 2.6)
			band.phase = strand * 0.5
			band.fade_to = Color(hue.lerp(other, 0.55), 1.0)
	s.arc(PackedVector3Array([start, start.lerp(end, 0.33), start.lerp(end, 0.67), end]), 1.7 * power, VIOLET, 0.34, 0.42, SoftFx.Ribbon.HALO, Vector2(0.9, 1.1)).fade_to = Color(RUBY, 1.0)
	_weaves.append({"a": start, "b": end, "age": 0.0, "power": power})
	for i in _some(span * 1.3):
		var t := rng.randf()
		var out := _across(dir)
		_rune(start + dir * span * t + out * 0.2, out * _r(0.6, 1.4) + dir * _r(1.0, 2.6), _r(0.45, 0.8), _r(0.2, 0.32), t * 0.08)
	s.fx.flash(start.lerp(end, 0.45) + Vector3.UP * 0.2, light(), 2.5, minf(span * 0.5 + 2.0, 5.2), 0.45)


func tick(delta: float) -> void:
	for i in range(_weaves.size() - 1, -1, -1):
		var w := _weaves[i]
		var start: Vector3 = w["a"]
		var end: Vector3 = w["b"]
		var span := start.distance_to(end)
		var dir := (end - start) / maxf(span, 0.01)
		var gone := smoothstep(0.25, 0.45, float(w["age"]))
		for k in _n(16.0 * span * (1.0 - gone) * delta):
			var out := _across(dir)
			s.puff("arcane_mote", start + dir * span * _r(gone, 1.0) + out * 0.2, dir * _r(2.0, 5.0) + out.cross(dir) * 1.6 + out * 0.5, _r(0.35, 0.7), _r(0.05, 0.08), 0.02)
		# 命中端持續被灌注，直到光束收完。
		s.puff("arcane_heart", end - dir * 0.05, Vector3.ZERO, 0.05, _r(0.9, 1.3) * float(w["power"]), 0.7)
		for k in _n(40.0 * delta):
			s.puff("arcane_mote", end, (_sphere() - dir * 0.5) * _r(1.6, 3.4), _r(0.3, 0.55), 0.07, 0.02)
		w["age"] = float(w["age"]) + delta
		if float(w["age"]) >= 0.4:
			_weaves.remove_at(i)


## 繞著一點往外捲的四條旋臂，錯開就讀成漩渦，不是一個往外擴的圈。
func _swirl(at: Vector3, radius: float, up: Vector3, seconds: float, delay: float) -> void:
	var x := up.cross(Vector3(0.3, 0.2, 0.93)).normalized()
	var y := up.cross(x)
	for arm in 4:
		var path := PackedVector3Array()
		var from := arm * TAU / 4.0 + rng.randf() * 0.5
		for k in 13:
			# 半徑一路變大，才是螺旋的旋臂；停在同一個半徑就會讀成圓圈。
			var u := k / 12.0
			var turn := from + u * 2.8
			path.append(at + (x * cos(turn) + y * sin(turn)) * radius * lerpf(0.10, 1.0, u))
		var hue := VIOLET if arm % 2 == 0 else RUBY
		var a := s.arc(path, radius * 0.85, hue, 0.95, seconds, SoftFx.Ribbon.WISP, Vector2(0.25, 1.0), seconds * 0.3, true)
		a.age = -delay


## 命中：兩格內往內塌縮，再彈開成漩渦與符文。
func hit(at: Vector3, power: float) -> void:
	s.puff("arcane_glow", at, Vector3.ZERO, 0.10, 2.8 * power, 0.7 * power, 1.2)
	for i in _some(12.0 * power):
		var from := _sphere() * _r(0.7, 1.15) * power
		s.puff("arcane_pull", at + from, -from / 0.075, 0.075, 0.09, 0.04)
	s.ripple(true, at, Vector3.ZERO, 0.09, 2.4 * power, 0.7, 0.8)
	const REBOUND := 0.055
	s.puff("arcane_flare", at, Vector3.ZERO, 0.085, 1.4 * power, 2.4 * power, 1.0, REBOUND)
	s.puff("arcane_heart", at, Vector3.ZERO, 0.24, 1.0 * power, 1.9 * power, 1.0, REBOUND)
	_swirl(at, 0.85 * power, (_sphere() + s.behind * -1.4 + Vector3.UP * 0.8).normalized(), 0.34, REBOUND)
	for i in _some(9.0 * power):
		var out := (_sphere() + Vector3.UP * 0.3).normalized()
		_rune(at + out * 0.15, out * _r(2.4, 4.4) * power, _r(0.55, 0.95), _r(0.24, 0.40), REBOUND)
	for i in _some(16.0 * power):
		s.puff("arcane_mote", at, _sphere() * _r(1.6, 4.2) * power, _r(0.35, 0.8), _r(0.05, 0.09), 0.02, 1.0, REBOUND)
	# 殘光慢慢退掉。
	s.puff("arcane_glow", at, Vector3.UP * 0.2, 0.5, 1.6 * power, 2.4 * power, 0.9, REBOUND)
	s.ripple(true, at, Vector3.ZERO, 0.26, 0.6, 2.6 * power, 0.7)
	if at.y < 1.6:
		s.puff("arcane_ground", at, Vector3.ZERO, 0.5, 3.0 * power, 2.4 * power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 3.2 * power, 4.6, 0.4)


## 範圍引爆：漩渦貼著地面捲到判定半徑為止。
func pulse(center: Vector3, radius: float) -> void:
	var foot := Vector3(center.x, 0.12, center.z)
	_swirl(foot, radius, Vector3.UP, 0.42, 0.0)
	s.puff("arcane_ground", center, Vector3.ZERO, 0.45, radius * 2.6, radius * 2.2)
	for i in _some(12.0):
		var out := _ring(1.0)
		_rune(foot + out * radius * _r(0.3, 0.95), Vector3.UP * _r(0.8, 2.0), _r(0.5, 0.9), _r(0.22, 0.36), _r(0.0, 0.12))
	s.fx.flash(center + Vector3.UP * 0.7, light(), 2.2, radius + 2.4, 0.4)
