class_name SoftFx
extends Node3D
## 法術的寫實柔邊層（BLUEPRINT 第 2 節法術例外），由 SpellFx 持有並逐幀推動。只管畫面，不碰傷害與碰撞。
## 固定容量的繪製批次：粒子（預乘 alpha，遠到近排序）、光帶、水柱、冰晶與碎石、螢幕折射。不逐顆建立或刪除節點。
## 每種元素放什麼、怎麼飛寫在 soft_spells/ 的配方裡，這個檔案只管把它們畫出來。

## 0–3 是氣體序列幀（tools/gen_soft_fx.gd 的列），JET 起是液體的序列幀（tools/gen_soft_water.gd，目前只有泥漿在用），
## GLOW 起在 fx_soft.gdshaderinc 裡算，SCORCH 起貼在地面。
enum Kind { FLAME, SMOKE, BLAST, TONGUE, JET, CROWN, BURST, SPOUT, GLOW, EMBER, FLARE, DROP, LEAF, RUNE,
	SCORCH, GROUND_GLOW, WET, FROST, CRACK, GROVE, HAZE }
enum Ribbon { ARC, HALO, STREAM, LIQUID, WISP, RAY }
## 立體碎塊：冰晶與碎石各一批。
enum Solid { ICE, ROCK }

const MAX_MOTES := 360
## 其中這些名額只給飛行彈頭與命中白閃（Look.vital）。大混戰把粒子用完時，
## 敵人射來的火球仍要看得見，玩家才閃得掉。
const HEAD_ROOM := 40
const MAX_REFRACT := 12
const MAX_ARCS := 56
const MAX_ARC_VERTICES := 3200
const MAX_SOLIDS := 96
const GROUND_Y := 0.045
## 落點在圖中心下方多遠（佔圖高）。站在地上的圖以這一點對齊位置。
const FOOT := {Kind.CROWN: 0.24, Kind.SPOUT: 0.36}
const DUST := Color(0.30, 0.23, 0.17)
const STRIDE := 20
## 剛生出來的粒子與電弧，第一幀最多只走這麼久。飛行彈頭的亮核只活 0.03–0.05 秒，
## 畫面掉到 30 格時一幀就有 0.033 秒，照實扣會還沒畫出來就過期。
const FIRST_STEP := 1.0 / 60.0

var fx: SpellFx
var profile: GraphicsProfile
var rng := RandomNumberGenerator.new()
var time := 0.0
## 鏡頭的水平朝向，身上的火要知道哪一側是背面。
var right := Vector3.RIGHT
var behind := Vector3.FORWARD
## 手機減半：少而大的粒子已經是主要省法，這裡再壓發射量。
var rate := 1.0

var _motes: Array[Mote] = []
var live := 0
var _order := PackedInt64Array()
var _multi: MultiMesh
var _buffer := PackedFloat32Array()

var _ripples: Array[Ripple] = []
var _ripple_multi: MultiMesh
var _ripple_buffer := PackedFloat32Array()

var _arcs: Array[Arc] = []
var _arc_mesh := ArrayMesh.new()
var _liquid_mesh := ArrayMesh.new()

## 每種碎塊一個陣列，索引同 Solid。
var _solids := [[], []]
var _solid_multi: Array[MultiMesh] = []
var _solid_buffer := PackedFloat32Array()
var _spells := {}
## 池子滿時交給呼叫端的替身，改了也不會畫出來。
var _spare_mote := Mote.new()
var _spare_shard := Shard.new()


## 一種粒子的材質與運動設定，同種粒子共用一份。
class Look:
	var kind := Kind.GLOW
	var hue := Color.WHITE
	var soot := Color.BLACK
	var heat := Vector2.ONE        # 出生、消失時的熱度，決定顏色落在白、黃、橘、暗紅的哪一段
	var opacity := 1.0
	var fade_in := 0.0             # 佔壽命比例
	var fade_out := 0.5            # 從壽命的哪裡開始淡出
	var cover := 0.0               # 1 = 完全遮住後方；光點與光暈固定 0，由著色器依亮度擋掉一點
	var erode := 0.0               # 結尾從稀薄處吃掉多少
	var drag := 0.0
	var gravity := 0.0
	var wander := 0.0              # 亂流強度
	var stretch := 0.0             # 每公尺／秒拉長的倍率
	var aligned := false           # 沿速度方向擺放
	var sway := 0.7                # 沿速度方向擺放時，左右歪斜的總幅度（弧度）
	var upright := false           # 圖有上下之分，只微傾；其餘隨機轉向，看不出是同一張圖
	var squat := 1.0               # 高度是寬度的幾倍；貼地的霧壓扁成一層
	var spin := 0.0
	var contact := 0.3             # 接觸面淡出的公尺數
	var frames := Vector2(0, 15)
	var bounce := false
	var tumble := 0.0              # 葉片翻面，弧度／秒
	var vital := false             # 粒子用完時仍可動用 HEAD_ROOM

	func _init(values: Dictionary) -> void:
		for key: String in values:
			set(key, values[key])


class Mote:
	var look: Look
	var at := Vector3.ZERO
	var velocity := Vector3.ZERO
	var pull := Vector3.ZERO       # 這一顆自己的加速度，用來走指定的弧線
	var age := 0.0
	var fresh := true
	var life := 1.0
	var size0 := 1.0
	var size1 := 1.0
	var angle := 0.0
	var spin := 0.0
	var seed := 0.0
	var power := 1.0


class Ripple:
	var shock := false             # 衝擊環，否則是熱浪
	var at := Vector3.ZERO
	var velocity := Vector3.ZERO
	var age := 0.0
	var life := 0.0
	var size0 := 1.0
	var size1 := 1.0
	var seed := 0.0
	var power := 1.0


class Arc:
	var points := PackedVector3Array()
	var width := 0.1
	var style := Ribbon.ARC
	var hue := Color.WHITE
	var energy := 1.0
	var age := 0.0                 # 負值是延後出現
	var fresh := true
	var life := 0.1
	var grow := 0.0                # 前幾秒由起點延伸到終點
	var retract := false           # 結束時由起點往終點收
	var taper := Vector2(1, 1)     # 起點、終點的寬度比例
	var drift := Vector3.ZERO      # 起點跟著飛行物移動
	var anchored := false          # 終點釘在原地（漏電到地面），否則整條一起移動
	var fade_to := Color(0, 0, 0, 0)   # 有給就沿線漸變到這個色相
	var coil := Vector3.ZERO       # 繞著直線盤旋：半徑、圈數、每秒前進幾圈
	var phase := 0.0
	var seed := 0.0
	var verts := PackedVector3Array()   # 攤好的帶子，第一次畫出時才算；盤旋的每幀重算
	var sides := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()

	## 續命：年齡撥回去，並照現在的鏡頭重新攤平。一直掛在場上的帶子（纏人的藤蔓）用它續著，不必另外再長一條。
	func renew(held: float) -> void:
		age = minf(age, held)
		verts.clear()
		sides.clear()
		uvs.clear()
		uv2s.clear()


## 冰晶與碎石：有真正的網格，會落地、彈一下、滑行停住，最後縮小消失。
class Shard:
	var at := Vector3.ZERO
	var velocity := Vector3.ZERO
	var turn := Basis.IDENTITY
	var axis := Vector3.UP
	var spin := 0.0
	var size := Vector3.ONE
	var age := 0.0                 # 負值是延後出現
	var fresh := true
	var life := 1.0
	var grow := 0.0                # 從根部長到全長花的秒數；有給就釘在原地不受重力
	var gravity := 15.0
	var bounces := 1
	var slide := 5.0               # 落地後滑行的阻力
	var seed := 0.0
	var heat := 0.0                # 殘留在表面的法術光，隨壽命退去


## 各元素共用的塵土；其餘外觀由 soft_spells/ 的配方在第一次建立時併進來。
static var _looks := {
	"dust_low": Look.new({"kind": Kind.SMOKE, "soot": DUST, "heat": Vector2.ZERO, "opacity": 0.34, "cover": 1.0,
		"fade_in": 0.08, "fade_out": 0.2, "erode": 0.5, "drag": 3.6, "gravity": -0.3, "spin": 0.4, "frames": Vector2(4, 15), "contact": 0.25}),
	"dust": Look.new({"kind": Kind.SMOKE, "soot": DUST, "heat": Vector2.ZERO, "opacity": 0.55, "cover": 1.0,
		"fade_in": 0.1, "fade_out": 0.25, "erode": 0.4, "drag": 2.4, "gravity": -0.4, "wander": 1.0, "spin": 0.5,
		"frames": Vector2(3, 15), "contact": 0.4}),
}


func _init(owner_fx: SpellFx, graphics: GraphicsProfile) -> void:
	name = "SoftFx"
	fx = owner_fx
	profile = graphics
	rng.randomize()
	rate = 0.5 if profile.is_mobile else 1.0
	for i in MAX_MOTES:
		_motes.append(Mote.new())
	for i in MAX_REFRACT:
		_ripples.append(Ripple.new())
	_order.resize(MAX_MOTES)
	_buffer.resize(MAX_MOTES * STRIDE)
	_ripple_buffer.resize(MAX_REFRACT * STRIDE)
	_solid_buffer.resize(MAX_SOLIDS * STRIDE)
	_spells = {
		Elements.Type.FIRE: SoftFire.new(self), Elements.Type.LIGHTNING: SoftVolt.new(self),
		Elements.Type.ICE: SoftIce.new(self), Elements.Type.EARTH: SoftEarth.new(self),
		Elements.Type.ARCANE: SoftArcane.new(self), Elements.Type.LIFE: SoftLife.new(self),
		Elements.Type.STEAM: SoftSteam.new(self), Elements.Type.MIST: SoftMist.new(self),
		Elements.Type.WOOD: SoftWood.new(self), Elements.Type.PLASMA: SoftPlasma.new(self),
		Elements.Type.CRYSTAL: SoftCrystal.new(self), Elements.Type.METAL: SoftMetal.new(self),
		Elements.Type.LIGHT: SoftLight.new(self), Elements.Type.MAGIC_CRYSTAL: SoftMagicCrystal.new(self),
	}
	for recipe: SoftSpell in _spells.values():
		_looks.merge(recipe.looks())
	_looks.merge(SoftFusion.pulls())
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_multi = _batch("SoftParticles", MAX_MOTES, quad, Mats.fx_soft(not profile.is_mobile))
	_ripple_multi = _batch("SoftRefraction", MAX_REFRACT, quad, Mats.fx_refract())
	_solid_multi = [
		_batch("SoftCrystals", MAX_SOLIDS, SoftMesh.crystal(), Mats.fx_ice(not profile.is_mobile)),
		_batch("SoftRubble", MAX_SOLIDS, SoftMesh.rubble(), Mats.fx_rock()),
	]
	_strip("SoftRibbons", _arc_mesh, Mats.fx_ribbon())
	_strip("SoftLiquid", _liquid_mesh, Mats.fx_liquid(not profile.is_mobile))


func _strip(label: String, mesh: ArrayMesh, material: Material) -> void:
	mesh.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _batch(label: String, capacity: int, mesh: Mesh, material: Material) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = capacity
	multi.visible_instance_count = 0
	multi.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multi


func mote_count() -> int:
	return live


func arc_count() -> int:
	return _arcs.size()


func solid_count() -> int:
	return _solids[Solid.ICE].size() + _solids[Solid.ROCK].size()


func is_idle() -> bool:
	return live == 0 and _arcs.is_empty() and _ripple_multi.visible_instance_count == 0 and solid_count() == 0 \
		and _spells.values().all(func(recipe: SoftSpell) -> bool: return recipe.idle())


## 某個元素的配方；還沒搬到柔邊層的元素回傳 null。
func spell(e: int) -> SoftSpell:
	return _spells.get(e)


# ---------- 發射 ----------

func puff(look_name: String, at: Vector3, velocity: Vector3, seconds: float, size0: float, size1: float,
		power := 1.0, delay := 0.0) -> Mote:
	var look: Look = _looks[look_name]
	if live >= (MAX_MOTES if look.vital else MAX_MOTES - HEAD_ROOM) or seconds <= 0.0:
		return _spare_mote
	var m := _motes[live]
	live += 1
	m.look = look
	m.at = at
	if look.kind >= Kind.SCORCH:
		m.at.y = GROUND_Y + rng.randf_range(0.0, 0.012)
	m.velocity = velocity
	m.pull = Vector3.ZERO
	m.age = -delay
	m.fresh = true
	m.life = seconds
	m.size0 = size0
	m.size1 = size1
	m.power = power
	m.seed = rng.randf()
	m.angle = rng.randf_range(-0.16, 0.16) if look.upright else rng.randf() * TAU
	m.spin = look.spin * rng.randf_range(-1.0, 1.0)
	return m


## 沿著 from → by → to 的弧線（二次貝茲）走，seconds 後剛好抵達。粒子的外觀不能有阻力與重力，否則會走偏。
func waft(look_name: String, from: Vector3, by: Vector3, to: Vector3, seconds: float, size0: float, size1: float,
		power := 1.0, delay := 0.0) -> Mote:
	var m := puff(look_name, from, (by - from) * 2.0 / seconds, seconds, size0, size1, power, delay)
	m.pull = (from - by * 2.0 + to) * 2.0 / (seconds * seconds)
	return m


## 冰晶或碎石。along 是長軸方向；size 是寬、長、厚的公尺數。
func shard(solid: Solid, at: Vector3, velocity: Vector3, along: Vector3, size: Vector3, seconds: float, delay := 0.0) -> Shard:
	var pile: Array = _solids[solid]
	if pile.size() >= (MAX_SOLIDS / 2 if profile.is_mobile else MAX_SOLIDS):
		return _spare_shard
	var c := Shard.new()
	c.at = at
	c.velocity = velocity
	var y := along.normalized()
	var x := y.cross(Vector3(0.31, 0.17, 0.94)).normalized().rotated(y, rng.randf() * TAU)
	c.turn = Basis(x, y, x.cross(y))
	c.axis = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	c.size = size
	c.life = seconds
	c.age = -delay
	c.seed = rng.randf()
	pile.append(c)
	return c


func ripple(shock: bool, at: Vector3, velocity: Vector3, seconds: float, size0: float, size1: float, strength := 1.0) -> void:
	if profile.is_mobile:
		return
	for r in _ripples:
		if r.age >= r.life:
			r.shock = shock
			r.at = at
			r.velocity = velocity
			r.age = 0.0
			r.life = seconds
			r.size0 = size0
			r.size1 = size1
			r.power = strength
			r.seed = rng.randf()
			return


func arc(points: PackedVector3Array, width: float, hue: Color, energy: float, seconds: float, style := Ribbon.ARC,
		taper := Vector2.ONE, grow := 0.0, retract := false) -> Arc:
	var a := Arc.new()
	if _arcs.size() >= MAX_ARCS or points.size() < 2:
		return a
	a.points = points
	a.width = width
	a.hue = hue
	a.energy = energy
	a.life = seconds
	a.style = style
	a.taper = taper
	a.grow = grow
	a.retract = retract
	a.seed = rng.randf()
	_arcs.append(a)
	return a


# ---------- 每幀 ----------

func tick(delta: float, camera: Camera3D) -> void:
	time += delta
	var view := camera.global_basis if camera != null else Basis.IDENTITY
	var eye := camera.global_position if camera != null else Vector3(0, 12, 20)
	right = view.x
	behind = Vector3.UP.cross(view.x)
	for recipe: SoftSpell in _spells.values():
		recipe.tick(delta)
	_tick_motes(delta, view)
	_tick_ripples(delta)
	_tick_arcs(delta, eye)
	_tick_solids(delta)


func _tick_motes(delta: float, view: Basis) -> void:
	if live == 0:
		if _multi.visible_instance_count != 0:
			_multi.visible_instance_count = 0
		return
	var across := view.x
	var up := view.y
	var back := view.z
	var shown := 0
	var low := Vector3.INF
	var high := -Vector3.INF
	var i := 0
	while i < live:
		var m := _motes[i]
		var step := minf(delta, FIRST_STEP) if m.fresh else delta
		m.fresh = false
		m.age += step
		if m.age >= m.life:
			live -= 1
			_motes[i] = _motes[live]
			_motes[live] = m
			continue
		if m.age >= 0.0:
			var look := m.look
			var v := m.velocity + m.pull * step
			v.y -= look.gravity * step
			if look.wander > 0.0:
				var phase := m.seed * 40.0 + time * 6.0
				v += Vector3(sin(m.at.y * 3.7 + phase), cos(m.at.x * 3.1 - phase) * 0.6, sin(m.at.x * 2.9 + phase * 1.3)) * look.wander * step
			v *= exp(-look.drag * step)
			m.velocity = v
			m.at += v * step
			if look.bounce and m.at.y < 0.04 and v.y < 0.0:
				m.at.y = 0.04
				m.velocity = Vector3(v.x * 0.5, -v.y * 0.36, v.z * 0.5)
			m.angle += m.spin * step
			low = low.min(m.at)
			high = high.max(m.at)
			# 貼地的先畫，煙火由遠到近，純發光的稍微往前排，才不會被自己的煙蓋住。
			var near := m.at.dot(back)
			if look.kind >= Kind.SCORCH:
				near -= 4000.0
			elif look.cover <= 0.0 and look.kind >= Kind.GLOW:
				near += 0.45
			_order[shown] = (int((near + 6000.0) * 512.0) << 12) | i
			shown += 1
		i += 1
	var sorted := _order.slice(0, shown)
	sorted.sort()
	for slot in shown:
		var m := _motes[sorted[slot] & 0xfff]
		var look := m.look
		var t := clampf(m.age / m.life, 0.0, 1.0)
		var size := lerpf(m.size0, m.size1, 1.0 - (1.0 - t) * (1.0 - t))
		var angle := m.angle
		var wide := size
		var tall := size * look.squat
		if look.aligned:
			var flat := Vector2(m.velocity.dot(across), m.velocity.dot(up))
			var speed := flat.length()
			if look.kind == Kind.EMBER or look.kind == Kind.DROP or look.kind == Kind.LEAF:
				angle = flat.angle()
				wide = size * (1.0 + speed * look.stretch)
			else:
				# 火舌與水舌的圖以上方為前端。
				angle = flat.angle() - PI * 0.5 + (m.seed - 0.5) * look.sway
				tall = size * (1.0 + speed * look.stretch)
				if look.kind == Kind.JET:
					# 朝鏡頭射來的水舌看起來要短。
					tall *= lerpf(0.5, 1.0, clampf(speed / maxf(m.velocity.length(), 0.01), 0.0, 1.0))
		var alpha := look.opacity * (1.0 - smoothstep(look.fade_out, 1.0, t))
		if look.fade_in > 0.0:
			alpha *= smoothstep(0.0, look.fade_in, t)
		var frame := lerpf(look.frames.x, look.frames.y, t)
		var at := m.at
		if look.kind == Kind.TONGUE:
			frame = fmod(m.seed * 16.0 + m.age * 22.0, 15.0)
			# 圖裡火盆在中心下方，抬高後位置就是火根。
			at.y += tall * 0.27
		elif look.kind == Kind.CROWN or look.kind == Kind.SPOUT:
			at += up * tall * float(FOOT[look.kind])
		elif look.kind == Kind.LEAF:
			frame = m.seed * TAU + m.age * look.tumble
		var o := slot * STRIDE
		_buffer[o] = wide
		_buffer[o + 1] = look.soot.r
		_buffer[o + 2] = maxf(lerpf(look.heat.x, look.heat.y, t), 0.0) * m.power
		_buffer[o + 3] = at.x
		_buffer[o + 4] = tall
		_buffer[o + 5] = look.soot.g
		_buffer[o + 6] = look.cover
		_buffer[o + 7] = at.y
		_buffer[o + 8] = angle
		_buffer[o + 9] = look.soot.b
		_buffer[o + 10] = look.erode * t * t
		_buffer[o + 11] = at.z
		_buffer[o + 12] = look.hue.r
		_buffer[o + 13] = look.hue.g
		_buffer[o + 14] = look.hue.b
		_buffer[o + 15] = alpha
		_buffer[o + 16] = float(look.kind)
		_buffer[o + 17] = frame
		_buffer[o + 18] = m.seed
		_buffer[o + 19] = look.contact
	if shown > 0:
		_multi.buffer = _buffer
		if profile.is_mobile:
			_multi.custom_aabb = _snug(low, high)
	_multi.visible_instance_count = shown


## Mobile 算繪器每個物件只取 8 盞燈，範圍要貼著內容，才照得到旁邊的燈。
func _snug(low: Vector3, high: Vector3) -> AABB:
	return AABB(low - Vector3.ONE * 1.5, high - low + Vector3.ONE * 3.0)


func _tick_ripples(delta: float) -> void:
	var shown := 0
	for r in _ripples:
		r.age += delta
		if r.age >= r.life:
			continue
		r.at += r.velocity * delta
		var t := r.age / r.life
		var size := lerpf(r.size0, r.size1, t)
		var o := shown * STRIDE
		for k in 12:
			_ripple_buffer[o + k] = 0.0
		_ripple_buffer[o] = size
		_ripple_buffer[o + 5] = size
		_ripple_buffer[o + 10] = size
		_ripple_buffer[o + 3] = r.at.x
		_ripple_buffer[o + 7] = r.at.y
		_ripple_buffer[o + 11] = r.at.z
		_ripple_buffer[o + 12] = r.power
		_ripple_buffer[o + 16] = 1.0 if r.shock else 0.0
		_ripple_buffer[o + 17] = t
		_ripple_buffer[o + 18] = r.seed
		shown += 1
	if shown > 0:
		_ripple_multi.buffer = _ripple_buffer
	if _ripple_multi.visible_instance_count != shown:
		_ripple_multi.visible_instance_count = shown


func _tick_solids(delta: float) -> void:
	for solid in _solids.size():
		var pile: Array = _solids[solid]
		var multi := _solid_multi[solid]
		if pile.is_empty():
			if multi.visible_instance_count != 0:
				multi.visible_instance_count = 0
			continue
		var shown := 0
		var low := Vector3.INF
		var high := -Vector3.INF
		for i in range(pile.size() - 1, -1, -1):
			var c: Shard = pile[i]
			var step := minf(delta, FIRST_STEP) if c.fresh and c.age >= 0.0 else delta
			c.age += step
			if c.age < 0.0:
				continue
			c.fresh = false
			if c.age >= c.life:
				pile[i] = pile[pile.size() - 1]
				pile.pop_back()
				continue
			if c.grow <= 0.0:
				_roll(c, step)
			var t := c.age / c.life
			# 結尾縮小沉掉；長出來的冰晶則由根部往外竄。
			var shrink := 1.0 - smoothstep(0.72, 1.0, t) if c.grow <= 0.0 else 1.0
			var out := clampf(c.age / c.grow, 0.12, 1.0) if c.grow > 0.0 else 1.0
			if c.grow > 0.0 and c.life > 0.6:
				# 留在地上的冰晶與石筍最後縮回地裡；命中瞬間的不縮，直接碎開。
				out *= 1.0 - smoothstep(0.86, 1.0, t)
			var x := c.turn.x * c.size.x * shrink * minf(out + 0.25, 1.0)
			var y := c.turn.y * c.size.y * shrink * out
			var z := c.turn.z * c.size.z * shrink * minf(out + 0.25, 1.0)
			var at := c.at + (y * 0.5 if c.grow > 0.0 else Vector3.ZERO)
			var o := shown * STRIDE
			_solid_buffer[o] = x.x
			_solid_buffer[o + 1] = y.x
			_solid_buffer[o + 2] = z.x
			_solid_buffer[o + 3] = at.x
			_solid_buffer[o + 4] = x.y
			_solid_buffer[o + 5] = y.y
			_solid_buffer[o + 6] = z.y
			_solid_buffer[o + 7] = at.y
			_solid_buffer[o + 8] = x.z
			_solid_buffer[o + 9] = y.z
			_solid_buffer[o + 10] = z.z
			_solid_buffer[o + 11] = at.z
			for k in 4:
				_solid_buffer[o + 12 + k] = 1.0
			_solid_buffer[o + 16] = c.seed
			_solid_buffer[o + 17] = t
			_solid_buffer[o + 18] = c.heat * (1.0 - smoothstep(0.0, 0.5, t))
			_solid_buffer[o + 19] = 0.0
			low = low.min(at)
			high = high.max(at)
			shown += 1
		if shown > 0:
			multi.buffer = _solid_buffer
			if profile.is_mobile:
				multi.custom_aabb = _snug(low, high)
		if multi.visible_instance_count != shown:
			multi.visible_instance_count = shown


## 碎塊的運動：拋物線、落地彈一下、滑行減速、停住就不再轉。
func _roll(c: Shard, step: float) -> void:
	var rest := minf(c.size.x, c.size.z) * 0.42
	var grounded := c.at.y <= rest + 0.012 and absf(c.velocity.y) < 0.6
	if grounded:
		c.at.y = rest
		c.velocity.y = 0.0
		c.velocity *= exp(-c.slide * step)
		c.spin *= exp(-c.slide * 1.6 * step)
		if c.velocity.length_squared() < 0.0025:
			return
	else:
		c.velocity.y -= c.gravity * step
	c.at += c.velocity * step
	if c.spin > 0.01:
		c.turn = c.turn.rotated(c.axis, c.spin * step).orthonormalized()
	if c.at.y < rest and c.velocity.y < 0.0:
		c.at.y = rest
		if c.bounces > 0:
			c.bounces -= 1
			c.velocity = Vector3(c.velocity.x * 0.55, -c.velocity.y * 0.34, c.velocity.z * 0.55)
			c.spin *= 0.6
		else:
			c.velocity.y = 0.0


## 帶子在第一次畫出時攤好就沿用，之後每幀只換亮度，再把同一種帶子接成一個網格面。
## 帶子之間用重複頂點隔開（三角形條帶的退化三角形），不必逐幀重算索引。
func _tick_arcs(delta: float, eye: Vector3) -> void:
	for i in range(_arcs.size() - 1, -1, -1):
		var a := _arcs[i]
		a.age += minf(delta, FIRST_STEP) if a.fresh else delta
		a.fresh = false
		if a.age >= a.life:
			_arcs.remove_at(i)
	_weave(_arc_mesh, false, delta, eye)
	_weave(_liquid_mesh, true, delta, eye)


func _weave(mesh: ArrayMesh, liquid: bool, delta: float, eye: Vector3) -> void:
	if mesh.get_surface_count() > 0:
		mesh.clear_surfaces()
	var verts := PackedVector3Array()
	var sides := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	for a in _arcs:
		if a.age < 0.0 or (a.style == Ribbon.LIQUID) != liquid:
			continue
		if a.coil.x > 0.0:
			_wind(a)
		if a.verts.is_empty():
			_flatten(a, eye)
		if verts.size() + a.verts.size() > MAX_ARC_VERTICES:
			break
		verts.append_array(a.verts if a.drift == Vector3.ZERO else _drifted(a))
		colors.append_array(_arc_colors(a, delta))
		sides.append_array(a.sides)
		uvs.append_array(a.uvs)
		uv2s.append_array(a.uv2s)
	if verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if liquid:
		# 水柱要受光，法線欄放帶子的橫向，著色器才推得出圓柱表面。
		arrays[Mesh.ARRAY_NORMAL] = sides
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	if liquid and profile.is_mobile:
		mesh.custom_aabb = _snug(verts[0], verts[0]).merge(_snug(verts[verts.size() - 1], verts[verts.size() - 1]))


## 把直線改成繞著它盤旋的一股，兩端收在線上；每幀往前轉。
func _wind(a: Arc) -> void:
	var last := a.points.size() - 1
	var from := a.points[0]
	var to := a.points[last]
	var dir := from.direction_to(to)
	var x := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.95 else Vector3.RIGHT
	var y := x.cross(dir)
	for k in range(1, last):
		var u := float(k) / last
		var turn := (u * a.coil.y - a.age * a.coil.z + a.phase) * TAU
		var swell := a.coil.x * smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.80, 1.0, u))
		a.points[k] = from.lerp(to, u) + (x * cos(turn) + y * sin(turn)) * swell
	a.verts.clear()
	a.sides.clear()
	a.uvs.clear()
	a.uv2s.clear()


## 把折線攤成面向鏡頭的帶子。電弧只活零點幾秒，期間鏡頭的轉動可以忽略。
func _flatten(a: Arc, eye: Vector3) -> void:
	var count := a.points.size()
	var walked := 0.0
	for k in count:
		var u := float(k) / float(count - 1)
		var p := a.points[k]
		var before := a.points[maxi(k - 1, 0)]
		var after := a.points[mini(k + 1, count - 1)]
		var along := (after - before).normalized()
		var w := a.width * 0.5 * lerpf(a.taper.x, a.taper.y, u)
		if a.style == Ribbon.ARC:
			# 粗細沿線不均，像真的電流通道，不是一條描線。
			w *= 0.62 + 0.62 * absf(sin(k * 1.31 + a.seed * 47.0) * cos(k * 0.47 - a.seed * 29.0))
		# 轉折處補斜接長度，折線外緣才不會變細。
		if k < count - 1:
			w /= clampf(along.dot((after - p).normalized()), 0.62, 1.0)
		var side := along.cross(eye - p).normalized() * w
		if k > 0:
			walked += p.distance_to(before)
		else:
			a.verts.append(p + side)
			a.sides.append(side.normalized())
			a.uvs.append(Vector2(0.0, 1.0))
		a.verts.append(p + side)
		a.verts.append(p - side)
		a.sides.append(side.normalized())
		a.sides.append(side.normalized())
		a.uvs.append(Vector2(walked, 1.0))
		a.uvs.append(Vector2(walked, -1.0))
	a.verts.append(a.verts[a.verts.size() - 1])
	a.sides.append(a.sides[a.sides.size() - 1])
	a.uvs.append(a.uvs[a.uvs.size() - 1])
	a.uv2s.resize(a.verts.size())
	a.uv2s.fill(Vector2(a.style, a.seed))


## 跟著飛行物走的電弧：整條平移，或起點走、終點釘在地上。
func _drifted(a: Arc) -> PackedVector3Array:
	var moved := a.verts.duplicate()
	var shift := a.drift * a.age
	var last := a.points.size() - 1
	for i in moved.size():
		moved[i] += shift * (1.0 - clampf(float((i - 1) >> 1) / last, 0.0, 1.0)) if a.anchored else shift
	return moved


func _arc_colors(a: Arc, delta: float) -> PackedColorArray:
	var t := a.age / a.life
	var energy := a.energy * (1.0 - smoothstep(0.8, 1.0, t) if a.retract else 1.0 - t * t)
	var tint := Color(a.hue.r, a.hue.g, a.hue.b, energy)
	var colors := PackedColorArray()
	colors.resize(a.verts.size())
	colors.fill(tint)
	if a.fade_to.a > 0.0:
		var points := float(a.points.size() - 1)
		for i in colors.size():
			var mixed := a.hue.lerp(a.fade_to, clampf(((i - 1) >> 1) / points, 0.0, 1.0))
			colors[i] = Color(mixed.r, mixed.g, mixed.b, energy)
	var reach := smoothstep(0.0, a.grow, a.age + delta) if a.grow > 0.0 else 1.0
	var tail := smoothstep(0.55, 1.0, t) if a.retract else 0.0
	tint.a = 0.0
	if a.style != Ribbon.ARC:
		# 火流與光暈兩端淡入淡出，不留平切面。
		for i: int in [0, 1, 2, -1, -2, -3]:
			colors[i] = tint
	if reach < 1.0 or tail > 0.0:
		var last := float(a.points.size() - 1)
		for i in colors.size():
			var u := clampf(((i - 1) >> 1) / last, 0.0, 1.0)
			if u > reach or u < tail:
				colors[i] = tint
	return colors
