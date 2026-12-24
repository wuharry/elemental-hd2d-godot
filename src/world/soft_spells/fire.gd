class_name SoftFire
extends SoftSpell
## 火：噴流、火球、爆炸、燃燒的地面與身上的火。火鋒由白熱、橘燒到暗紅，末端燒成煙。

const HUE := Color(1.0, 0.36, 0.07)
## 火舌裡的暗部帶紅；離開火的煙要用中性的炭灰，不然在石板、雪地上看起來像血跡。爆炸的雲介於兩者之間。
## 也要比地面暗：亮度和紅土一樣時，會被襯成橄欖綠。
const SOOT := Color(0.085, 0.045, 0.043)
const SMOKE := Color(0.034, 0.028, 0.031)
## 噴流的空氣阻力：出口很快、末端翻捲，火鋒約 6 幀走完 5 公尺。
const JET_DRAG := 4.6

var _jet_seen := -1.0
var _lances: Array[Dictionary] = []


## 數值都是看圖調的：熱度管顏色，cover 管疊起來會不會過曝成白。
static func looks() -> Dictionary:
	return {
		"flame_core": SoftFx.Look.new({"kind": SoftFx.Kind.FLAME, "hue": HUE, "heat": Vector2(1.4, 0.9), "opacity": 0.95, "cover": 0.75,
			"fade_out": 0.5, "drag": JET_DRAG, "aligned": true, "stretch": 0.05, "frames": Vector2(0, 9), "contact": 0.15}),
		"flame_body": SoftFx.Look.new({"kind": SoftFx.Kind.FLAME, "hue": HUE, "soot": SOOT, "heat": Vector2(1.2, 0.36), "opacity": 0.94, "cover": 0.8,
			"fade_out": 0.5, "erode": 0.8, "drag": JET_DRAG, "gravity": -3.0, "wander": 6.0, "aligned": true, "stretch": 0.018,
			"frames": Vector2(1, 12), "contact": 0.35}),
		"flame_front": SoftFx.Look.new({"kind": SoftFx.Kind.FLAME, "hue": HUE, "soot": SOOT, "heat": Vector2(1.3, 0.4), "opacity": 0.95, "cover": 0.75,
			"fade_out": 0.4, "erode": 0.8, "drag": JET_DRAG, "gravity": -3.0, "wander": 5.0, "aligned": true, "stretch": 0.03,
			"frames": Vector2(5, 11), "contact": 0.35}),
		"flame_lick": SoftFx.Look.new({"kind": SoftFx.Kind.FLAME, "hue": HUE, "soot": SOOT, "heat": Vector2(1.2, 0.4), "opacity": 0.9, "cover": 0.7,
			"fade_out": 0.45, "erode": 0.6, "drag": 4.2, "gravity": -4.5, "wander": 4.0, "aligned": true, "frames": Vector2(2, 15)}),
		"flame_stand": SoftFx.Look.new({"kind": SoftFx.Kind.TONGUE, "hue": HUE, "soot": SOOT, "heat": Vector2(1.15, 0.7), "opacity": 0.9, "cover": 0.4,
			"fade_in": 0.12, "fade_out": 0.55, "erode": 0.5, "contact": 0.12, "upright": true}),
		"fire_blast": SoftFx.Look.new({"kind": SoftFx.Kind.BLAST, "hue": HUE, "soot": Color(0.085, 0.066, 0.062), "heat": Vector2(1.5, 0.4), "opacity": 1.0, "cover": 0.8,
			"fade_out": 0.22, "erode": 0.75, "drag": 3.0, "gravity": -1.0, "frames": Vector2(1, 11), "contact": 0.4, "upright": true}),
		"fire_core": SoftFx.Look.new({"kind": SoftFx.Kind.BLAST, "vital": true, "hue": HUE, "soot": SOOT, "heat": Vector2(1.7, 1.5), "opacity": 1.0, "cover": 0.7,
			"fade_out": 0.4, "frames": Vector2(2, 4), "contact": 0.05}),
		"fire_smoke": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "soot": SMOKE, "heat": Vector2.ZERO, "opacity": 0.62, "cover": 1.0,
			"fade_in": 0.18, "fade_out": 0.28, "erode": 0.35, "drag": 1.7, "gravity": -1.1, "wander": 1.4, "spin": 0.5,
			"frames": Vector2(3, 15), "contact": 0.5}),
		"fire_glow": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.75, 0.3), "opacity": 0.55, "fade_out": 0.1, "contact": 0.0}),
		"fire_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(1.0, 0.62, 0.26), "heat": Vector2(1.6, 1.1), "fade_out": 0.4, "contact": 0.0}),
		"ember": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(1.0, 0.34, 0.05), "heat": Vector2(1.5, 0.42), "fade_out": 0.6,
			"drag": 1.5, "gravity": 5.0, "wander": 7.0, "aligned": true, "stretch": 0.34, "contact": 0.05, "bounce": true}),
		"fire_breath": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": HUE, "heat": Vector2(0.95, 0.95), "opacity": 0.7, "fade_in": 0.45, "fade_out": 0.5, "contact": 0.0}),
		"cinder": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(1.0, 0.30, 0.04), "heat": Vector2(1.35, 0.3), "fade_in": 0.05, "fade_out": 0.5,
			"drag": 1.3, "gravity": -1.6, "wander": 9.0, "aligned": true, "stretch": 0.22, "contact": 0.05}),
		"scorch": SoftFx.Look.new({"kind": SoftFx.Kind.SCORCH, "hue": HUE, "heat": Vector2(1.05, -0.5), "cover": 1.0, "fade_in": 0.02, "fade_out": 0.55, "contact": 0.0}),
		"blaze": SoftFx.Look.new({"kind": SoftFx.Kind.SCORCH, "hue": HUE, "heat": Vector2(1.05, 0.55), "cover": 1.0, "fade_in": 0.05, "fade_out": 0.86, "contact": 0.0}),
		"fire_ground": SoftFx.Look.new({"kind": SoftFx.Kind.GROUND_GLOW, "hue": HUE, "heat": Vector2(0.62, 0.3), "opacity": 0.5, "fade_out": 0.05, "contact": 0.0}),
	}


func light() -> Color:
	return Color("#ff9a48")


func idle() -> bool:
	return _lances.is_empty()


## 杖尖：外圍光點往內收的同時就出手，看起來是聚能，但不延後判定。
func muzzle(at: Vector3, dir: Vector3) -> void:
	for i in _some(9.0):
		var from := _sphere() * _r(0.35, 0.62)
		var time := _r(0.09, 0.16)
		s.puff("cinder", at + from, -from / time + dir * 1.5, time, 0.055, 0.03, 1.0)
	s.puff("fire_flare", at + dir * 0.06, dir * 1.0, 0.075, 0.95, 0.6)
	s.puff("fire_glow", at, dir * 1.4, 0.22, 1.5, 0.8)
	s.ripple(true, at, dir * 1.5, 0.2, 0.4, 1.6, 0.55)
	for i in _some(3.0):
		s.puff("flame_lick", at, (dir + _sphere() * 0.35) * _r(2.5, 4.5), _r(0.18, 0.28), 0.3, _r(0.6, 0.8))
	s.fx.flash(at, light(), 2.2, 3.4, 0.2)


func cast_circle(feet: Vector3) -> void:
	super(feet)
	s.puff("fire_ground", feet, Vector3.ZERO, 0.3, 2.0, 2.4, 0.8)


## 噴射：噴口細而白熱，往前拉寬、變橘、變暗紅，末端燒成煙往上飄。
## reaches 是各射線被牆擋住前的距離，粒子的初速由它反推，走完就停，不穿牆。
## power 是投入幾顆火的份量，只讓火更粗、更密、亮芯更長，不會噴得比判定遠。
func spray(origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, delta: float, power: float) -> void:
	var last := reaches.size() - 1
	if last < 0:
		return
	# 判定從胸口起算；火從杖尖前方出來，才不會從角色身體裡冒出。
	const NOZZLE := 0.56
	var mouth := origin + dir * NOZZLE - Vector3.UP * 0.06
	if s.time - _jet_seen > 0.12:
		# 第一幀先沿路排好一列火鋒，越遠越晚點燃：出手 3 幀內就是最亮的一刻。
		var ahead := _some(20.0 * power)
		for i in ahead:
			var share := (i + rng.randf()) / ahead
			var ray := _spread(dir, reaches, half_angle * (0.25 + 0.6 * share))
			var open := maxf(_reach - NOZZLE, 0.1)
			var along := (0.05 + 0.85 * share) * open
			var time := _r(0.3, 0.46)
			# 剩下多少路就給多少速度，貼著牆放也不會竄到牆後。
			s.puff("flame_front", mouth + ray * along, ray * minf(_launch(open - along, JET_DRAG, time), 10.0) + Vector3.UP * _r(0.0, 0.6),
				time, (1.0 + 0.7 * share) * power, (1.5 + 1.0 * share) * power, 1.1, along / 60.0)
	_jet_seen = s.time
	for i in _n(70.0 * power * delta):
		var ray := _spread(dir, reaches, half_angle * 0.4)
		var time := _r(0.2, 0.3)
		s.puff("flame_core", mouth + _sphere() * 0.03, ray * _launch(maxf(_reach * minf(0.62 * power, 0.95) - NOZZLE, 0.1), JET_DRAG, time), time,
			0.45 * power, _r(1.2, 1.6) * power)
	for i in _n(112.0 * delta):
		var ray := _spread(dir, reaches, half_angle)
		var time := _r(0.4, 0.66)
		s.puff("flame_body", mouth + _sphere() * 0.05, ray * _launch(maxf(_reach * _r(0.8, 1.04) - NOZZLE, 0.1), JET_DRAG, time) + Vector3.UP * _r(0.0, 0.7),
			time, 0.5 * power, _r(1.9, 2.9) * power, _r(0.85, 1.1))
	for i in _n(24.0 * delta):
		var ray := _spread(dir, reaches, half_angle)
		var at := origin + ray * _reach * _r(0.45, 0.95) + Vector3.UP * _r(0.1, 0.4)
		s.puff("fire_smoke", at, ray * _r(0.6, 1.6) + Vector3.UP * _r(0.6, 1.2), _r(1.0, 1.6), 0.8, _r(1.8, 2.6), 1.0, _r(0.15, 0.35))
	for i in _n(90.0 * delta):
		var ray := _spread(dir, reaches, half_angle * 1.1)
		var time := _r(0.4, 0.95)
		s.puff("cinder", mouth + _sphere() * 0.06, ray * _launch(_reach * _r(0.5, 1.05), 1.3, time) + Vector3.UP * _r(0.1, 1.5),
			time, _r(0.05, 0.095), 0.03)
	for i in _n(9.0 * delta):
		var ray := _spread(dir, reaches, half_angle * 0.7)
		s.ripple(false, origin + ray * _reach * _r(0.2, 0.8), ray * 2.0 + Vector3.UP, 0.42, 0.9, 1.8, 0.8)
	s.puff("fire_glow", mouth + dir * 0.12, dir * 2.0, 0.07, _r(1.0, 1.5), 0.9, _r(0.7, 1.0))
	# 兩盞燈跟著火舌：近的白黃、遠的橘紅，亮度逐幀跳動，照亮地面、草和目標。
	var middle: float = reaches[last / 2]
	var flicker := 0.78 + 0.22 * sin(s.time * 47.0) + _r(-0.1, 0.1)
	s.fx.hold_light(1, origin + dir * minf(middle * 0.32, 1.6) + Vector3.UP * 0.15, Color("#ffb765"), 2.7 * flicker, 4.2, 0.24)
	s.fx.hold_light(2, origin + dir * middle * 0.78 + Vector3.UP * 0.35, Color("#ff7a30"), 2.3 * flicker, 4.6, 0.36)


## 命中：白閃兩格、火球爆開、火舌外拋，之後焦痕、殘火與濃煙。火球六幀內退到半透明，讓出目標。
func hit(at: Vector3, power: float) -> void:
	var near_ground := at.y < 1.6
	s.puff("fire_flare", at, Vector3.ZERO, 0.075, 2.3 * power, 1.5 * power)
	s.puff("fire_glow", at, Vector3.ZERO, 0.26, 3.4 * power, 2.2 * power, 1.1)
	for i in 2:
		s.puff("fire_blast", at + _sphere() * 0.14, Vector3.UP * 0.9 + _sphere() * 0.5, _r(0.46, 0.6), 1.3 * power, _r(2.5, 3.0) * power)
	for i in _some(9.0 * power):
		var out := _dome()
		s.puff("flame_lick", at + out * 0.15, out * _r(3.8, 7.0) * power, _r(0.26, 0.46), 0.8, _r(1.3, 1.9) * power)
	for i in _some(22.0 * power):
		s.puff("ember", at, _dome() * _r(2.2, 5.8) * power + Vector3.UP * 1.5, _r(0.5, 1.1), _r(0.06, 0.11), 0.035)
	for i in _some(8.0 * power):
		s.puff("cinder", at + _sphere() * 0.3, Vector3.UP * _r(1.2, 2.4) + _sphere() * 0.8, _r(0.7, 1.4), _r(0.03, 0.055), 0.015, 1.0, _r(0.05, 0.3))
	for i in _some(6.0 * power):
		s.puff("fire_smoke", at + _sphere() * 0.25, Vector3.UP * _r(0.7, 1.5) + _sphere() * 0.7, _r(1.0, 1.7), 0.7, _r(1.5, 2.2) * power, 1.0, _r(0.06, 0.22))
	s.ripple(true, at, Vector3.ZERO, 0.28, 0.8, 3.4 * power, power)
	s.ripple(false, at + Vector3.UP * 0.5, Vector3.UP * 0.8, 0.9, 1.4, 2.4, 0.9)
	if near_ground:
		s.puff("scorch", at, Vector3.ZERO, 2.4, 1.7 * power, 1.85 * power)
		for i in _some(7.0 * power):
			var out := _ring(1.0)
			s.puff("flame_lick", Vector3(at.x, 0.2, at.z) + out * 0.2, out * _r(4.0, 6.5) * power, _r(0.22, 0.36), 0.7, _r(1.1, 1.5) * power, 0.9)
		s.puff("fire_ground", at, Vector3.ZERO, 0.5, 3.6 * power, 3.0 * power)
		for i in _some(4.0 * power):
			var foot := at + _ring(_r(0.12, 0.5) * power)
			foot.y = 0.03
			s.puff("flame_stand", foot, Vector3.ZERO, _r(0.5, 1.0), 0.9, _r(1.0, 1.6), 1.0, _r(0.05, 0.2))
	s.fx.flash(at + Vector3.UP * 0.2, Color("#ffab5c"), 4.2 * power, 5.0, 0.42)


## 飛行的火球：頭是壓縮的白熱核，後面拖著被風撕開的火舌與煙。
func trail(head: Vector3, dir: Vector3, delta: float, step: float) -> void:
	var travel := dir * step / maxf(delta, 0.001)
	s.puff("fire_glow", head, travel, 0.05, 1.5, 1.2, 1.1)
	s.puff("fire_core", head, travel, 0.045, 0.95, 0.9)
	for i in _n(70.0 * delta):
		var at := head - dir * _r(0.0, step + 0.12)
		s.puff("flame_front", at + _sphere() * 0.05, dir * _r(1.2, 4.0) + _sphere() * 0.7, _r(0.24, 0.42), 0.95, _r(0.7, 1.1))
	for i in _n(12.0 * delta):
		s.puff("fire_smoke", head - dir * 0.35, Vector3.UP * 0.5 + _sphere() * 0.3, _r(0.7, 1.1), 0.4, _r(0.8, 1.1), 1.0, 0.08)
	for i in _n(34.0 * delta):
		s.puff("cinder", head - dir * _r(0.0, step), dir * _r(0.5, 3.0) + _sphere() * 1.1, _r(0.4, 0.8), 0.05, 0.02)
	for i in _n(8.0 * delta):
		s.ripple(false, head, Vector3.UP * 0.5, 0.35, 0.8, 1.4, 0.7)


## 燃燒地面的底：燒黑龜裂的一片，邊界就是判定半徑，燒完才淡掉。
func zone_floor(center: Vector3, radius: float, seconds: float) -> bool:
	s.puff("blaze", center, Vector3.ZERO, seconds, radius * 2.6, radius * 2.75)
	return true


## 燃燒的地面：貼地的立火、餘燼與煙。越靠中心火越高。
func zone_ambient(center: Vector3, radius: float, delta: float) -> void:
	var area := radius * radius / 2.25
	for i in _n(20.0 * area * delta):
		var out := sqrt(rng.randf())
		var foot := center + _ring(out * radius * 0.85)
		foot.y = 0.03
		s.puff("flame_stand", foot, Vector3.ZERO, _r(0.55, 0.95), _r(1.1, 1.5) * (1.25 - 0.5 * out), _r(1.7, 2.5) * (1.25 - 0.5 * out))
	for i in _n(16.0 * area * delta):
		s.puff("cinder", center + _ring(sqrt(rng.randf()) * radius * 0.8) + Vector3.UP * 0.2, Vector3.UP * _r(1.0, 2.4), _r(0.7, 1.3), 0.05, 0.02)
	for i in _n(4.0 * area * delta):
		s.puff("fire_smoke", center + _ring(sqrt(rng.randf()) * radius * 0.6) + Vector3.UP * 0.8, Vector3.UP * _r(0.6, 1.1), _r(1.1, 1.7), 0.7, _r(1.5, 2.0))
	for i in _n(3.0 * area * delta):
		s.ripple(false, center + Vector3.UP * 0.7, Vector3.UP * 0.8, 0.7, 1.6, 2.4, 0.7)


## 身上著火：火根沿著身體輪廓的兩側與肩頭，火尖高過頭頂，正面只有腿邊幾撮，才認得出是誰。
## 強燃燒更高更密，還會冒黑煙。drift 是目標的移動速度，火跟著身體走。
## 粒子快用完時先讓給出招，狀態火少補幾顆沒關係。
## clock 是呼叫端的物理時間：畫面格數變動時，火苗的疏密才不會跟著變。
func burn_body(feet: Vector3, height: float, drift: Vector3, heavy: bool, clock: float, delta: float, lit: bool) -> void:
	if lit:
		var flicker := 0.8 + 0.2 * sin(s.time * 31.0) + _r(-0.08, 0.08)
		s.fx.hold_light(6, feet + Vector3.UP * height * 0.6, Color("#ff8a3a"), (2.2 if heavy else 1.4) * flicker, 3.2, 0.16)
	if _crowded():
		return
	var rate := 1.5 if heavy else 1.0
	var tall := 1.45 if heavy else 1.15
	var phase := _phase(feet)
	for beat in range(_beat(18.0 * rate, clock - delta, phase), _beat(18.0 * rate, clock, phase)):
		var side := 1.0 if beat % 2 == 0 else -1.0
		var at := feet + s.right * side * _r(0.24, 0.4) + s.behind * _r(-0.22, 0.2) + Vector3.UP * height * _r(0.05, 0.7)
		s.puff("flame_stand", at, drift + Vector3.UP * _r(0.1, 0.4), _r(0.5, 0.8), _r(1.0, 1.3) * tall, _r(1.4, 1.8) * tall, _r(1.0, 1.25))
	for beat in range(_beat(9.0 * rate, clock - delta, phase + 0.5), _beat(9.0 * rate, clock, phase + 0.5)):
		var at := feet + s.right * _r(-0.22, 0.22) + s.behind * _r(0.05, 0.25) + Vector3.UP * height * _r(0.78, 0.98)
		s.puff("flame_stand", at, drift + Vector3.UP * _r(0.2, 0.6), _r(0.45, 0.7), _r(0.9, 1.2) * tall, _r(1.3, 1.7) * tall, _r(1.0, 1.25))
	for i in _n(3.0 * rate * delta):
		var at := feet - s.behind * _r(0.2, 0.34) + s.right * _r(-0.3, 0.3)
		s.puff("flame_stand", at, drift, _r(0.4, 0.6), _r(0.8, 1.0) * tall, _r(1.0, 1.3) * tall)
	for i in _n(8.0 * rate * delta):
		s.puff("cinder", feet + _ring(0.35) + Vector3.UP * height * _r(0.3, 1.0), Vector3.UP * _r(1.0, 2.2), _r(0.6, 1.1), 0.045, 0.015)
	for i in _n((3.4 if heavy else 0.9) * delta):
		s.puff("fire_smoke", feet + s.behind * 0.3 + Vector3.UP * height, Vector3.UP * _r(0.7, 1.2) + _sphere() * 0.25, _r(1.0, 1.5), 0.6, _r(1.2, 1.7))
	for i in _n(5.0 * delta):
		s.puff("fire_ground", feet, Vector3.ZERO, 0.35, 1.8 * tall, 1.6 * tall, 0.8)


## 火束（烈焰射線、灼癒光束）：一道往命中端流動的火流，外層裹著翻捲的火舌。
func beam(start: Vector3, end: Vector3, _power: float) -> void:
	_lances.append({"a": start, "b": end, "age": 0.0})
	var dir := start.direction_to(end)
	var span := start.distance_to(end)
	# 兩股火流各自微彎、互相纏繞，和外面的火舌同時收掉；筆直的一條亮線會像雷射筆。
	for pass_width: float in [1.2, 0.6]:
		var flow := _fracture(PackedVector3Array([start, start.lerp(end, 0.33), start.lerp(end, 0.67), end]), minf(span * 0.035, 0.22), 2)
		s.arc(flow, pass_width, HUE, 0.66 if pass_width > 1.0 else 0.8, 0.31, SoftFx.Ribbon.STREAM, Vector2(0.4, 0.9), 0.04, true)
	s.arc(PackedVector3Array([start, start.lerp(end, 0.33), start.lerp(end, 0.67), end]), 1.9, HUE, 0.32, 0.3, SoftFx.Ribbon.HALO, Vector2(1.0, 0.7))
	# 出手當下沿線已經裹滿火舌，不用等粒子慢慢長出來。
	var licks := _some(span * 5.5)
	for i in licks:
		# 沿線均勻排開，中段才不會斷成兩截。
		var t := (i + rng.randf()) / licks
		s.puff("flame_front", start + dir * span * t + _across(dir) * 0.08, dir * _r(3.0, 7.0) * (1.0 - t * 0.7) + _across(dir) * _r(0.3, 1.2),
			_r(0.26, 0.42), 0.8, _r(1.2, 1.7), 1.0, t * span / 90.0)
	s.fx.flash(start.lerp(end, 0.4) + Vector3.UP * 0.2, light(), 2.4, minf(start.distance_to(end) * 0.5 + 2.0, 5.5), 0.42)


func tick(delta: float) -> void:
	for i in range(_lances.size() - 1, -1, -1):
		var lance := _lances[i]
		var start: Vector3 = lance["a"]
		var end: Vector3 = lance["b"]
		var span := start.distance_to(end)
		var dir := (end - start) / maxf(span, 0.01)
		# 火束由杖尖往命中端收，已經收掉的那段不再冒火。
		var gone := smoothstep(0.1, 0.3, float(lance["age"]))
		for k in _n(17.0 * span * (1.0 - gone) * delta):
			var t := _r(gone, 1.0)
			s.puff("flame_body", start + dir * span * t, dir * _r(4.0, 8.0) * (1.0 - t * 0.6) + _across(dir) * _r(0.4, 1.3), _r(0.24, 0.42), 0.6, _r(1.0, 1.5))
		for k in _n(12.0 * span * delta):
			s.puff("cinder", start + dir * span * rng.randf(), dir * _r(2.0, 5.0) + _across(dir) * 1.6, _r(0.35, 0.7), 0.05, 0.02)
		lance["age"] = float(lance["age"]) + delta
		if float(lance["age"]) >= 0.3:
			_lances.remove_at(i)


## 引爆：火舌貼著地面竄到判定半徑為止，不另外畫圈。
## 地雷裡悶著火：寶石像炭火一樣喘，冒一縷細煙。
func smolder(gem: Vector3, clock: float, delta: float) -> void:
	if _crowded():
		return
	var phase := _phase(gem)
	for beat in range(_beat(0.9, clock - delta, phase), _beat(0.9, clock, phase)):
		s.puff("fire_breath", gem, Vector3.ZERO, 1.1, 0.9, 1.1)
	for beat in range(_beat(2.4, clock - delta, phase), _beat(2.4, clock, phase)):
		s.puff("fire_smoke", gem + Vector3.UP * 0.1, Vector3.UP * _r(0.5, 0.8), _r(1.0, 1.5), 0.12, _r(0.36, 0.5))
	for beat in range(_beat(1.3, clock - delta, phase), _beat(1.3, clock, phase)):
		s.puff("cinder", gem + _ring(0.06), Vector3.UP * _r(0.6, 1.2), _r(0.6, 1.0), 0.04, 0.02)


func pulse(center: Vector3, radius: float) -> void:
	var floor_at := Vector3(center.x, 0.0, center.z)
	s.puff("fire_ground", center, Vector3.ZERO, 0.45, radius * 2.6, radius * 2.2)
	s.ripple(true, center + Vector3.UP * 0.4, Vector3.ZERO, 0.32, 0.8, radius * 2.4, 0.8)
	var tongues := _some(16.0)
	for i in tongues:
		var way := Vector3.RIGHT.rotated(Vector3.UP, (i + rng.randf() * 0.7) * TAU / tongues)
		var time := _r(0.32, 0.46)
		s.puff("flame_lick", floor_at + way * 0.25 + Vector3.UP * 0.22, way * _launch(radius - 0.2, 4.2, time), time, 0.8, _r(1.2, 1.7), 1.0)
	_kick_dust(floor_at)
	s.fx.flash(center + Vector3.UP * 0.7, light(), 2.4, radius + 2.4, 0.4)
