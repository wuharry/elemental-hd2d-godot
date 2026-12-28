extends TownPieces
## 旅店客房的兩件可施法家具。原點在地面，爐門與盥洗架正面都朝 +Z。


static func stove(chimney_height := 4.65) -> Node3D:
	var root := Node3D.new()
	var basalt := Mats.tri("flagstone", Color("#a59787"))
	var iron := Mats.metal(Color("#53515a"))
	var soot := paint(Color("#261f24"))
	var brass := Mats.metal(Color("#efb963"))
	# 連續石座前緣接落灰，背面豎起耐火磚，和木牆隔開。
	Build.box(root, Vector3(1.6, 0.14, 1.3), Vector3(0, 0.07, 0), basalt)
	Build.box(root, Vector3(1.46, 1.66, 0.15), Vector3(0, 0.97, -0.565), Mats.tri("brick", Color("#c58b72")))
	Build.box(root, Vector3(1.52, 0.11, 0.21), Vector3(0, 1.85, -0.54), basalt)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			Build.box(root, Vector3(0.15, 0.23, 0.15), Vector3(side * 0.43, 0.245, end * 0.31), iron)
		Build.box(root, Vector3(0.165, 0.86, 0.85), Vector3(side * 0.48, 0.93, 0), iron)
		Build.box(root, Vector3(0.052, 0.84, 0.055), Vector3(side * 0.51, 0.93, 0.426), brass)
	Build.box(root, Vector3(1.18, 0.23, 0.92), Vector3(0, 0.455, 0), iron)
	Build.box(root, Vector3(0.81, 0.8, 0.12), Vector3(0, 0.93, -0.36), soot)
	Build.box(root, Vector3(1.22, 0.13, 0.94), Vector3(0, 1.365, 0), iron)
	Build.box(root, Vector3(1.16, 0.046, 0.89), Vector3(0, 1.454, 0), brass)
	Build.box(root, Vector3(1.08, 0.055, 0.84), Vector3(0, 1.5, 0), iron)
	# 下層灰匣與進氣孔，上層帶鉸鍊的格柵爐門。熄火時仍能看見炭化的柴。
	Build.box(root, Vector3(0.89, 0.17, 0.07), Vector3(0, 0.46, 0.46), soot)
	for i in 7:
		Build.box(root, Vector3(0.05, 0.11, 0.034), Vector3((i - 3) * 0.11, 0.46, 0.5), iron)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.72, 0.11, 0.14), Vector3(0, 0.625, 0.12 + side * 0.113), _wood(Color("#412c27")), Vector3(0, side * 7, 0))
		Build.box(root, Vector3(0.93, 0.07, 0.073), Vector3(0, 0.933 + side * 0.346, 0.421), iron)
		Build.box(root, Vector3(0.084, 0.138, 0.09), Vector3(-0.423, 0.93 + side * 0.265, 0.458), brass)
		Build.box(root, Vector3(0.042, 0.65, 0.05), Vector3(side * 0.197, 0.933, 0.423), iron)
	Build.box(root, Vector3(0.09, 0.08, 0.14), Vector3(0.41, 0.93, 0.47), iron)
	Build.box(root, Vector3(0.07, 0.24, 0.065), Vector3(0.41, 0.86, 0.556), brass)
	_flue(root, iron, brass, soot, chimney_height)
	var body := Build.collider(root, Vector3(1.56, 1.53, 1.24), Vector3(0, 0.765, 0))
	_firebox(root, body, chimney_height)
	return root


static func _flue(root: Node3D, iron: Material, brass: Material, soot: Material, height: float) -> void:
	# 爐頂接煙管，穿過屋頂的套筒留有出煙口。
	var length := height - 1.52 - 0.09
	Build.box(root, Vector3(0.29, length, 0.29), Vector3(0, 1.52 + length * 0.5, -0.29), iron)
	for i in 4:
		var y := lerpf(1.59, height - 0.36, i / 3.0)
		Build.box(root, Vector3(0.36, 0.105, 0.36), Vector3(0, y, -0.29), brass)
	Build.box(root, Vector3(0.44, 0.21, 0.44), Vector3(0, height - 0.195, -0.29), iron)
	Build.box(root, Vector3(0.3, 0.02, 0.3), Vector3(0, height - 0.087, -0.29), soot)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.5, 0.09, 0.1), Vector3(0, height - 0.045, -0.29 + side * 0.2), iron)
		Build.box(root, Vector3(0.1, 0.09, 0.3), Vector3(side * 0.2, height - 0.045, -0.29), iron)


static func _firebox(root: Node3D, body: StaticBody3D, chimney_height: float) -> void:
	var glow := Build.hearth(root, body, Vector3(0, 0.65, 0.19), 0.68) as Build.HearthGlow
	# 共用壁爐火焰，縮小火舌與火星的活動範圍，避免穿出鑄鐵爐蓋。
	for i in glow.flames.size():
		var flame := glow.flames[i]
		(flame.mesh as BoxMesh).size = Vector3(0.77, 0.71, 0.016)
		flame.position.y = 0.943
		flame.rotation_degrees.y = 19.0 if i == 0 else -25.0
	for child in glow.get_children():
		if child is GPUParticles3D:
			child.amount = 11
			child.lifetime = 0.42
			(child.draw_pass_1 as BoxMesh).size = Vector3.ONE * 0.087
			var sparks := child.process_material as ParticleProcessMaterial
			sparks.emission_box_extents = Vector3(0.23, 0.025, 0.065)
			sparks.initial_velocity_min = 0.66
			sparks.initial_velocity_max = 1.2
	for i in 5:
		Build.box(glow, Vector3(0.12, 0.07, 0.12), Vector3((i - 2) * 0.147, 0.64 + 0.03 * (i % 2), 0.31), Mats.altar_energy(Color("#ff7721"), 1.6))
	var smoke := AmbientLife.smoke(Vector3(0, chimney_height, -0.29))
	smoke.amount = 5
	smoke.lifetime = 1.75
	smoke.preprocess = 1.75
	(smoke.draw_pass_1 as BoxMesh).size = Vector3.ONE * 0.15
	glow.add_child(smoke)
	var preset: Dictionary = TimeOfDay.PRESETS.guest_stove
	var light := OmniLight3D.new()
	light.set_script(preload("res://src/world/flicker_light.gd"))
	light.set("base_energy", preset.energy)
	light.light_color = preset.color
	light.omni_range = preset.range
	light.light_volumetric_fog_energy = preset.fog
	light.shadow_enabled = true
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.position = Vector3(0, 0.91, 0.58)
	glow.add_child(light)


static func washstand() -> Node3D:
	var root := Node3D.new()
	var walnut := _wood(WOOD_DARK)
	var oak := _wood()
	var ivory := paint(CREAM)
	var blue := paint(Color("#236b85"))
	var brass := Mats.metal(GOLD)
	Build.box(root, Vector3(1.45, 0.1, 0.8), Vector3(0, 0.825, 0), oak)
	Build.box(root, Vector3(1.28, 0.15, 0.58), Vector3(0, 0.705, 0), walnut)
	Build.box(root, Vector3(1.27, 0.07, 0.59), Vector3(0, 0.23, 0), oak)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.112, 0.8, 0.112), Vector3(side * 0.615, 0.4, 0.298), walnut)
		Build.box(root, Vector3(0.112, 1.76, 0.11), Vector3(side * 0.615, 0.88, -0.31), walnut)
		Build.box(root, Vector3(0.14, 0.07, 0.14), Vector3(side * 0.615, 1.765, -0.31), brass)
		Build.box(root, Vector3(0.56, 0.12, 0.064), Vector3(side * 0.305, 0.702, 0.32), oak)
		Build.box(root, Vector3(0.086, 0.062, 0.069), Vector3(side * 0.305, 0.702, 0.373), brass)
	# 下層疊巾，後柱間的橫桿懸一條帶靛青織邊的面巾。
	for i in 3:
		Build.box(root, Vector3(0.61, 0.092, 0.46), Vector3(-0.167 + 0.035 * (i % 2), 0.311 + i * 0.092, 0.018), blue if i == 1 else ivory)
	Build.box(root, Vector3(1.22, 0.059, 0.059), Vector3(0, 1.67, -0.31), brass)
	Build.box(root, Vector3(0.48, 0.054, 0.139), Vector3(-0.24, 1.723, -0.31), ivory)
	Build.box(root, Vector3(0.48, 0.49, 0.048), Vector3(-0.24, 1.454, -0.263), ivory)
	Build.box(root, Vector3(0.48, 0.33, 0.048), Vector3(-0.24, 1.538, -0.355), ivory)
	for y: float in [1.264, 1.334]:
		Build.box(root, Vector3(0.481, 0.036, 0.014), Vector3(-0.24, y, -0.238), blue)
	_pitcher(root, ivory, blue)
	var body := Build.collider(root, Vector3(1.43, 1.31, 0.79), Vector3(0, 0.655, 0))
	_basin(root, body, ivory, blue)
	return root


static func _pitcher(root: Node3D, ivory: Material, blue: Material) -> void:
	# 陶壺口內凹，壺嘴朝盆，壺把留出握取空間。
	Build.box(root, Vector3(0.265, 0.07, 0.25), Vector3(0.395, 0.91, 0), blue)
	Build.box(root, Vector3(0.324, 0.29, 0.31), Vector3(0.395, 1.09, 0), ivory)
	Build.box(root, Vector3(0.337, 0.068, 0.323), Vector3(0.395, 1.135, 0), blue)
	Build.box(root, Vector3(0.197, 0.136, 0.19), Vector3(0.395, 1.303, 0), ivory)
	Build.box(root, Vector3(0.257, 0.05, 0.229), Vector3(0.395, 1.396, 0), blue)
	Build.box(root, Vector3(0.152, 0.009, 0.147), Vector3(0.395, 1.424, 0), paint(IRON))
	Build.prism(root, Vector3(0.118, 0.109, 0.1), Vector3(0.259, 1.367, 0), ivory, Vector3(0, 0, 180))
	for y: float in [1.017, 1.206]:
		Build.box(root, Vector3(0.163, 0.044, 0.057), Vector3(0.622, y, 0), ivory)
	Build.box(root, Vector3(0.047, 0.23, 0.057), Vector3(0.68, 1.111, 0), ivory)


static func _basin(root: Node3D, body: StaticBody3D, ivory: Material, blue: Material) -> void:
	var center := Vector3(-0.224, 1.076, 0.069)
	Build.box(root, Vector3(0.682, 0.09, 0.465), center + Vector3.DOWN * 0.156, blue)
	Build.box(root, Vector3(0.78, 0.084, 0.531), center + Vector3.DOWN * 0.07, ivory)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.85, 0.101, 0.062), center + Vector3(0, 0, side * 0.264), ivory)
		Build.box(root, Vector3(0.06, 0.101, 0.468), center + Vector3(side * 0.395, 0, 0), ivory)
	var station := ShopStation.attach(root, body, "washstand", center, 0.65, {
		Elements.Type.ICE: "frozen", Elements.Type.FIRE: "water", Elements.Type.WATER: "water",
	}, "water")
	# 盆裡只有水紋映窗，留到結冰後才讓晶簇發亮。
	var pool := Node3D.new()
	Build.box(pool, Vector3(0.734, 0.051, 0.469), center, Mats.emissive(Color("#267899"), 0.17))
	var ripples := Ripples.new()
	pool.add_child(ripples)
	var glint := Mats.emissive(Color("#81ccd7"), 0.23)
	Build.box(ripples, Vector3(0.154, 0.008, 0.042), center + Vector3(-0.126, 0.027, 0.091), glint)
	Build.box(ripples, Vector3(0.071, 0.008, 0.034), center + Vector3(-0.068, 0.027, 0.029), glint)
	Build.box(ripples, Vector3(0.115, 0.008, 0.039), center + Vector3(0.151, 0.027, -0.113), glint)
	station.add_variant("water", pool)
	var frozen := Node3D.new()
	station.add_variant("frozen", frozen)
	var frost := Mats.emissive(Color("#baedff"), 0.41)
	Build.box(frozen, Vector3(0.764, 0.093, 0.49), center + Vector3.UP * 0.017, frost)
	var crystals := Node3D.new()
	frozen.add_child(crystals)
	for side: int in [-1, 0, 1]:
		var size := Vector3(0.25, 0.48 - 0.16 * absf(side), 0.169)
		var pos := center + Vector3(side * 0.207, size.y * 0.5, 0.097 * side)
		Build.prism(crystals, size, pos, Mats.altar_ice(size), Vector3(0, 18 + side * 21, -side * 21))
	for i in 3:
		var drop := 0.123 + 0.051 * i
		Build.prism(frozen, Vector3(0.075, drop, 0.093), center + Vector3(0.259 - 0.093 * i, 0.065 - drop * 0.5, 0.288), frost, Vector3(0, 0, 180))
	station.changed.connect(func(mode: String):
		if mode == "frozen":
			crystals.position.y = -0.29
			crystals.create_tween().tween_property(crystals, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


class Ripples extends Node3D:
	var elapsed := 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			elapsed += delta
			position.x = roundf(sin(elapsed * 1.8) * 2.0) / 32.0
			position.z = roundf(sin(elapsed * 2.3)) / 32.0
