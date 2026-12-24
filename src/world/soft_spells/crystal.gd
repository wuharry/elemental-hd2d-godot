class_name SoftCrystal
extends SoftFusion
## 水晶：晶柱由地面刺出。地面先裂開一圈冰藍的縫，周圍跟著竄出一圈小晶簇；落成的那一格白閃、碎晶四濺。
## 晶柱本體是世界物件（fusion_structure.gd），這裡只畫它刺出來的那一下。

const Structure := preload("res://src/world/fusion_structure.gd")
const HUE := Color(0.38, 0.90, 0.96)


static func looks() -> Dictionary:
	var made := SoftFusion.standard("crystal", HUE, Color(0.78, 1.0, 1.0))
	made.merge({
		"crystal_crack": SoftFx.Look.new({"kind": SoftFx.Kind.CRACK, "hue": HUE, "soot": Color(0.018, 0.030, 0.045), "heat": Vector2(0.62, -1.2), "opacity": 0.9, "cover": 1.0,
			"fade_out": 0.6, "frames": Vector2(0, 1), "contact": 0.0}),
		# 貼著地面的一點寒氣，只是點綴：主體是晶簇與碎晶。
		"crystal_frost": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": Color(0.19, 0.40, 0.56), "heat": Vector2(0.34, 0.2), "opacity": 0.3, "cover": 1.0,
			"fade_in": 0.1, "fade_out": 0.25, "erode": 0.5, "drag": 3.0, "gravity": 0.3, "wander": 0.6, "spin": 0.4,
			"frames": Vector2(4, 15), "contact": 0.35}),
		"crystal_glint": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.66, 1.0, 1.0), "heat": Vector2(1.6, 0.5), "fade_out": 0.5,
			"drag": 1.6, "gravity": 2.6, "wander": 2.0, "aligned": true, "stretch": 0.10, "contact": 0.03}),
	})
	return made


func _init(layer: SoftFx) -> void:
	super(layer)
	tag = "crystal"
	hue = HUE
	pair = [Elements.Type.ICE, Elements.Type.EARTH]


func light() -> Color:
	return Color("#a8f6ff")


## 一根長出來的晶簇，根部在 at。
func _spike(at: Vector3, along: Vector3, length: float, seconds: float, delay: float) -> void:
	var wide := length * _r(0.24, 0.34)
	var c := s.shard(SoftFx.Solid.ICE, at, Vector3.ZERO, along, Vector3(wide, length, wide), seconds, delay)
	c.grow = 0.05
	c.heat = 1.1


## 一片碎晶：落地彈一下，滑一段才停。
func _chip(at: Vector3, velocity: Vector3, size: float, seconds: float) -> void:
	var c := s.shard(SoftFx.Solid.ICE, at, velocity, _sphere(), Vector3(size, size * _r(1.3, 2.6), size * _r(0.5, 0.9)), seconds)
	c.spin = _r(6.0, 16.0)
	c.slide = 2.8
	c.heat = 0.7


## 刺出：裂縫先亮，內外兩圈晶簇一前一後竄出來；晶柱到位的那一格才是最亮的一刻。
func raise(at: Vector3) -> void:
	var foot := Vector3(at.x, 0.0, at.z)
	s.puff("crystal_crack", foot, Vector3.ZERO, 2.2, 2.5, 2.55)
	s.puff("crystal_ground", foot, Vector3.ZERO, 0.4, 1.2, 3.0, 0.9)
	for band: Vector3 in [Vector3(0.48, 4.0, 0.46), Vector3(0.86, 6.0, 0.28)]:
		var count := _some(band.y)
		for i in count:
			var out := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.3, 0.3)) * TAU / count + band.x * 2.0)
			_spike(foot + out * band.x - Vector3.UP * 0.05, (Vector3.UP + out * _r(0.45, 0.85)).normalized(), band.z * _r(0.8, 1.25),
				_r(0.9, 1.3), band.x * 0.09 + _r(0.0, 0.03))
	_kick_dust(foot)
	_after(Structure.CRYSTAL_RISE * 0.9, _settle.bind(foot))


## 落成的那一下。
func _settle(foot: Vector3) -> void:
	var top := foot + Vector3.UP * 1.05
	s.puff("crystal_flare", top, Vector3.ZERO, 0.085, 2.3, 1.4)
	s.puff("crystal_glow", foot + Vector3.UP * 0.7, Vector3.ZERO, 0.28, 2.8, 1.8)
	for i in _some(16.0):
		var out := _dome()
		_chip(foot + Vector3.UP * _r(0.3, 1.1) + out * 0.25, out * _r(2.2, 4.4) + Vector3.UP * _r(1.0, 2.6), _r(0.05, 0.11), _r(0.9, 1.4))
	for i in _some(18.0):
		s.puff("crystal_glint", foot + Vector3.UP * _r(0.2, 1.3) + _ring(0.3), _dome() * _r(1.2, 3.4) + Vector3.UP, _r(0.4, 0.9), _r(0.05, 0.08), 0.02)
	for i in _some(5.0):
		var out := _ring(1.0)
		s.puff("crystal_frost", foot + out * 0.4 + Vector3.UP * 0.15, out * _r(1.4, 2.4), _r(0.6, 0.9), 0.5, _r(1.0, 1.4))
	s.ripple(true, foot + Vector3.UP * 0.5, Vector3.ZERO, 0.26, 0.6, 3.0, 0.8)
	s.fx.flash(top, light(), 2.6, 4.4, 0.3)


func hit(at: Vector3, power: float) -> void:
	s.puff("crystal_flare", at, Vector3.ZERO, 0.08, 1.9 * power, 1.2 * power)
	s.puff("crystal_glow", at, Vector3.ZERO, 0.24, 2.4 * power, 1.6 * power)
	for i in _some(12.0 * power):
		var out := _dome()
		_chip(at + out * 0.15, out * _r(2.0, 4.2) * power + Vector3.UP * _r(0.8, 2.2), _r(0.05, 0.10), _r(0.8, 1.2))
	for i in _some(14.0 * power):
		s.puff("crystal_glint", at, _dome() * _r(1.6, 4.0) * power + Vector3.UP, _r(0.4, 0.8), _r(0.05, 0.08), 0.02)
	s.ripple(true, at, Vector3.ZERO, 0.24, 0.6, 2.8 * power, power)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.2 * power, 4.0, 0.28)
