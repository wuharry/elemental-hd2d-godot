class_name FoliageField
extends RefCounted
## 花草：依區塊建立 MultiMesh，讓主鏡頭和反射探針各面能剔除視錐外的植被。
## 每株是兩片交叉的面片，大小固定 0.5 公尺（16px → 32 px／公尺，BLUEPRINT A1）。

const AREA := Rect2(-36.0, -22.0, 72.0, 48.0)
const TILE_SIZE := 12.0
const CARD_MARGIN := 0.6
const RouteFlora := preload("res://src/world/route_flora.gd")


static func build(def: SceneDef, extra_flower_spots: Array[Vector3]) -> Node3D:
	return instantiate_tiles(def, sample(def, extra_flower_spots))


## 只計算資料，不建算繪物件。保留草、花和房屋花槽原本的種植順序及亂數序列。
static func sample(def: SceneDef, extra_flower_spots: Array[Vector3]) -> Array:
	var GRASS_COUNT: int = def.grass_count
	var FLOWER_COUNT: int = def.flower_count
	var tints: Array = def.grass_tints
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261117
	var area := AREA
	if def.play_half.x > 30.0 or def.play_half.y > 19.0:
		var ax := def.play_half.x + 7.0
		var az_back := def.play_half.y + 4.0
		var az_front := def.play_half.y + 6.0
		area = Rect2(-ax, -az_back, ax * 2.0, az_back + az_front)

	# --- 草 ---
	var grass_xf: Array[Transform3D] = []
	var grass_col: Array[Color] = []
	var grass_var: Array[float] = []
	var tries := 0
	while grass_xf.size() < GRASS_COUNT and tries < GRASS_COUNT * 4:
		tries += 1
		var p := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		if not def.can_grow(p):
			continue
		# 靠近路邊稀一點，草地中央密
		if rng.randf() > def.grow_density(p):
			continue
		var patch := _patch(p, 0.09, 3.1)
		grass_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, 0.0, p.y)))
		var c: Color = (tints[0] as Color).lerp(tints[1], patch)
		c = c.lerp(tints[2], _patch(p, 0.05, 9.7) * 0.3)
		grass_col.append(c * rng.randf_range(0.88, 1.06))
		grass_var.append(float(rng.randi() % 2))
	var verges: Array[RouteFlora] = []
	if GRASS_COUNT > 0 or FLOWER_COUNT > 0:
		for edge: Dictionary in RouteFlora.Biome.routes(def):
			verges.append(RouteFlora.new(def, edge))
	var grass := _tiles(grass_xf, grass_col, grass_var, verges, def.grass_atlas, false, grass_xf.size())

	# --- 花：成片出現，而不是平均撒 ---
	var flower_xf: Array[Transform3D] = []
	var flower_col: Array[Color] = []
	var flower_var: Array[float] = []
	tries = 0
	while flower_xf.size() < FLOWER_COUNT and tries < FLOWER_COUNT * 30:
		tries += 1
		var p := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		if not def.can_grow(p):
			continue
		var bed := _patch(p, 0.16, 5.5)
		var near_path := def.dirt_at(p)
		if bed < 0.56 and near_path < 0.12:
			continue
		# 每片花床以一兩種顏色為主
		var kind := int(_patch(p, 0.07, 21.3) * 3.99)
		if rng.randf() < 0.3:
			kind = rng.randi() % 4
		flower_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, 0.0, p.y)))
		flower_col.append(Color.WHITE * rng.randf_range(0.92, 1.05))
		flower_var.append(float(kind))
	var wildflowers := flower_xf.size()
	for spot in extra_flower_spots:
		flower_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), spot))
		flower_col.append(Color.WHITE)
		flower_var.append(float(rng.randi() % 4))
	return [grass, _tiles(flower_xf, flower_col, flower_var, verges, def.flower_atlas, true, wildflowers)]


static func instantiate_tiles(_def: SceneDef, tiles: Array) -> Node3D:
	var root := Node3D.new()
	var mesh := _cross_mesh(0.5, 0.5)
	_add_tiles(root, mesh, 2.0, tiles[0], 0.11)
	_add_tiles(root, mesh, 4.0, tiles[1], 0.08)
	return root


## 低頻雜訊 0..1，用來決定草色與花床位置（跟貼圖產生器無關，只在擺放時用）。
## 場景檔要讓草成叢分布時用這個（同一個低頻雜訊，0..1）。
static func patch(p: Vector2, freq: float, offset: float) -> float:
	return _patch(p, freq, offset)


static func _patch(p: Vector2, freq: float, offset: float) -> float:
	var v := sin(p.x * freq * 6.0 + offset) * cos(p.y * freq * 5.0 - offset * 1.7)
	v += sin((p.x + p.y) * freq * 3.3 + offset * 2.3) * 0.6
	v += sin((p.x - p.y * 1.3) * freq * 9.1 - offset) * 0.3
	return clampf(v / 3.8 + 0.5, 0.0, 1.0)


static func _tiles(xfs: Array[Transform3D], colors: Array[Color], variants: Array[float],
		verges: Array[RouteFlora], atlas: String, flower: bool, wild_count: int) -> Array:
	var tiles := {}
	for i in xfs.size():
		var at := xfs[i].origin
		var cell := Vector2i(floori(at.x / TILE_SIZE), floori(at.z / TILE_SIZE))
		if not tiles.has(cell):
			tiles[cell] = []
		tiles[cell].append(i)

	# 只有路口所在的區塊需要逐株判斷。花槽不參與變化，抽掉幾株也不影響全區亂數。
	var result := []
	for cell: Vector2i in tiles:
		var rect := Rect2(Vector2(cell) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
		var nearby: Array[RouteFlora] = []
		for verge in verges:
			if verge.bounds.intersects(rect):
				nearby.append(verge)
		var indices: Array = tiles[cell]
		if nearby.is_empty():
			result.append(_tile(indices, xfs, colors, variants, atlas))
			continue
		var groups := {}
		for i: int in indices:
			var species := atlas
			if i < wild_count:
				var pos := xfs[i].origin
				var p := Vector2(pos.x, pos.z)
				for verge in nearby:
					if verge.bounds.has_point(p):
						species = verge.species(p, i, colors, variants, flower)
						break
			if species.is_empty():
				continue
			if not groups.has(species):
				groups[species] = []
			groups[species].append(i)
		for species: String in groups:
			result.append(_tile(groups[species], xfs, colors, variants, species))
	return result


## MultiMesh 每筆為 3 × 4 列優先矩陣、RGBA 和四個自訂欄位，整塊一次上傳。
static func _tile(indices: Array, xfs: Array[Transform3D], colors: Array[Color], variants: Array[float],
		atlas: String) -> Array:
	var bounds := AABB(xfs[indices[0]].origin, Vector3.ZERO)
	var buffer := PackedFloat32Array()
	for i: int in indices:
		var xf := xfs[i]
		var p := xf.origin
		var c := colors[i]
		bounds = bounds.expand(p)
		buffer.append_array(PackedFloat32Array([
			xf.basis.x.x, 0, xf.basis.z.x, p.x, 0, 1, 0, p.y, xf.basis.x.z, 0, xf.basis.z.z, p.z,
			c.r, c.g, c.b, c.a, variants[i], 0, 0, 0]))
	return [bounds.grow(CARD_MARGIN), buffer, atlas]


static func _add_tiles(parent: Node3D, mesh: Mesh, cols: float, tiles: Array, wind: float) -> void:
	var materials: Dictionary[String, ShaderMaterial] = {}
	for tile: Array in tiles:
		var species: String = tile[2]
		if not materials.has(species):
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/foliage_card.gdshader")
			mat.set_shader_parameter("atlas", Mats.tex(species))
			mat.set_shader_parameter("cols", cols)
			mat.set_shader_parameter("wind", wind)
			materials[species] = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		var buffer: PackedFloat32Array = tile[1]
		mm.instance_count = buffer.size() / 20
		mm.buffer = buffer
		# 保留交叉面片的高度與最強雨風位移，避免格子邊緣的花草跳出畫面。
		mm.custom_aabb = tile[0]

		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = materials[species]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		AmbientLife.tag(instance, "wind")
		parent.add_child(instance)


## 兩片交叉的直立面片，原點在底部中央。
static func _cross_mesh(w: float, h: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for q in 2:
		var dir := Vector3(1, 0, 0) if q == 0 else Vector3(0, 0, 1)
		var base := verts.size()
		verts.append(-dir * w * 0.5)
		verts.append(dir * w * 0.5)
		verts.append(dir * w * 0.5 + Vector3(0, h, 0))
		verts.append(-dir * w * 0.5 + Vector3(0, h, 0))
		uvs.append(Vector2(0, 1))
		uvs.append(Vector2(1, 1))
		uvs.append(Vector2(1, 0))
		uvs.append(Vector2(0, 0))
		for i in 4:
			normals.append(Vector3.UP)
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
