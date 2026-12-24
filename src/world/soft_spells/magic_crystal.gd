class_name SoftMagicCrystal
extends SoftFusion
## 魔晶：光點由四周沿著弧線收攏到半空，收滿的那一格晶體才成形；立著的時候晶芯像呼吸一樣一明一暗。
## 晶體本體是世界物件（fusion_structure.gd），這裡只畫凝聚的過程與它的光。

const Structure := preload("res://src/world/fusion_structure.gd")
const VIOLET := Color(0.70, 0.40, 1.0)
const ROSE := Color(1.0, 0.36, 0.68)
## 晶芯離地多高。
const CORE := 1.05


static func looks() -> Dictionary:
	var made := SoftFusion.standard("mcrystal", VIOLET, Color(0.96, 0.72, 1.0))
	made.merge({
		# 往內收的光點：越靠近晶芯越亮。不能有阻力與重力，才走得準弧線。
		"mcrystal_pull": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.86, 0.46, 1.0), "heat": Vector2(0.7, 1.7), "fade_in": 0.1, "fade_out": 0.92,
			"aligned": true, "stretch": 0.10, "contact": 0.0}),
		# 收攏期間越來越亮的一團光，成形的那一格被白閃接手。
		"mcrystal_gather": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "vital": true, "hue": ROSE, "heat": Vector2(0.25, 1.35), "opacity": 0.9, "fade_in": 0.2, "fade_out": 0.96, "contact": 0.0}),
		"mcrystal_breath": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "hue": VIOLET, "heat": Vector2(0.9, 0.9), "opacity": 0.62, "fade_in": 0.45, "fade_out": 0.5, "contact": 0.0}),
		"mcrystal_rune": SoftFx.Look.new({"kind": SoftFx.Kind.RUNE, "hue": Color(0.82, 0.44, 1.0), "heat": Vector2(0.85, 0.5), "fade_in": 0.10, "fade_out": 0.5, "erode": 0.9,
			"drag": 3.0, "gravity": -0.5, "spin": 2.4, "contact": 0.0}),
		"mcrystal_rune_rose": SoftFx.Look.new({"kind": SoftFx.Kind.RUNE, "hue": Color(1.0, 0.40, 0.70), "heat": Vector2(0.85, 0.5), "fade_in": 0.10, "fade_out": 0.5, "erode": 0.9,
			"drag": 3.0, "gravity": -0.5, "spin": 2.4, "contact": 0.0}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "mcrystal"
	hue = VIOLET
	pair = [Elements.Type.ICE, Elements.Type.ARCANE]


func light() -> Color:
	return Color("#dc9cff")


func _rune(at: Vector3, velocity: Vector3, seconds: float, size: float, delay := 0.0) -> void:
	s.puff("mcrystal_rune" if rng.randf() < 0.55 else "mcrystal_rune_rose", at, velocity, seconds, size * 0.7, size, 1.0, delay)


## 凝聚：光點繞著弧線收進晶芯，地上的光圈跟著往內縮；收滿才成形。
func raise(at: Vector3) -> void:
	var gather: float = Structure.ARCANE_GATHER
	var core := Vector3(at.x, CORE, at.z)
	for i in _some(26.0):
		var from := _sphere() * _r(0.9, 1.5)
		from.y = absf(from.y) * 0.8 - 0.25
		# 繞著晶芯轉四分之一圈再收進去，看起來是被吸進漩渦，不是直直撞過去。
		var by := from.rotated(Vector3.UP, 1.3) * 0.62
		var time := _r(0.55, 1.0) * gather
		s.waft("mcrystal_pull", core + from, core + by, core, time, _r(0.10, 0.16), 0.04, 1.0, gather - time)
	# 三道旋臂由外往內捲，把光點帶進晶芯。
	for arm in 3:
		var path := PackedVector3Array()
		var from := arm * TAU / 3.0 + rng.randf() * 0.6
		for k in 13:
			var u := k / 12.0
			var turn := from + u * 3.0
			path.append(core + Vector3(cos(turn), 0.22 * sin(turn * 0.7 + arm), sin(turn)) * lerpf(1.35, 0.06, u))
		s.arc(path, 0.7, VIOLET if arm != 1 else ROSE, 0.9, gather + 0.06, SoftFx.Ribbon.WISP, Vector2(1.0, 0.3), gather * 0.7, true)
	s.puff("mcrystal_gather", core, Vector3.ZERO, gather, 0.3, 1.5)
	s.puff("mcrystal_ground", Vector3(at.x, 0.0, at.z), Vector3.ZERO, gather + 0.1, 3.2, 1.0, 0.8)
	_after(gather, _form.bind(core))


## 成形的那一格。
func _form(core: Vector3) -> void:
	var foot := Vector3(core.x, 0.0, core.z)
	s.puff("mcrystal_flare", core, Vector3.ZERO, 0.085, 2.4, 1.4)
	s.puff("mcrystal_glow", core, Vector3.ZERO, 0.3, 2.8, 1.6)
	var side := Vector3.RIGHT
	for i in 7:
		var out := side.rotated(Vector3.UP, i * TAU / 7.0 + 0.2)
		_rune(core + out * 0.3, out * _r(1.4, 2.4) + Vector3.UP * _r(0.2, 0.9), _r(0.5, 0.8), 0.30, i * 0.008)
	for i in _some(16.0):
		s.puff("mcrystal_mote", core, _sphere() * _r(1.4, 3.6), _r(0.4, 0.8), _r(0.05, 0.08), 0.02)
	s.puff("mcrystal_ground", foot, Vector3.ZERO, 0.5, 1.2, 3.4, 0.9)
	s.ripple(true, core, Vector3.ZERO, 0.26, 0.5, 2.8, 0.7)
	_kick_dust(foot)
	s.fx.flash(core, light(), 2.6, 4.4, 0.32)


## 立著的時候：晶芯一明一暗，偶爾飄出一枚符文。儲了能就亮得更急，還冒光點。
func hum(core: Vector3, clock: float, delta: float, strong: bool) -> void:
	if _crowded():
		return
	var phase := _phase(core)
	var pace := 1.9 if strong else 0.85
	for beat in range(_beat(pace, clock - delta, phase), _beat(pace, clock, phase)):
		s.puff("mcrystal_breath", core, Vector3.ZERO, 1.0 / pace, 1.0 if strong else 0.8, 1.5 if strong else 1.1, 1.25 if strong else 0.8)
	var runes := 2.2 if strong else 0.7
	for beat in range(_beat(runes, clock - delta, phase + 0.4), _beat(runes, clock, phase + 0.4)):
		var out := _ring(1.0)
		_rune(core + out * 0.34 + Vector3.UP * _r(-0.2, 0.2), out * 0.25 + Vector3.UP * _r(0.5, 0.9), _r(0.7, 1.0), _r(0.16, 0.22))
	if strong:
		for i in _n(9.0 * delta):
			s.puff("mcrystal_mote", core + _sphere() * 0.3, _sphere() * 0.8 + Vector3.UP * 0.6, _r(0.4, 0.7), 0.05, 0.02)


## 儲能被光束引爆、或附加元素打中目標時的命中。
func hit(at: Vector3, power: float) -> void:
	s.puff("mcrystal_flare", at, Vector3.ZERO, 0.08, 2.0 * power, 1.2 * power)
	s.puff("mcrystal_glow", at, Vector3.ZERO, 0.26, 2.6 * power, 1.7 * power)
	for i in _some(6.0 * power):
		var out := _dome()
		_rune(at + out * 0.2, out * _r(1.4, 2.6) * power, _r(0.45, 0.75), 0.28)
	for i in _some(16.0 * power):
		s.puff("mcrystal_mote", at, _dome() * _r(1.8, 4.4) * power + Vector3.UP, _r(0.4, 0.8), _r(0.05, 0.08), 0.02)
	s.ripple(true, at, Vector3.ZERO, 0.26, 0.6, 3.0 * power, power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.4 * power, 4.2, 0.3)
