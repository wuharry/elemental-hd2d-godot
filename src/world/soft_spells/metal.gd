class_name SoftMetal
extends SoftFusion
## 金屬：鐵柱從上方砸下來。落地前地上的光圈往落點收，落地的那一格塵土橫掃、火花與碎石四濺、地面龜裂。
## 鐵柱本體是世界物件（fusion_structure.gd），這裡只畫它砸下來的那一下。

const Structure := preload("res://src/world/fusion_structure.gd")
const HUE := Color(0.56, 0.76, 1.0)
const SPARK := Color(1.0, 0.56, 0.20)


static func looks() -> Dictionary:
	var made := SoftFusion.standard("metal", HUE, Color(0.86, 0.94, 1.0))
	made.merge({
		# 打鐵的火花：很亮、很快、有重量，落地彈一下。
		"metal_spark": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": SPARK, "heat": Vector2(1.8, 0.45), "fade_out": 0.55,
			"drag": 1.0, "gravity": 13.0, "aligned": true, "stretch": 0.30, "contact": 0.03, "bounce": true}),
		"metal_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(1.0, 0.84, 0.60), "heat": Vector2(1.6, 1.0), "fade_out": 0.4, "contact": 0.0}),
		"metal_crack": SoftFx.Look.new({"kind": SoftFx.Kind.CRACK, "hue": SPARK, "soot": Color(0.028, 0.022, 0.018), "heat": Vector2(0.5, -1.8), "opacity": 0.92, "cover": 1.0,
			"fade_out": 0.62, "frames": Vector2(0, 1), "contact": 0.0}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "metal"
	hue = HUE
	pair = [Elements.Type.EARTH, Elements.Type.ARCANE]


func light() -> Color:
	return Color("#ffd6a0")


func _chunk(at: Vector3, velocity: Vector3, size: float, seconds: float) -> void:
	var c := s.shard(SoftFx.Solid.ROCK, at, velocity, _sphere(), Vector3(size, size * _r(0.7, 1.3), size * _r(0.6, 1.0)), seconds)
	c.spin = _r(4.0, 13.0)
	c.gravity = 17.0
	c.slide = 6.5
	c.heat = 0.5


## 砸下：地上的光圈往落點收，告訴玩家東西要落在哪；著地才是最亮的一刻。
func raise(at: Vector3) -> void:
	var fall: float = Structure.METAL_FALL
	var foot := Vector3(at.x, 0.0, at.z)
	s.puff("metal_ground", foot, Vector3.ZERO, fall + 0.04, 3.0, 1.1, 0.9)
	_after(fall, _land.bind(foot))


## 著地的那一格。
func _land(foot: Vector3) -> void:
	var low := foot + Vector3.UP * 0.15
	s.puff("metal_flare", low, Vector3.ZERO, 0.08, 2.4, 1.5)
	s.puff("metal_glow", low, Vector3.ZERO, 0.2, 2.6, 1.6, 0.7)
	s.puff("metal_crack", foot, Vector3.ZERO, 2.4, 2.9, 2.95)
	# 塵土貼著地面橫掃出去，是一圈而不是一團。
	var ring := _some(16.0)
	for i in ring:
		var out := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.3, 0.3)) * TAU / ring)
		s.puff("dust_low", foot + out * 0.45 + Vector3.UP * 0.12, out * _r(4.2, 6.4), _r(0.5, 0.8), 0.5, _r(1.1, 1.6), 1.0, 0.0)
	for i in _some(6.0):
		var out := _ring(1.0)
		s.puff("dust", foot + out * 0.5 + Vector3.UP * 0.2, out * _r(1.2, 2.2) + Vector3.UP * _r(0.5, 1.0), _r(0.8, 1.3), 0.6, _r(1.3, 1.8), 1.0, _r(0.02, 0.08))
	for i in _some(30.0):
		var out := _ring(1.0)
		s.puff("metal_spark", low + out * 0.35, out * _r(2.6, 7.5) + Vector3.UP * _r(0.6, 4.2), _r(0.35, 0.8), _r(0.05, 0.085), 0.02)
	for i in _some(10.0):
		var out := _ring(1.0)
		_chunk(low + out * 0.45, out * _r(1.6, 3.6) + Vector3.UP * _r(1.8, 4.0), _r(0.06, 0.17), _r(0.9, 1.4))
	s.ripple(true, low, Vector3.ZERO, 0.26, 0.7, 3.8, 1.0)
	s.fx.flash(low + Vector3.UP * 0.3, light(), 3.0, 4.6, 0.26)


func hit(at: Vector3, power: float) -> void:
	s.puff("metal_flare", at, Vector3.ZERO, 0.075, 1.8 * power, 1.1 * power)
	for i in _some(20.0 * power):
		s.puff("metal_spark", at, _dome() * _r(2.4, 6.5) * power + Vector3.UP, _r(0.3, 0.7), _r(0.05, 0.085), 0.02)
	for i in _some(4.0 * power):
		s.puff("dust", at + _sphere() * 0.2, _dome() * _r(0.8, 1.8), _r(0.6, 1.0), 0.5, _r(1.0, 1.4) * power)
	s.ripple(true, at, Vector3.ZERO, 0.24, 0.6, 2.8 * power, power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.2 * power, 4.0, 0.24)
