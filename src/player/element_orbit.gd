extends Node3D
## 捏在手上的動態元素粒子（小火苗／小電弧／小冰晶／水渦／浮岩／奧術球／翡翠葉等）：
## 每格佇列由「1 顆 14×14 程式化動態像素核心」＋「共用固定容量 MultiMesh 飄散元素粒子」組成。
## 零光源、零動態節點生滅，亮度壓在安全 HDR 上限內，避免在角色身邊變成光害。

const PX := 1.0 / 32.0
const CORE_PX := 14
const RADIUS := 0.92
const HEIGHT := 0.82
const SPEED := TAU / 3.8
const BOB_PX := 1.5
const FLASH_SECONDS := 0.14
const MAX_PARTICLES := 160

var wisps: Array[MeshInstance3D] = []
var _elements: Array[int] = []
var _flash: Array[float] = []
var _emit_acc: Array[float] = []
var _count := 0
var _angle := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()

# 固定容量局部粒子池（共用 fx_particle.gdshader，整包上傳 MultiMesh buffer）
var _particles_node: MultiMeshInstance3D
var _multi: MultiMesh
var _buffer := PackedFloat32Array()
var _p_count := 0
var _p_pos := PackedVector3Array()
var _p_vel := PackedVector3Array()
var _p_age := PackedFloat32Array()
var _p_life := PackedFloat32Array()
var _p_size0 := PackedFloat32Array()
var _p_size1 := PackedFloat32Array()
var _p_grav := PackedFloat32Array()
var _p_drag := PackedFloat32Array()
var _p_angle := PackedFloat32Array()
var _p_spin := PackedFloat32Array()
var _p_rnd := PackedFloat32Array()
var _p_shape := PackedInt32Array()
var _p_align := PackedByteArray()
var _p_c0 := PackedColorArray()
var _p_c1 := PackedColorArray()


func _init(queue: ElementQueue) -> void:
	name = "ElementOrbit"
	_rng.seed = 20261130
	_init_particle_pool()
	for i in ElementQueue.CAPACITY:
		var core := _make_core(i)
		wisps.append(core)
		_elements.append(-1)
		_flash.append(0.0)
		_emit_acc.append(0.0)
	queue.fused.connect(_fuse_trails)
	queue.changed.connect(_sync)
	_sync(queue.slots)


func _make_core(index: int) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(CORE_PX * PX, CORE_PX * PX)
	var mi := MeshInstance3D.new()
	mi.name = "ElementCore%d" % index
	mi.mesh = mesh
	mi.material_override = Mats.element_orbit_core()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	mi.set_instance_shader_parameter("phase", float(index) * 0.43)
	add_child(mi)
	return mi


func _init_particle_pool() -> void:
	_buffer.resize(MAX_PARTICLES * 20)
	_p_pos.resize(MAX_PARTICLES)
	_p_vel.resize(MAX_PARTICLES)
	_p_age.resize(MAX_PARTICLES)
	_p_life.resize(MAX_PARTICLES)
	_p_size0.resize(MAX_PARTICLES)
	_p_size1.resize(MAX_PARTICLES)
	_p_grav.resize(MAX_PARTICLES)
	_p_drag.resize(MAX_PARTICLES)
	_p_angle.resize(MAX_PARTICLES)
	_p_spin.resize(MAX_PARTICLES)
	_p_rnd.resize(MAX_PARTICLES)
	_p_shape.resize(MAX_PARTICLES)
	_p_align.resize(MAX_PARTICLES)
	_p_c0.resize(MAX_PARTICLES)
	_p_c1.resize(MAX_PARTICLES)

	_multi = MultiMesh.new()
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_colors = true
	_multi.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_multi.mesh = quad
	_multi.instance_count = MAX_PARTICLES
	_multi.visible_instance_count = 0
	_multi.custom_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 4.0, 6.0))

	_particles_node = MultiMeshInstance3D.new()
	_particles_node.name = "OrbitParticles"
	_particles_node.multimesh = _multi
	_particles_node.material_override = Mats.fx_particle(false)
	_particles_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_particles_node)


## 目前顯示中的元素，順序同佇列。
func visible_elements() -> Array[int]:
	var result: Array[int] = []
	for i in wisps.size():
		if wisps[i].visible:
			result.append(_elements[i])
	return result


func active_particle_count() -> int:
	return _p_count


## fused 比 changed 早一拍，這時還保有兩顆舊核心的位置與顏色。
func _fuse_trails(result: int) -> void:
	if _count < 2:
		return
	var slot := _count - 2
	var angle := _angle + TAU * float(slot) / float(_count - 1)
	var glow := _tone(Elements.color(result), 1.85)
	for i in range(slot, _count):
		var source := wisps[i].position
		var dye := _tone(Elements.color(_elements[i]), 1.75)
		for j in 8:
			var time := 0.13 + j * 0.012
			var at := source + _sphere() * 0.09
			var dest := _point(angle + SPEED * time, slot)
			# 重力令兩束光先輕微向上拋，再收進仍在公轉的新核心。
			var velocity := (dest - at) / time + Vector3.UP * (6.0 * time)
			_add_p(SpellFx.Shape.STREAK if j % 3 else SpellFx.Shape.STAR, at, velocity,
				time, 8, 2, dye, glow, 12.0, 0.0, true)


func _sync(slots: Array[int]) -> void:
	_count = slots.size()
	for i in wisps.size():
		var core := wisps[i]
		var shown := i < _count
		var element: int = slots[i] if shown else -1
		var changed := shown and (not core.visible or _elements[i] != element)
		if changed:
			_flash[i] = FLASH_SECONDS
			_emit_acc[i] = 0.0
			core.set_instance_shader_parameter("element_id", float(element))
		_elements[i] = element
		core.visible = shown
	if _count == 0:
		_clear_particles()
	else:
		_place()
		for i in _count:
			if _flash[i] >= FLASH_SECONDS - 0.001:
				_burst_for_slot(i)
		_upload_particles(Vector3.RIGHT, Vector3.UP)
	set_process(_count > 0)


func _clear_particles() -> void:
	_p_count = 0
	_multi.visible_instance_count = 0


func _process(delta: float) -> void:
	_clock += delta
	_angle = fmod(_angle + delta * SPEED, TAU)
	for i in _count:
		if _flash[i] > 0.0:
			_flash[i] = maxf(_flash[i] - delta, 0.0)
	_place()
	for i in _count:
		_emit_for_slot(i, delta)
	var right := Vector3.RIGHT
	var up := Vector3.UP
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		right = camera.global_basis.x
		up = camera.global_basis.y
	_update_particles(delta, right, up)


func _place() -> void:
	for i in _count:
		var angle := _angle + TAU * float(i) / float(_count)
		wisps[i].position = _point(angle, i)
		wisps[i].set_instance_shader_parameter("flash", 1.0 if _flash[i] > 0.0 else 0.0)


func _point(angle: float, index: int) -> Vector3:
	var bob := roundf(sin(_clock * 2.6 + float(index) * 1.7 + angle * 0.5) * BOB_PX) * PX
	return Vector3(RADIUS * cos(angle), HEIGHT + bob, RADIUS * sin(angle))


func _tangent(index: int) -> Vector3:
	var angle := _angle + TAU * float(index) / float(maxi(_count, 1))
	return Vector3(-sin(angle), 0.0, cos(angle))


func _r(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func _sphere() -> Vector3:
	var a := _rng.randf() * TAU
	var y := _r(-1.0, 1.0)
	var h := sqrt(maxf(0.0, 1.0 - y * y))
	return Vector3(cos(a) * h, y, sin(a) * h)


## 溫和線性色彩（壓在安全上限 <= 1.45，避免角色身邊過曝成光球）。
static func _tone(c: Color, gain: float) -> Color:
	var l := c.srgb_to_linear()
	return GraphicsProfile.clamp_hdr(Color(l.r * gain, l.g * gain, l.b * gain, 1.0), 1.45)


func _burst_for_slot(index: int) -> void:
	for _k in 4:
		_spawn_element_particle(_elements[index], wisps[index].position, _tangent(index))


func _emit_for_slot(index: int, delta: float) -> void:
	var rate := 22.0
	match _elements[index]:
		Elements.Type.FIRE, Elements.Type.LAVA, Elements.Type.LIGHTNING, Elements.Type.PLASMA:
			rate = 28.0
		Elements.Type.STEAM, Elements.Type.MIST:
			rate = 18.0
	_emit_acc[index] += rate * delta
	var n := int(_emit_acc[index])
	_emit_acc[index] -= float(n)
	var origin := wisps[index].position
	var tan_dir := _tangent(index)
	var e := _elements[index]
	for _k in mini(n, 5):
		_spawn_element_particle(e, origin, tan_dir)


func _spawn_element_particle(e: int, origin: Vector3, tan_dir: Vector3) -> void:
	var pal := SpellFx.palette(e)
	var hot := _tone(pal[1], 1.35)
	var mid := _tone(pal[0], 1.05)
	var low := _tone(pal[0].darkened(0.45), 0.72)
	var back := -tan_dir * _r(0.28, 0.72)
	match e:
		Elements.Type.FIRE:
			if _rng.randf() < 0.55:
				_add_p(SpellFx.Shape.FLAME, origin + _sphere() * 0.08 + Vector3.UP * 0.04,
					back * 0.6 + Vector3.UP * _r(0.55, 1.15), _r(0.22, 0.36), _r(4.0, 5.5), 1.5, hot, low, -0.4, 2.0)
			else:
				_add_p(SpellFx.Shape.DOT, origin + _sphere() * 0.11,
					back + Vector3.UP * _r(0.7, 1.45) + _sphere() * 0.25, _r(0.32, 0.52), 2.0, 1.0, hot, mid, 1.2, 1.4)
		Elements.Type.LIGHTNING:
			if _rng.randf() < 0.52:
				_add_p(SpellFx.Shape.BOLT, origin + _sphere() * 0.15, Vector3.ZERO,
					_r(0.07, 0.13), _r(6.0, 8.5), _r(5.0, 7.0), hot, mid, 0.0, 0.0, false, 0.001)
			else:
				_add_p(SpellFx.Shape.DOT, origin + _sphere() * 0.12,
					back * 0.9 + _sphere() * _r(0.6, 1.4), _r(0.16, 0.28), 2.0, 1.0, hot, mid, 2.2, 1.6)
		Elements.Type.ICE:
			if _rng.randf() < 0.5:
				_add_p(SpellFx.Shape.SNOW, origin + _sphere() * 0.14,
					back * 0.7 + Vector3.DOWN * _r(0.25, 0.65), _r(0.35, 0.58), _r(3.5, 4.5), 1.5, hot, mid, 0.2, 1.6, false, _r(-4.0, 4.0))
			else:
				_add_p(SpellFx.Shape.SHARD, origin + _sphere() * 0.12,
					back + _sphere() * 0.3, _r(0.22, 0.36), 4.0, 2.0, hot, mid, 1.4, 1.2, true)
		Elements.Type.WATER:
			if _rng.randf() < 0.6:
				_add_p(SpellFx.Shape.DROP, origin + _sphere() * 0.12,
					back + Vector3.UP * _r(0.15, 0.55) + _sphere() * 0.25, _r(0.26, 0.42), 3.5, 1.5, hot, mid, 3.6, 0.8, true)
			else:
				_add_p(SpellFx.Shape.STREAK, origin + _sphere() * 0.10,
					back * 1.15, _r(0.18, 0.28), 4.5, 2.0, hot, mid, 0.6, 1.8, true)
		Elements.Type.EARTH:
			if _rng.randf() < 0.65:
				_add_p(SpellFx.Shape.CHUNK, origin + _sphere() * 0.14,
					back * 0.8 + Vector3.UP * _r(0.15, 0.5), _r(0.30, 0.48), _r(2.5, 3.5), 1.5,
					_tone(Color("#c49a64"), 0.95), _tone(Color("#6b533b"), 0.75), 3.4, 0.6, false, _r(-8.0, 8.0))
			else:
				_add_p(SpellFx.Shape.DOT, origin + _sphere() * 0.12,
					back * 0.5 + Vector3.UP * _r(0.2, 0.6), _r(0.24, 0.40), 2.0, 1.0, hot, mid, 0.0, 2.2)
		Elements.Type.ARCANE:
			var ruby := _tone(pal[1], 1.35)
			var violet := _tone(pal[0], 1.25)
			var start_c := violet if _rng.randf() < 0.5 else ruby
			var end_c := ruby if start_c == violet else violet
			if _rng.randf() < 0.45:
				_add_p(SpellFx.Shape.STAR, origin + _sphere() * 0.14,
					back * 0.7 + _sphere() * 0.35, _r(0.28, 0.45), 4.5, 1.5, start_c, end_c, 0.0, 1.8)
			else:
				_add_p(SpellFx.Shape.DOT, origin + _sphere() * 0.12,
					back * 0.9 + Vector3.UP * _r(-0.2, 0.45), _r(0.26, 0.44), 2.5, 1.0, start_c, end_c, 0.0, 1.4)
		Elements.Type.LIFE:
			if _rng.randf() < 0.55:
				_add_p(SpellFx.Shape.LEAF, origin + _sphere() * 0.14,
					back * 0.65 + Vector3.UP * _r(0.25, 0.7), _r(0.38, 0.62), 4.0, 2.0, mid, low, 0.4, 1.5, false, _r(-5.0, 5.0))
			else:
				_add_p(SpellFx.Shape.STAR, origin + _sphere() * 0.12,
					Vector3.UP * _r(0.35, 0.85) + back * 0.4, _r(0.32, 0.52), 3.5, 1.0, hot, mid, 0.0, 1.8)
		Elements.Type.STEAM, Elements.Type.MIST:
			_add_p(SpellFx.Shape.PUFF, origin + _sphere() * 0.12,
				back * 0.7 + Vector3.UP * _r(0.25, 0.65), _r(0.36, 0.56), 4.0, 7.5,
				_tone(pal[1], 0.88), _tone(pal[0], 0.52), -0.3, 2.2)
		Elements.Type.WOOD:
			_add_p(SpellFx.Shape.LEAF, origin + _sphere() * 0.13,
				back * 0.6 + Vector3.UP * _r(0.15, 0.5), _r(0.34, 0.54), 4.0, 2.0, mid, low, 0.8, 1.4, false, _r(-5.0, 5.0))
		Elements.Type.POISON:
			_add_p(SpellFx.Shape.BUBBLE, origin + _sphere() * 0.13,
				back * 0.5 + Vector3.UP * _r(0.35, 0.85), _r(0.32, 0.52), 3.0, 5.5, hot, mid, -0.2, 1.4)
		Elements.Type.LAVA:
			if _rng.randf() < 0.65:
				_add_p(SpellFx.Shape.DOT, origin + _sphere() * 0.11,
					back * 0.6 + Vector3.UP * _r(0.3, 0.9) + _sphere() * 0.3, _r(0.30, 0.48), 2.5, 1.0, hot, low, 4.2, 0.8)
			else:
				_add_p(SpellFx.Shape.PUFF, origin + Vector3.UP * 0.08,
					Vector3.UP * _r(0.4, 0.8), _r(0.35, 0.52), 3.5, 6.5, SpellFx.SMOKE, SpellFx.SMOKE_END, 0.0, 1.6)
		Elements.Type.PLASMA:
			if _rng.randf() < 0.5:
				_add_p(SpellFx.Shape.BOLT, origin + _sphere() * 0.14, Vector3.ZERO,
					_r(0.07, 0.13), 7.0, 5.5, hot, mid, 0.0, 0.0, false, 0.001)
			else:
				_add_p(SpellFx.Shape.RING, origin, back * 0.4, _r(0.18, 0.28), 3.0, 8.0, hot, mid)
		Elements.Type.CRYSTAL:
			_add_p(SpellFx.Shape.SHARD if _rng.randf() < 0.55 else SpellFx.Shape.STAR,
				origin + _sphere() * 0.13, back * 0.8 + _sphere() * 0.25, _r(0.24, 0.40), 4.0, 1.5, hot, mid, 0.8, 1.6, true)
		Elements.Type.SUPERCONDUCT:
			_add_p(SpellFx.Shape.BOLT if _rng.randf() < 0.55 else SpellFx.Shape.SNOW,
				origin + _sphere() * 0.15, back * 0.5, _r(0.09, 0.24), 6.0, 2.0, hot, mid, 0.0, 1.2, false, 0.001)
		Elements.Type.METAL:
			_add_p(SpellFx.Shape.STAR if _rng.randf() < 0.5 else SpellFx.Shape.CHUNK,
				origin + _sphere() * 0.13, back * 0.7 + Vector3.UP * _r(0.1, 0.35), _r(0.24, 0.40), 3.0, 1.5, hot, mid, 2.2, 1.2)
		Elements.Type.LIGHT:
			_add_p(SpellFx.Shape.STAR, origin + _sphere() * 0.14,
				back * 0.6 + Vector3.UP * _r(0.15, 0.5), _r(0.26, 0.42), 5.0, 1.5, hot, mid, 0.0, 2.0)
		Elements.Type.MAGNETISM:
			var offset := _sphere() * 0.24
			_add_p(SpellFx.Shape.DOT if _rng.randf() < 0.65 else SpellFx.Shape.BOLT,
				origin + offset, -offset * 2.2 + back * 0.5, _r(0.18, 0.30), 3.0, 1.5, hot, mid, 0.0, 1.2)
		_:
			# MAGIC_CRYSTAL 及預設
			_add_p(SpellFx.Shape.STAR if _rng.randf() < 0.55 else SpellFx.Shape.SHARD,
				origin + _sphere() * 0.14, back * 0.7 + _sphere() * 0.3, _r(0.26, 0.44), 4.5, 1.5, hot, mid, 0.0, 1.6)


func _add_p(kind: int, at: Vector3, velocity: Vector3, seconds: float, px0: float, px1: float,
		from: Color, to: Color, gravity := 0.0, drag := 0.0, aligned := false, spin := 0.0) -> void:
	if _p_count >= MAX_PARTICLES or seconds <= 0.0:
		return
	var i := _p_count
	_p_count += 1
	_p_shape[i] = kind
	_p_pos[i] = at
	_p_vel[i] = velocity
	_p_age[i] = 0.0
	_p_life[i] = seconds
	_p_size0[i] = px0
	_p_size1[i] = px1
	_p_c0[i] = from
	_p_c1[i] = to
	_p_grav[i] = gravity
	_p_drag[i] = drag
	_p_align[i] = 1 if aligned else 0
	_p_spin[i] = spin
	_p_angle[i] = _rng.randf() * TAU if spin != 0.0 else 0.0
	_p_rnd[i] = _rng.randf()


func _move_p(from: int, to: int) -> void:
	_p_shape[to] = _p_shape[from]
	_p_pos[to] = _p_pos[from]
	_p_vel[to] = _p_vel[from]
	_p_age[to] = _p_age[from]
	_p_life[to] = _p_life[from]
	_p_size0[to] = _p_size0[from]
	_p_size1[to] = _p_size1[from]
	_p_c0[to] = _p_c0[from]
	_p_c1[to] = _p_c1[from]
	_p_grav[to] = _p_grav[from]
	_p_drag[to] = _p_drag[from]
	_p_align[to] = _p_align[from]
	_p_spin[to] = _p_spin[from]
	_p_angle[to] = _p_angle[from]
	_p_rnd[to] = _p_rnd[from]


func _update_particles(delta: float, cam_right: Vector3, cam_up: Vector3) -> void:
	var i := 0
	while i < _p_count:
		var t_age := _p_age[i] + delta
		if t_age >= _p_life[i]:
			_p_count -= 1
			if i < _p_count:
				_move_p(_p_count, i)
			continue
		_p_age[i] = t_age
		var v := _p_vel[i]
		v.y -= _p_grav[i] * delta
		v *= maxf(0.0, 1.0 - _p_drag[i] * delta)
		_p_vel[i] = v
		_p_pos[i] = _p_pos[i] + v * delta
		if _p_align[i] == 1:
			_p_angle[i] = atan2(v.dot(cam_up), v.dot(cam_right))
		else:
			_p_angle[i] += _p_spin[i] * delta
		i += 1
	_upload_particles(cam_right, cam_up)


func _upload_particles(cam_right: Vector3, cam_up: Vector3) -> void:
	for i in _p_count:
		var t := _p_age[i] / maxf(_p_life[i], 0.0001)
		var s := maxf(roundf(lerpf(_p_size0[i], _p_size1[i], t)), 1.0) * PX
		var a := _p_angle[i]
		if _p_align[i] == 1:
			var v := _p_vel[i]
			a = atan2(v.dot(cam_up), v.dot(cam_right))
		var p := _p_pos[i]
		var c := _p_c0[i].lerp(_p_c1[i], t)
		var o := i * 20
		_buffer[o] = s
		_buffer[o + 3] = p.x
		_buffer[o + 5] = s
		_buffer[o + 7] = p.y
		_buffer[o + 10] = s
		_buffer[o + 11] = p.z
		_buffer[o + 12] = c.r
		_buffer[o + 13] = c.g
		_buffer[o + 14] = c.b
		_buffer[o + 15] = 1.0 - smoothstep(0.55, 1.0, t)
		_buffer[o + 16] = float(_p_shape[i])
		_buffer[o + 17] = t
		_buffer[o + 18] = _p_rnd[i]
		_buffer[o + 19] = a
	_multi.buffer = _buffer
	_multi.visible_instance_count = _p_count
