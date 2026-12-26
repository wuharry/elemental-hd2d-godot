extends Node3D
## 獨立角色試作的潮汐觀星杖。原點在握把，+Y 指向杖首，+Z 為嵌紋正面。
## 魔法只做動作展示，不建立碰撞或更改遊戲的元素判定。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const GOLD := Color("#fac267")
const LIGHT := Color("#ffeca5")
const BRONZE := Color("#b05c24")
const INDIGO := Color("#212248")
const LAPIS := Color("#1c5680")
const TIDE := Color("#10d8c9")
const ICE := Color("#abfff3")
const SPARK := Color("#ffcf76")
const CROWN := Vector3(0, 0.727, 0)
const RELEASE := 0.53
const IMPACT := 0.84
const RANGE := 4.3

var feet := Vector3.INF
var face := Vector3.INF
var _crystal := Node3D.new()
var _pendant := Node3D.new()
var _orbit := Node3D.new()
var _light := OmniLight3D.new()
var _effects: Node3D
var _aura: MeshInstance3D
var _dust: MeshInstance3D
var _dial: MeshInstance3D
var _chart: MeshInstance3D
var _seal: MeshInstance3D
var _traces: MeshInstance3D
var _bolt: MeshInstance3D
var _wake: MeshInstance3D
var _bloom: MeshInstance3D
var _spray: MeshInstance3D
var _pulse := OmniLight3D.new()
var _launched := false
var _previous := 0.0
var _muzzle: Vector3
var _flight: Basis
var _aim: Basis
var _flash_shader := Shader.new()


var _scepter := Node3D.new()
var _rod := Node3D.new()
var _complete := true
const SEED := Vector3(0,.501,0)


func equip(long_staff: bool) -> void:
	_complete = long_staff
	_scepter.visible = long_staff
	_rod.visible = not long_staff
	_pendant.visible = long_staff
	_crystal.visible = long_staff
	_orbit.visible = long_staff


func _seedling() -> void:
	var oak := Geo.new(_rod,"cloth")
	var trim := Geo.new(_rod,"metal")
	var jewel := Geo.new(_rod,"jewel")
	var bark := Color("542a29")
	var wood := Color("b6683a")
	var sage := Color("087876")
	oak.loft([Vector4(-.53,.004,.004,0),Vector4(-.503,.029,.029,0),Vector4(-.389,.019,.019,0),
		Vector4(-.12,.022,.022,0),Vector4(.13,.022,.022,0),Vector4(.268,.019,.019,0),
		Vector4(.34,.034,.034,0),Vector4(.42,.029,.029,0)], [bark,wood,bark,bark,wood,wood,bark,wood],10)
	for y:float in [-.492,-.421,-.128,.114,.287,.328,.36]:
		var r := .036 if y>.3 or y<-.48 else .026
		trim.loft([Vector4(y-.014,r*.7,r*.7,0),Vector4(y-.009,r,r,0),Vector4(y+.006,r,r,0),
			Vector4(y+.012,r*.75,r*.75,0)],[BRONZE,GOLD,LIGHT,BRONZE],10)
	for s:float in [-1.,1.]:
		var points := [Vector3(0,.316,0),Vector3(.026*s,.394,0),Vector3(.08*s,.456,0),
			Vector3(.102*s,.552,0),Vector3(.063*s,.599+.067*s,0)]
		oak.tube(points,[.01,.036,.031,.018,.0002],[bark,bark,wood,wood,LIGHT],8)
		trim.tube([points[0],points[1]+Vector3.BACK*.036,points[2]+Vector3.BACK*.031,points[3]],
			[.001,.009,.005,.001],GOLD,7)
		var tip := Vector3(.187*s,.469+.059*s,-.019)
		var ridge := Vector3(.107*s,.411,.012)
		oak.tri(points[1],Vector3(.112*s,.446+.046*s,-.021),tip,sage)
		oak.tri(points[1],ridge,tip,Color("4da783"))
		oak.tri(points[1],Vector3(.117*s,.384,-.01),tip,Color("0e5c67"))
		trim.tube([points[1],ridge,tip],[.007,.005,.0005],GOLD)
	jewel.loft([Vector4(.409,.002,.002,0),Vector4(.496,.065,.065,0),Vector4(.537,.051,.051,0),
		Vector4(.589,.0001,.0001,0)],[LAPIS,Color("05b4a6"),Color("21d2bc"),ICE],6)
	oak.finish()
	trim.finish()
	jewel.finish()


func build() -> void:
	_crystal.name = "Lodestar"
	_pendant.name = "Silk"
	_orbit.name = "Equator"
	add_child(_crystal)
	add_child(_pendant)
	add_child(_orbit)
	_crystal.position = CROWN
	_orbit.position = CROWN
	_pendant.position = CROWN + Vector3(-0.209, 0.003, 0.0)
	add_child(_rod)
	add_child(_scepter)
	_seedling()
	var metal := Geo.new(_scepter, "metal")
	_shaft(metal)
	_crescent(metal)
	metal.finish()
	_orrery()
	_tassel()
	for node in find_children("*", "MeshInstance3D", true, false):
		node.layers = 2
	_build_fx()


func tip() -> Vector3:
	return _crystal.global_position if _complete else to_global(SEED)


static func _polar(a: float, r: float, z := 0.0) -> Vector3:
	return Vector3(r * cos(a), r * sin(a), z)


static func _shaft(g: Geo) -> void:
	# 握把的軸心穿過四指。兩頭有黃銅接圈，杖尾是避開地面的細靴形錐。
	var profile := [
		[-0.72, 0.001, LIGHT], [-0.66, 0.025, GOLD], [-0.64, 0.029, BRONZE],
		[-0.60, 0.018, INDIGO], [-0.575, 0.022, LAPIS], [-0.22, 0.018, INDIGO],
		[-0.13, 0.021, LAPIS], [-0.115, 0.023, BRONZE], [-0.097, 0.023, INDIGO],
		[0.13, 0.023, INDIGO], [0.138, 0.022, GOLD], [0.16, 0.019, LAPIS],
		[0.31, 0.022, INDIGO], [0.401, 0.024, LAPIS], [0.435, 0.040, GOLD],
		[0.453, 0.035, BRONZE], [0.498, 0.028, LAPIS], [0.553, 0.052, GOLD],
		[0.581, 0.036, LIGHT], [0.593, 0.002, BRONZE],
	]
	var rows := []
	var colors := []
	for p: Array in profile:
		rows.append(Vector4(p[0], p[1], p[1], 0))
		colors.append(p[2])
	g.loft(rows, colors, 16)
	for ring: Vector2 in [
		Vector2(-0.635, 0.034), Vector2(-0.573, 0.026), Vector2(-0.542, 0.023),
		Vector2(-0.118, 0.0285), Vector2(0.13, 0.028), Vector2(0.289, 0.025),
		Vector2(0.315, 0.026), Vector2(0.403, 0.032), Vector2(0.446, 0.042),
	]:
		var h := ring.x
		var r := ring.y
		g.loft([Vector4(h - 0.013, r * 0.70, r * 0.70, 0), Vector4(h - 0.004, r, r, 0),
			Vector4(h + 0.004, r, r, 0), Vector4(h + 0.012, r * 0.7, r * 0.7, 0)],
			[BRONZE, GOLD, LIGHT, BRONZE], 16)
	for s: float in [-1, 1]:
		# 對絞金線嵌在深藍杖身。
		var wire := []
		for i in 40:
			var u := i / 39.0
			var a := u * TAU * 1.25
			var r := lerpf(0.022, 0.019, u)
			wire.append(Vector3(s * r * sin(a), lerpf(-0.55, -0.133, u), s * r * cos(a)))
		g.tube(wire, 0.0025, GOLD, 5)
		# 鎏金葉托的弧線向上接弦月，內側一條青琺瑯。
		var leaf := [
			Vector3(0, 0.291, 0.017), Vector3(0.024 * s, 0.397, 0.011),
			Vector3(0.037 * s, 0.438, 0.017), Vector3(0.079 * s, 0.48, 0.018),
			Vector3(0.107 * s, 0.529, 0.016), Vector3(0.111 * s, 0.589, 0.012),
		]
		g.tube(leaf, [0.001, 0.006, 0.012, 0.015, 0.009, 0.001], [GOLD, GOLD, BRONZE, GOLD, LIGHT, LIGHT], 8)
		g.tube([leaf[2], Vector3(s * 0.053, 0.499, 0.007), Vector3(s * 0.081, 0.57, 0)],
			[0.001, 0.015, 0.002], [INDIGO, TIDE, LIGHT], 6)
		g.tube([Vector3(s * 0.029, -0.637, 0), Vector3(s * 0.037, -0.604, 0),
			Vector3(s * 0.021, -0.544, 0)], [0.003, 0.006, 0.002], GOLD)
	_star(g, Vector3(0, 0.49, 0.043), 0.071, 0.043, 0.016)
	g.ellipsoid(Vector3(0, 0.49, 0.058), Vector3(0.014, 0.022, 0.007), TIDE, 8, 6)


static func _star(g: Geo, center: Vector3, h: float, w: float, thickness: float) -> void:
	# 四道尖芒交在拱起的稜線，前後均有金面。
	var rim := []
	for i in 8:
		var r := 1.0 if i % 2 == 0 else 0.31
		rim.append(center + _polar(i * TAU / 8.0, r) * Vector3(w, h, 0))
	for i in 8:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % 8]
		g.tri(center + Vector3.BACK * thickness, a, b, LIGHT if i % 2 == 0 else GOLD)
		g.tri(center - Vector3.BACK * thickness, b, a, GOLD if i % 2 == 0 else BRONZE)


static func _crescent(g: Geo) -> void:
	# 弦月的橫截面有四條稜線。兩道金邊之間嵌入靛藍琺瑯與一列金星。
	var outside := []
	var core := []
	var inside := []
	var widths := []
	var enamel := []
	for i in 61:
		var u := i / 60.0
		var a := deg_to_rad(77 + 267 * u)
		var taper := pow(sin(PI * u), 1.3)
		var r := 0.21 - 0.013 * u
		var w := 0.003 + 0.098 * taper
		outside.append(CROWN + _polar(a, r))
		core.append(CROWN + _polar(a, r - w * 0.47))
		inside.append(CROWN + _polar(a, r - w))
		widths.append(0.001 + taper * 0.031)
		enamel.append(INDIGO.lerp(LAPIS, smoothstep(0.15, 0.86, u)))
	for side: float in [-1, 1]:
		var rows := []
		var tints := []
		for i in outside.size():
			var a: Vector3 = outside[i]
			var b: Vector3 = inside[i]
			var h := Vector3(0, 0, widths[i] * side)
			rows.append([a, a.lerp(b, 0.16) + h * 0.67, core[i] + h,
				a.lerp(b, 0.82) + h * 0.65, b])
			tints.append([BRONZE, LIGHT, enamel[i], GOLD, BRONZE])
		g.grid(rows, tints)
		for i in range(12, 53, 4):
			var pos: Vector3 = core[i] + Vector3(0, 0, widths[i] * side)
			if i % 12 == 0:
				_star(g, pos, widths[i] * 0.57, widths[i] * 0.48, 0.005)
			else:
				g.ellipsoid(pos, Vector3.ONE * widths[i] * 0.17, LIGHT, 8, 5)
	g.tube(outside, 0.007, GOLD, 8)
	g.tube(inside, 0.005, LIGHT, 6)
	# 補齊圓弧的金絲和不對稱的導航星。
	var needle := []
	for i in 27:
		needle.append(CROWN + _polar(deg_to_rad(-16 + 93.0 * i / 26), 0.185))
	g.tube(needle, 0.0042, GOLD)
	_star(g, CROWN + _polar(0.61, 0.184), 0.062, 0.042, 0.014)
	g.ellipsoid(CROWN + _polar(0.61, 0.184, 0.012), Vector3(0.012, 0.017, 0.008), TIDE, 8, 6)
	_star(g, CROWN + _polar(1.4, 0.189), 0.033, 0.027, 0.008)


func _orrery() -> void:
	var stone := Geo.new(_crystal, "jewel")
	# 雙層刻面，以深藍背襯留住晶面明暗。向上收尖，下緣較長。
	for i in 8:
		var a := i * TAU / 8.0
		var b := (i + 1) * TAU / 8.0
		var p := Vector3(0.082 * cos(a), 0.018, 0.082 * sin(a))
		var q := Vector3(0.082 * cos(b), 0.018, 0.082 * sin(b))
		var v := p * 0.73 + Vector3.UP * 0.04
		var w := q * 0.73 + Vector3.UP * 0.04
		stone.tri(Vector3.DOWN * 0.127, p, q, [Color("#0074b7"), Color("#10dfd3"), Color("#15acdf"), Color("#0754ad")][i % 4])
		stone.quad(p, v, w, q, [TIDE, ICE, Color("#0395e7")][i % 3])
		stone.tri(Vector3.UP * 0.116, w, v, [Color("#59ffff"), TIDE, ICE, Color("#23acd8")][i % 4])
	stone.finish()
	var orbit_geo := Geo.new(_orbit, "metal")
	var line := []
	for i in 49:
		line.append(Vector3(0.124 * cos(TAU * i / 48), 0, 0.124 * sin(TAU * i / 48)))
	orbit_geo.tube(line, 0.005, LIGHT, 7)
	for i: int in [0, 16, 32]:
		orbit_geo.ellipsoid(line[i], Vector3.ONE * 0.011, GOLD, 9, 6)
	orbit_geo.finish()


func _tassel() -> void:
	var silk := Geo.new(_pendant, "cloth")
	var gold := Geo.new(_pendant, "metal")
	gold.ellipsoid(Vector3.ZERO, Vector3.ONE * 0.017, GOLD, 10, 8)
	for side: float in [-1, 1]:
		var line := []
		var border := []
		var m := 0.85 + side * 0.15
		for i in 13:
			var u := i / 12.0
			var w := sin(u * PI) * 0.011 + 0.005
			var p := Vector3(-0.032 * sin(u * 2.8) + side * u * 0.027,
				-0.055 - 0.206 * u * m, side * 0.028 * u + 0.022 * sin(u * 5))
			line.append([p - Vector3.RIGHT * w, p + Vector3.RIGHT * w])
			border.append(p - Vector3.RIGHT * w)
		silk.grid(line, Color("#ba2941") if side < 0 else Color("#fd5747"))
		gold.tube(border, 0.0018, GOLD, 5)
		_star(gold, line[-1][1], 0.018, 0.012, 0.005)
	gold.tube([Vector3.ZERO, Vector3.DOWN * 0.065], 0.0035, GOLD)
	gold.ellipsoid(Vector3.DOWN * 0.045, Vector3(0.012, 0.020, 0.012), LIGHT, 8, 5)
	gold.finish()
	silk.finish()



# 星圖與星術彈只在 build 建立一次。整道尾跡以頂點的軸向位置決定入場與淡出，
# 每次發射只調時間、角度和世界變換，不用遊戲的投射物池。
const FLASH_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float energy = 0.;
uniform float front = -1.;
uniform vec3 face_center = vec3(0.);
varying float axis;
varying vec2 face_delta;
void vertex(){
	axis = VERTEX.z;
	vec3 head = (VIEW_MATRIX * vec4(face_center, 1.)).xyz;
	vec3 here = (MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	face_delta = here.xy * (head.z / min(-.05, here.z)) - head.xy;
}
void fragment(){
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	float trail = 1.;
	if (front >= 0.) {
		float d = front - axis;
		trail = (1. - smoothstep(0., 2.8, d)) * smoothstep(-.035, .025, d);
	}
	ALBEDO = dye * energy;
	ALPHA = COLOR.a * trail * smoothstep(.255, .445, length(face_delta));
}
"""


func _finish(g: Geo, label: String) -> MeshInstance3D:
	var part := g.finish()
	var mat := ShaderMaterial.new()
	mat.shader = _flash_shader
	part.layers = 2
	part.name = label
	part.material_override = mat
	part.visible = false
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


# 截面在亮線外有一圈青色的暈邊，可同時照顧近鏡與遊戲距離。
static func _ribbon(g: Geo, points: Array, half_width: float, color: Color, plane := Vector3.BACK) -> void:
	var rows := []
	for i in points.size():
		var direction: Vector3 = points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var side := direction.cross(plane).normalized() * half_width
		var p: Vector3 = points[i]
		rows.append([p - side * 3.0, p - side, p + side, p + side * 3.0])
	var soft := Color(color, 0.0)
	var palette := []
	palette.resize(points.size())
	palette.fill([soft, color, color, soft])
	g.grid(rows, palette)


static func _arc(g: Geo, r: float, a: float, b: float, w: float, color: Color) -> void:
	var pts := []
	var steps := maxi(8, ceili((b - a) * 17))
	for i in steps + 1:
		pts.append(_polar(lerpf(a, b, i / float(steps)), r))
	_ribbon(g, pts, w, color)


static func _glint(g: Geo, pos: Vector3, h: float, color: Color, tilt := 0.0) -> void:
	var rays := []
	for i in 9:
		var radius := h * ([1.0, 0.15, 0.69, 0.15][i % 4] as float)
		rays.append(pos + _polar(i * PI * 0.25 + tilt, radius))
	for i in 8:
		g.tri(pos, rays[i], rays[i + 1], color)


static func _halo(g: Geo, pos: Vector3, r: float, tint: Color) -> void:
	var rows := []
	var tints := []
	for v: float in [0.0001, 0.13, 0.29, 0.52, 0.75, 1]:
		var ring := []
		for i in 25:
			ring.append(pos + _polar(TAU * i / 24.0, r * v))
		rows.append(ring)
		tints.append(Color(tint, pow(1.0 - v, 3.2)))
	g.grid(rows, tints)


static func _compass(g: Geo, n: int) -> void:
	# 星盤外環的四座日晷，金色刻度和鏤空長菱。
	_arc(g, 0.925, 0, TAU, 0.004, Color(TIDE, 0.78))
	_arc(g, 0.812, 0, TAU, 0.007, ICE)
	_arc(g, 0.761, 0, TAU, 0.003, TIDE)
	for i in n:
		var a := TAU * i / n
		var step := TAU / n
		_arc(g, 0.987, a + 0.19 * step, a + 0.81 * step, 0.006, SPARK)
		var p := _polar(a, 1.13)
		var q := _polar(a, 0.692)
		var v := _polar(a - 0.072, 0.91)
		var w := _polar(a + 0.072, 0.91)
		_ribbon(g, [q, v, p, w, q], 0.005, SPARK)
		_glint(g, _polar(a, 0.91), 0.08, ICE, a)
		for j in range(2, 11):
			var b := a + j * step / 12
			var h := 0.912 if j % 3 == 0 else 0.879
			_ribbon(g, [_polar(b, 0.847), _polar(b, h)], 0.0044, SPARK)


static func _constellation(g: Geo) -> void:
	# 六片相交的月牙軌跡，留出中央發射口。
	for i in 6:
		var a := i * TAU / 6
		var pts := []
		for j in 49:
			var u := j / 48.0
			pts.append(_polar(a + 1.84 * (u - 0.5), 0.7 - 0.29 * sin(u * PI)))
		_ribbon(g, pts, 0.004, TIDE)
		_glint(g, _polar(a, 0.413), 0.055, SPARK, a)
		_glint(g, _polar(a, 0.685), 0.031, ICE, a)
	_arc(g, 0.315, 0, TAU, 0.006, SPARK)
	_arc(g, 0.245, 0, TAU, 0.0035, ICE)


static func _jet(h: float) -> Vector3:
	return Vector3(0, 0.26 * sin(h * PI) - 0.33 * h, RANGE * h)


static func _tail(g: Geo) -> void:
	for i in 5:
		var points := []
		for j in 101:
			var h := j * 0.01
			var a := h * 2.44 * TAU + i * TAU / 3
			var point := _jet(h)
			if i < 3:
				point += _polar(a, (0.075 + 0.061 * sin(h * PI)) * minf(1, h * 10))
			points.append(point)
		if i < 3:
			_ribbon(g, points, 0.0085, SPARK if i == 2 else ICE, Vector3.UP)
		else:
			_ribbon(g, points, 0.047, Color("#17e6ff"), Vector3.UP if i == 3 else Vector3.RIGHT)


func _build_fx() -> void:
	_flash_shader.code = FLASH_CODE
	_effects = Node3D.new()
	add_child(_effects)
	_effects.name = "Starlight"
	_effects.top_level = true
	_effects.global_transform = Transform3D.IDENTITY
	for light in [_light, _pulse]:
		_effects.add_child(light)
		light.add_to_group("magic_lights")
		light.light_color = Color("#53ffee")
		light.light_volumetric_fog_energy = 0.0
		light.shadow_enabled = false
		light.light_energy = 0.0
	_light.omni_range = 1.14
	_pulse.omni_range = 1.65
	var g := Geo.new(_effects)
	_halo(g, Vector3.ZERO, 0.51, Color("#19daca"))
	_glint(g, Vector3(0.014, 0.022, 0), 0.094, ICE, 1.284)
	_aura = _finish(g, "Facet")
	g = Geo.new(_effects)
	for i in 17:
		var a := i * 2.39
		var p := _polar(a, 0.17 + (i % 7) * 0.043, sin(a * 3) * 0.12)
		_glint(g, p, 0.017 + 0.009 * (i % 4), SPARK if i % 3 == 0 else ICE, a)
		_halo(g, p, 0.067, Color(TIDE, 0.4))
	_dust = _finish(g, "Nebula")
	g = Geo.new(_effects)
	_compass(g, 4)
	_dial = _finish(g, "Waterline")
	g = Geo.new(_effects)
	_constellation(g)
	_chart = _finish(g, "LunarMap")
	g = Geo.new(_effects)
	_compass(g, 4)
	_seal = _finish(g, "SunDial")
	g = Geo.new(_effects)
	_constellation(g)
	_traces = _finish(g, "CelestialLatitude")
	g = Geo.new(_effects)
	_glint(g, Vector3.ZERO, 0.33, LIGHT, 0.29)
	_glint(g, Vector3.ZERO, 0.26, ICE, 1.07)
	_halo(g, Vector3.ZERO, 0.62, Color("#00babc"))
	_halo(g, Vector3.ZERO, 0.21, ICE)
	_arc(g, 0.13, 0, TAU, 0.013, ICE)
	_bolt = _finish(g, "Comet")
	g = Geo.new(_effects)
	_tail(g)
	_wake = _finish(g, "Aurora")
	g = Geo.new(_effects)
	_glint(g, Vector3.ZERO, 0.87, ICE, 0.43)
	_glint(g, Vector3.ZERO, 0.67, SPARK, 1.215)
	_halo(g, Vector3.ZERO, 1.87, TIDE)
	_bloom = _finish(g, "Supernova")
	g = Geo.new(_effects)
	for i in 5:
		_arc(g, 0.6, i * TAU / 5.0, (i + 0.81) * TAU / 5.0, 0.01, ICE)
	for i in 20:
		var a := i * 2.38
		var p := _polar(a, 0.32 + (i % 6) * 0.16, cos(a * 3) * 0.3)
		_glint(g, p, 0.045 + 0.031 * (i % 4), SPARK if i % 2 == 0 else ICE, a)
		_ribbon(g, [p * 0.61, p * 0.89], 0.006, TIDE)
	_spray = _finish(g, "Afterglow")



static func _place(m: MeshInstance3D, at: Vector3, axes: Basis, size: float, energy: float) -> void:
	m.visible = energy > 0.002 and size > 0.003
	if m.visible:
		m.transform = Transform3D(axes.scaled(Vector3.ONE * size), at)
		m.material_override.set_shader_parameter("energy", energy)


func pose(t: float, cast: float, roll: float, forward: Vector3) -> void:
	_effects.visible = roll <= 0.0
	if not _effects.visible:
		_launched = false
		_previous = 0.0
		return
	var winding := smoothstep(0.03, RELEASE, cast) * (1.0 - smoothstep(RELEASE, 0.62, cast))
	_crystal.position.y = CROWN.y + 0.011 * sin(t * 3.3)
	_crystal.rotation.y = t * 1.55 + smoothstep(0.0, 0.57, cast) * TAU
	_orbit.rotation = Vector3(0.45, t * 1.83, 0.36)
	_pendant.rotation = Vector3(-0.10 + 0.16 * sin(t * 3.2), 0, -0.08 + 0.13 * cos(t * 4.3) - winding * 0.64)
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_basis.orthonormalized() if camera else Basis.IDENTITY
	var center := tip()
	var base := feet if feet.is_finite() else Vector3(global_position.x, 0, global_position.z)
	# 手杖前送時盤面可能正好經過人物雙眼。只在臉附近減弱亮線，不改變魔法的軌跡。
	var avoid := face if face.is_finite() else base + Vector3.UP * 1.46 + forward * 0.31
	for part in [_aura, _dust, _dial, _chart, _seal, _traces, _bolt, _wake, _bloom, _spray]:
		part.material_override.set_shader_parameter("face_center", avoid)
	_light.position = center
	_light.light_energy = 0.095 + winding * 0.64
	_place(_aura, center + eye.z * 0.089, eye, (0.36 if _complete else 0.21) + 0.61 * winding, 0.42 + 0.12 * sin(t * 3.6) + 1.16 * winding)
	_place(_dust, center, eye * Basis(Vector3.BACK, t * 1.5 + winding * 1.4),
		0.63 + 0.72 * sin(PI * winding), (0.23 + 0.16 * sin(4.2 * t) + 1.32 * winding))
	if cast <= 0.0 or cast < _previous:
		_launched = false
	_previous = cast
	if cast <= 0.0:
		for part in [_dial, _chart, _seal, _traces, _bolt, _wake, _bloom, _spray, _pulse]:
			part.visible = false
		return
	if not _launched:
		_muzzle = center
		_flight = Basis.looking_at(-forward.normalized(), Vector3.UP)
		# 盤面略向鏡頭傾斜，側向發射也能讀出弧與刻度。
		var normal := _flight.z if _flight.z.dot(eye.z) >= 0 else -_flight.z
		_aim = Basis.looking_at(-(normal + eye.z * 0.42).normalized(), Vector3.UP)
		_launched = cast >= RELEASE
	var ground := base + Vector3.UP * 0.04
	var gather := smoothstep(0.0, 0.31, cast)
	var drain := 1.0 - smoothstep(0.54, 0.81, cast)
	var floor_scale := gather * 1.08 + 0.29 * (1.0 - drain)
	var intensity := gather * drain
	_place(_dial, ground, Basis(Vector3.UP, t * 0.72) * Basis(Vector3.RIGHT, -PI / 2),
		floor_scale, intensity * 1.54)
	_place(_chart, ground, Basis(Vector3.UP, -t * 2.0) * Basis(Vector3.RIGHT, -PI / 2),
		floor_scale, intensity * 1.18)
	var gate := _muzzle + _flight.z * 0.174
	var opened := smoothstep(0.21, RELEASE, cast)
	var fade := 1.0 - smoothstep(RELEASE, 0.718, cast)
	var radius := opened * 0.56 + 0.27 * (1.0 - fade)
	_place(_seal, gate, _aim * Basis(Vector3.BACK, cast * 2.9), radius, opened * fade * 1.23)
	_place(_traces, gate, _aim * Basis(Vector3.BACK, cast * -5.4), radius, opened * fade * 1.14)
	var h := clampf((cast - RELEASE) / (IMPACT - RELEASE), 0, 1)
	var star := _muzzle + _flight * _jet(h)
	_place(_bolt, star, eye * Basis(Vector3.BACK, cast * 10.5),
		smoothstep(0.34, RELEASE, cast) * (1.0 - smoothstep(IMPACT, 0.94, cast)), 1.22)
	_wake.material_override.set_shader_parameter("front", RANGE * h)
	var tail := smoothstep(0.0, 0.11, h) * (1.0 - smoothstep(0.75, 0.93, cast))
	_place(_wake, _muzzle, _flight, 1.0, tail * 0.84)
	var hit := clampf((cast - IMPACT) / (1.0 - IMPACT), 0, 1)
	var burst := smoothstep(0.0, 0.14, hit) * (1.0 - smoothstep(0.23, 1.0, hit))
	_place(_bloom, star, eye * Basis(Vector3.BACK, hit * 0.54), 1.0 - hit * 0.75, 1.88 * burst)
	_place(_spray, star, eye, 0.19 + 0.91 * (1 - pow(1.0 - hit, 2)), 1.88 * burst)
	_pulse.position = star
	_pulse.visible = cast > RELEASE and cast < 1.0
	_pulse.light_energy = 0.92 + burst * 1.17 - hit * 0.92
