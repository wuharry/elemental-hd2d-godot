extends RefCounted
## 全 3D 試作：主角與四種怪物的柔和卡通模型。正式遊戲沒有用到，只給 tools/lab_3d 的試玩與拍圖腳本。
## 模型自身以 +Z 為正面，原點在腳底，單位公尺；角色的右手在 -X（面對鏡頭時是畫面左邊）。
## 造型與比例沿用像素版：同樣的配色、帽子往畫面左折、岩衛的角與青苔肩甲、魔眼的三片冰晶與爐火縫。

const Kit := preload("res://tools/lab_3d/mesh_kit.gd")
const Rig := preload("res://tools/lab_3d/soft_rig.gd")
const TOON := preload("res://tools/lab_3d/soft_toon.gdshader")
const INK := preload("res://tools/lab_3d/soft_ink.gdshader")
const SIDES := [-1.0, 1.0]

static var _meshes := {}
static var _mats := {}


static func build(kind: String) -> Rig:
	var rig := Rig.new()
	rig.name = "Soft_" + kind
	rig.kind = kind
	match kind:
		"mage":
			_mage(rig)
		"mire_slime":
			_slime(rig)
		"stone_golem":
			_golem(rig)
		_:
			_watcher(rig, kind == "frost_sentinel")
	rig.mark_rest()
	return rig


static func _mesh(key: String, make: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = make.call()
	return _meshes[key]


## 把 [半徑, 高度, 半徑, 高度…] 轉成控制點。
static func _curve(numbers: Array) -> Array:
	var out := []
	for i in range(0, numbers.size(), 2):
		out.append(Vector2(numbers[i], numbers[i + 1]))
	return out


static func _turned(key: String, numbers: Array, segments := 28) -> Mesh:
	return _mesh(key, func() -> Mesh: return Kit.lathe(Kit.spline(_curve(numbers)), segments).bake())


## 旋轉體再往 -X 彎 angle 弧度（負值往 +X）。
static func _bent(key: String, numbers: Array, angle: float, from: float, to: float) -> Mesh:
	return _mesh(key, func() -> Mesh:
		return Kit.lathe(Kit.spline(_curve(numbers), 8), 20).bend(angle, from, to).bake())


static func _torus(major: float, minor: float) -> Mesh:
	return _mesh("torus%.3f/%.3f" % [major, minor], func() -> Mesh:
		var ring := PackedVector2Array()
		for i in 12:
			var a := -PI + TAU * i / 12
			ring.append(Vector2(major + cos(a) * minor, sin(a) * minor))
		return Kit.lathe(ring, 36, true).bake())


static func _unit_blob(power: float) -> Mesh:
	return _mesh("blob%.2f" % power, func() -> Mesh: return Kit.blob(power).bake())


static func _toon(color: Color, opt := {}) -> ShaderMaterial:
	var key := color.to_html() + var_to_str(opt)
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("top", opt.get("top", color))
	for uniform: String in ["span", "soft", "gloss", "shine", "rim", "glow", "edge"]:
		if opt.has(uniform):
			mat.set_shader_parameter(uniform, opt[uniform])
	if opt.get("ink", true):
		var line := ShaderMaterial.new()
		line.shader = INK
		line.set_shader_parameter("ink", Color("#171322").lerp(color, 0.28))
		mat.next_pass = line
	_mats[key] = mat
	return mat


static func _joint(rig: Rig, parent: Node3D, key: String, at: Vector3, rot := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = key
	node.position = at
	node.rotation_degrees = rot
	parent.add_child(node)
	rig.joints[key] = node
	return node


static func _put(rig: Rig, parent: Node3D, mesh: Mesh, at: Vector3, material: Material,
		rot := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation_degrees = rot
	part.scale = size
	parent.add_child(part)
	rig.parts.append(part)
	return part


## radii 是各軸半徑。power 2 圓球，越大越方。
static func _blob(rig: Rig, parent: Node3D, at: Vector3, radii: Vector3, material: Material,
		rot := Vector3.ZERO, power := 2.0) -> MeshInstance3D:
	return _put(rig, parent, _unit_blob(power), at, material, rot, radii)


## energy 是平常的亮度，boost 是蓄能到滿時多出來的亮度。
static func _lamp(rig: Rig, parent: Node3D, at: Vector3, color: Color, energy: float, boost: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.4
	light.light_specular = 0.0
	parent.add_child(light)
	rig.lamp = light
	rig.lamp_energy = energy
	rig.lamp_boost = boost


static func _mage(rig: Rig) -> void:
	var skin := _toon(Color("#f7dac1"), {"soft": 0.3, "rim": 0.2})
	var hair := _toon(Color("#2a2233"), {"gloss": 0.45, "shine": 14.0, "rim": 0.5})
	var hat := _toon(Color("#4b2a80"), {"rim": 0.45})
	var robe := _toon(Color("#55308f"), {"top": Color("#7a4bbd"), "span": Vector2(0.0, 0.4)})
	var deep := _toon(Color("#35205c"))
	var wine := _toon(Color("#99304a"), {"gloss": 0.2})
	var gold := _toon(Color("#e8b651"), {"gloss": 0.9, "shine": 30.0, "rim": 0.6})
	var boot := _toon(Color("#51372b"), {"gloss": 0.25})
	var wood := _toon(Color("#6a4630"))
	var amber := _toon(Color("#ffb13a"), {"glow": 1.3, "gloss": 1.0, "edge": 0.8, "ink": false})
	var eye := _toon(Color("#7c1c2d"), {"gloss": 0.6, "shine": 40.0, "ink": false})
	var white := _toon(Color("#fff7ee"), {"glow": 0.5, "ink": false})
	var blush := _toon(Color("#f3a59c"), {"rim": 0.0, "ink": false})

	var all := _joint(rig, rig, "all", Vector3.ZERO)
	for s: float in SIDES:
		var foot := _joint(rig, all, "foot_r" if s < 0.0 else "foot_l", Vector3(s * 0.105, 0.24, 0.0))
		_blob(rig, foot, Vector3(0.0, -0.165, 0.04), Vector3(0.088, 0.076, 0.128), boot, Vector3.ZERO, 2.4)

	# 短袍：鐘形，下襬一圈金邊，領口一個酒紅領結。
	var torso := _joint(rig, all, "torso", Vector3(0.0, 0.16, 0.0))
	_put(rig, torso, _turned("robe", [0, 0.0, 0.24, -0.004, 0.325, 0.008, 0.346, 0.04, 0.305, 0.15,
		0.24, 0.27, 0.195, 0.35, 0.145, 0.405, 0.06, 0.43, 0, 0.432]), Vector3.ZERO, robe)
	_put(rig, torso, _torus(0.336, 0.017), Vector3(0.0, 0.035, 0.0), gold)
	for s: float in SIDES:
		_blob(rig, torso, Vector3(s * 0.07, 0.385, 0.168), Vector3(0.07, 0.045, 0.03), wine, Vector3(0, 0, s * 18.0))
		_blob(rig, torso, Vector3(s * 0.032, 0.325, 0.185), Vector3(0.022, 0.05, 0.014), wine, Vector3(0, 0, s * 12.0))
	_blob(rig, torso, Vector3(0.0, 0.385, 0.186), Vector3(0.028, 0.028, 0.022), gold)

	# 寬袖。右手（-X）往前握住法杖，左手垂在身側。
	var sleeve := _turned("sleeve", [0, -0.232, 0.085, -0.236, 0.122, -0.244, 0.134, -0.22,
		0.108, -0.11, 0.078, -0.03, 0.05, 0.015, 0, 0.03], 20)
	for s: float in SIDES:
		var rest := Vector3(-32.0, 0.0, -30.0) if s < 0.0 else Vector3(4.0, 0.0, 34.0)
		var arm := _joint(rig, torso, "arm_r" if s < 0.0 else "arm_l", Vector3(s * 0.17, 0.365, 0.01), rest)
		_put(rig, arm, sleeve, Vector3.ZERO, robe)
		_blob(rig, arm, Vector3(0.0, -0.238, 0.0), Vector3(0.1, 0.012, 0.1), deep)
		_blob(rig, arm, Vector3(0.0, -0.275, 0.0), Vector3(0.057, 0.057, 0.057), skin)

	# 琥珀法杖：木柄、金色杖叉、切面晶石。握點就是關節原點。
	var staff := _joint(rig, torso, "staff", Vector3(-0.305, 0.167, 0.14), Vector3(4.0, 0.0, 6.0))
	_put(rig, staff, _turned("shaft", [0, -0.335, 0.021, -0.335, 0.025, -0.2, 0.022, 0.45, 0.027, 0.77, 0, 0.79], 14),
		Vector3.ZERO, wood)
	_blob(rig, staff, Vector3(0.0, 0.79, 0.0), Vector3(0.046, 0.032, 0.046), gold)
	var prong := [0, 0.0, 0.03, 0.0, 0.027, 0.1, 0.016, 0.22, 0, 0.27]
	_put(rig, staff, _bent("prong_r", prong, -1.3, 0.02, 0.27), Vector3(-0.02, 0.8, 0.0), gold, Vector3(0, 0, 48.0))
	_put(rig, staff, _bent("prong_l", prong, 1.3, 0.02, 0.27), Vector3(0.02, 0.8, 0.0), gold, Vector3(0, 0, -48.0))
	var crystal := _put(rig, staff, _mesh("gem_staff", func() -> Mesh: return Kit.gem(6, -0.3).bake(true)),
		Vector3(0.0, 0.99, 0.0), amber, Vector3(0, 15.0, 0), Vector3(0.082, 0.155, 0.082))
	rig.beacons.append(crystal)
	_lamp(rig, staff, Vector3(0.0, 0.99, 0.06), Color("#ffc46b"), 0.5, 0.8, 1.8)

	# 大頭：圓角方臉、深紅直眼、腮紅。
	var head := _joint(rig, torso, "head", Vector3(0.0, 0.64, 0.0))
	_blob(rig, head, Vector3.ZERO, Vector3(0.33, 0.295, 0.305), skin, Vector3.ZERO, 2.5)
	for s: float in SIDES:
		_blob(rig, head, Vector3(s * 0.125, -0.035, 0.287), Vector3(0.042, 0.082, 0.02), eye, Vector3(0, s * 22.0, 0))
		_blob(rig, head, Vector3(s * 0.113, 0.0, 0.305), Vector3(0.013, 0.018, 0.008), white)
		_blob(rig, head, Vector3(s * 0.205, -0.118, 0.243), Vector3(0.05, 0.026, 0.012), blush, Vector3(0, s * 38.0, 0))
	_blob(rig, head, Vector3(0.0, -0.14, 0.292), Vector3(0.016, 0.009, 0.008), eye)
	# 黑短鮑伯：後腦一整塊，瀏海分三束，兩側髮尾內彎到下巴。
	_blob(rig, head, Vector3(0.0, 0.035, -0.075), Vector3(0.365, 0.335, 0.35), hair, Vector3.ZERO, 2.3)
	_blob(rig, head, Vector3(0.0, -0.11, -0.18), Vector3(0.33, 0.23, 0.2), hair)
	_blob(rig, head, Vector3(0.0, 0.205, 0.165), Vector3(0.3, 0.09, 0.12), hair)
	_blob(rig, head, Vector3(0.0, 0.17, 0.25), Vector3(0.125, 0.105, 0.07), hair)
	for s: float in SIDES:
		_blob(rig, head, Vector3(s * 0.185, 0.155, 0.2), Vector3(0.125, 0.105, 0.07), hair, Vector3(0, s * 35.0, -s * 12.0))
		_blob(rig, head, Vector3(s * 0.295, -0.09, 0.05), Vector3(0.085, 0.19, 0.12), hair, Vector3(0, 0, -s * 8.0), 2.2)

	# 尖帽：帽簷一邊上翹，帽尖往畫面左邊折，酒紅帽帶配金扣。
	var cap := _joint(rig, head, "hat", Vector3(0.0, 0.275, -0.04), Vector3(-13.0, 0.0, 6.0))
	var brim := _mesh("brim", func() -> Mesh:
		var kit = Kit.lathe(Kit.spline(_curve([0, -0.03, 0.2, -0.034, 0.42, -0.04, 0.5, -0.036, 0.515, -0.022,
			0.5, -0.008, 0.36, 0.004, 0.285, 0.014, 0.2, 0.02, 0, 0.02])), 40)
		kit.warp(func(p: Vector3) -> Vector3:
			var r := Vector2(p.x, p.z).length() / 0.515
			var a := atan2(p.z, p.x)
			return p + Vector3.UP * r * r * (0.075 * sin(a) + 0.035 * sin(a * 2.0 + 0.5) + 0.02 * sin(a * 3.0 + 1.0) - 0.02))
		return kit.bake())
	_put(rig, cap, brim, Vector3.ZERO, hat)
	_put(rig, cap, _turned("crown", [0.288, -0.01, 0.278, 0.03, 0.252, 0.11, 0.21, 0.21, 0.172, 0.3, 0.152, 0.35]),
		Vector3.ZERO, hat)
	_put(rig, cap, _turned("band", [0.27, 0.008, 0.293, 0.018, 0.289, 0.05, 0.265, 0.108, 0.246, 0.112]),
		Vector3.ZERO, wine)
	_blob(rig, cap, Vector3(0.02, 0.064, 0.284), Vector3(0.043, 0.038, 0.013), gold, Vector3(-14.0, 4.0, 0), 4.0)
	var tip := _joint(rig, cap, "tip", Vector3(0.0, 0.33, 0.0), Vector3(0, 0, 8.0))
	_put(rig, tip, _bent("hat_tip", [0, -0.03, 0.1, -0.03, 0.16, -0.012, 0.156, 0.03, 0.118, 0.13, 0.078, 0.23,
		0.042, 0.32, 0.014, 0.385, 0, 0.395], 1.35, 0.03, 0.395), Vector3.ZERO, hat)


static func _slime(rig: Rig) -> void:
	var jelly := _toon(Color("#0b4672"), {"top": Color("#1391ac"), "span": Vector2(0.06, 0.19),
		"gloss": 0.7, "shine": 48.0, "rim": 0.4, "edge": 0.18, "soft": 0.28})
	var foam := _toon(Color("#8cf4e6"), {"glow": 0.3, "edge": 0.4})
	var ink := _toon(Color("#182031"), {"gloss": 0.8, "shine": 40.0, "ink": false})
	var white := _toon(Color("#f2fffb"), {"glow": 0.7, "ink": false})

	var body := _joint(rig, rig, "body", Vector3.ZERO)
	# 藏青裙邊一圈小波浪，往上漸層成藍綠的身體。
	var dome := _mesh("slime", func() -> Mesh:
		var kit = Kit.lathe(Kit.spline(_curve([0, 0.0, 0.36, 0.0, 0.5, 0.018, 0.53, 0.07, 0.492, 0.128,
			0.455, 0.19, 0.44, 0.3, 0.385, 0.44, 0.28, 0.55, 0.14, 0.615, 0, 0.63])), 42)
		kit.warp(func(p: Vector3) -> Vector3:
			if p.y > 0.17 or Vector2(p.x, p.z).length() < 0.001:
				return p
			var k := 1.0 + 0.03 * sin(atan2(p.z, p.x) * 7.0) * (1.0 - p.y / 0.17)
			return Vector3(p.x * k, p.y, p.z * k))
		return kit.bake())
	_put(rig, body, dome, Vector3.ZERO, jelly)

	# 三叉水冠，往身後甩。
	var crest := _joint(rig, body, "crest", Vector3(0.0, 0.575, -0.03))
	var spike := _bent("crest", [0, 0.0, 0.06, 0.0, 0.056, 0.04, 0.034, 0.13, 0.01, 0.2, 0, 0.22], 0.7, 0.02, 0.22)
	for item: Array in [[-0.115, 0.75, 16.0], [0.0, 1.1, 0.0], [0.125, 0.68, -16.0]]:
		var holder := Node3D.new()
		holder.position = Vector3(item[0], -0.02 if item[0] != 0.0 else 0.02, 0.0)
		holder.rotation_degrees = Vector3(0, 0, item[2])
		crest.add_child(holder)
		_put(rig, holder, spike, Vector3.ZERO, foam, Vector3(0, -90.0, 0), Vector3.ONE * item[1])

	for s: float in SIDES:
		var eye := _joint(rig, body, "eye_r" if s < 0.0 else "eye_l", Vector3(s * 0.15, 0.36, 0.385))
		_blob(rig, eye, Vector3.ZERO, Vector3(0.045, 0.078, 0.026), ink, Vector3(0, s * 20.0, 0))
		_blob(rig, eye, Vector3(-0.012, 0.032, 0.022), Vector3(0.015, 0.02, 0.01), white)
	var mouth := _joint(rig, body, "mouth", Vector3(0.0, 0.235, 0.42))
	_blob(rig, mouth, Vector3.ZERO, Vector3(0.075, 0.05, 0.03), ink)
	# 左上的亮斑與一顆水珠。
	_blob(rig, body, Vector3(-0.21, 0.5, 0.24), Vector3(0.08, 0.035, 0.018), white, Vector3(-38.0, -40.0, 28.0))
	_blob(rig, body, Vector3(-0.275, 0.41, 0.27), Vector3(0.02, 0.02, 0.012), white)


static func _golem(rig: Rig) -> void:
	var stone := _toon(Color("#68768b"), {"top": Color("#8b98a8"), "span": Vector2(-0.8, 0.9), "soft": 0.24})
	var dark := _toon(Color("#3b465e"))
	var ink := _toon(Color("#161c2b"), {"ink": false})
	var moss := _toon(Color("#6a8d45"), {"top": Color("#9cbb52"), "span": Vector2(-0.6, 0.8), "rim": 0.5})
	var horn := _toon(Color("#ffe6ab"), {"gloss": 0.4})
	var gold := _toon(Color("#dfa24e"), {"gloss": 0.9, "shine": 30.0, "rim": 0.6})
	var belt := _toon(Color("#86533a"))
	var fire := _toon(Color("#ff9a26"), {"glow": 2.4, "ink": false})

	for s: float in SIDES:
		var leg := _joint(rig, rig, "leg_r" if s < 0.0 else "leg_l", Vector3(s * 0.19, 0.36, 0.0))
		_blob(rig, leg, Vector3(0.0, -0.1, 0.0), Vector3(0.135, 0.13, 0.15), stone, Vector3.ZERO, 3.0)
		_blob(rig, leg, Vector3(0.0, -0.235, 0.035), Vector3(0.17, 0.125, 0.215), dark, Vector3.ZERO, 3.5)

	var torso := _joint(rig, rig, "torso", Vector3(0.0, 0.36, 0.0))
	_blob(rig, torso, Vector3(0.0, 0.05, 0.0), Vector3(0.275, 0.115, 0.225), dark, Vector3.ZERO, 3.5)
	_blob(rig, torso, Vector3(0.0, 0.345, 0.0), Vector3(0.41, 0.255, 0.3), stone, Vector3.ZERO, 4.0)
	_blob(rig, torso, Vector3(0.0, 0.165, 0.0), Vector3(0.418, 0.05, 0.308), belt, Vector3.ZERO, 4.0)
	_blob(rig, torso, Vector3(0.0, 0.165, 0.305), Vector3(0.05, 0.05, 0.02), gold, Vector3.ZERO, 3.0)
	# 胸口金飾：菱形框裡一顆埋火。
	_blob(rig, torso, Vector3(0.0, 0.395, 0.298), Vector3(0.09, 0.09, 0.03), gold, Vector3.ZERO, 1.2)
	_blob(rig, torso, Vector3(0.0, 0.395, 0.318), Vector3(0.036, 0.036, 0.02), fire)
	_blob(rig, torso, Vector3(0.0, 0.36, -0.295), Vector3(0.03, 0.17, 0.02), dark, Vector3.ZERO, 3.0)

	# 頭盔：深色眼縫裡兩顆上挑的橘眼，淡金雙角，頭頂青苔。背面沒有眼睛。
	var head := _joint(rig, torso, "head", Vector3(0.0, 0.6, 0.0))
	_blob(rig, head, Vector3(0.0, 0.245, 0.0), Vector3(0.36, 0.262, 0.31), stone, Vector3.ZERO, 4.0)
	_blob(rig, head, Vector3(0.0, 0.215, 0.215), Vector3(0.262, 0.105, 0.11), ink, Vector3.ZERO, 4.0)
	_blob(rig, head, Vector3(0.0, 0.405, 0.3), Vector3(0.032, 0.032, 0.02), gold)
	_blob(rig, head, Vector3(0.0, 0.5, 0.0), Vector3(0.3, 0.075, 0.262), moss, Vector3.ZERO, 2.6)
	var sprout := _turned("sprout", [0, 0.0, 0.03, 0.0, 0.024, 0.04, 0, 0.1], 10)
	for item: Array in [[-0.12, 0.02, 1.0], [0.03, -0.03, 1.4], [0.15, 0.04, 0.8]]:
		_put(rig, head, sprout, Vector3(item[0], 0.555, item[1]), moss, Vector3.ZERO, Vector3.ONE * item[2])
	var spur := [0, 0.0, 0.078, 0.0, 0.074, 0.05, 0.05, 0.2, 0.018, 0.33, 0, 0.365]
	for s: float in SIDES:
		_blob(rig, head, Vector3(s * 0.115, 0.215, 0.322), Vector3(0.072, 0.05, 0.02), fire, Vector3(0, 0, s * 14.0), 3.0)
		_put(rig, head, _bent("horn_r" if s < 0.0 else "horn_l", spur, s * 0.55, 0.03, 0.365),
			Vector3(s * 0.265, 0.44, 0.0), horn, Vector3(0, 0, -s * 38.0))

	# 手臂：深色關節、青苔肩甲（破甲後消失）、套著金環的大拳頭。
	for s: float in SIDES:
		var side := "r" if s < 0.0 else "l"
		var arm := _joint(rig, torso, "arm_" + side, Vector3(s * 0.545, 0.47, 0.0))
		_blob(rig, arm, Vector3.ZERO, Vector3(0.15, 0.14, 0.15), dark)
		_blob(rig, arm, Vector3(s * 0.06, -0.2, 0.01), Vector3(0.125, 0.14, 0.135), dark, Vector3.ZERO, 3.0)
		_blob(rig, arm, Vector3(s * 0.085, -0.41, 0.04), Vector3(0.172, 0.235, 0.192), stone, Vector3.ZERO, 4.0)
		_blob(rig, arm, Vector3(s * 0.085, -0.285, 0.04), Vector3(0.18, 0.034, 0.2), gold, Vector3.ZERO, 4.0)
		_blob(rig, arm, Vector3(s * 0.085, -0.335, 0.04), Vector3(0.178, 0.022, 0.198), belt, Vector3.ZERO, 4.0)
		var mantle := _joint(rig, arm, "mantle_" + side, Vector3(s * 0.07, 0.03, 0.0))
		_blob(rig, mantle, Vector3.ZERO, Vector3(0.238, 0.172, 0.25), stone, Vector3.ZERO, 3.5)
		_blob(rig, mantle, Vector3(0.0, 0.135, 0.0), Vector3(0.205, 0.07, 0.215), moss, Vector3.ZERO, 2.6)
		_blob(rig, mantle, Vector3(0.0, -0.085, 0.0), Vector3(0.244, 0.03, 0.256), gold, Vector3.ZERO, 3.5)


static func _watcher(rig: Rig, frost: bool) -> void:
	var shell := _toon(Color("#27467a") if frost else Color("#402837"), {
		"top": Color("#4f77ad") if frost else Color("#6b4656"), "span": Vector2(-0.7, 0.9),
		"gloss": 0.3, "shine": 20.0, "rim": 0.35})
	var dark := _toon(Color("#223a63") if frost else Color("#2a1926"))
	var guard := _toon(Color("#b4def0") if frost else Color("#ea7b36"), {"gloss": 0.7, "glow": 0.12})
	var iris := _toon(Color("#2a98e6") if frost else Color("#f5781f"), {
		"top": Color("#79d6ff") if frost else Color("#ffb955"), "span": Vector2(-0.4, 0.9),
		"glow": 0.6 if frost else 0.75, "ink": false})
	var pupil := _toon(Color("#161c2b"), {"ink": false})
	var white := _toon(Color("#ffffff"), {"glow": 0.8, "ink": false})
	var gold := _toon(Color("#dfa24e"), {"gloss": 0.9, "shine": 30.0, "rim": 0.6})
	var rivet := _toon(Color("#ea7b36"), {"glow": 0.5, "ink": false})

	var core := _joint(rig, rig, "core", Vector3(0.0, 0.95, 0.0))
	_blob(rig, core, Vector3.ZERO, Vector3(0.33, 0.33, 0.31), shell)
	_put(rig, core, _torus(0.215, 0.052), Vector3(0.0, 0.0, 0.215), guard, Vector3(90.0, 0, 0))
	var eye := _joint(rig, core, "iris", Vector3(0.0, 0.0, 0.238))
	rig.beacons.append(_blob(rig, eye, Vector3.ZERO, Vector3(0.172, 0.172, 0.085), iris))
	_blob(rig, eye, Vector3(0.0, 0.0, 0.082), Vector3(0.024, 0.105, 0.018), pupil)
	_blob(rig, eye, Vector3(0.05, 0.065, 0.07), Vector3(0.022, 0.028, 0.012), white)
	_blob(rig, core, Vector3(0.0, 0.335, 0.04), Vector3(0.035, 0.035, 0.03), gold)
	# 背面只有一顆鉚釘，沒有眼睛。
	_blob(rig, core, Vector3(0.0, 0.0, -0.305), Vector3(0.035, 0.035, 0.02), rivet)
	_put(rig, core, _turned("tail", [0, 0.0, 0.085, 0.0, 0.075, 0.05, 0.03, 0.2, 0, 0.25], 16),
		Vector3(0.0, -0.27, 0.0), dark, Vector3(180.0, 0, 0))
	var ear := _turned("ear", [0, 0.0, 0.075, 0.0, 0.07, 0.03, 0.03, 0.14, 0, 0.17], 16)
	for s: float in SIDES:
		_put(rig, core, ear, Vector3(s * 0.165, 0.275, 0.0), dark, Vector3(0, 0, -s * 22.0))
	_lamp(rig, core, Vector3(0.0, -0.3, 0.75), Color("#7fdcff") if frost else Color("#ff9a3d"), 0.0, 0.6, 2.6)

	for s: float in SIDES:
		var side := "r" if s < 0.0 else "l"
		if frost:
			# 每側三片切面冰晶：斜上、正側、斜下。
			var ice := _toon(Color("#46a9e2"), {"top": Color("#a4e3fa"), "span": Vector2(-1.0, 1.0),
				"gloss": 0.8, "shine": 16.0, "glow": 0.18, "edge": 0.45, "rim": 0.5, "ink": false})
			var shard := _mesh("gem_shard", func() -> Mesh: return Kit.gem(6, -0.55).bake(true))
			var blades := [[48.0, 0.44], [2.0, 0.6], [-42.0, 0.42]]
			for i in blades.size():
				var lift := deg_to_rad(blades[i][0])
				var dir := Vector2(s * cos(lift), sin(lift))
				var wing := _joint(rig, core, "wing_%s%d" % [side, i], Vector3(dir.x * 0.27, dir.y * 0.27, -0.03),
					Vector3(0, 0, rad_to_deg(atan2(-dir.x, dir.y))))
				var length: float = blades[i][1]
				_put(rig, wing, shard, Vector3(0.0, length * 0.5, 0.0), ice, Vector3.ZERO,
					Vector3(0.075, length * 0.5, 0.045))
		else:
			# 厚重的爐殼翼，正面三道爐火縫。
			var plate := _toon(Color("#40283a"), {"top": Color("#6b4253"), "span": Vector2(-0.8, 0.9)})
			var ridge := _toon(Color("#8e4836"))
			var fire := _toon(Color("#ff6a1c"), {"glow": 2.6, "ink": false})
			var wing := _joint(rig, core, "wing_%s0" % side, Vector3(s * 0.27, 0.02, -0.03))
			var tilt := Vector3(0, 0, s * 10.0)
			_blob(rig, wing, Vector3(s * 0.31, 0.03, 0.0), Vector3(0.3, 0.225, 0.062), plate, tilt, 3.5)
			_blob(rig, wing, Vector3(s * 0.27, 0.235, 0.0), Vector3(0.27, 0.04, 0.07), ridge, tilt, 3.0)
			for k: float in [-0.105, 0.0, 0.105]:
				_blob(rig, wing, Vector3(s * (0.33 - k * 0.17), 0.03 + k, 0.058),
					Vector3(0.135 - absf(k) * 0.3, 0.02, 0.02), fire, tilt, 4.0)
