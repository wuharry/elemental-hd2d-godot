class_name SoftSteam
extends SoftFusion
## 蒸汽：高壓噴出的白色氣柱。噴口又細又快，往前翻成受光的雲團，末端往上散掉；沿路甩出燙水珠。

const HUE := Color(0.84, 0.93, 1.0)
## 雲團背光的那一面。要比雪地暗，白底上才看得出輪廓。
const SHADE := Color(0.40, 0.50, 0.62)
const JET_DRAG := 5.2
const CLOUD_DRAG := 3.4


static func looks() -> Dictionary:
	var made := SoftFusion.standard("steam", HUE, Color(0.92, 0.97, 1.0))
	made.merge({
		# 氣柱：白熱的細芯，順著噴射方向拉長。
		"steam_jet": SoftFx.Look.new({"kind": SoftFx.Kind.FLAME, "hue": HUE, "soot": SHADE, "heat": Vector2(1.15, 0.5), "opacity": 0.9, "cover": 0.6,
			"fade_out": 0.45, "erode": 0.7, "drag": JET_DRAG, "aligned": true, "stretch": 0.06, "frames": Vector2(0, 10), "contact": 0.15}),
		"steam_cloud": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": SHADE, "heat": Vector2(0.52, 0.20), "opacity": 0.56, "cover": 1.0,
			"fade_in": 0.06, "fade_out": 0.24, "erode": 0.75, "drag": CLOUD_DRAG, "gravity": -2.2, "wander": 1.6, "spin": 0.5,
			"frames": Vector2(2, 15), "contact": 0.4}),
		# 末端往上飄的殘氣，比雲團薄。
		"steam_wisp": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": SHADE, "heat": Vector2(0.46, 0.18), "opacity": 0.36, "cover": 1.0,
			"fade_in": 0.15, "fade_out": 0.25, "erode": 0.7, "drag": 1.5, "gravity": -3.4, "wander": 2.2, "spin": 0.6,
			"frames": Vector2(5, 15), "contact": 0.4}),
		# 命中炸開的氣團。用煙的圖：爆炸的圖退燒後只剩灰色的煙體，像塵土不像蒸汽。
		"steam_burst": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": SHADE, "heat": Vector2(0.95, 0.30), "opacity": 0.85, "cover": 1.0,
			"fade_out": 0.18, "erode": 0.9, "drag": 3.0, "gravity": -1.6, "spin": 0.8, "frames": Vector2(0, 13), "contact": 0.35}),
		# 凝結的燙水珠：有重量，落地彈一下。
		"steam_bead": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.76, 0.93, 1.0), "heat": Vector2(1.5, 0.6), "fade_out": 0.6,
			"drag": 0.8, "gravity": 10.0, "aligned": true, "stretch": 0.22, "contact": 0.03, "bounce": true}),
		"steam_damp": SoftFx.Look.new({"kind": SoftFx.Kind.WET, "soot": Color(0.02, 0.03, 0.04), "heat": Vector2.ZERO, "opacity": 0.55, "cover": 1.0,
			"fade_in": 0.02, "fade_out": 0.5, "frames": Vector2(0, 1), "contact": 0.0}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "steam"
	hue = HUE
	pair = [Elements.Type.WATER, Elements.Type.FIRE]


func light() -> Color:
	return Color("#dff1ff")


## 扇形噴射。reaches 是各射線被牆擋住前的距離，粒子的初速由它反推，走完就停，不穿牆。
func spray(origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, delta: float, power: float) -> void:
	var last := reaches.size() - 1
	if last < 0:
		return
	const NOZZLE := 0.5
	var mouth := origin + dir * NOZZLE - Vector3.UP * 0.05
	if _opens(origin):
		# 第一幀沿路先排好雲團，越遠越晚出現：出手 3 幀內整道氣柱就看得到。
		var ahead := _some(14.0 * power)
		for i in ahead:
			var share := (i + rng.randf()) / ahead
			var ray := _spread(dir, reaches, half_angle * (0.3 + 0.6 * share))
			var open := maxf(_reach - NOZZLE, 0.1)
			var along := (0.08 + 0.78 * share) * open
			var time := _r(0.5, 0.8)
			s.puff("steam_cloud", mouth + ray * along, ray * minf(_launch(maxf(open - along, 0.05), CLOUD_DRAG, time), 8.0) + Vector3.UP * _r(0.0, 0.5),
				time, (0.7 + 0.6 * share) * power, (1.3 + 1.1 * share) * power, 1.1, along / 55.0)
		s.puff("steam_flare", mouth, dir, 0.07, 0.9, 0.55)
		s.ripple(true, mouth, dir * 3.0, 0.22, 0.4, 2.0, 0.7)
	for i in _n(64.0 * power * delta):
		var ray := _spread(dir, reaches, half_angle * 0.42)
		var time := _r(0.15, 0.25)
		s.puff("steam_jet", mouth + _sphere() * 0.03, ray * _launch(maxf(_reach * minf(0.66 * power, 0.95) - NOZZLE, 0.1), JET_DRAG, time), time,
			0.30 * power, _r(0.95, 1.35) * power)
	for i in _n(60.0 * delta):
		var ray := _spread(dir, reaches, half_angle)
		var time := _r(0.45, 0.75)
		s.puff("steam_cloud", mouth + ray * 0.2 + _sphere() * 0.05,
			ray * _launch(maxf(_reach * _r(0.74, 0.98) - NOZZLE - 0.2, 0.1), CLOUD_DRAG, time) + Vector3.UP * _r(0.0, 0.5),
			time, 0.42 * power, _r(1.5, 2.2) * power, _r(0.9, 1.15))
	for i in _n(16.0 * delta):
		var ray := _spread(dir, reaches, half_angle)
		var at := origin + ray * _reach * _r(0.5, 0.92) + Vector3.UP * _r(0.2, 0.6)
		s.puff("steam_wisp", at, ray * _r(0.2, 0.8) + Vector3.UP * _r(0.8, 1.6), _r(0.9, 1.4), 0.8, _r(1.6, 2.3), 1.0, _r(0.2, 0.4))
	for i in _n(70.0 * delta):
		var ray := _spread(dir, reaches, half_angle * 1.1)
		var time := _r(0.3, 0.6)
		s.puff("steam_bead", mouth + _sphere() * 0.05, ray * maxf(_reach * _r(0.4, 0.95) - NOZZLE, 0.1) / time + Vector3.UP * _r(1.0, 2.6),
			time, _r(0.06, 0.10), 0.03)
	for i in _n(10.0 * delta):
		var ray := _spread(dir, reaches, half_angle * 0.7)
		s.ripple(false, origin + ray * _reach * _r(0.2, 0.8), ray * 2.0 + Vector3.UP, 0.42, 0.9, 1.8, 0.8)
	s.puff("steam_glow", mouth + dir * 0.1, dir * 2.0, 0.07, _r(0.8, 1.1), 0.7, _r(0.6, 0.9))
	var middle: float = reaches[last / 2]
	s.fx.hold_light(1, origin + dir * minf(middle * 0.4, 1.8) + Vector3.UP * 0.2, light(), 1.5, 4.2, 0.24)


## 命中：白閃一格，氣團炸開、幾道氣柱嘶嘶往外噴，六幀內散成往上飄的殘氣，露出目標。
func hit(at: Vector3, power: float) -> void:
	s.puff("steam_flare", at, Vector3.ZERO, 0.075, 1.8 * power, 1.1 * power)
	s.puff("steam_glow", at, Vector3.ZERO, 0.2, 2.4 * power, 1.6 * power, 0.8)
	for i in 2:
		s.puff("steam_burst", at + _sphere() * 0.12, Vector3.UP * 0.9 + _sphere() * 0.4, _r(0.34, 0.46), 1.1 * power, _r(2.0, 2.5) * power, 1.0, i * 0.03)
	for i in _some(8.0 * power):
		var out := _dome()
		var time := _r(0.18, 0.3)
		s.puff("steam_jet", at + out * 0.12, out * _launch(_r(1.0, 1.9) * power, JET_DRAG, time), time, 0.3, _r(0.9, 1.3) * power)
	for i in _some(6.0 * power):
		s.puff("steam_wisp", at + _sphere() * 0.3, Vector3.UP * _r(1.0, 2.0) + _sphere() * 0.6, _r(0.8, 1.3), 0.6, _r(1.4, 2.0) * power, 1.0, _r(0.06, 0.22))
	for i in _some(14.0 * power):
		s.puff("steam_bead", at, _dome() * _r(2.0, 5.0) * power + Vector3.UP * 1.6, _r(0.4, 0.8), _r(0.06, 0.10), 0.03)
	s.ripple(true, at, Vector3.ZERO, 0.26, 0.7, 3.0 * power, power)
	s.ripple(false, at + Vector3.UP * 0.4, Vector3.UP * 0.9, 0.8, 1.2, 2.2, 0.9)
	if at.y < 1.6:
		var foot := Vector3(at.x, 0.0, at.z)
		s.puff("steam_damp", foot, Vector3.ZERO, 2.2, 1.6 * power, 1.7 * power)
		_kick_dust(foot)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.4 * power, 4.2, 0.3)
