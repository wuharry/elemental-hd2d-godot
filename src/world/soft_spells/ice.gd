class_name SoftIce
extends SoftSpell
## 冰：真正的冰晶網格。長出、碎裂、落地滑行停住，貼地留下霜花與冷霧。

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
		"frost": SoftFx.Look.new({"kind": SoftFx.Kind.FROST, "hue": HUE, "soot": Color(0.36, 0.56, 0.72), "heat": Vector2(0.50, 0.20), "opacity": 0.92, "cover": 1.0,
			"fade_out": 0.72, "frames": Vector2(0, 1), "contact": 0.0}),
		"ice_ground": SoftFx.Look.new({"kind": SoftFx.Kind.GROUND_GLOW, "hue": HUE, "heat": Vector2(0.5, 0.2), "opacity": 0.45, "fade_out": 0.05, "contact": 0.0}),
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


## 一叢冰晶碎開：每根沿著自己的方向崩成幾片。
func _shatter(at: Vector3, along: Vector3, length: float, delay: float) -> void:
	for i in _some(2.4):
		var size := length * _r(0.09, 0.20)
		_chip(at + along * length * _r(0.2, 0.9), along * _r(1.4, 3.4) + _sphere() * 1.1 + Vector3.UP * _r(0.6, 2.2), size, _r(0.9, 1.6), delay)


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


## 命中：冰晶由撞擊點瞬間刺出，定住幾格，再一起碎開彈落、滑行停住。
func hit(at: Vector3, power: float) -> void:
	s.puff("ice_flare", at, Vector3.ZERO, 0.075, 2.0 * power, 1.3 * power)
	s.puff("ice_glow", at, Vector3.ZERO, 0.22, 2.4 * power, 1.6 * power)
	var hold := 0.15
	var many := _some(11.0 * power)
	for i in many:
		# 三根長的帶頭，其餘短而密；根部散開，才像一叢冰而不是一朵花。
		var way := (_sphere() + Vector3.UP * 0.35).normalized()
		var length := (_r(0.62, 0.88) if i < 3 else _r(0.26, 0.52)) * power
		var root := at + _sphere() * 0.14 * power
		_spike(root, way, length, hold)
		if i < 6:
			_shatter(root, way, length, hold)
	for i in _some(12.0 * power):
		s.puff("ice_glint", at, _dome() * _r(1.4, 3.8) * power, _r(0.4, 0.8), _r(0.04, 0.07), 0.02)
	for i in _some(4.0 * power):
		s.puff("ice_mist", at + _sphere() * 0.2, _sphere() * _r(0.6, 1.4), _r(0.5, 0.9), 0.6, _r(1.2, 1.6) * power)
	s.ripple(true, at, Vector3.ZERO, 0.26, 0.7, 3.0 * power, 0.9 * power)
	if at.y < 1.6:
		var foot := Vector3(at.x, 0.0, at.z)
		s.puff("frost", foot, Vector3.ZERO, 2.2, 2.7 * power, 2.8 * power)
		_creep_mist(foot, 0.2, 1.4 * power, 7.0 * power)
		# 地面也頂出一圈，比撞擊點晚幾格碎。
		var ring := _some(7.0 * power)
		for i in ring:
			var out := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.3, 0.3)) * TAU / ring)
			var way := (Vector3.UP + out * _r(0.5, 1.0)).normalized()
			var length := _r(0.26, 0.52) * power
			var wait := _r(0.02, 0.05)
			_spike(foot + out * _r(0.28, 0.6) * power, way, length, 0.34, wait)
			if i % 3 == 0:
				_shatter(foot + out * 0.45 * power, way, length, wait + 0.34)
	s.fx.flash(at + Vector3.UP * 0.2, light(), 2.8 * power, 4.6, 0.32)


## 貼著地面往外散的冷霧。
func _creep_mist(foot: Vector3, inner: float, reach: float, amount: float) -> void:
	for i in _some(amount):
		var out := _ring(1.0)
		var time := _r(0.8, 1.3)
		s.puff("ice_mist", foot + out * inner + Vector3.UP * 0.16, out * _launch(reach * _r(0.6, 1.0), 2.6, time), time, 0.5, _r(1.0, 1.5))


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


## 結霜的地面：霜花由中心長到判定半徑，邊緣立著幾根小冰晶。
func zone_floor(center: Vector3, radius: float, seconds: float) -> bool:
	s.puff("frost", center, Vector3.ZERO, seconds, radius * 2.45, radius * 2.5)
	for i in _some(6.0 * radius):
		var out := _ring(1.0)
		var foot := center + out * radius * _r(0.55, 0.95)
		foot.y = 0.0
		_spike(foot, (Vector3.UP + out * 0.55 + _sphere() * 0.2).normalized(), _r(0.18, 0.42), seconds * _r(0.86, 0.96), _r(0.03, 0.16)).heat = 0.4
	return true


func zone_ambient(center: Vector3, radius: float, delta: float) -> void:
	var area := radius * radius / 2.0
	for i in _n(6.0 * area * delta):
		var at := center + _ring(sqrt(rng.randf()) * radius * 0.85)
		at.y = _r(0.10, 0.24)
		s.puff("ice_mist", at, _ring(0.5), _r(0.9, 1.5), 0.5, _r(0.9, 1.4), 0.4)
	for i in _n(9.0 * area * delta):
		s.puff("ice_glint", center + _ring(sqrt(rng.randf()) * radius) + Vector3.UP * _r(0.2, 0.9), Vector3.UP * _r(0.2, 0.9), _r(0.5, 1.0), 0.04, 0.015)


## 寒爆：冰晶從中心往外一圈圈竄出，最外圈就是判定半徑，隨即碎開。
func pulse(center: Vector3, radius: float) -> void:
	var foot := Vector3(center.x, 0.0, center.z)
	s.puff("frost", foot, Vector3.ZERO, 2.0, radius * 2.45, radius * 2.5)
	for band: Vector2 in [Vector2(0.30, 5.0), Vector2(0.62, 8.0), Vector2(0.92, 11.0)]:
		var count := _some(band.y)
		for i in count:
			var out := Vector3.RIGHT.rotated(Vector3.UP, (i + _r(-0.3, 0.3)) * TAU / count)
			var way := (Vector3.UP + out * _r(0.35, 0.8)).normalized()
			var length := _r(0.4, 0.7) * (1.25 - band.x * 0.6)
			var wait := band.x * 0.10
			_spike(foot + out * radius * band.x, way, length, 0.26, wait)
			if i % 2 == 0:
				_shatter(foot + out * radius * band.x, way, length, wait + 0.26)
	_creep_mist(foot, 0.3, radius, 9.0)
	s.puff("ice_ground", foot, Vector3.ZERO, 0.4, radius * 2.4, radius * 2.0)
	s.fx.flash(center + Vector3.UP * 0.7, light(), 2.2, radius + 2.4, 0.4)


## 凍住：一圈冰晶由腳邊竄起，把身體卡在中間。掛在目標身上，解凍時由 thaw_body() 碎落。
func freeze_body(actor: Node3D, height: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "IceCasing"
	node.mesh = SoftMesh.casing()
	node.material_override = Mats.fx_ice(not s.profile.is_mobile)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.rotation.y = rng.randf() * TAU
	actor.add_child(node)
	var full := Vector3.ONE * height / 1.5
	node.scale = full * Vector3(0.75, 0.08, 0.75)
	node.create_tween().tween_property(node, "scale", full, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _some(6.0):
		s.puff("ice_mist", actor.global_position + _ring(0.35) + Vector3.UP * 0.3, _ring(0.8) + Vector3.UP * 0.4, _r(0.6, 1.0), 0.5, _r(0.9, 1.3))
	return node


## 凍住期間：冷霧由冰上往下沉，偶爾閃一下。
func chill_body(feet: Vector3, height: float, clock: float, delta: float) -> void:
	if _crowded():
		return
	for beat in range(_beat(4.0, clock - delta, 0.0), _beat(4.0, clock, 0.0)):
		s.puff("ice_mist", feet + _ring(0.4) + Vector3.UP * height * _r(0.1, 0.5), _ring(0.35), _r(0.9, 1.4), 0.4, _r(0.7, 1.1), 0.7)
	for beat in range(_beat(5.0, clock - delta, 0.5), _beat(5.0, clock, 0.5)):
		s.puff("ice_glint", feet + _ring(0.42) + Vector3.UP * height * _r(0.2, 0.9), Vector3.UP * 0.1, _r(0.4, 0.8), 0.045, 0.02)


## 解凍或被打碎：冰殼一起鬆開，碎塊落地滑開。
func thaw_body(feet: Vector3, height: float) -> void:
	for i in _some(16.0):
		var out := _ring(1.0)
		_chip(feet + out * _r(0.25, 0.45) + Vector3.UP * height * _r(0.1, 0.8), out * _r(0.8, 2.4) + Vector3.UP * _r(0.4, 2.0), _r(0.06, 0.17), _r(0.9, 1.6))
	for i in _some(4.0):
		s.puff("ice_mist", feet + _ring(0.3) + Vector3.UP * height * 0.4, _ring(1.0) + Vector3.UP * 0.3, _r(0.6, 1.0), 0.5, _r(1.0, 1.5))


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
