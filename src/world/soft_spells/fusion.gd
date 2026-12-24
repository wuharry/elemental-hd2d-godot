class_name SoftFusion
extends SoftSpell
## 融合元素共用的部分：兩種材料的顏色由杖尖兩側收進來，合成新的顏色才出手。
## 沒有專屬寫法的動作（附加元素連到目標的光束等）也在這裡準備一份，不會有招式變成隱形。

## 材料光點的色相，最大通道為 1。
const PULL := {
	Elements.Type.WATER: Color(0.22, 0.62, 1.0), Elements.Type.FIRE: Color(1.0, 0.36, 0.07),
	Elements.Type.LIGHTNING: Color(0.52, 0.34, 1.0), Elements.Type.ICE: Color(0.42, 0.84, 1.0),
	Elements.Type.EARTH: Color(1.0, 0.60, 0.22), Elements.Type.ARCANE: Color(0.80, 0.34, 1.0),
	Elements.Type.LIFE: Color(0.26, 1.0, 0.36),
}

## 外觀名稱的字首、主色與兩種材料，由子類別在 _init 填。
var tag := ""
var hue := Color.WHITE
var pair: Array[int] = []
## 等本體到位才做的事：時間到了就執行。
var _pending: Array[Dictionary] = []


## 七種材料各一顆往內收的光點，所有融合元素共用。
static func pulls() -> Dictionary:
	var made := {}
	for e: int in PULL:
		made["pull_%d" % e] = SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": PULL[e], "heat": Vector2(0.8, 1.6), "fade_out": 0.9,
			"aligned": true, "stretch": 0.12, "contact": 0.0})
	return made


## 每個融合元素都有的四種外觀：命中的一閃、光暈、光點與地面的光。
static func standard(label: String, main: Color, pale: Color) -> Dictionary:
	return {
		label + "_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": pale, "heat": Vector2(1.6, 1.1), "fade_out": 0.4, "contact": 0.0}),
		label + "_glow": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": main, "heat": Vector2(0.8, 0.35), "opacity": 0.6, "fade_out": 0.1, "contact": 0.0}),
		label + "_mote": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": pale, "heat": Vector2(1.5, 0.4), "fade_out": 0.5,
			"drag": 1.6, "gravity": 1.2, "wander": 3.0, "aligned": true, "stretch": 0.10, "contact": 0.03}),
		label + "_ground": SoftFx.Look.new({"kind": SoftFx.Kind.GROUND_GLOW, "hue": main, "heat": Vector2(0.65, 0.3), "opacity": 0.55, "fade_out": 0.05, "contact": 0.0}),
	}


func idle() -> bool:
	return _pending.is_empty()


func tick(_delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		if s.time >= float(_pending[i]["at"]):
			var act: Callable = _pending[i]["act"]
			_pending.remove_at(i)
			act.call()


func _after(seconds: float, act: Callable) -> void:
	_pending.append({"at": s.time + seconds, "act": act})


## 一條直線的光帶路徑。光帶的頭尾各有一段淡入淡出，中間要有點，淡出的部分才不會吃掉整條。
func _straight(start: Vector3, end: Vector3) -> PackedVector3Array:
	var ends := minf(0.3, start.distance_to(end) * 0.2)
	var dir := start.direction_to(end)
	return PackedVector3Array([start, start + dir * ends, start.lerp(end, 0.5), end - dir * ends, end])


## 杖尖：兩種材料的光點各從一側收攏，碰在一起的那一格亮成融合後的顏色。
func muzzle(at: Vector3, dir: Vector3) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	for half in mini(pair.size(), 2):
		var offset := side * (0.42 if half == 1 else -0.42)
		for i in _some(6.0):
			var from := offset + _sphere() * 0.16
			var time := _r(0.08, 0.15)
			s.puff("pull_%d" % pair[half], at + from, (dir * 0.25 - from) / time, time, 0.075, 0.03)
	s.puff(tag + "_flare", at + dir * 0.06, dir, 0.075, 0.95, 0.6)
	s.puff(tag + "_glow", at, dir * 1.4, 0.22, 1.5, 0.8)
	s.ripple(true, at, dir * 1.5, 0.2, 0.4, 1.6, 0.55)
	s.fx.flash(at, light(), 2.0, 3.2, 0.2)


func cast_circle(feet: Vector3) -> void:
	super(feet)
	s.puff(tag + "_ground", feet, Vector3.ZERO, 0.3, 2.0, 2.4, 0.8)


func trail(head: Vector3, dir: Vector3, delta: float, step: float) -> void:
	s.puff(tag + "_glow", head, dir * step / maxf(delta, 0.001), 0.05, 1.2, 1.0)
	for i in _n(40.0 * delta):
		s.puff(tag + "_mote", head - dir * _r(0.0, step + 0.3), dir * _r(0.4, 2.0) + _sphere() * 0.8, _r(0.3, 0.6), 0.06, 0.02)


func hit(at: Vector3, power: float) -> void:
	s.puff(tag + "_flare", at, Vector3.ZERO, 0.075, 1.9 * power, 1.2 * power)
	s.puff(tag + "_glow", at, Vector3.ZERO, 0.24, 2.6 * power, 1.7 * power)
	for i in _some(14.0 * power):
		s.puff(tag + "_mote", at, _dome() * _r(1.8, 4.6) * power + Vector3.UP, _r(0.4, 0.8), _r(0.05, 0.09), 0.02)
	s.ripple(true, at, Vector3.ZERO, 0.26, 0.7, 3.0 * power, power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.4 * power, 4.2, 0.3)


## 範圍引爆：融合元素目前沒有這種招式，先備一份堪用的，日後接上時不會是隱形的。
func pulse(center: Vector3, radius: float) -> void:
	var foot := Vector3(center.x, 0.12, center.z)
	s.puff(tag + "_ground", center, Vector3.ZERO, 0.45, radius * 1.4, radius * 2.4)
	for i in _some(14.0):
		var out := _ring(1.0)
		s.puff(tag + "_mote", foot + out * radius * _r(0.2, 0.9), out * _r(0.6, 1.6) + Vector3.UP * _r(0.8, 2.0), _r(0.4, 0.8), _r(0.05, 0.09), 0.02)
	s.ripple(true, foot + Vector3.UP * 0.4, Vector3.ZERO, 0.3, 0.6, radius * 2.0, 0.8)
	s.fx.flash(center + Vector3.UP * 0.7, light(), 2.0, radius + 2.2, 0.4)


func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	s.arc(_straight(start, end), 0.5 * power, hue, 0.8, 0.36, SoftFx.Ribbon.STREAM, Vector2(0.6, 1.0), 0.04, true)
	s.arc(_straight(start, end), 1.4 * power, hue, 0.3, 0.32, SoftFx.Ribbon.HALO, Vector2(0.8, 1.0))
	for i in _some(span * 1.6):
		s.puff(tag + "_mote", start + dir * span * rng.randf(), dir * _r(1.0, 3.0) + _across(dir) * 1.2, _r(0.3, 0.6), 0.06, 0.02)
	s.fx.flash(start.lerp(end, 0.5) + Vector3.UP * 0.2, light(), 1.8, minf(span * 0.5 + 2.0, 5.0), 0.36)
