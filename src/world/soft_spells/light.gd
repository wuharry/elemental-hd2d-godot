class_name SoftLight
extends SoftFusion
## 光：一根極亮的白芯，兩道金色的分光在途中岔開、到命中點又併回去，像穿過稜鏡。
## 光束走過的路上留下星芒與被照亮的浮塵，半秒才暗下去。

const GOLD := Color(1.0, 0.80, 0.40)
const AMBER := Color(1.0, 0.58, 0.18)
const PALE := Color(1.0, 0.95, 0.80)
const HOLD := 0.36


static func looks() -> Dictionary:
	var made := SoftFusion.standard("light", GOLD, PALE)
	made.merge({
		# 留在光路上的星芒：比命中的白閃小，慢慢暗掉。
		"light_star": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "hue": PALE, "heat": Vector2(1.25, 0.25), "fade_in": 0.04, "fade_out": 0.2, "contact": 0.0}),
		# 光束裡的浮塵。
		"light_dust": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": GOLD, "heat": Vector2(1.3, 0.3), "fade_in": 0.1, "fade_out": 0.4,
			"drag": 2.2, "gravity": -0.3, "wander": 1.8, "contact": 0.03}),
		"light_burst": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": GOLD, "heat": Vector2(1.7, 0.4), "fade_out": 0.5,
			"drag": 2.4, "aligned": true, "stretch": 0.16, "contact": 0.03}),
		"light_heart": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "vital": true, "hue": PALE, "heat": Vector2(1.5, 0.7), "opacity": 0.95, "fade_out": 0.3, "contact": 0.0}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "light"
	hue = GOLD
	pair = [Elements.Type.FIRE, Elements.Type.ARCANE]


func light() -> Color:
	return Color("#fff0c2")


## 杖尖多一枚星芒，停留得比其他元素久一點。
func muzzle(at: Vector3, dir: Vector3) -> void:
	super(at, dir)
	s.puff("light_star", at + dir * 0.08, Vector3.ZERO, 0.3, 1.5, 0.9)


## 光束：出手當格整條就亮，之後整條一起收細、熄滅；分光比白芯早一步淡掉。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.95 else Vector3.RIGHT
	var lift := side.cross(dir)
	s.arc(_straight(start, end), 0.36 * power, PALE, 1.5, HOLD, SoftFx.Ribbon.RAY, Vector2(0.8, 1.0), 0.03)
	s.arc(_straight(start, end), 1.5 * power, GOLD, 0.34, HOLD * 0.9, SoftFx.Ribbon.HALO, Vector2(0.8, 1.0))
	# 稜鏡分光：離開杖尖後岔開，到命中點前併回來。
	var wide := minf(0.16, span * 0.05) * power
	for strand: Vector3 in [Vector3(1.0, 0.5, 0.0), Vector3(-1.0, -0.5, 1.0), Vector3(0.2, 1.0, 0.0)]:
		var off := (lift * strand.x + side * strand.y).normalized() * wide
		var path := PackedVector3Array([start, start.lerp(end, 0.14) + off, start.lerp(end, 0.5) + off * 1.15, start.lerp(end, 0.86) + off, end])
		s.arc(path, 0.17 * power, AMBER if strand.z > 0.5 else GOLD, 0.78, HOLD * 0.8, SoftFx.Ribbon.RAY, Vector2(0.6, 0.8), 0.03)
	# 星芒沿路排開，越遠的越晚亮，半秒內陸續暗掉。
	var stars := clampi(ceili(span * 0.9), 2, 9)
	for i in stars:
		var t := (i + rng.randf() * 0.7) / stars
		s.puff("light_star", start + dir * span * t + _across(dir) * 0.04, Vector3.ZERO, _r(0.4, 0.55), _r(0.45, 0.8) * power, _r(0.25, 0.4), 1.0, t * 0.05)
	for i in _some(span * 3.4):
		var t := rng.randf()
		s.puff("light_dust", start + dir * span * t + _across(dir) * _r(0.0, 0.18), _across(dir) * _r(0.1, 0.5) + Vector3.UP * _r(0.0, 0.3), _r(0.5, 0.9), _r(0.03, 0.055), 0.015, 1.0, t * 0.05)
	s.fx.flash(start.lerp(end, 0.45) + Vector3.UP * 0.2, light(), 2.6, minf(span * 0.5 + 2.2, 5.4), 0.4)


## 命中或反射：一格全白的閃光，金色的光點放射出去；星芒留在原地慢慢暗掉。
func hit(at: Vector3, power: float) -> void:
	s.puff("light_flare", at, Vector3.ZERO, 0.09, 2.8 * power, 1.7 * power)
	s.puff("light_heart", at, Vector3.ZERO, 0.2, 0.9 * power, 1.7 * power)
	s.puff("light_glow", at, Vector3.ZERO, 0.34, 3.4 * power, 2.0 * power, 1.1)
	s.puff("light_star", at, Vector3.ZERO, 0.5, 1.9 * power, 1.0 * power)
	for i in _some(22.0 * power):
		var out := _sphere()
		s.puff("light_burst", at + out * 0.1, out * _r(3.0, 7.0) * power, _r(0.25, 0.55), _r(0.05, 0.085), 0.02)
	for i in _some(12.0 * power):
		s.puff("light_dust", at + _sphere() * 0.3, _sphere() * 0.6 + Vector3.UP * 0.3, _r(0.6, 1.1), _r(0.035, 0.06), 0.015, 1.0, _r(0.0, 0.1))
	s.ripple(true, at, Vector3.ZERO, 0.22, 0.6, 2.6 * power, 0.6 * power)
	if at.y < 1.6:
		s.puff("light_ground", at, Vector3.ZERO, 0.5, 3.4 * power, 2.6 * power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 4.2 * power, 5.2, 0.36)
