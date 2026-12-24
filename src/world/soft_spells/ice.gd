class_name SoftIce
extends SoftSpell
## 冰的起手、冰錐與冰束：真正的冰晶網格，尾跡是連成一道的冷霧，沿途掉碎冰。
## 命中的霜爆、寒氣雲與領域仍由 SpellFx 的像素粒子畫（SpellFx.soft_cast_only）。

const HUE := Color(0.42, 0.84, 1.0)


static func looks() -> Dictionary:
	return {
		"ice_mist": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": Color(0.19, 0.40, 0.66), "heat": Vector2(0.30, 0.20), "opacity": 0.34, "cover": 1.0,
			"fade_in": 0.12, "fade_out": 0.25, "erode": 0.45, "drag": 2.6, "gravity": 0.5, "wander": 0.8, "spin": 0.4,
			"frames": Vector2(3, 15), "contact": 0.35}),
		# 冰錐後面的冷霧：沿著飛行方向拉長、首尾相接，不是一顆顆棉花。
		"ice_wake": SoftFx.Look.new({"kind": SoftFx.Kind.SMOKE, "hue": HUE, "soot": Color(0.19, 0.40, 0.66), "heat": Vector2(0.36, 0.20), "opacity": 0.30, "cover": 1.0,
			"fade_in": 0.05, "fade_out": 0.15, "erode": 0.5, "drag": 2.0, "gravity": 0.4, "wander": 0.6, "aligned": true, "sway": 0.5, "stretch": 0.32,
			"frames": Vector2(4, 15), "contact": 0.3}),
		"ice_glint": SoftFx.Look.new({"kind": SoftFx.Kind.EMBER, "hue": Color(0.62, 0.92, 1.0), "heat": Vector2(1.5, 0.45), "fade_out": 0.5,
			"drag": 1.8, "gravity": 2.4, "wander": 2.0, "aligned": true, "stretch": 0.10, "contact": 0.03}),
		"ice_flare": SoftFx.Look.new({"kind": SoftFx.Kind.FLARE, "vital": true, "hue": Color(0.66, 0.93, 1.0), "heat": Vector2(1.5, 1.0), "fade_out": 0.4, "contact": 0.0}),
		"ice_glow": SoftFx.Look.new({"kind": SoftFx.Kind.GLOW, "vital": true, "hue": HUE, "heat": Vector2(0.55, 0.25), "opacity": 0.45, "fade_out": 0.1, "contact": 0.0}),
	}


func light() -> Color:
	return Color("#9fe4ff")


## 投射物的本體：冰錐尖端朝 -Z；冰雹是一大塊帶刺的冰，會翻滾。
static func bolt(boulder: bool, refract: bool, power: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "IceBoulder" if boulder else "IceLance"
	node.mesh = SoftMesh.hail() if boulder else SoftMesh.lance()
	node.material_override = Mats.fx_ice(refract)
	node.scale = Vector3.ONE * (0.92 + 0.8 * (power - 1.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func muzzle(at: Vector3, dir: Vector3) -> void:
	for i in _some(9.0):
		var from := _sphere() * _r(0.35, 0.62)
		var time := _r(0.09, 0.16)
		s.puff("ice_glint", at + from, -from / time + dir * 1.5, time, 0.05, 0.03)
	s.puff("ice_flare", at + dir * 0.06, dir, 0.075, 0.9, 0.55)
	s.puff("ice_glow", at, dir * 1.4, 0.2, 1.4, 0.8)
	for i in _some(5.0):
		s.puff("ice_mist", at + _sphere() * 0.1, (dir + _sphere() * 0.6) * _r(1.2, 2.6), _r(0.35, 0.6), 0.35, _r(0.8, 1.2))
	for i in _some(6.0):
		var way := (dir + _sphere() * 0.8).normalized()
		_chip(at, way * _r(1.8, 3.6) + Vector3.UP, _r(0.05, 0.09), _r(0.4, 0.7))
	s.ripple(true, at, dir * 1.5, 0.2, 0.4, 1.5, 0.5)
	s.fx.flash(at, light(), 1.9, 3.4, 0.2)


## 一片碎冰：落地彈一下，在地上滑一段才停。
func _chip(at: Vector3, velocity: Vector3, size: float, seconds: float, delay := 0.0) -> void:
	var c := s.shard(SoftFx.Solid.ICE, at, velocity, _sphere(), Vector3(size, size * _r(1.2, 2.4), size * _r(0.5, 0.9)), seconds, delay)
	c.spin = _r(6.0, 16.0)
	c.slide = 2.6
	c.heat = 0.5


## 一根長出來的冰晶，根部在 at。
func _spike(at: Vector3, along: Vector3, length: float, seconds: float, delay := 0.0) -> SoftFx.Shard:
	var wide := length * _r(0.20, 0.30)
	var c := s.shard(SoftFx.Solid.ICE, at, Vector3.ZERO, along, Vector3(wide, length, wide), seconds, delay)
	c.grow = 0.045
	c.heat = 1.0
	return c


## 飛行的冰錐：軌跡上一道冷霧，沿途掉下細碎的冰屑。
func trail(head: Vector3, dir: Vector3, delta: float, step: float) -> void:
	s.puff("ice_glow", head, dir * step / maxf(delta, 0.001), 0.05, 1.2, 1.0)
	# 按距離等間隔補，不靠機率，霧才會連成一道。
	var links := maxi(roundi(step / 0.13 * s.rate), 1)
	for i in links:
		s.puff("ice_wake", head - dir * (0.42 + step * (i + rng.randf()) / links) + _sphere() * 0.03, dir * _r(1.8, 3.2) + _sphere() * 0.16, _r(0.35, 0.65), 0.34, _r(0.5, 0.75))
	for i in _n(34.0 * delta):
		s.puff("ice_glint", head - dir * _r(0.0, step + 0.4), dir * _r(0.4, 2.2) + _sphere() * 0.9, _r(0.3, 0.65), 0.05, 0.02)
	for i in _n(16.0 * delta):
		_chip(head - dir * _r(0.2, 0.6), dir * _r(1.0, 3.5) + _sphere() * 0.9, _r(0.035, 0.065), _r(0.5, 0.8))
	s.fx.hold_light(5, head, light(), 1.0, 3.0, 0.1)


## 冰束：寒流夾著冰晶往前射，沿線的地面跟著竄出一排小冰晶。
func beam(start: Vector3, end: Vector3, power: float) -> void:
	var span := start.distance_to(end)
	var dir := start.direction_to(end)
	var line := PackedVector3Array([start, start.lerp(end, 0.33), start.lerp(end, 0.67), end])
	for wide: float in [0.95, 0.42]:
		s.arc(_fracture(line, minf(span * 0.012, 0.07), 2), wide * power, HUE, 0.52 if wide > 0.6 else 0.86, 0.4, SoftFx.Ribbon.STREAM, Vector2(0.5, 0.85), 0.04, true)
	s.arc(line, 1.7, HUE, 0.24, 0.36, SoftFx.Ribbon.HALO, Vector2(0.8, 1.0))
	for i in _some(span * 2.6):
		var t := rng.randf()
		var c := s.shard(SoftFx.Solid.ICE, start + dir * span * t + _across(dir) * 0.1, dir * _r(9.0, 14.0) + _across(dir) * 0.4, dir,
			Vector3(0.07, _r(0.22, 0.42), 0.07), maxf((1.0 - t) * span / 12.0, 0.05))
		c.gravity = 0.0
		c.heat = 1.2
	for i in _some(span * 2.4):
		var t := rng.randf()
		s.puff("ice_mist", start + dir * span * t + _sphere() * 0.08, dir * _r(1.0, 3.0) + _across(dir) * _r(0.2, 0.9), _r(0.5, 0.9), 0.4, _r(0.8, 1.3), 1.0, _r(0.0, 0.25))
	for i in _some(span * 2.0):
		s.puff("ice_glint", start + dir * span * rng.randf(), dir * _r(1.0, 4.0) + _across(dir) * 1.4, _r(0.35, 0.7), 0.05, 0.02)
	var along := _some(span * 1.8)
	for i in along:
		var t := (i + rng.randf()) / along
		var foot := start.lerp(end, t) + _across(dir) * 0.16
		foot.y = 0.0
		_spike(foot, (Vector3.UP + dir * 0.5 + _sphere() * 0.35).normalized(), _r(0.16, 0.34) * (0.7 + 0.6 * t), _r(0.65, 0.9), t * 0.1)
	s.fx.flash(start.lerp(end, 0.5) + Vector3.UP * 0.2, light(), 2.2, minf(span * 0.5 + 2.0, 5.0), 0.42)


## 寒氣噴流：沒有專屬招式，給命名法術備用。
func spray(origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, delta: float, power: float) -> void:
	if reaches.is_empty():
		return
	for i in _n(80.0 * delta):
		var ray := _spread(dir, reaches, half_angle)
		var time := _r(0.4, 0.7)
		s.puff("ice_mist", origin + ray * 0.5, ray * _launch(maxf(_reach - 0.5, 0.1), 2.6, time), time, 0.4 * power, _r(1.4, 2.0) * power, 1.2)
	for i in _n(60.0 * delta):
		var ray := _spread(dir, reaches, half_angle)
		var time := _r(0.3, 0.5)
		_chip(origin + ray * 0.5, ray * maxf(_reach - 0.5, 0.1) / time + Vector3.UP * 2.0, _r(0.05, 0.10), time + 0.4)
	s.fx.hold_light(1, origin + dir * 1.6, light(), 1.4, 4.0, 0.2)
