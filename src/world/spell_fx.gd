class_name SpellFx
extends Node3D
## 法術的像素粒子、光束線段與閃光。只管畫面，不碰傷害與碰撞。
## 三個固定容量的 MultiMesh（空中看板、地面貼花、光束方塊）加一小池無陰影點光；
## 不逐顆建立或刪除節點。粒子尺寸逐格取整到 1/32 公尺的像素，形狀在 fx_particle.gdshader。

## 16–23 是序列幀（assets/fx/flipbooks.png 的列），24 是無描邊的流動蒸氣。
enum Shape { DOT, STAR, STREAK, DROP, PUFF, RING, LEAF, FLAME, SHARD, CHUNK, BUBBLE, RUNE, SPLAT, SHOCK, BOLT, SNOW,
	FB_FIRE, FB_SMOKE, FB_SPLASH, FB_FROST, FB_SPARK, FB_SWIRL, FB_BLAST, FB_BLOOM, VAPOR }
enum Warp { HEAT, SHOCK }
enum Family { FIRE, WATER, ICE, SPARK, EARTH, ARCANE, LIFE, VAPOR }

const PX := 1.0 / 32.0
const MAX_AIR := 720
const MAX_GROUND := 48
const MAX_WARP := 32
const MAX_SEGMENTS := 192
const MAX_LIGHTS := 6
const MAX_SPARK_BURSTS := 6
const SPARK_LIFETIME := 0.66
const SPARK_FLOOR_THICKNESS := 2.0
const GROUND_Y := 0.045
## 黑煙刻意壓得很暗：亮的火焰旁邊要有夠暗的東西，對比才出得來。
const SMOKE := Color(0.03, 0.025, 0.03)
const SMOKE_END := Color(0.008, 0.007, 0.01)
const DUST := Color(0.36, 0.27, 0.18)
const DUST_END := Color(0.12, 0.09, 0.07)

var _profile: GraphicsProfile
var _air: Pool
var _ground: Pool
var _warp: Pool
var _seg_multi: MultiMesh
var _seg_buffer := PackedFloat32Array()
var _segs: Array[Dictionary] = []
var _lights: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _spark_floor: GPUParticlesCollisionBox3D
var _spark_trail_mat: StandardMaterial3D
var _spark_warmed_up := false
var _beams: Array[Dictionary] = []
var _soft: SoftFx
## 已搬到寫實柔邊層的元素（BLUEPRINT 第 2 節法術例外），其餘沿用像素粒子。清空可對照舊版。
## 水定案用像素水花，不在這裡；毒、熔岩、超導、磁力的像素版已經達標，也不在這裡。
var soft_elements: Array[int] = [Elements.Type.FIRE, Elements.Type.LIGHTNING, Elements.Type.ICE,
	Elements.Type.EARTH, Elements.Type.ARCANE, Elements.Type.LIFE,
	Elements.Type.STEAM, Elements.Type.MIST, Elements.Type.WOOD, Elements.Type.PLASMA,
	Elements.Type.CRYSTAL, Elements.Type.METAL, Elements.Type.LIGHT, Elements.Type.MAGIC_CRYSTAL]
## 只把起手、飛行與光束交給柔邊層的元素：命中和留在場上的東西（霜地、領域）沿用像素粒子。
var soft_cast_only: Array[int] = [Elements.Type.ICE]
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


func _init(profile: GraphicsProfile = null) -> void:
	name = "SpellFx"
	_profile = profile if profile != null else GraphicsProfile.current()
	_air = Pool.new(MAX_AIR, false)
	_ground = Pool.new(MAX_GROUND, true)
	_add_instance("AirParticles", _air.multi, Mats.fx_particle(false))
	_add_instance("GroundDecals", _ground.multi, Mats.fx_particle(true))
	_warp = Pool.new(MAX_WARP, false)
	_add_instance("HeatWarp", _warp.multi, Mats.fx_distort())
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
		_lights.append({"light": light, "energy": 0.0, "age": 0.0, "life": 0.0, "key": 0})
	_build_spark_pool()
	_soft = SoftFx.new(self, _profile)
	add_child(_soft)


func _ready() -> void:
	if _profile.supports_gpu_particles and DisplayServer.get_name() != "headless":
		warmup_sparks()


func _build_spark_pool() -> void:
	# 厚 2.0 m 地板粒子碰撞盒，頂面貼齊地面 y = 0.0，避免高速火花單幀穿隧。
	_spark_floor = GPUParticlesCollisionBox3D.new()
	_spark_floor.name = "SparkFloorCollider"
	_spark_floor.size = Vector3(120.0, SPARK_FLOOR_THICKNESS, 120.0)
	_spark_floor.position = Vector3(0.0, -SPARK_FLOOR_THICKNESS * 0.5, 0.0)
	_spark_floor.cull_mask = 0xffffffff
	_spark_floor.visible = _profile.supports_gpu_particles and _profile.spark_collision_enabled
	add_child(_spark_floor)

	_spark_trail_mat = StandardMaterial3D.new()
	_spark_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spark_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_spark_trail_mat.vertex_color_use_as_albedo = true
	_spark_trail_mat.use_particle_trails = true

	var offsets := PackedFloat32Array([0.0, 0.12, 0.62, 1.0])
	var transparent := PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	for i in MAX_SPARK_BURSTS:
		var p := GPUParticles3D.new()
		p.name = "SparkBurst%d" % i
		p.layers = GraphicsProfile.VFX_SPARK_LAYER
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-8.0, -2.0, -8.0), Vector3(16.0, 10.0, 16.0))
		p.lifetime = SPARK_LIFETIME
		p.one_shot = true
		p.explosiveness = 0.94
		p.randomness = 0.38
		p.fixed_fps = _profile.spark_fixed_fps
		p.emitting = false

		var proc := ParticleProcessMaterial.new()
		proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		proc.emission_sphere_radius = 0.22
		proc.direction = Vector3.UP
		proc.spread = 60.0
		proc.initial_velocity_min = 4.6
		proc.initial_velocity_max = 10.4
		proc.gravity = Vector3(0.0, -22.0, 0.0)
		proc.damping_min = 1.2
		proc.damping_max = 2.4
		if _profile.spark_collision_enabled:
			proc.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
			proc.collision_bounce = 0.54
			proc.collision_friction = 0.20
		else:
			proc.collision_mode = ParticleProcessMaterial.COLLISION_DISABLED

		var grad := Gradient.new()
		grad.colors = transparent
		grad.offsets = offsets
		var ramp_tex := GradientTexture1D.new()
		ramp_tex.gradient = grad
		ramp_tex.use_hdr = true
		proc.color_ramp = ramp_tex

		if _profile.supports_gpu_particles:
			p.amount = maxi(_profile.spark_burst_count, 1)
			p.trail_enabled = true
			p.trail_lifetime = _profile.spark_trail_lifetime
			p.process_material = proc
			var ribbon := RibbonTrailMesh.new()
			ribbon.shape = _profile.spark_ribbon_shape
			ribbon.size = _profile.spark_ribbon_size()
			ribbon.sections = 3
			ribbon.section_length = 0.055
			ribbon.section_segments = 1
			ribbon.material = _spark_trail_mat
			p.draw_pass_1 = ribbon
		else:
			p.visible = false

		add_child(p)
		_sparks.append({"node": p, "proc": proc, "grad": grad, "age": 0.0, "life": 0.0})


## 進場以隱形 ADD 零亮度爆發預熱 GPU 管線（PSO），減少手機首次放招卡頓。
func warmup_sparks() -> void:
	if _spark_warmed_up or not _profile.supports_gpu_particles or _sparks.is_empty():
		return
	_spark_warmed_up = true
	var slot: Dictionary = _sparks[0]
	var grad: Gradient = slot["grad"]
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var p: GPUParticles3D = slot["node"]
	p.position = Vector3(0.0, 0.5, 0.0)
	p.amount_ratio = 0.08
	p.restart()
	p.emitting = true


func graphics_profile() -> GraphicsProfile:
	return _profile


func active_spark_bursts() -> int:
	var active := 0
	for slot in _sparks:
		if float(slot["life"]) > 0.0:
			active += 1
	return active


func _add_instance(label: String, multi: MultiMesh, material: Material) -> void:
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func particle_count() -> int:
	return _air.count + _ground.count + _soft.mote_count()


func segment_count() -> int:
	return _segs.size() + _soft.arc_count()


func is_soft(e: int) -> bool:
	return e in soft_elements


## 命中、脈衝與領域是否也由柔邊層畫。
func lands_soft(e: int) -> bool:
	return e in soft_elements and not e in soft_cast_only


func soft_layer() -> SoftFx:
	return _soft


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


## 雙平台安全 HDR（<= 1.95）核心白化絲帶火花色階：[白熱核心, 高飽和中段, 深色尾段, 透明收尾]。
static func spark_ramp(e: int) -> PackedColorArray:
	var core: Color
	var mid: Color
	var tail: Color
	match e:
		Elements.Type.FIRE, Elements.Type.LAVA:
			core = Color(1.95, 1.55, 0.72, 1.0)
			mid = Color(1.90, 0.58, 0.08, 1.0)
			tail = Color(1.15, 0.18, 0.02, 1.0)
		Elements.Type.LIGHTNING:
			core = Color(1.68, 1.38, 1.95, 1.0)
			mid = Color(1.18, 0.36, 1.92, 1.0)
			tail = Color(0.62, 0.14, 1.25, 1.0)
		Elements.Type.ARCANE, Elements.Type.MAGIC_CRYSTAL:
			core = Color(1.95, 1.18, 1.58, 1.0)
			mid = Color(1.88, 0.24, 0.72, 1.0)
			tail = Color(0.92, 0.08, 0.55, 1.0)
		Elements.Type.ICE, Elements.Type.CRYSTAL:
			core = Color(1.32, 1.92, 1.95, 1.0)
			mid = Color(0.28, 1.48, 1.92, 1.0)
			tail = Color(0.08, 0.65, 1.28, 1.0)
		Elements.Type.PLASMA:
			core = Color(1.95, 1.48, 1.95, 1.0)
			mid = Color(1.68, 0.42, 1.92, 1.0)
			tail = Color(0.95, 0.16, 1.28, 1.0)
		Elements.Type.LIGHT:
			core = Color(1.95, 1.90, 1.45, 1.0)
			mid = Color(1.92, 1.52, 0.52, 1.0)
			tail = Color(1.25, 0.85, 0.16, 1.0)
		Elements.Type.EARTH, Elements.Type.METAL:
			core = Color(1.95, 1.72, 1.18, 1.0)
			mid = Color(1.65, 1.05, 0.38, 1.0)
			tail = Color(0.95, 0.52, 0.16, 1.0)
		Elements.Type.SUPERCONDUCT:
			core = Color(1.45, 1.78, 1.95, 1.0)
			mid = Color(0.48, 1.12, 1.92, 1.0)
			tail = Color(0.18, 0.52, 1.32, 1.0)
		Elements.Type.MAGNETISM:
			core = Color(1.95, 1.35, 1.72, 1.0)
			mid = Color(1.85, 0.32, 0.92, 1.0)
			tail = Color(1.05, 0.12, 0.52, 1.0)
		Elements.Type.WATER:
			core = Color(1.38, 1.88, 1.95, 1.0)
			mid = Color(0.26, 1.24, 1.90, 1.0)
			tail = Color(0.08, 0.54, 1.15, 1.0)
		Elements.Type.POISON:
			core = Color(1.68, 1.95, 1.05, 1.0)
			mid = Color(0.86, 1.82, 0.24, 1.0)
			tail = Color(0.36, 0.96, 0.08, 1.0)
		Elements.Type.LIFE, Elements.Type.WOOD:
			core = Color(1.52, 1.95, 1.28, 1.0)
			mid = Color(0.44, 1.78, 0.68, 1.0)
			tail = Color(0.16, 0.92, 0.32, 1.0)
		_:
			var pal := palette(e)
			var c_hi := Color.WHITE.lerp(pal[1], 0.45)
			var c_mid := pal[0]
			core = Color(c_hi.r * 1.95, c_hi.g * 1.95, c_hi.b * 1.95, 1.0)
			mid = Color(c_mid.r * 1.88, c_mid.g * 1.88, c_mid.b * 1.88, 1.0)
			tail = Color(c_mid.r * 1.05, c_mid.g * 1.05, c_mid.b * 1.05, 1.0)
	core = GraphicsProfile.clamp_hdr(core)
	mid = GraphicsProfile.clamp_hdr(mid)
	tail = GraphicsProfile.clamp_hdr(tail)
	var fade := Color(tail.r * 0.2, tail.g * 0.2, tail.b * 0.2, 0.0)
	return PackedColorArray([core, mid, tail, fade])


## 從物件池取一格發射像素寬度彈跳火花（只負責純視覺演出，零節點生滅）。
func spark_burst(e: int, at: Vector3, power := 1.0) -> void:
	if not _profile.supports_gpu_particles or _sparks.is_empty():
		return
	if power < 0.4 or family(e) == Family.VAPOR:
		return
	var best: Dictionary = _sparks[0]
	for slot in _sparks:
		if float(slot["life"]) - float(slot["age"]) < float(best["life"]) - float(best["age"]):
			best = slot
	if _spark_floor != null:
		_spark_floor.position = Vector3(at.x, -SPARK_FLOOR_THICKNESS * 0.5, at.z)
	var proc: ParticleProcessMaterial = best["proc"]
	var fam := family(e)
	if fam == Family.LIFE:
		proc.initial_velocity_min = 3.2
		proc.initial_velocity_max = 7.4
		proc.gravity = Vector3(0.0, -13.0, 0.0)
		proc.collision_bounce = 0.28
	elif fam == Family.WATER:
		proc.initial_velocity_min = 3.6
		proc.initial_velocity_max = 8.4
		proc.gravity = Vector3(0.0, -20.0, 0.0)
		proc.collision_bounce = 0.32
	else:
		proc.initial_velocity_min = 4.6
		proc.initial_velocity_max = 10.4
		proc.gravity = Vector3(0.0, -22.0, 0.0)
		proc.collision_bounce = 0.54
	var grad: Gradient = best["grad"]
	grad.colors = spark_ramp(e)
	var p: GPUParticles3D = best["node"]
	p.position = Vector3(at.x, maxf(at.y, 0.22), at.z)
	p.amount_ratio = clampf(power, 0.45, 1.0)
	p.restart()
	p.emitting = true
	best["age"] = 0.0
	best["life"] = SPARK_LIFETIME


# ---------- 低階發射 ----------

func emit(shape: int, at: Vector3, velocity: Vector3, seconds: float, px0: float, px1: float,
		from: Color, to: Color, gravity := 0.0, drag := 0.0, align := false, spin := 0.0) -> void:
	_air.add(shape, at, velocity, seconds, px0, px1, from, to, gravity, drag, align, spin,
		_rng.randf() * TAU if spin != 0.0 else 0.0, _rng.randf())


func decal(shape: int, at: Vector3, seconds: float, px0: float, px1: float, from: Color, to: Color, spin := 0.0) -> void:
	_ground.add(shape, Vector3(at.x, GROUND_Y, at.z), Vector3.ZERO, seconds, px0, px1, from, to, 0.0, 0.0,
		false, spin, _rng.randf() * TAU, _rng.randf())


## 熱浪或衝擊波：把後方畫面推開幾個像素。strength 1 約等於最多 7 格位移。
func warp(kind: int, at: Vector3, velocity: Vector3, seconds: float, px0: float, px1: float, strength := 1.0) -> void:
	_warp.add(kind, at, velocity, seconds, px0, px1, Color(strength, 0, 0), Color(strength * 0.4, 0, 0), 0.0, 0.5,
		false, 0.0, 0.0, _rng.randf())


func segment(a: Vector3, b: Vector3, width: float, from: Color, to: Color, seconds: float) -> void:
	if _segs.size() >= MAX_SEGMENTS or a.distance_squared_to(b) < 0.0004:
		return
	_segs.append({"a": a, "b": b, "width": width, "c0": from, "c1": to, "age": 0.0, "life": seconds})


func flash(at: Vector3, color: Color, energy: float, light_range: float, seconds: float) -> void:
	hold_light(0, at, color, energy, light_range, seconds)


## key 不為 0 時沿用同一盞燈：火舌與電弧逐幀更新位置，不會把燈池吃光。
func hold_light(key: int, at: Vector3, color: Color, energy: float, light_range: float, seconds: float) -> void:
	var best := _lights[0]
	for slot in _lights:
		if key != 0 and int(slot["key"]) == key and float(slot["life"]) > 0.0:
			best = slot
			break
		if float(slot["life"]) - float(slot["age"]) < float(best["life"]) - float(best["age"]):
			best = slot
	best["key"] = key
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
	_soft.tick(delta, camera)
	_air.update(delta, right, up)
	_ground.update(delta, right, up)
	_warp.update(delta, right, up)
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
	for slot in _sparks:
		if float(slot["life"]) <= 0.0:
			continue
		slot["age"] = float(slot["age"]) + delta
		if float(slot["age"]) >= float(slot["life"]):
			slot["life"] = 0.0
			slot["age"] = 0.0
			(slot["node"] as GPUParticles3D).emitting = false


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

## 杖尖的爆閃：一小團白熱的爆心、往前噴的火花，和一下很快熄掉的局部光。
func muzzle(e: int, at: Vector3, dir: Vector3) -> void:
	if is_soft(e):
		_soft.spell(e).muzzle(at, dir)
		return
	var pal := palette(e)
	var hot := hdr(pal[1], 2.6)
	var mid := hdr(pal[0], 1.5)
	if e in Elements.FUSED_ICON_ORDER:
		var pair: Array = Elements.INFO[e].ingredients
		var side := dir.cross(Vector3.UP).normalized()
		for sign_index in 2:
			var dye := hdr(palette(pair[sign_index])[0], 2.0)
			var offset := side * (0.38 if sign_index else -0.38)
			for k in 6:
				var p := offset + _sphere() * 0.1
				var time := 0.085 + k * 0.016
				emit(Shape.STREAK, at + p, (dir * 0.42 - p) / time, time, 11, 2, dye, hot, 0, 0, true)
		emit(Shape.STAR, at, dir * 1.3, 0.22, 20, 3, hot, mid)
		flash(at, pal[0], 1.5, 2.5, 0.18)
		return
	emit(_body(e), at + dir * 0.1, dir * 1.2, 0.2, 12, 24, hdr(pal[1], 1.7), mid)
	# 亮芯先出，拉長的碎光沿施法方向射出，末端收尖。
	for i in 5:
		var ray := _fan(dir, _r(0.12, 0.6))
		emit(Shape.STREAK, at + ray * 0.12, ray * _r(3.8, 8.8), _r(0.1, 0.21),
			_r(9, 18), 2, hot, mid, 1.0, 3.0, true)
	for i in 10:
		emit(Shape.STAR if i % 3 == 0 else Shape.DOT, at, _fan(dir, 0.55) * _r(2.5, 6.5), _r(0.14, 0.3),
			5 if i % 3 == 0 else 2, 1, hot, mid, 0.0, 4.5)
	flash(at, pal[0].lerp(pal[1], 0.4), 1.6, 2.6, 0.18)


## 每個元素家族的主體序列幀。
func _body(e: int) -> int:
	match family(e):
		Family.FIRE:
			return Shape.FB_BLAST
		Family.WATER:
			return Shape.FB_SPLASH
		Family.ICE:
			return Shape.FB_FROST
		Family.SPARK:
			return Shape.FB_SPARK
		Family.EARTH, Family.VAPOR:
			return Shape.FB_SMOKE
		Family.LIFE:
			return Shape.FB_BLOOM
	return Shape.FB_SWIRL


## 腳下的雙股氣流只在出手瞬間掠過。
func cast_circle(e: int, feet: Vector3) -> void:
	if is_soft(e):
		_soft.spell(e).cast_circle(feet)
		return
	var pal := palette(e)
	decal(Shape.RUNE, feet, 0.42, 30, 40, hdr(pal[1], 1.7), hdr(pal[0], 1.1), 2.4)


# ---------- 飛行物尾跡 ----------

## step 是這一格飛過的距離；發射點沿這段路徑打散，尾跡才不會一格一團。
## 四層：序列幀主體、白熱亮芯（主體自己的亮度階）、飛濺與黑煙、熱浪扭曲（色光由飛行物自己帶）。
func trail(e: int, head: Vector3, dir: Vector3, delta: float, step := 0.0) -> void:
	if is_soft(e):
		_soft.spell(e).trail(head, dir, delta, step)
		return
	var at := head - dir * _r(0.0, step)
	var pal := palette(e)
	var hot := hdr(pal[1], 2.4)
	var mid := hdr(pal[0], 1.5)
	var low := hdr(pal[0].darkened(0.5), 0.9)
	var body := hdr(pal[0].lerp(pal[1], 0.45), 1.5 + 0.2)
	var ember := hdr(pal[0].darkened(0.35), 0.8)
	match family(e):
		Family.FIRE:
			for i in _n(24.0 * delta):
				var plume := -dir * _r(1.8, 4.3) + Vector3.UP * _r(0.3, 1.8) + _sphere() * 0.65
				emit(Shape.STREAK, at - dir * 0.2, plume, _r(0.15, 0.32), _r(12, 23), 2, hot, ember, -1.8, 1.7, true)
			for i in _n(64.0 * delta):
				emit(Shape.FB_FIRE, at + _sphere() * 0.12, -dir * _r(0.4, 1.8) + Vector3.UP * _r(0.5, 1.3) + _sphere() * 0.3,
					_r(0.32, 0.55), _r(13, 18), _r(22, 30), body, ember, 0.0, 1.0)
			for i in _n(30.0 * delta):
				emit(Shape.DOT, at + _sphere() * 0.1, -dir * _r(0.5, 2.0) + _sphere() * 1.2 + Vector3.UP * 1.2,
					_r(0.35, 0.65), 2, 1, hot, mid, 3.5)
			for i in _n(16.0 * delta):
				emit(Shape.FB_SMOKE, at - dir * 0.35 + _sphere() * 0.1, Vector3.UP * _r(0.6, 1.2) + _sphere() * 0.25,
					_r(0.6, 1.0), 12, _r(24, 32), SMOKE, SMOKE_END, 0.0, 1.0)
			for i in _n(10.0 * delta):
				warp(Warp.HEAT, at, Vector3.UP * 0.8, 0.4, 26, 44, 0.8)
		Family.EARTH:
			for i in _n(34.0 * delta):
				emit(Shape.FB_SMOKE, at - dir * 0.2 + _sphere() * 0.14, _sphere() * 0.35 + Vector3.UP * 0.3,
					_r(0.45, 0.8), 10, _r(20, 28), DUST, DUST_END, 0.0, 1.5)
			for i in _n(22.0 * delta):
				emit(Shape.CHUNK, at + _sphere() * 0.16, -dir * _r(0.5, 1.5) + _sphere() * 1.0 + Vector3.UP * 1.5,
					_r(0.4, 0.7), _r(3, 5), 2, hdr(Color("#a08a70"), 1.0), hdr(Color("#3a322c"), 0.6), 9.0, 0.0, false, _r(-8, 8))
		Family.SPARK:
			for i in _n(22.0 * delta):
				emit(Shape.FB_SPARK, at + _sphere() * 0.1, Vector3.ZERO, _r(0.1, 0.18), _r(14, 20), _r(18, 26), body, mid, 0.0, 0.0, false, 0.001)
			for i in _n(20.0 * delta):
				emit(Shape.DOT, at, -dir * _r(1.0, 3.0) + _sphere() * 1.5, _r(0.15, 0.3), 2, 1, hot, mid, 4.0)
		_:
			for i in _n(26.0 * delta):
				emit(_body(e), at + _sphere() * 0.08, -dir * _r(0.4, 1.4) + _sphere() * 0.3, _r(0.25, 0.45), _r(10, 14), _r(16, 22), body, low)
			for i in _n(24.0 * delta):
				emit(Shape.DOT, at + _sphere() * 0.08, -dir * _r(0.4, 1.4) + _sphere() * 0.4, _r(0.2, 0.42), _r(3, 5), 1, hot, low)
			for i in _n(9.0 * delta):
				emit(Shape.STAR, at + _sphere() * 0.16, _sphere() * 0.4, _r(0.25, 0.45), 5, 1, hot, mid)


# ---------- 命中 ----------

## 融合命中依結果分配輪廓、動勢與殘光，留出目標受擊的空間。
func _fusion_hit(e: int, at: Vector3, power: float) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 2.4)
	var mid := hdr(pal[0], 1.4)
	var low := hdr(pal[0].darkened(0.42), 0.8)
	var count := roundi(16.0 * power)
	flash(at, pal[0].lerp(pal[1], 0.28), 2.5 * power, 3.4, 0.24)
	match e:
		Elements.Type.STEAM, Elements.Type.MIST:
			for i in count:
				var dir := _disc(1.0).normalized()
				emit(Shape.VAPOR, at + dir * 0.1, dir * _r(0.8, 2.8) + Vector3.UP * 0.8,
					_r(0.37, 0.69), 8, 32, hdr(pal[1], 0.85), hdr(pal[0], 0.4), -0.8, 1.4)
		Elements.Type.LAVA, Elements.Type.POISON:
			var lava := e == Elements.Type.LAVA
			# 螢幕扭曲只讀得到不透明地面，池上用翻滾的粒子避免穿幫。
			emit(Shape.FB_FIRE if lava else Shape.VAPOR, at, Vector3.UP * 0.9, 0.38, 9, 24, mid, low)
			for i in count:
				var v := _disc(1.0).normalized() * _r(0.75, 2.6) + Vector3.UP * _r(1.2, 4.2)
				emit(Shape.CHUNK if lava else Shape.DROP, at, v, _r(0.36, 0.66),
					_r(5, 9), 2, hot if i % 2 else mid, low, 11.0, 0.4, not lava, 5.0)
				if i % 2 == 0:
					emit(Shape.DOT if lava else Shape.BUBBLE, at, v * 0.66, 0.65, 3, 5, hot, mid, 6.0)
		Elements.Type.LIGHT:
			# 星芒只留在反射／命中點，細光軸的方向不受干擾。
			emit(Shape.STAR, at, Vector3.ZERO, 0.36, 36 * power, 3, hdr(Color.WHITE, 3.2), mid)
			for i in 6:
				var v := Vector3.RIGHT.rotated(Vector3.BACK, i * PI / 3.0 + 0.42)
				segment(at, at + v * (0.88 if i % 3 == 0 else 0.47) * power, 0.05, hot, mid, 0.16)
			for i in count:
				emit(Shape.STAR, at, _sphere() * _r(1.6, 4.2), _r(0.28, 0.67), _r(3, 7), 1, hot, mid, -0.75, 3.0)
		Elements.Type.PLASMA, Elements.Type.MAGNETISM:
			var plasma := e == Elements.Type.PLASMA
			var spark := hdr(Color("#ff9635") if plasma else Color("#70dcff"), 2.4)
			emit(Shape.FB_SPARK, at, Vector3.ZERO, 0.23, 13, 36 * power, hot, mid)
			warp(Warp.SHOCK, at, Vector3.ZERO, 0.26, 12, 48 * power, power)
			for i in count:
				var v := _sphere() * _r(2.0, 7.0) * power
				emit(Shape.STREAK, at + v * 0.025, v, _r(0.14, 0.38), _r(7, 14), 1,
					spark if i % 2 else hot, mid, 5.0, 2.8, true)
		_:
			var shape := Shape.SHARD
			if e == Elements.Type.WOOD:
				shape = Shape.LEAF
			elif e == Elements.Type.METAL:
				shape = Shape.STREAK
			for i in count:
				emit(shape, at, _dome() * _r(1.5, 4.5) + Vector3.UP * 0.8, _r(0.38, 0.72),
					_r(5, 10), 2, hot if i % 2 else mid, mid, 9.0, 0.9, shape == Shape.STREAK, 5.0)
			if e == Elements.Type.SUPERCONDUCT:
				emit(Shape.FB_FROST, at, Vector3.UP * 0.3, 0.31, 8, 44, hot, mid)
			elif e == Elements.Type.MAGIC_CRYSTAL:
				emit(Shape.FB_SWIRL, at, Vector3.ZERO, 0.33, 38, 6, mid, hot)



## 命中爆點。power 1 是一般命中；較小的值給連鎖、餘波用。
func impact(e: int, at: Vector3, power := 1.0) -> void:
	if lands_soft(e):
		_soft.spell(e).hit(at, power)
		return
	if e in Elements.FUSED_ICON_ORDER:
		_fusion_hit(e, at, power)
		return
	var pal := palette(e)
	var hot := hdr(pal[1], 2.8)
	var mid := hdr(pal[0], 1.6)
	var low := hdr(pal[0].darkened(0.55), 0.8)
	var body := hdr(pal[0].lerp(pal[1], 0.45), 1.6 + 0.2)
	var ember := hdr(pal[0].darkened(0.4), 0.8)
	var near_ground := at.y < 1.6
	var big := minf(46.0 * power, 48.0)
	for i in 8:
		var ray := _dome()
		emit(Shape.STREAK, at + ray * 0.13, ray * _r(3.2, 7.6) * power, _r(0.12, 0.32),
			_r(9, 21) * power, 1, hot, mid, 6.0, 3.4, true)
	emit(Shape.STAR, at, Vector3.ZERO, 0.12, 26.0 * power, 7, hdr(pal[1], 3.4), hot)
	if near_ground:
		decal(Shape.SHOCK, at, 0.32, 10, 64.0 * power, hot, mid)
	flash(at, pal[0].lerp(pal[1], 0.4), 3.0 * power, 3.8, 0.28)
	warp(Warp.SHOCK, at, Vector3.ZERO, 0.26, 20, 84.0 * power, power)
	spark_burst(e, at, power)
	var many := int(round(15.0 * power))
	match family(e):
		Family.FIRE:
			emit(Shape.FB_BLAST, at, Vector3.ZERO, 0.34, 26.0 * power, big, hdr(pal[0].lerp(pal[1], 0.6), 2.0), ember)
			for i in many - 5:
				emit(Shape.FB_FIRE, at + _sphere() * 0.2, _dome() * _r(1.2, 3.4), _r(0.38, 0.65), _r(14, 20), _r(24, 32), body, ember, -1.2, 2.4)
			for i in many + 4:
				emit(Shape.DOT, at, _dome() * _r(2.0, 6.0) + Vector3.UP * 1.5, _r(0.5, 1.0), _r(2, 3), 1, hot, mid, 7.0, 0.6)
			for i in 7:
				emit(Shape.FB_SMOKE, at + _sphere() * 0.3, Vector3.UP * _r(0.7, 1.6) + _sphere() * 0.6, _r(1.0, 1.6), 16, _r(32, 44),
					SMOKE, SMOKE_END, 0.0, 1.2)
			warp(Warp.HEAT, at + Vector3.UP * 0.4, Vector3.UP * 0.9, 0.9, 40, 64, 1.0)
			if near_ground:
				decal(Shape.SPLAT, at, 3.0, 26.0 * power, 28.0 * power, Color(0.006, 0.005, 0.006), Color(0.012, 0.01, 0.012))
		Family.WATER:
			emit(Shape.FB_SPLASH, at, Vector3.UP * 0.6, 0.4, 22.0 * power, big, body, mid)
			for i in 4:
				emit(Shape.FB_SPLASH, at + _sphere() * 0.3, _dome() * _r(0.8, 1.8), _r(0.3, 0.5), 10, _r(18, 26), body, mid, 3.0)
			for i in many + 3:
				emit(Shape.DROP, at, _dome() * _r(1.5, 3.6) + Vector3.UP * _r(1.5, 3.0), _r(0.4, 0.7), _r(5, 7), 3, hot, mid, 10.0, 0.0, true)
			if near_ground:
				for i in 3:
					decal(Shape.RING, at + _disc(0.35), 0.35 + i * 0.12, 4, 20.0 + i * 8.0, hot, mid)
				decal(Shape.SPLAT, at, 1.8, 22, 26, hdr(pal[0].darkened(0.6), 0.3), hdr(pal[0].darkened(0.7), 0.2))
		Family.ICE:
			emit(Shape.FB_FROST, at, Vector3.ZERO, 0.42, 20.0 * power, big, hdr(pal[1], 1.5), mid, 0.0, 0.0, false, 0.6)
			for i in 3:
				emit(Shape.FB_FROST, at + _sphere() * 0.35, _sphere() * 0.6, _r(0.3, 0.5), 8, _r(16, 24), body, mid, 0.0, 0.0, false, _r(-2, 2))
			for i in many - 2:
				emit(Shape.SHARD, at, _dome() * _r(2.5, 5.5), _r(0.3, 0.55), _r(7, 10), 4, hot, mid, 6.0, 0.5, true)
			for i in many:
				emit(Shape.SNOW, at + _sphere() * 0.3, _sphere() * 0.8 + Vector3.UP * 0.3, _r(0.5, 1.0), 5, 3, hot, mid, 0.6, 1.0)
			for i in 4:
				emit(Shape.FB_SMOKE, at + _sphere() * 0.25, _sphere() * 0.5, _r(0.5, 0.8), 12, _r(24, 32), hdr(pal[1], 0.85), hdr(pal[0], 0.4), 0.0, 1.5)
			if near_ground:
				decal(Shape.SPLAT, at, 2.2, 22, 24, hdr(pal[1], 0.75), hdr(pal[0], 0.45))
		Family.SPARK:
			for i in 3:
				emit(Shape.FB_SPARK, at + _sphere() * 0.12, Vector3.ZERO, _r(0.14, 0.24), 22.0 * power, big, hdr(pal[1], 1.9), mid, 0.0, 0.0, false, 0.001)
			for i in many - 6:
				emit(Shape.BOLT, at + _sphere() * 0.4, Vector3.ZERO, _r(0.07, 0.17), _r(11, 19), _r(11, 19), hot, mid, 0.0, 0.0, false, 0.001)
			for i in many + 2:
				emit(Shape.DOT, at, _sphere() * _r(3.0, 7.5), _r(0.2, 0.42), _r(2, 3), 1, hot, mid, 8.0, 1.0)
			if near_ground:
				decal(Shape.SPLAT, at, 1.6, 16, 18, Color(0.008, 0.006, 0.012), Color(0.014, 0.01, 0.02))
		Family.EARTH:
			for i in many:
				emit(Shape.CHUNK, at, _dome() * _r(1.5, 4.0) + Vector3.UP * _r(2.0, 3.5), _r(0.55, 0.9), _r(4, 8), 3,
					hdr(Color("#a08a70"), 1.0), hdr(Color("#3a322c"), 0.6), 11.0, 0.0, false, _r(-9, 9))
			for i in 8:
				emit(Shape.FB_SMOKE, at + _sphere() * 0.3, _dome() * _r(0.6, 1.8), _r(0.7, 1.2), 14, _r(30, 42), DUST, DUST_END, 0.0, 1.8)
			for i in 5:
				emit(Shape.DOT, at, _dome() * _r(2.0, 4.0), _r(0.3, 0.5), 2, 1, hot, mid, 6.0)
			if near_ground:
				decal(Shape.SPLAT, at, 3.0, 24.0 * power, 26.0 * power, Color(0.014, 0.011, 0.01), Color(0.022, 0.018, 0.016))
		Family.LIFE:
			emit(Shape.FB_BLOOM, at, Vector3.UP * 0.4, 0.5, 16.0 * power, big * 0.8, body, mid)
			for i in 5:
				emit(Shape.FB_BLOOM, at + _sphere() * 0.4, Vector3.UP * _r(0.6, 1.4), _r(0.4, 0.7), 6, _r(12, 18), body, mid)
			for i in many - 2:
				emit(Shape.LEAF, at + _sphere() * 0.2, _sphere() * 0.9 + Vector3.UP * _r(0.8, 1.8), _r(0.7, 1.1), 5, 3, mid, low, 1.2, 1.0, false, _r(-5, 5))
			for i in many:
				emit(Shape.STAR, at + _sphere() * 0.3, Vector3.UP * _r(0.6, 1.6) + _sphere() * 0.4, _r(0.45, 0.85), 4, 1, hot, mid)
		Family.VAPOR:
			for i in many - 4:
				emit(Shape.FB_SMOKE, at + _sphere() * 0.25, _dome() * _r(0.8, 2.2), _r(0.7, 1.2), 14, _r(30, 44), hdr(pal[1], 0.85), hdr(pal[0], 0.4), -0.6, 1.8)
			warp(Warp.HEAT, at + Vector3.UP * 0.3, Vector3.UP * 0.8, 0.8, 36, 60, 0.9)
		_:
			var ruby := hdr(pal[1], 2.2)
			emit(Shape.FB_SWIRL, at, Vector3.ZERO, 0.45, 20.0 * power, big, hdr(pal[0], 1.7), hdr(pal[1], 1.0), 0.0, 0.0, false, 5.0)
			for i in many + 2:
				emit(Shape.STAR, at, _sphere() * _r(1.5, 3.8), _r(0.35, 0.7), 5, 1, hot if i % 2 == 0 else ruby, mid, 0.0, 3.0)
			emit(Shape.RING, at, Vector3.ZERO, 0.32, 3, 30.0 * power, mid, low)
			if near_ground:
				decal(Shape.RUNE, at, 0.5, 26, 34, hot, mid, -3.0)


# ---------- 扇形噴射（水、冰、蒸汽） ----------

## reaches 是扇面各射線被牆擋住前的距離，粒子壽命依它截斷，不穿牆。
## 主體是沿噴射方向邊飛邊放大的序列幀團，噴口密集所以最亮；外圍是細碎飛濺。
func spray(e: int, origin: Vector3, dir: Vector3, reaches: PackedFloat32Array, half_angle: float, delta: float, power := 1.0) -> void:
	if is_soft(e):
		_soft.spell(e).spray(origin, dir, reaches, half_angle, delta, power)
		return
	var pal := palette(e)
	var hot := hdr(pal[1], 1.9)
	var mid := hdr(pal[0], 1.4)
	var low := hdr(pal[0].darkened(0.4), 0.8)
	var body := hdr(pal[0].lerp(pal[1], 0.45), 1.4 + 0.2)
	var deep := hdr(pal[0].darkened(0.3), 0.9)
	for i in _n(60.0 * delta):
		emit(Shape.STAR, origin + _sphere() * 0.06, _fan(dir, 0.3) * _r(1.0, 3.0), 0.1, _r(7, 11), 3, hdr(pal[1], 3.0), hot)
	match e:
		Elements.Type.FIRE:
			for i in _n(130.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(8.0, 12.0)
				emit(Shape.FB_FIRE, origin + _sphere() * 0.08, ray * speed + Vector3.UP * _r(0.1, 0.7),
					minf(_reach / speed, 0.55), 11, _r(22, 34), hot, deep, -1.4, 0.5, false, _r(-2, 2))
			for i in _n(80.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(8.0, 14.0)
				emit(Shape.DOT, origin, ray * speed + Vector3.UP * _r(0.2, 1.5),
					minf(_reach / speed, 0.45), _r(3, 6), 1, hot, mid, -1.8)
		Elements.Type.ICE:
			for i in _n(110.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(7.0, 11.0)
				emit(Shape.FB_FROST, origin + ray * 0.2, ray * speed + _sphere() * 0.4,
					minf(_reach / speed * 1.1, 0.55), 8, _r(18, 26), body, deep, 0.0, 0.6, false, _r(-3, 3))
			for i in _n(150.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(9.0, 13.0)
				emit(Shape.SHARD, origin + _sphere() * 0.08, ray * speed + Vector3.UP * _r(-0.3, 0.6),
					minf(_reach / speed, 0.55), _r(7, 11), 5, hdr(pal[1], 2.2), mid, 0.0, 0.0, true)
			for i in _n(140.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(4.0, 8.0)
				emit(Shape.SNOW, origin + _sphere() * 0.1, ray * speed + _sphere() * 0.6,
					minf(_reach / speed * 1.4, 0.7), _r(3, 5), 2, hot, mid, 0.5, 2.2)
			for i in _n(50.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				emit(Shape.FB_SMOKE, origin + ray * 0.3, ray * _r(4.0, 8.0), _r(0.45, 0.7), 10, _r(22, 30),
					hdr(pal[1], 0.85), hdr(pal[0], 0.4), 0.0, 2.6)
		Elements.Type.STEAM:
			# 每股蒸氣沿實際錐形射線前進，末端只向上捲，不穿牆。
			for i in _n(77.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(8.5, 12.0)
				var time := minf(_reach / speed, 0.62)
				emit(Shape.VAPOR, origin, ray * speed + Vector3.UP * _r(-0.7, 0.54), time,
					8, _r(29, 44), hdr(Color("#ffedd1"), 1.12), hdr(Color("#8ac7ed"), 0.66), -2.4, 0.0, true)
			for i in _n(66.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				emit(Shape.STREAK, origin, ray * 13.0 + Vector3.UP * _r(-0.5, 0.4),
					minf(_reach / 13.0, 0.31), _r(9, 16), 1, hot, mid, 0, 0, true)
			for i in _n(12.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				warp(Warp.HEAT, origin, ray * 7.0, minf(_reach / 7.0, 0.5), 18, 46, 0.7)
		_:
			for i in _n(120.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(8.0, 12.0)
				emit(Shape.FB_SPLASH, origin + ray * 0.2, ray * speed + Vector3.UP * _r(0.2, 1.2),
					minf(_reach / speed * 1.1, 0.5), 9, _r(18, 28), body, deep, 4.0, 0.4)
			for i in _n(300.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				var speed := _r(9.0, 13.0)
				emit(Shape.STREAK, origin + _sphere() * 0.08, ray * speed + Vector3.UP * _r(0.1, 1.3),
					minf(_reach / speed, 0.5), _r(7, 11), 5, hot, mid, 5.0, 0.0, true)
			for i in _n(130.0 * delta):
				var ray := _ray(dir, reaches, half_angle)
				emit(Shape.DOT, origin, ray * _r(6.0, 11.0) + _sphere() * 0.9 + Vector3.UP * 1.0, _r(0.25, 0.5), _r(2, 4), 1, hdr(pal[1], 2.2), low, 9.0)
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
## power 只影響柔邊層的粗細：兩顆同元素較粗，連鎖跳電較細。
func beam(e: int, start: Vector3, end: Vector3, power := 1.0) -> void:
	if start.distance_to(end) < 0.05:
		return
	if is_soft(e):
		_soft.spell(e).beam(start, end, power)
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
			_bolt(start, end, side, lift, 0.36, 0.065 * weaken + 0.02, 0.16 * weaken, hot, mid, low, 0.12, true)
			if index == 0:
				# 第一擊的殘電短暫留在主電弧旁，接下來的細弧仍沿中央命中。
				_bolt(start, end, side, lift, 0.58, 0.042, 0.0, mid, mid, low, 0.21, false)
			for k in 6:
				var p := start.lerp(end, _rng.randf()) + side * _r(-0.2, 0.2)
				emit(Shape.DOT, p, _sphere() * _r(1.5, 4.0), _r(0.15, 0.32), 2, 1, hot, mid, 6.0)
		Elements.Type.PLASMA:
			# 每次重擊令火焰和雷弧交換位置，外層旋轉並逐漸收束。
			var fire := hdr(Color("#ff7824"), 2.6)
			var lightning := hdr(Color("#9a50ff"), 2.8)
			var outer := lightning if index % 2 else fire
			segment(start, end, 0.145 * weaken, hot, mid, 0.18)
			var steps := clampi(ceili(total * 1.9), 3, 12)
			var prev := start
			for k in range(1, steps + 1):
				var t := float(k) / steps
				var phase := t * minf(10.0, total * 2.3) - index * 1.6
				var curl := side * cos(phase) + lift * sin(phase)
				var offset := curl * minf(0.39, total * 0.08) * weaken * sin(PI * t)
				var axis := start.lerp(end, t)
				segment(prev, axis + offset, 0.078, outer, mid, 0.098)
				if k < steps:
					emit(Shape.STREAK, axis - offset, dir * 3.1 - curl * 0.8, 0.16, 12, 1,
						fire if index % 2 else lightning, mid, 0.0, 2.0, true)
				prev = axis + offset
		Elements.Type.ARCANE, Elements.Type.MAGIC_CRYSTAL:
			# 紫到紅沿光束漸層；雙螺旋光屑向外散開。
			var ruby := hdr(pal[1], 2.6)
			var violet := hdr(pal[0], 2.6)
			var parts := clampi(int(total / 0.34), 3, 28)
			var prev := start
			var filament := start
			for k in parts:
				var t0 := float(k) / float(parts)
				var t1 := float(k + 1) / float(parts)
				var c := violet.lerp(ruby, (t0 + t1) * 0.5)
				# 偏移在起點與命中點歸零，保留直線瞄準的判讀。
				var theta := t1 * total * 2.25 + 0.5 * sin(t1 * 7.0)
				var curl := (side * cos(theta) + lift * sin(theta)) * sin(t1 * PI)
				var tip := start.lerp(end, t1) + curl * 0.18
				segment(prev, tip, 0.145, c * 0.92, c * 0.26, 0.30)
				var next_filament := tip - curl * 0.42
				segment(filament, next_filament, 0.052, c * 1.6, c, 0.26)
				filament = next_filament
				if k % 3 == 1:
					emit(Shape.STREAK, tip, dir * _r(3.0, 5.0) + curl * 1.3, 0.21, 14, 2, c, low, 0.0, 2.0, true)
				prev = tip
			var steps := clampi(int(total / 0.14), 4, 70)
			for k in steps:
				var t := float(k) / float(steps)
				for strand in 2:
					var phase := t * total * 4.2 + strand * PI
					var radial := side * cos(phase) + lift * sin(phase)
					emit(Shape.STAR if k % 4 == 0 else Shape.DOT, start.lerp(end, t) + radial * 0.17, radial * 0.7 + dir * 0.6,
						_r(0.3, 0.52), 4 if k % 4 == 0 else 3, 1, violet.lerp(ruby, t), low, 0.0, 1.5)
			emit(Shape.RING, start, dir * 0.4, 0.22, 5, 20, violet, low)
		Elements.Type.LIGHT:
			# 金色分光沿射線分開又在反射點重合，白芯比金邊多留一瞬。
			segment(start, end, 0.098, hot, mid, 0.36)
			var gold := hdr(Color("#ffa934"), 2.1)
			for strand in [-1.0, 1.0]:
				var split := (lift * 0.82 + side * 0.28) * minf(0.21, total * 0.055) * float(strand)
				var tip := start.lerp(end, 0.32) + split
				segment(start, tip, 0.048, gold, low, 0.23)
				segment(tip, end, 0.044, gold, low, 0.25)
			var glints := clampi(ceili(total * 2.5), 2, 24)
			for k in glints:
				var t := (k + _rng.randf()) / glints
				var p := start.lerp(end, t) + _sphere() * 0.18 * sin(PI * t)
				var star := k % 3 == 0
				var v := Vector3.UP * 0.55 if star else dir * minf(3.0, total * (1.0 - t) * 3.0)
				emit(Shape.STAR if star else Shape.STREAK, p, v, 0.28 + 0.23 * t, 8 if star else 12, 1,
					hot if star else gold, mid, 0.0, 3.0, not star)
		_:
			# 普通光束沿用原有亮軸與星芒。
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
			var elbow := p.lerp(tip, 0.54) + lift * _r(-0.14, 0.14) + side * _r(-0.18, 0.18)
			segment(p, elbow, core_w * 0.8, hot, mid, seconds)
			segment(elbow, tip, core_w * 0.48, hot, mid, seconds * 0.82)
			emit(Shape.DOT, tip, _sphere() * 2.0, 0.2, 2, 1, hot, mid, 5.0)
		previous = p


# ---------- 地面場與脈衝 ----------

## 領域落地時鋪一次底圖。回傳 false 表示這個元素沿用 spell_zone_pool 的像素池面。
func zone_floor(e: int, center: Vector3, radius: float, seconds: float) -> bool:
	return lands_soft(e) and _soft.spell(e).zone_floor(center, radius, seconds)


## 構造物立著的時候每幀呼叫（魔晶晶芯的呼吸光）。沒有柔邊版的元素不做事。
func hum(e: int, core: Vector3, clock: float, delta: float, strong := false) -> void:
	if is_soft(e):
		_soft.spell(e).hum(core, clock, delta, strong)


## 構造物纏住目標的連結。回傳 false 表示這個元素沒有柔邊版，由呼叫端畫原本的像素線。
## who 給目標的 instance id：擠在一起的兩隻怪各有各的藤蔓，被推開的那一隻藤蔓也跟得上。
func bind(e: int, from: Vector3, to: Vector3, who := 0) -> bool:
	if not is_soft(e):
		return false
	_soft.spell(e).bind(from, to, who)
	return true


## 角色身上的燃燒狀態，每幀補火舌。lit 只給其中一個目標，免得把閃光燈池占滿。
func burn_body(feet: Vector3, height: float, drift: Vector3, heavy: bool, clock: float, delta: float, lit: bool) -> void:
	(_soft.spell(Elements.Type.FIRE) as SoftFire).burn_body(feet, height, drift, heavy, clock, delta, lit)


## 持續場每幀補少量粒子；數量跟面積走，場消失就自然停。
func zone_ambient(e: int, center: Vector3, radius: float, delta: float) -> void:
	if lands_soft(e):
		_soft.spell(e).zone_ambient(center, radius, delta)
		return
	var pal := palette(e)
	var hot := hdr(pal[1], 2.3)
	var mid := hdr(pal[0], 1.5)
	var low := hdr(pal[0].darkened(0.5), 0.8)
	var body := hdr(pal[0].lerp(pal[1], 0.45), 1.5 + 0.2)
	var ember := hdr(pal[0].darkened(0.4), 0.8)
	var area := radius * radius / 2.25
	match e:
		Elements.Type.FIRE:
			for i in _n(34.0 * area * delta):
				emit(Shape.FB_FIRE, center + _disc(radius * 0.85) + Vector3.UP * 0.2, Vector3.UP * _r(0.9, 1.9), _r(0.45, 0.8), _r(14, 20), _r(24, 34), body, ember)
			for i in _n(12.0 * area * delta):
				emit(Shape.DOT, center + _disc(radius * 0.8) + Vector3.UP * 0.2, Vector3.UP * _r(1.5, 3.0) + _sphere() * 0.5, _r(0.5, 1.0), 2, 1, hot, mid, 1.0)
			for i in _n(7.0 * area * delta):
				emit(Shape.FB_SMOKE, center + _disc(radius * 0.7) + Vector3.UP * 0.8, Vector3.UP * _r(0.8, 1.4), _r(1.0, 1.5), 14, _r(28, 40), SMOKE, SMOKE_END, 0.0, 0.6)
			for i in _n(4.0 * area * delta):
				warp(Warp.HEAT, center + _disc(radius * 0.6) + Vector3.UP * 0.6, Vector3.UP * 0.9, 0.7, 36, 60, 0.8)
		Elements.Type.LAVA:
			for i in _n(9.0 * area * delta):
				emit(Shape.CHUNK, center + _disc(radius * 0.75) + Vector3.UP * 0.07, _disc(0.7) + Vector3.UP * _r(1.0, 2.4),
					0.52, 5, 2, hot, ember, 10.0, 0.0, false, 4.0)
			for i in _n(22.0 * area * delta):
				emit(Shape.DOT, center + _disc(radius * 0.8) + Vector3.UP * 0.1, Vector3.UP * _r(1.5, 3.2) + _sphere() * 0.6, _r(0.5, 0.9), 2, 1, hot, mid, 4.0)
			for i in _n(10.0 * area * delta):
				emit(Shape.FB_FIRE, center + _disc(radius * 0.8) + Vector3.UP * 0.15, Vector3.UP * _r(0.5, 1.0), _r(0.35, 0.6), _r(10, 14), _r(16, 22), body, ember)
			for i in _n(5.0 * area * delta):
				emit(Shape.VAPOR, center + _disc(radius * 0.65) + Vector3.UP * 0.36,
					Vector3.UP * _r(0.65, 1.2), _r(0.58, 0.94), 9, _r(16, 26), ember, SMOKE, 0.0, 0.6, false, 1.2)
		Elements.Type.POISON:
			for i in _n(9.0 * area * delta):
				emit(Shape.BUBBLE, center + _disc(radius * 0.8) + Vector3.UP * 0.08, Vector3.UP * _r(0.25, 0.8), _r(0.6, 1.0), 4, 9, hot, mid)
			for i in _n(6.0 * area * delta):
				emit(Shape.VAPOR, center + _disc(radius * 0.7) + Vector3.UP * 0.18,
					Vector3.UP * _r(0.3, 0.7) + _disc(0.26), _r(0.7, 1.12), 10, _r(22, 32),
					hdr(pal[0], 0.86), hdr(Color("#235554"), 0.63), 0.0, 0.5, false, 0.54)
		Elements.Type.MIST:
			for i in _n(7.0 * area * delta):
				var v := _disc(radius * 0.9)
				emit(Shape.SNOW, center + v + Vector3.UP * _r(0.2, 0.72),
					v.cross(Vector3.UP) * 0.42 + Vector3.UP * 0.27, _r(0.52, 1.08), 4, 1, hot, mid)
		Elements.Type.SUPERCONDUCT:
			for i in _n(4.0 * area * delta):
				var radial := _disc(1.0).normalized()
				var pos := center + radial * radius * 0.18 + Vector3.UP * 0.08
				for j in range(1, 5):
					var next := center + radial.rotated(Vector3.UP, _r(-0.27, 0.27)) * radius * (0.18 + 0.19 * j)
					next.y += _r(0.12, 0.36) if j < 4 else 0.06
					segment(pos, next, 0.04, hot, mid, 0.14)
					pos = next
				emit(Shape.FB_SPARK, pos, Vector3.UP * 0.15, 0.2, 8, 16, body, mid)
			for i in _n(8.0 * area * delta):
				emit(Shape.SNOW, center + _disc(radius * 0.85) + Vector3.UP * _r(0.3, 1.0), Vector3.DOWN * 0.4, _r(0.6, 1.0), 3, 1, hot, mid)
		_:
			for i in _n(10.0 * area * delta):
				emit(Shape.DOT, center + _disc(radius * 0.8) + Vector3.UP * 0.1, Vector3.UP * _r(0.6, 1.4), _r(0.5, 0.9), 2, 1, hot, low)


## 磁極雙色在空中沿實際判定半徑進出，與地上的流線同向。
func magnetic_pulse(center: Vector3, radius: float, repel: bool) -> void:
	var pink := hdr(Color("#ff4084"), 2.2)
	var blue := hdr(Color("#44baff"), 2.0)
	flash(center + Vector3.UP * 0.7, Color("#ff5e9c") if repel else Color("#9696ff"), 2.0, radius + 1.0, 0.38)
	for i in 24:
		var a := TAU * float(i) / 24.0 + _r(-0.06, 0.06)
		var ray := Vector3(cos(a), 0, sin(a))
		var start := center + ray * (0.22 if repel else radius) + Vector3.UP * 0.13
		var tint := pink if ray.x > 0.0 else blue
		var time := _r(0.31, 0.42)
		var v := ray * (radius - 0.22) / time * (1.0 if repel else -1.0) + Vector3.UP * time * 6.0
		emit(Shape.STREAK, start, v, time, 16, 6, tint, tint.lightened(0.26), 12.0, 0.0, true)
		emit(Shape.DOT, start, v * 0.82, time, 3, 1, tint, tint, 10.0)


## 以角色或落點為中心的一次性脈衝（治療、降雨起手）。
func pulse(e: int, center: Vector3, radius: float) -> void:
	if lands_soft(e):
		_soft.spell(e).pulse(center, radius)
		return
	var pal := palette(e)
	var hot := hdr(pal[1], 2.4)
	var mid := hdr(pal[0], 1.5)
	var low := hdr(pal[0].darkened(0.5), 0.8)
	decal(Shape.SHOCK, center, 0.42, 10, radius * 64.0, hot, mid)
	flash(center + Vector3.UP * 0.7, pal[0].lerp(pal[1], 0.4), 2.2, radius + 2.0, 0.4)
	warp(Warp.SHOCK, center + Vector3.UP * 0.5, Vector3.ZERO, 0.34, 24, minf(radius * 64.0, 150.0), 0.8)
	emit(_body(e), center + Vector3.UP * 0.8, Vector3.UP * 0.5, 0.45, 18, 40, hdr(pal[1], 1.6), mid)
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
	if is_soft(e):
		_soft.spell(e).raise(at)
		return
	var pal := palette(e)
	if e in [Elements.Type.WOOD, Elements.Type.METAL, Elements.Type.CRYSTAL, Elements.Type.MAGIC_CRYSTAL]:
		_fusion_hit(e, at + Vector3.UP * 0.24, 0.95)
		for i in 10:
			var out := _disc(1.0).normalized()
			var p := at + out * 0.4 + Vector3.UP * 0.12
			var glowing := e == Elements.Type.MAGIC_CRYSTAL
			emit(Shape.STAR if glowing else Shape.STREAK, p, Vector3.UP * _r(2.1, 4.4) - out * 0.4,
				_r(0.32, 0.56), 8 if glowing else 14, 1, hdr(pal[1], 1.9), hdr(pal[0], 1.1), 2.0, 0.45, true)
			if i % 2 == 0:
				emit(Shape.VAPOR, p, out * 0.85, 0.52, 8, 24, DUST, DUST_END)
		return
	decal(Shape.SHOCK, at, 0.3, 8, 40, hdr(pal[1], 1.8), hdr(pal[0], 1.0))
	for i in 9:
		var out := _disc(1.0).normalized()
		emit(Shape.FB_SMOKE, at + out * 0.3 + Vector3.UP * 0.15, out * _r(0.8, 1.8) + Vector3.UP * 0.4, _r(0.6, 1.0), 12, _r(24, 34),
			DUST, DUST_END, 0.0, 2.0)
	for i in 8:
		emit(Shape.CHUNK if family(e) == Family.EARTH else Shape.SHARD, at + Vector3.UP * 0.2, _dome() * _r(1.5, 3.5) + Vector3.UP * 2.0,
			_r(0.5, 0.8), 4, 2, hdr(pal[1], 1.6), hdr(pal[0], 1.0), 10.0, 0.0, false, _r(-8, 8))
	flash(at + Vector3.UP * 0.6, pal[0], 1.4, 3.0, 0.3)


const MUD_CLODS := 9

## 熄火冒白煙、石甲化泥滑下泥塊、擊碎冰晶或石甲濺出碎片。只在狀態轉換的瞬間播放。
## 反應名稱逐項比對：armor_melted 裡也有 melted 這幾個字，用子字串找會把化泥畫成滅火。
func reaction(at: Vector3, result: String) -> void:
	var parts := result.split("+", false)
	if parts.has("blocked"):
		emit(Shape.STAR, at, Vector3.ZERO, 0.24, 32, 4, Color(4, 3.6, 2), Color("#ffae46"))
	if parts.has("extinguished") or parts.has("melted"):
		for i in 5:
			emit(Shape.PUFF, at + _disc(0.35), Vector3.UP * _r(1.0, 2.0), _r(0.38, 0.63),
				8, 20, Color("#f0faff"), Color(0.5, 0.63, 0.69, 0))
	if parts.has("armor_melted"):
		# 泥塊從甲面往外鬆脫、往下掉，不往上噴。
		for i in MUD_CLODS:
			emit(Shape.CHUNK, at + _disc(0.45) + Vector3.UP * _r(-0.25, 0.35), _disc(1.0).normalized() * _r(1.1, 2.1) + Vector3.UP * _r(0.4, 1.3),
				_r(0.5, 0.75), _r(9, 13), 5, Color("#6b4322"), Color("#2e1f12"), 11, 0, false, _r(-5, 5))
	var stone := parts.has("crust_shattered") or parts.has("armor_broken")
	if stone or parts.has("shattered"):
		for i in 9:
			emit(Shape.CHUNK if stone else Shape.SHARD, at, _dome() * _r(2.4, 4.1), 0.46, 9, 3,
				Color("#ffcf84") if stone else Color(0.75, 1.84, 2.4),
				DUST if stone else Color("#3993f7"), 11, 0, false, _r(-6, 6))


## 持續狀態共用既有粒子池。木樁自帶水珠、毒泡與藤蔓；燃燒不在這裡，由 burn_body 的柔邊火焰畫。
func status(actor: Node3D, state: CombatState, clock: float) -> void:
	if state.health <= 0 or (state.statuses.is_empty() and not state.is_regenerating()):
		return
	var pos := actor.global_position
	var phase := clock * 5.0 + pos.x
	var side := Vector3(cos(phase), 0, sin(phase))
	var feet := pos + side * 0.39 + Vector3.UP * 0.16
	var chest := pos + Vector3.UP * 0.78
	# 燃燒由 burn_body 的柔邊火焰畫，這裡不再補像素火。
	if state.has_status("frozen"):
		emit(Shape.SNOW, feet + Vector3.UP * 0.5, Vector3.UP * 0.6, 0.38, 7, 2,
			Color(1.4, 2, 2), Color("#489eda"))
	elif state.has_status("mud"):
		emit(Shape.CHUNK, feet, side * 0.4 + Vector3.UP * 0.6, 0.29, 5, 3, Color("#e6a666"), DUST_END, 8)
	elif actor is ElementalEnemy and state.has_status("wet"):
		emit(Shape.DROP, chest + side * 0.42, Vector3.DOWN * 0.75, 0.36, 6, 3,
			Color(0.55, 1.65, 2.2), Color("#3499fb"), 8)
	if state.has_status("paralyzed"):
		var start := chest + side * 0.46
		var bend := start + Vector3(0.23, -0.21, 0)
		segment(start + Vector3.UP * 0.27, bend, 0.05, Color(2, 1.65, 3), Color("#b179ff"), 0.14)
		segment(bend, start + Vector3.DOWN * 0.58, 0.04, Color(2, 1.65, 3), Color("#b179ff"), 0.14)
	if state.has_status("poisoned") and not actor is TrainingTarget:
		emit(Shape.BUBBLE, feet, Vector3.UP * 1.7, 0.6, 5, 9, Color("#73bc23"), Color(0.86, 1.9, 0.28))
	if state.has_status("rooted") and not actor is TrainingTarget:
		emit(Shape.LEAF, feet, Vector3.UP * 0.72, 0.52, 10, 4, Color("#6bae45"), Color("#bae956"), 0, 0, false, 3)
	if state.has_status("bleeding"):
		emit(Shape.DROP, chest + side * 0.36, side * 0.45, 0.4, 6, 4, Color(2, 0.08, 0.1), Color("#a11b33"), 9)
	if state.has_status("sleep"):
		emit(Shape.BUBBLE, chest + Vector3(0.28, 0.29, 0), Vector3(0.39, 0.73, 0), 0.56,
			3, 10, Color("#72aafd"), Color(1.15, 1.45, 2))
	elif state.has_status("confused"):
		emit(Shape.STAR, chest + Vector3.UP * 0.6 + side * 0.55, Vector3.ZERO, 0.31, 10, 3,
			Color(2.3, 1.2, 2.6), Color("#834fda"))
	if state.is_regenerating():
		emit(Shape.LEAF, feet, Vector3.UP * 1.6, 0.51, 8, 3, Color(0.4, 1.8, 0.7), Color("#80e9a6"), 0, 0, false, 5)
