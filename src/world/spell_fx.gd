class_name SpellFx
extends Node3D
## 法術的像素粒子、光束線段與閃光。只管畫面，不碰傷害與碰撞。
## 三個固定容量的 MultiMesh（空中看板、地面貼花、光束方塊）加一小池無陰影點光；
## 不逐顆建立或刪除節點。粒子尺寸逐格取整到 1/32 公尺的像素，形狀在 fx_particle.gdshader。

enum Shape { DOT, STAR, STREAK, DROP, PUFF, RING, LEAF, FLAME, SHARD, CHUNK, BUBBLE, RUNE, SPLAT, SHOCK, BOLT, SNOW }
enum Family { FIRE, WATER, ICE, SPARK, EARTH, ARCANE, LIFE, VAPOR }

const PX := 1.0 / 32.0
const MAX_AIR := 720
const MAX_GROUND := 48
const MAX_SEGMENTS := 192
const MAX_LIGHTS := 6
const GROUND_Y := 0.045
const SMOKE := Color(0.05, 0.042, 0.05)
const SMOKE_END := Color(0.016, 0.014, 0.02)

var _air: Pool
var _ground: Pool
var _seg_multi: MultiMesh
var _seg_buffer := PackedFloat32Array()
var _segs: Array[Dictionary] = []
var _lights: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _reach := 0.0


## 一池粒子：平行陣列加交換刪除，逐幀整包上傳 MultiMesh buffer。
class Pool:
	var capacity: int
	var count := 0
	var is_ground: bool
	var multi: MultiMesh
	var buffer := PackedFloat32Array()
	var pos := PackedVector3Array()
	var vel := PackedVector3Array()
	var age := PackedFloat32Array()
	var life := PackedFloat32Array()
	var size0 := PackedFloat32Array()
	var size1 := PackedFloat32Array()
	var grav := PackedFloat32Array()
	var drag := PackedFloat32Array()
	var angle := PackedFloat32Array()
	var spin := PackedFloat32Array()
	var rnd := PackedFloat32Array()
	var shape := PackedInt32Array()
	var align := PackedByteArray()
	var c0 := PackedColorArray()
	var c1 := PackedColorArray()

	func _init(max_count: int, ground: bool) -> void:
		capacity = max_count
		is_ground = ground
		buffer.resize(max_count * 20)
		pos.resize(max_count)
		vel.resize(max_count)
		age.resize(max_count)
		life.resize(max_count)
		size0.resize(max_count)
		size1.resize(max_count)
		grav.resize(max_count)
		drag.resize(max_count)
		angle.resize(max_count)
		spin.resize(max_count)
		rnd.resize(max_count)
		shape.resize(max_count)
		align.resize(max_count)
		c0.resize(max_count)
		c1.resize(max_count)
		multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		multi.mesh = quad
		multi.instance_count = max_count
		multi.visible_instance_count = 0
		multi.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))

	func add(kind: int, at: Vector3, velocity: Vector3, seconds: float, px0: float, px1: float,
			from: Color, to: Color, gravity: float, damping: float, aligned: bool, spin_speed: float,
			start_angle: float, seed_value: float) -> void:
		if count >= capacity or seconds <= 0.0:
			return
		var i := count
		count += 1
		shape[i] = kind
		pos[i] = at
		vel[i] = velocity
		age[i] = 0.0
		life[i] = seconds
		size0[i] = px0
		size1[i] = px1
		c0[i] = from
		c1[i] = to
		grav[i] = gravity
		drag[i] = damping
		align[i] = 1 if aligned else 0
		spin[i] = spin_speed
		angle[i] = start_angle
		rnd[i] = seed_value

	func _move(from: int, to: int) -> void:
		shape[to] = shape[from]
		pos[to] = pos[from]
		vel[to] = vel[from]
		age[to] = age[from]
		life[to] = life[from]
		size0[to] = size0[from]
		size1[to] = size1[from]
		c0[to] = c0[from]
		c1[to] = c1[from]
		grav[to] = grav[from]
		drag[to] = drag[from]
		align[to] = align[from]
		spin[to] = spin[from]
		angle[to] = angle[from]
		rnd[to] = rnd[from]

	func update(delta: float, cam_right: Vector3, cam_up: Vector3) -> void:
		var i := 0
		while i < count:
			var t_age := age[i] + delta
			if t_age >= life[i]:
				count -= 1
				if i < count:
					_move(count, i)
				continue
			age[i] = t_age
			var v := vel[i]
			var g := grav[i]
			v.y -= g * delta
			v *= maxf(0.0, 1.0 - drag[i] * delta)
			var p := pos[i] + v * delta
			if g > 0.0 and p.y < 0.03 and not is_ground:
				p.y = 0.03
				v = Vector3(v.x * 0.35, -v.y * 0.28, v.z * 0.35)
			vel[i] = v
			pos[i] = p
			var t := t_age / life[i]
			var s := maxf(roundf(lerpf(size0[i], size1[i], t)), 1.0) * PX
			var a := angle[i]
			if align[i] == 1:
				a = atan2(v.dot(cam_up), v.dot(cam_right))
			else:
				a += spin[i] * delta
			angle[i] = a
			var c := c0[i].lerp(c1[i], t)
			var o := i * 20
			buffer[o] = s
			buffer[o + 3] = p.x
			buffer[o + 5] = s
			buffer[o + 7] = p.y
			buffer[o + 10] = s
			buffer[o + 11] = p.z
			buffer[o + 12] = c.r
			buffer[o + 13] = c.g
			buffer[o + 14] = c.b
			buffer[o + 15] = 1.0 - smoothstep(0.62, 1.0, t)
			buffer[o + 16] = float(shape[i])
			buffer[o + 17] = t
			buffer[o + 18] = rnd[i]
			buffer[o + 19] = a
			i += 1
		multi.buffer = buffer
		multi.visible_instance_count = count


func _init() -> void:
	name = "SpellFx"
	_air = Pool.new(MAX_AIR, false)
	_ground = Pool.new(MAX_GROUND, true)
	_add_instance("AirParticles", _air.multi, Mats.fx_particle(false))
	_add_instance("GroundDecals", _ground.multi, Mats.fx_particle(true))
	_seg_multi = MultiMesh.new()
	_seg_multi.transform_format = MultiMesh.TRANSFORM_3D
	_seg_multi.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_seg_multi.mesh = box
	_seg_multi.instance_count = MAX_SEGMENTS
	_seg_multi.visible_instance_count = 0
	_seg_multi.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	_seg_buffer.resize(MAX_SEGMENTS * 16)
	_add_instance("BeamSegments", _seg_multi, Mats.fx_beam())
	for i in MAX_LIGHTS:
		var light := OmniLight3D.new()
		light.name = "FlashLight%d" % i
		light.shadow_enabled = false
		light.light_volumetric_fog_energy = 0.0
		light.omni_attenuation = 1.6
		light.visible = false
		light.add_to_group("magic_lights")
		add_child(light)
		_lights.append({"light": light, "energy": 0.0, "age": 0.0, "life": 0.0})


func _add_instance(label: String, multi: MultiMesh, material: Material) -> void:
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func particle_count() -> int:
	return _air.count + _ground.count


func segment_count() -> int:
	return _segs.size()


# ---------- 色盤與分類 ----------

static func palette(e: int) -> Array[Color]:
	match e:
		Elements.Type.WATER:
			return [Color("#28a8f5"), Color("#8ef2ff")]
		Elements.Type.FIRE:
			return [Color("#ff4e1c"), Color("#ffd258")]
		Elements.Type.LIGHTNING:
			return [Color("#9a5cff"), Color("#edd8ff")]
		Elements.Type.ICE:
			return [Color("#42c6f5"), Color("#d6fbff")]
		Elements.Type.EARTH:
			return [Color("#c98a3c"), Color("#ffe082")]
		Elements.Type.ARCANE:
			return [Elements.color(Elements.Type.ARCANE), Elements.gradient_color(Elements.Type.ARCANE, 1.0)]
		Elements.Type.LIFE:
			return [Color("#42d67c"), Color("#d4ff9c")]
		Elements.Type.STEAM:
			return [Color("#c9dce8"), Color("#ffffff")]
		Elements.Type.MIST:
			return [Color("#9ec4de"), Color("#e8f5ff")]
		Elements.Type.WOOD:
			return [Color("#60a84c"), Color("#b8eb80")]
		Elements.Type.POISON:
			return [Color("#72c432"), Color("#d6ff68")]
		Elements.Type.LAVA:
			return [Color("#e84214"), Color("#ffbe3b")]
		Elements.Type.PLASMA:
			return [Color("#c94ef2"), Color("#ffd0ff")]
		Elements.Type.CRYSTAL:
			return [Color("#54cad6"), Color("#d4ffff")]
		Elements.Type.SUPERCONDUCT:
			return [Color("#6898ff"), Color("#e0f4ff")]
		Elements.Type.METAL:
			return [Color("#8da2ba"), Color("#e2eef8")]
		Elements.Type.LIGHT:
			return [Color("#ffda6b"), Color("#fffde6")]
		Elements.Type.MAGNETISM:
			return [Color("#db4a92"), Color("#ffb8df")]
		Elements.Type.MAGIC_CRYSTAL:
			return [Color("#b26ef0"), Color("#ff82b8")]
	var base := Elements.color(e)
	return [base, base.lightened(0.45)]


static func family(e: int) -> int:
	match e:
		Elements.Type.FIRE, Elements.Type.LAVA:
			return Family.FIRE
		Elements.Type.WATER, Elements.Type.POISON:
			return Family.WATER
		Elements.Type.ICE, Elements.Type.CRYSTAL:
			return Family.ICE
		Elements.Type.LIGHTNING, Elements.Type.PLASMA, Elements.Type.SUPERCONDUCT, Elements.Type.MAGNETISM:
			return Family.SPARK
		Elements.Type.EARTH, Elements.Type.METAL:
			return Family.EARTH
		Elements.Type.LIFE, Elements.Type.WOOD:
			return Family.LIFE
		Elements.Type.STEAM, Elements.Type.MIST:
			return Family.VAPOR
	return Family.ARCANE


## sRGB 元素色 → 線性 HDR 實例色。gain 大於 1 的部分交給 glow。
static func hdr(c: Color, gain: float) -> Color:
	var l := c.srgb_to_linear()
	return Color(l.r * gain, l.g * gain, l.b * gain, 1.0)


# ---------- 低階發射 ----------

func emit(shape: int, at: Vector3, velocity: Vector3, seconds: float, px0: float, px1: float,
		from: Color, to: Color, gravity := 0.0, drag := 0.0, align := false, spin := 0.0) -> void:
	_air.add(shape, at, velocity, seconds, px0, px1, from, to, gravity, drag, align, spin,
		_rng.randf() * TAU if spin != 0.0 else 0.0, _rng.randf())


func decal(shape: int, at: Vector3, seconds: float, px0: float, px1: float, from: Color, to: Color, spin := 0.0) -> void:
	_ground.add(shape, Vector3(at.x, GROUND_Y, at.z), Vector3.ZERO, seconds, px0, px1, from, to, 0.0, 0.0,
		false, spin, _rng.randf() * TAU, _rng.randf())


func segment(a: Vector3, b: Vector3, width: float, from: Color, to: Color, seconds: float) -> void:
	if _segs.size() >= MAX_SEGMENTS or a.distance_squared_to(b) < 0.0004:
		return
	_segs.append({"a": a, "b": b, "width": width, "c0": from, "c1": to, "age": 0.0, "life": seconds})


func flash(at: Vector3, color: Color, energy: float, light_range: float, seconds: float) -> void:
	var best := _lights[0]
	for slot in _lights:
		if float(slot["life"]) - float(slot["age"]) < float(best["life"]) - float(best["age"]):
			best = slot
	var light: OmniLight3D = best["light"]
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.visible = true
	best["energy"] = energy
	best["age"] = 0.0
	best["life"] = seconds


func _process(delta: float) -> void:
	var right := Vector3.RIGHT
	var up := Vector3.UP
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		right = camera.global_basis.x
		up = camera.global_basis.y
	_tick_beams(delta)
	_air.update(delta, right, up)
	_ground.update(delta, right, up)
	_update_segments(delta)
	for slot in _lights:
		if float(slot["life"]) <= 0.0:
			continue
		slot["age"] = float(slot["age"]) + delta
		var t := float(slot["age"]) / float(slot["life"])
		var light: OmniLight3D = slot["light"]
		if t >= 1.0:
			slot["life"] = 0.0
			slot["age"] = 0.0
			light.visible = false
		else:
			light.light_energy = float(slot["energy"]) * (1.0 - t) * (1.0 - t)


func _update_segments(delta: float) -> void:
	var i := _segs.size() - 1
	while i >= 0:
		var s: Dictionary = _segs[i]
		s["age"] = float(s["age"]) + delta
		if float(s["age"]) >= float(s["life"]):
			_segs.remove_at(i)
		i -= 1
	for index in _segs.size():
		var s: Dictionary = _segs[index]
		var t := float(s["age"]) / float(s["life"])
		var a: Vector3 = s["a"]
		var b: Vector3 = s["b"]
		var z := b - a
		var length := z.length()
		z /= length
		var x := z.cross(Vector3.UP)
		x = Vector3.RIGHT if x.length_squared() < 0.0001 else x.normalized()
		var y := z.cross(x)
		# 收細取整到 1/64 公尺，讓淡出是一格一格變細。
		var w := maxf(snappedf(float(s["width"]) * pow(1.0 - t, 0.75), PX * 0.5), PX * 0.5)
		var mid := (a + b) * 0.5
		var c: Color = (s["c0"] as Color).lerp(s["c1"], t)
		var o := index * 16
		_seg_buffer[o] = x.x * w
		_seg_buffer[o + 1] = y.x * w
		_seg_buffer[o + 2] = z.x * length
		_seg_buffer[o + 3] = mid.x
		_seg_buffer[o + 4] = x.y * w
		_seg_buffer[o + 5] = y.y * w
		_seg_buffer[o + 6] = z.y * length
		_seg_buffer[o + 7] = mid.y
		_seg_buffer[o + 8] = x.z * w
		_seg_buffer[o + 9] = y.z * w
		_seg_buffer[o + 10] = z.z * length
		_seg_buffer[o + 11] = mid.z
		_seg_buffer[o + 12] = c.r
		_seg_buffer[o + 13] = c.g
		_seg_buffer[o + 14] = c.b
		_seg_buffer[o + 15] = 1.0 - smoothstep(0.7, 1.0, t)
	_seg_multi.buffer = _seg_buffer
	_seg_multi.visible_instance_count = _segs.size()


# ---------- 亂數小工具 ----------

func _r(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


## 把每秒發射率換成這一幀的整數顆數，小數部分用機率補齊，幀率不同時總量一致。
func _n(amount: float) -> int:
	var whole := int(amount)
	return whole + (1 if _rng.randf() < amount - whole else 0)


func _sphere() -> Vector3:
	var a := _rng.randf() * TAU
	var y := _r(-1.0, 1.0)
	var h := sqrt(1.0 - y * y)
	return Vector3(cos(a) * h, y, sin(a) * h)


func _dome() -> Vector3:
	var v := _sphere()
	v.y = absf(v.y)
	return v


func _disc(radius: float) -> Vector3:
	var a := _rng.randf() * TAU
	var d := sqrt(_rng.randf()) * radius
	return Vector3(cos(a) * d, 0.0, sin(a) * d)


func _fan(dir: Vector3, spread: float) -> Vector3:
	return (dir + _sphere() * spread).normalized()


# ---------- 施法起手 ----------

## 杖尖的小爆閃：一圈擴散環、往前噴的火花，和一下很快熄掉的局部光。
func muzzle(e: int, at: Vector3, dir: Vector3) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 2.6)
	var mid := hdr(pal[0], 1.5)
	emit(Shape.RING, at, dir * 0.6, 0.16, 4, 15, hot, mid)
	for i in 8:
		emit(Shape.STAR if i % 3 == 0 else Shape.DOT, at, _fan(dir, 0.55) * _r(2.5, 6.0), _r(0.14, 0.3),
			4 if i % 3 == 0 else 2, 1, hot, mid, 0.0, 4.5)
	flash(at, pal[0].lerp(pal[1], 0.4), 1.3, 2.4, 0.18)


## 腳下一閃即逝的像素法陣，讓出手有預備動作；不留在地上。
func cast_circle(e: int, feet: Vector3) -> void:
	var pal := palette(e)
	decal(Shape.RUNE, feet, 0.42, 30, 40, hdr(pal[1], 1.7), hdr(pal[0], 1.1), 2.4)


# ---------- 飛行物尾跡 ----------

## step 是這一格飛過的距離；發射點沿這段路徑打散，尾跡才不會一格一團。
func trail(e: int, head: Vector3, dir: Vector3, delta: float, step := 0.0) -> void:
	var at := head - dir * _r(0.0, step)
	var pal := palette(e)
	var hot := hdr(pal[1], 2.4)
	var mid := hdr(pal[0], 1.5)
	var low := hdr(pal[0].darkened(0.5), 0.9)
	match family(e):
		Family.FIRE:
			for i in _n(72.0 * delta):
				emit(Shape.FLAME, at + _sphere() * 0.12, -dir * _r(0.6, 2.2) + Vector3.UP * _r(0.4, 1.1) + _sphere() * 0.4,
					_r(0.26, 0.46), _r(7, 11), 2, hot, low)
			for i in _n(28.0 * delta):
				emit(Shape.DOT, at + _sphere() * 0.1, -dir * _r(0.5, 2.0) + _sphere() * 1.2 + Vector3.UP * 1.2,
					_r(0.35, 0.65), 2, 1, hot, mid, 3.5)
			for i in _n(15.0 * delta):
				emit(Shape.PUFF, at - dir * 0.3 + _sphere() * 0.1, Vector3.UP * _r(0.5, 1.0) + _sphere() * 0.25,
					_r(0.45, 0.8), 5, 13, SMOKE, SMOKE_END, 0.0, 1.2)
		Family.EARTH:
			for i in _n(42.0 * delta):
				emit(Shape.PUFF, at - dir * 0.2 + _sphere() * 0.14, _sphere() * 0.35 + Vector3.UP * 0.3,
					_r(0.4, 0.7), 5, 14, hdr(Color("#b39a78"), 0.8), hdr(Color("#6f6152"), 0.55), 0.0, 1.5)
			for i in _n(22.0 * delta):
				emit(Shape.CHUNK, at + _sphere() * 0.16, -dir * _r(0.5, 1.5) + _sphere() * 1.0 + Vector3.UP * 1.5,
					_r(0.4, 0.7), _r(3, 5), 2, hdr(Color("#a08a70"), 1.0), hdr(Color("#5f5248"), 0.8), 9.0, 0.0, false, _r(-8, 8))
		Family.SPARK:
			for i in _n(26.0 * delta):
				emit(Shape.BOLT, at + _sphere() * 0.14, Vector3.ZERO, _r(0.05, 0.11), _r(6, 10), _r(6, 10),
					hot, mid, 0.0, 0.0, false, 0.001)
			for i in _n(18.0 * delta):
				emit(Shape.DOT, at, -dir * _r(1.0, 3.0) + _sphere() * 1.5, _r(0.15, 0.3), 2, 1, hot, mid, 4.0)
		_:
			for i in _n(34.0 * delta):
				emit(Shape.DOT, at + _sphere() * 0.08, -dir * _r(0.4, 1.4) + _sphere() * 0.4, _r(0.2, 0.42), _r(3, 5), 1, hot, low)
			for i in _n(9.0 * delta):
				emit(Shape.STAR, at + _sphere() * 0.16, _sphere() * 0.4, _r(0.25, 0.45), 5, 1, hot, mid)


# ---------- 命中 ----------

## 命中爆點。power 1 是一般命中；較小的值給連鎖、餘波用。
func impact(e: int, at: Vector3, power := 1.0) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 2.8)
	var mid := hdr(pal[0], 1.6)
	var low := hdr(pal[0].darkened(0.55), 0.8)
	var near_ground := at.y < 1.6
	emit(Shape.RING, at, Vector3.ZERO, 0.22, 6, 32.0 * power, hot, mid)
	emit(Shape.STAR, at, Vector3.ZERO, 0.12, 26.0 * power, 7, hdr(pal[1], 3.4), hot)
	if near_ground:
		decal(Shape.SHOCK, at, 0.32, 10, 64.0 * power, hot, mid)
	flash(at, pal[0].lerp(pal[1], 0.4), 2.4 * power, 3.4, 0.26)
	var many := int(round(15.0 * power))
	match family(e):
		Family.FIRE:
			# 先一團亮的爆心，再是外擴火舌、落地火星，最後留下往上飄的黑煙。
			emit(Shape.PUFF, at, Vector3.ZERO, 0.2, 12, 34.0 * power, hdr(pal[1], 3.2), mid)
			for i in many + 3:
				emit(Shape.FLAME, at + _sphere() * 0.18, _dome() * _r(1.4, 4.2), _r(0.3, 0.58), _r(8, 13), 2, hot, low, -1.5, 2.2)
			for i in many + 4:
				emit(Shape.DOT, at, _dome() * _r(2.0, 6.0) + Vector3.UP * 1.5, _r(0.5, 1.0), _r(2, 3), 1, hot, mid, 7.0, 0.6)
			for i in 7:
				emit(Shape.PUFF, at + _sphere() * 0.25, Vector3.UP * _r(0.6, 1.4) + _sphere() * 0.6, _r(0.8, 1.3), 8, 21,
					SMOKE, SMOKE_END, 0.0, 1.4)
			if near_ground:
				decal(Shape.SPLAT, at, 2.6, 24.0 * power, 26.0 * power, Color(0.012, 0.01, 0.012), Color(0.02, 0.016, 0.018))
		Family.WATER:
			for i in many + 3:
				emit(Shape.DROP, at, _dome() * _r(1.5, 3.6) + Vector3.UP * _r(1.5, 3.0), _r(0.4, 0.7), _r(5, 7), 3, hot, mid, 10.0, 0.0, true)
			if near_ground:
				for i in 3:
					decal(Shape.RING, at + _disc(0.35), 0.35 + i * 0.12, 4, 20.0 + i * 8.0, hot, mid)
				decal(Shape.SPLAT, at, 1.6, 20, 24, hdr(pal[0].darkened(0.35), 0.5), hdr(pal[0].darkened(0.5), 0.35))
		Family.ICE:
			for i in many - 2:
				emit(Shape.SHARD, at, _dome() * _r(2.5, 5.5), _r(0.3, 0.55), _r(7, 10), 4, hot, mid, 6.0, 0.5, true)
			for i in many:
				emit(Shape.SNOW, at + _sphere() * 0.3, _sphere() * 0.8 + Vector3.UP * 0.3, _r(0.5, 1.0), 5, 3, hot, mid, 0.6, 1.0)
			for i in 3:
				emit(Shape.PUFF, at + _sphere() * 0.2, _sphere() * 0.5, _r(0.4, 0.7), 6, 13, hdr(pal[1], 0.8), hdr(pal[0], 0.5), 0.0, 1.5)
			if near_ground:
				decal(Shape.SPLAT, at, 2.2, 22, 24, hdr(pal[1], 0.75), hdr(pal[0], 0.45))
		Family.SPARK:
			for i in many:
				emit(Shape.BOLT, at + _sphere() * 0.35, Vector3.ZERO, _r(0.07, 0.17), _r(11, 19), _r(11, 19), hot, mid, 0.0, 0.0, false, 0.001)
			for i in many + 2:
				emit(Shape.DOT, at, _sphere() * _r(3.0, 7.5), _r(0.2, 0.42), _r(2, 3), 1, hot, mid, 8.0, 1.0)
		Family.EARTH:
			for i in many:
				emit(Shape.CHUNK, at, _dome() * _r(1.5, 4.0) + Vector3.UP * _r(2.0, 3.5), _r(0.55, 0.9), _r(4, 8), 3,
					hdr(Color("#a08a70"), 1.0), hdr(Color("#5f5248"), 0.8), 11.0, 0.0, false, _r(-9, 9))
			for i in 9:
				emit(Shape.PUFF, at + _sphere() * 0.25, _dome() * _r(0.6, 1.8), _r(0.6, 1.0), 8, 24,
					hdr(Color("#b39a78"), 0.8), hdr(Color("#6f6152"), 0.5), 0.0, 1.8)
			for i in 5:
				emit(Shape.DOT, at, _dome() * _r(2.0, 4.0), _r(0.3, 0.5), 2, 1, hot, mid, 6.0)
			if near_ground:
				decal(Shape.SPLAT, at, 2.6, 22.0 * power, 24.0 * power, Color(0.03, 0.025, 0.022), Color(0.04, 0.034, 0.03))
		Family.LIFE:
			for i in many - 2:
				emit(Shape.LEAF, at + _sphere() * 0.2, _sphere() * 0.9 + Vector3.UP * _r(0.8, 1.8), _r(0.7, 1.1), 5, 3, mid, low, 1.2, 1.0, false, _r(-5, 5))
			for i in many:
				emit(Shape.STAR, at + _sphere() * 0.3, Vector3.UP * _r(0.6, 1.6) + _sphere() * 0.4, _r(0.45, 0.85), 4, 1, hot, mid)
		Family.VAPOR:
			for i in many:
				emit(Shape.PUFF, at + _sphere() * 0.2, _dome() * _r(0.8, 2.2), _r(0.55, 1.0), 6, 18, hdr(pal[1], 0.95), hdr(pal[0], 0.55), -0.6, 1.8)
		_:
			var ruby := hdr(pal[1], 2.2)
			for i in many + 2:
				emit(Shape.STAR, at, _sphere() * _r(1.5, 3.8), _r(0.35, 0.7), 5, 1, hot if i % 2 == 0 else ruby, mid, 0.0, 3.0)
			emit(Shape.RING, at, Vector3.ZERO, 0.32, 3, 30.0 * power, mid, low)
			if near_ground:
				decal(Shape.RUNE, at, 0.5, 26, 34, hot, mid, -3.0)


# ---------- 扇形噴射（水、冰、蒸汽） ----------

## reaches 是扇面各射線被牆擋住前的距離，粒子壽命依它截斷，不穿牆。
func spray(e: int, origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, delta: float) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 1.9)
	var mid := hdr(pal[0], 1.4)
	var low := hdr(pal[0].darkened(0.4), 0.8)
	match e:
		Elements.Type.ICE:
			for i in _n(210.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(9.0, 13.0)
				emit(Shape.SHARD, origin + _sphere() * 0.08, ray * speed + Vector3.UP * _r(-0.3, 0.6),
					minf(_reach / speed, 0.55), _r(7, 11), 5, hdr(pal[1], 2.2), mid, 0.0, 0.0, true)
			for i in _n(170.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(4.0, 8.0)
				emit(Shape.SNOW, origin + _sphere() * 0.1, ray * speed + _sphere() * 0.6,
					minf(_reach / speed * 1.4, 0.7), _r(3, 5), 2, hot, mid, 0.5, 2.2)
			for i in _n(64.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				emit(Shape.PUFF, origin + ray * 0.3, ray * _r(4.0, 8.0), _r(0.4, 0.65), 6, 19,
					hdr(pal[1], 0.9), hdr(pal[0], 0.5), 0.0, 2.6)
		Elements.Type.STEAM:
			for i in _n(180.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(7.0, 12.0)
				emit(Shape.PUFF, origin + ray * 0.2, ray * speed + Vector3.UP * _r(0.3, 1.2),
					minf(_reach / speed * 2.4, 0.95), 7, _r(20, 30), hdr(pal[1], 0.82), hdr(pal[0], 0.5), -0.8, 2.4)
			for i in _n(70.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				emit(Shape.DOT, origin, ray * _r(8.0, 12.0) + _sphere() * 0.5, _r(0.2, 0.4), _r(2, 3), 1, hdr(pal[1], 1.8), mid, 0.0, 1.5)
		_:
			for i in _n(430.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(9.0, 13.0)
				emit(Shape.STREAK, origin + _sphere() * 0.08, ray * speed + Vector3.UP * _r(0.1, 1.3),
					minf(_reach / speed, 0.5), _r(7, 11), 5, hot, mid, 5.0, 0.0, true)
			for i in _n(130.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				emit(Shape.DOT, origin, ray * _r(6.0, 11.0) + _sphere() * 0.9 + Vector3.UP * 1.0, _r(0.25, 0.5), _r(2, 4), 1, hdr(pal[1], 2.2), low, 9.0)
			for i in _n(50.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				emit(Shape.PUFF, origin + ray * _r(0.3, 1.0), ray * _r(5.0, 9.0), _r(0.25, 0.4), 5, 13, hdr(pal[1], 1.2), hdr(pal[0], 0.7), 2.0, 2.0)
			for i in _n(34.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var at := origin + ray * _reach * _r(0.55, 1.0)
				decal(Shape.RING, at, _r(0.3, 0.45), 3, _r(12, 20), hot, mid)


## 在扇面內挑一條射線，回傳方向並把它的可達距離記在 _reach。
func _ray(dir: Vector3, reaches: PackedFloat32Array, half_angle: float) -> Vector3:
	var last := reaches.size() - 1
	var slot := _rng.randi_range(0, maxi(last, 0))
	_reach = reaches[slot] if last >= 0 else 0.0
	var frac := 0.0 if last <= 0 else float(slot) / float(last) * 2.0 - 1.0
	return dir.rotated(Vector3.UP, frac * half_angle + _r(-0.04, 0.04))


# ---------- 光束與閃電 ----------

## 光束在自己的生命內會重打幾次（閃電每次換一條折線），由 _tick_beams 排程。
func beam(e: int, start: Vector3, end: Vector3) -> void:
	if start.distance_to(end) < 0.05:
		return
	var strikes := 1
	var gap := 0.07
	match e:
		Elements.Type.LIGHTNING, Elements.Type.SUPERCONDUCT, Elements.Type.MAGNETISM:
			strikes = 4
		Elements.Type.PLASMA:
			strikes = 3
			gap = 0.09
	_beams.append({"e": e, "a": start, "b": end, "left": strikes, "wait": 0.0, "gap": gap, "index": 0})
	var pal := palette(e)
	flash(start.lerp(end, 0.5), pal[0].lerp(pal[1], 0.4), 1.6, minf(start.distance_to(end) * 0.5 + 1.5, 5.0), 0.3)


func _tick_beams(delta: float) -> void:
	var i := _beams.size() - 1
	while i >= 0:
		var b: Dictionary = _beams[i]
		b["wait"] = float(b["wait"]) - delta
		if float(b["wait"]) <= 0.0:
			_strike(int(b["e"]), b["a"], b["b"], int(b["index"]))
			b["index"] = int(b["index"]) + 1
			b["left"] = int(b["left"]) - 1
			b["wait"] = float(b["gap"])
			if int(b["left"]) <= 0:
				_beams.remove_at(i)
		i -= 1


func _strike(e: int, start: Vector3, end: Vector3, index: int) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 3.2)
	var mid := hdr(pal[0], 1.8)
	var low := hdr(pal[0].darkened(0.4), 1.0)
	var total := start.distance_to(end)
	var dir := (end - start) / total
	var side := dir.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length_squared() < 0.001 else side.normalized()
	var lift := side.cross(dir)
	var weaken := 1.0 / (1.0 + index * 0.45)
	match e:
		Elements.Type.LIGHTNING, Elements.Type.SUPERCONDUCT, Elements.Type.MAGNETISM:
			_bolt(start, end, side, lift, 0.26, 0.055 * weaken + 0.02, 0.15 * weaken, hot, mid, low, 0.12, true)
			for k in 6:
				var p := start.lerp(end, _rng.randf()) + side * _r(-0.2, 0.2)
				emit(Shape.DOT, p, _sphere() * _r(1.5, 4.0), _r(0.15, 0.32), 2, 1, hot, mid, 6.0)
		Elements.Type.PLASMA:
			segment(start, end, 0.17, mid, low, 0.2)
			segment(start, end, 0.085, hdr(pal[1], 3.6), hot, 0.22)
			_bolt(start, end, side, lift, 0.16, 0.022, 0.0, hot, mid, low, 0.1, false)
			var rings := clampi(int(total / 0.9), 1, 8)
			for k in rings:
				var p := start.lerp(end, (float(k) + _rng.randf()) / float(rings))
				emit(Shape.RING, p, Vector3.ZERO, 0.26, 5, 17, hot, mid)
		Elements.Type.ARCANE, Elements.Type.MAGIC_CRYSTAL:
			# 紫到紅沿光束漸層；雙螺旋光屑向外散開。
			var ruby := hdr(pal[1], 2.6)
			var violet := hdr(pal[0], 2.6)
			var parts := clampi(int(total / 0.6), 2, 12)
			for k in parts:
				var t0 := float(k) / float(parts)
				var t1 := float(k + 1) / float(parts)
				var c := violet.lerp(ruby, (t0 + t1) * 0.5)
				segment(start.lerp(end, t0), start.lerp(end, t1), 0.13, c * 0.55, c * 0.3, 0.34)
				segment(start.lerp(end, t0), start.lerp(end, t1), 0.06, c * 1.35, c, 0.38)
			var steps := clampi(int(total / 0.14), 4, 70)
			for k in steps:
				var t := float(k) / float(steps)
				for strand in 2:
					var phase := t * total * 4.2 + strand * PI
					var radial := side * cos(phase) + lift * sin(phase)
					emit(Shape.STAR if k % 4 == 0 else Shape.DOT, start.lerp(end, t) + radial * 0.17, radial * 0.7 + dir * 0.6,
						_r(0.3, 0.52), 4 if k % 4 == 0 else 3, 1, violet.lerp(ruby, t), low, 0.0, 1.5)
			emit(Shape.RING, start, dir * 0.4, 0.22, 5, 20, violet, low)
		_:
			# 光束：穩定的亮金光軸與星芒。
			segment(start, end, 0.12, mid, low, 0.3)
			segment(start, end, 0.055, hdr(pal[1], 3.6), hot, 0.34)
			var glints := clampi(int(total / 0.7), 1, 12)
			for k in glints:
				var p := start.lerp(end, (float(k) + _rng.randf()) / float(glints))
				emit(Shape.STAR, p + _sphere() * 0.08, _sphere() * 0.3, _r(0.22, 0.4), _r(7, 11), 2, hot, mid)
			for k in glints * 2:
				emit(Shape.DOT, start.lerp(end, _rng.randf()) + _sphere() * 0.12, Vector3.UP * _r(0.2, 0.8), _r(0.3, 0.6), 2, 1, hot, mid)


## 一條折線電弧：亮芯加外鞘，偶數節點分岔。
func _bolt(start: Vector3, end: Vector3, side: Vector3, lift: Vector3, jitter: float, core_w: float, sheath_w: float,
		hot: Color, mid: Color, low: Color, seconds: float, forks: bool) -> void:
	var total := start.distance_to(end)
	var count := clampi(int(total / 0.42), 3, 18)
	var previous := start
	for k in range(1, count + 1):
		var p := start.lerp(end, float(k) / float(count))
		if k < count:
			p += side * _r(-jitter, jitter) + lift * _r(-jitter, jitter) * 0.6
		if sheath_w > 0.0:
			segment(previous, p, sheath_w, mid, low, seconds * 1.15)
		segment(previous, p, core_w, hot, mid, seconds)
		if forks and k % 2 == 1 and k < count:
			var tip := p + (side * _r(-1.0, 1.0) + lift * _r(-0.5, 0.8)).normalized() * _r(0.3, 0.75) + (end - start).normalized() * 0.25
			segment(p, tip, core_w * 0.7, hot, mid, seconds * 0.8)
			emit(Shape.DOT, tip, _sphere() * 2.0, 0.2, 2, 1, hot, mid, 5.0)
		previous = p


# ---------- 地面場與脈衝 ----------

## 持續場每幀補少量粒子；數量跟面積走，場消失就自然停。
func zone_ambient(e: int, center: Vector3, radius: float, delta: float) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 2.3)
	var mid := hdr(pal[0], 1.5)
	var low := hdr(pal[0].darkened(0.5), 0.8)
	var area := radius * radius / 2.25
	match e:
		Elements.Type.FIRE:
			for i in _n(55.0 * area * delta):
				emit(Shape.FLAME, center + _disc(radius * 0.85) + Vector3.UP * 0.14, Vector3.UP * _r(0.9, 1.9), _r(0.38, 0.7), _r(8, 13), 2, hot, low)
			for i in _n(9.0 * area * delta):
				emit(Shape.DOT, center + _disc(radius * 0.8) + Vector3.UP * 0.2, Vector3.UP * _r(1.5, 3.0) + _sphere() * 0.5, _r(0.5, 1.0), 2, 1, hot, mid, 1.0)
			for i in _n(4.0 * area * delta):
				emit(Shape.PUFF, center + _disc(radius * 0.7) + Vector3.UP * 0.6, Vector3.UP * _r(0.7, 1.2), _r(0.7, 1.1), 5, 13, SMOKE, SMOKE_END, 0.0, 0.8)
		Elements.Type.LAVA:
			for i in _n(9.0 * area * delta):
				emit(Shape.BUBBLE, center + _disc(radius * 0.75) + Vector3.UP * 0.07, Vector3.ZERO, _r(0.35, 0.6), 4, 10, hot, mid)
			for i in _n(22.0 * area * delta):
				emit(Shape.DOT, center + _disc(radius * 0.8) + Vector3.UP * 0.1, Vector3.UP * _r(1.5, 3.2) + _sphere() * 0.6, _r(0.5, 0.9), 2, 1, hot, mid, 4.0)
			for i in _n(14.0 * area * delta):
				emit(Shape.FLAME, center + _disc(radius * 0.8) + Vector3.UP * 0.1, Vector3.UP * _r(0.5, 1.0), _r(0.3, 0.5), _r(6, 9), 1, hot, low)
			for i in _n(3.0 * area * delta):
				emit(Shape.PUFF, center + _disc(radius * 0.6) + Vector3.UP * 0.5, Vector3.UP * _r(0.6, 1.0), _r(0.8, 1.2), 6, 15, SMOKE, SMOKE_END, 0.0, 0.8)
		Elements.Type.POISON:
			for i in _n(18.0 * area * delta):
				emit(Shape.BUBBLE, center + _disc(radius * 0.8) + Vector3.UP * 0.08, Vector3.UP * _r(0.25, 0.8), _r(0.6, 1.0), 4, 9, hot, mid)
			for i in _n(8.0 * area * delta):
				emit(Shape.PUFF, center + _disc(radius * 0.7) + Vector3.UP * 0.2, Vector3.UP * _r(0.3, 0.6), _r(0.8, 1.2), 5, 13, hdr(pal[0], 0.7), hdr(pal[0].darkened(0.5), 0.35), 0.0, 0.5)
		Elements.Type.SUPERCONDUCT:
			for i in _n(14.0 * area * delta):
				emit(Shape.BOLT, center + _disc(radius * 0.85) + Vector3.UP * _r(0.1, 0.7), Vector3.ZERO, _r(0.06, 0.12), _r(7, 12), _r(7, 12), hot, mid, 0.0, 0.0, false, 0.001)
			for i in _n(8.0 * area * delta):
				emit(Shape.SNOW, center + _disc(radius * 0.85) + Vector3.UP * _r(0.3, 1.0), Vector3.DOWN * 0.4, _r(0.6, 1.0), 3, 1, hot, mid)
		_:
			for i in _n(10.0 * area * delta):
				emit(Shape.DOT, center + _disc(radius * 0.8) + Vector3.UP * 0.1, Vector3.UP * _r(0.6, 1.4), _r(0.5, 0.9), 2, 1, hot, low)


## 以角色或落點為中心的一次性脈衝（治療、磁力、降雨起手）。
func pulse(e: int, center: Vector3, radius: float) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 2.4)
	var mid := hdr(pal[0], 1.5)
	var low := hdr(pal[0].darkened(0.5), 0.8)
	decal(Shape.SHOCK, center, 0.42, 10, radius * 64.0, hot, mid)
	flash(center + Vector3.UP * 0.7, pal[0].lerp(pal[1], 0.4), 1.8, radius + 2.0, 0.4)
	var is_life := family(e) == Family.LIFE
	for i in 18:
		var a := float(i) * TAU / 18.0 + _r(-0.1, 0.1)
		var at := center + Vector3(cos(a), 0.0, sin(a)) * radius * _r(0.35, 0.85) + Vector3.UP * _r(0.05, 0.5)
		if is_life and i % 2 == 0:
			emit(Shape.LEAF, at, Vector3.UP * _r(0.8, 1.6) + _sphere() * 0.4, _r(0.8, 1.3), 5, 3, mid, low, 0.0, 0.6, false, _r(-4, 4))
		else:
			emit(Shape.STAR, at, Vector3.UP * _r(1.0, 2.2), _r(0.5, 0.95), _r(4, 6), 1, hot, mid, 0.0, 0.8)


## 構造物從地面冒出時的塵土與碎屑。
func raise(e: int, at: Vector3) -> void:
	var pal := palette(e)
	decal(Shape.SHOCK, at, 0.3, 8, 40, hdr(pal[1], 1.8), hdr(pal[0], 1.0))
	for i in 9:
		var out := _disc(1.0).normalized()
		emit(Shape.PUFF, at + out * 0.3 + Vector3.UP * 0.1, out * _r(0.8, 1.8) + Vector3.UP * 0.4, _r(0.5, 0.85), 5, 14,
			hdr(Color("#b39a78"), 0.8), hdr(Color("#6f6152"), 0.5), 0.0, 2.0)
	for i in 8:
		emit(Shape.CHUNK if family(e) == Family.EARTH else Shape.SHARD, at + Vector3.UP * 0.2, _dome() * _r(1.5, 3.5) + Vector3.UP * 2.0,
			_r(0.5, 0.8), 4, 2, hdr(pal[1], 1.6), hdr(pal[0], 1.0), 10.0, 0.0, false, _r(-8, 8))
	flash(at + Vector3.UP * 0.6, pal[0], 1.4, 3.0, 0.3)
