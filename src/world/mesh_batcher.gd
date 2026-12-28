class_name MeshBatcher
extends RefCounted
## 只合併靜態 primitive 網格；碰撞、燈、粒子、帶腳本的動態子樹仍留在原處。
## 依材質與空間格分批，避免整張地圖共用一個無法有效裁切的大包圍盒。

const CUSTOM_FORMAT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)


var _root: Node3D
var _cell_size: float
var _grid_offset: Vector2
var _edges: Array[Vector3] = []
var _nodes: Array[Node3D] = []
var _transforms: Array[Transform3D] = []
var _groups := {}
var _batches: Array[Dictionary] = []
var _installed := 0
var _sources := 0
var _unit_box: Array
var _unit_quad: Array


func _init(root: Node3D, cell_size: float, centered: bool) -> void:
	assert(cell_size > 0.0)
	_root = root
	# 窗、燈罩等共用標準材質，依它們落在分界哪一側分批，才能單獨藏起門外的舊佈景。
	if root is GameWorld:
		for action: String in root.def.interactions:
			if root.def.is_walk_exit(action):
				var n: Vector2 = root.def.exit_normal(action)
				_edges.append(Vector3(n.x, n.y, n.dot(root.def.exit_point(action))))
	_cell_size = cell_size
	_grid_offset = Vector2.ONE * cell_size * 0.5 if centered else Vector2.ZERO
	_nodes.append(root)
	_transforms.append(Transform3D.IDENTITY)


## 啟動和單獨合批走同一組步驟。預載時 collect / install 可分幀完成。
static func batch(root: Node3D, cell_size: float = 24.0, centered: bool = false) -> Dictionary:
	var job := MeshBatcher.new(root, cell_size, centered)
	job.collect()
	for i in job.batch_count():
		job.bake(i)
	job.install()
	return root.get_meta("mesh_batch_stats")


func collect(deadline_usec := 0) -> bool:
	while not _nodes.is_empty():
		if deadline_usec and Time.get_ticks_usec() >= deadline_usec:
			return false
		var node: Node3D = _nodes.pop_back()
		var transform: Transform3D = _transforms.pop_back()
		if node != _root:
			if node.get_script() != null or not node.visible or node.top_level:
				continue
			transform *= node.transform
			if not transform.basis.get_scale().is_equal_approx(Vector3.ONE):
				continue
		if node is MeshInstance3D:
			_collect_mesh(node, transform, _groups, _cell_size, _grid_offset)
		# 反向放入堆疊，維持原有深度優先走訪和頂點順序。
		for i in range(node.get_child_count() - 1, -1, -1):
			var child := node.get_child(i)
			if child is Node3D:
				_nodes.append(child)
				_transforms.append(transform)
	for group: Dictionary in _groups.values():
		if group.sources.size() >= 2:
			_batches.append(group)
	_groups.clear()
	return true


func batch_count() -> int:
	return _batches.size()


## 不同批次各自寫入私有陣列，背景工作不碰節點、材質或 RenderingServer。
func bake(index: int) -> void:
	var group := _batches[index]
	group.arrays = _merge(group)


func install(deadline_usec := 0) -> bool:
	while _installed < _batches.size():
		if deadline_usec and Time.get_ticks_usec() >= deadline_usec:
			return false
		var group := _batches[_installed]
		_root.add_child(_instantiate(group))
		for source: Dictionary in group.sources:
			(source.node as MeshInstance3D).free()
		_sources += group.sources.size()
		group.clear()
		_installed += 1
	_root.set_meta("mesh_batch_stats", {"sources": _sources, "batches": _installed})
	return true


func _collect_mesh(node: MeshInstance3D, transform: Transform3D, groups: Dictionary, cell_size: float, grid_offset: Vector2) -> void:
	if not (node.mesh is BoxMesh or node.mesh is PrismMesh or node.mesh is QuadMesh):
		return
	if node.get_child_count() > 0 or node.material_overlay != null or node.transparency != 0.0:
		return
	if node.visibility_range_begin != 0.0 or node.visibility_range_end != 0.0:
		return
	var source := node.get_active_material(0)
	if source == null or source.next_pass != null:
		return
	var kind: String = source.get_meta("batch_kind", "plain")
	var material: Material = source
	if source is ShaderMaterial:
		if kind != "foliage":
			return
		material = Mats.batched_foliage(String(source.get_meta("foliage_tex", "leaves")))
	elif source is StandardMaterial3D:
		var standard := source as StandardMaterial3D
		if standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or standard.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or standard.grow:
			return
		if standard.uv1_triplanar:
			if kind != "triplanar" or standard.emission_enabled or standard.uv1_world_triplanar:
				return
			material = Mats.batched_tri(standard)
	else:
		return
	var cell := Vector2i(floori((transform.origin.x + grid_offset.x) / cell_size), floori((transform.origin.z + grid_offset.y) / cell_size))
	var key := "%d:%s:%d:%d:%d" % [material.get_instance_id(), cell, node.layers, node.cast_shadow, node.gi_mode]
	if kind == "plain" and not _edges.is_empty():
		var side := 0
		for edge in _edges:
			var depth := edge.x * transform.origin.x + edge.y * transform.origin.z
			side = side * 2 + int(depth > edge.z)
		key += ":%d" % side
	if not groups.has(key):
		groups[key] = {"material": material, "kind": kind, "sources": [], "origin": Vector3(cell.x * cell_size - grid_offset.x, 0.0, cell.y * cell_size - grid_offset.y)}
	var color := Color.WHITE
	var sway := 0.0
	if kind == "triplanar":
		color = (source as StandardMaterial3D).albedo_color.srgb_to_linear()
	elif kind == "foliage":
		color = (source as ShaderMaterial).get_shader_parameter("tint")
		color = color.srgb_to_linear()
		sway = float((source as ShaderMaterial).get_shader_parameter("sway"))
	# 未細分的方塊和正面貼片各自共用法線、切線、UV 和索引。斜屋頂仍需各自的法線。
	var box := node.mesh as BoxMesh
	var quad := node.mesh as QuadMesh
	var data: Array
	var size := Vector3.ONE
	if box and not box.flip_faces and box.subdivide_width == 0 and box.subdivide_depth == 0 and box.subdivide_height == 0:
		if _unit_box.is_empty():
			_unit_box = BoxMesh.new().get_mesh_arrays()
		data = _unit_box
		size = box.size
	elif quad and not quad.flip_faces and quad.orientation == PlaneMesh.FACE_Z and quad.center_offset == Vector3.ZERO \
			and quad.subdivide_width == 0 and quad.subdivide_depth == 0:
		if _unit_quad.is_empty():
			_unit_quad = QuadMesh.new().get_mesh_arrays()
		data = _unit_quad
		size = Vector3(quad.size.x, quad.size.y, 1)
	else:
		data = (node.mesh as PrimitiveMesh).get_mesh_arrays()
	(groups[key]["sources"] as Array).append({"node": node, "transform": transform,
		"data": data, "size": size, "color": color, "sway": sway})


static func _merge(group: Dictionary) -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var centers := PackedFloat32Array()
	var local_positions := PackedFloat32Array()
	var local_normals := PackedFloat32Array()
	var binormals := PackedFloat32Array()
	var origin: Vector3 = group["origin"]
	var kind: String = group["kind"]
	for item: Dictionary in group["sources"]:
		var transform: Transform3D = item["transform"]
		transform.origin -= origin
		var src: Array = item.data
		var src_v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var src_n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var src_t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		var src_uv: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
		var src_i: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		var color: Color = item.color
		var sway: float = item.sway
		var size: Vector3 = item.size
		var base := vertices.size()
		for i in src_v.size():
			var normal := src_n[i]
			var tangent := Vector3(src_t[i * 4], src_t[i * 4 + 1], src_t[i * 4 + 2])
			var sign_w := src_t[i * 4 + 3]
			var binormal := normal.cross(tangent) * sign_w
			if kind == "triplanar":
				var n := normal.abs()
				tangent = Vector3(n.y + n.z, 0.0, -n.x).normalized()
				binormal = Vector3(0.0, n.x + n.z, -n.y).normalized()
			tangent = (transform.basis * tangent).normalized()
			binormal = (transform.basis * binormal).normalized()
			var local := src_v[i] * size
			vertices.append(transform * local)
			normals.append((transform.basis * normal).normalized())
			tangents.append_array(PackedFloat32Array([tangent.x, tangent.y, tangent.z, sign_w]))
			uvs.append(src_uv[i])
			centers.append_array(PackedFloat32Array([transform.origin.x, transform.origin.y, transform.origin.z, sway]))
			local_positions.append_array(PackedFloat32Array([local.x, local.y, local.z, color.r]))
			local_normals.append_array(PackedFloat32Array([normal.x, normal.y, normal.z, color.g]))
			binormals.append_array(PackedFloat32Array([binormal.x, binormal.y, binormal.z, color.b]))
		for index in src_i:
			indices.append(base + index)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var custom := kind in ["triplanar", "foliage"]
	if custom:
		arrays[Mesh.ARRAY_CUSTOM0] = centers
		arrays[Mesh.ARRAY_CUSTOM1] = local_positions
		arrays[Mesh.ARRAY_CUSTOM2] = local_normals
		arrays[Mesh.ARRAY_CUSTOM3] = binormals
	return arrays


static func _instantiate(group: Dictionary) -> MeshInstance3D:
	var kind: String = group.kind
	var custom := kind in ["triplanar", "foliage"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, group.arrays, [], {}, CUSTOM_FORMAT if custom else 0)
	var merged := MeshInstance3D.new()
	merged.name = "StaticBatch"
	merged.mesh = mesh
	merged.material_override = group["material"]
	merged.position = group.origin
	var first: MeshInstance3D = group["sources"][0]["node"]
	merged.layers = first.layers
	merged.cast_shadow = first.cast_shadow
	merged.gi_mode = first.gi_mode
	# Wind moves vertices outside the authored bounds by at most 0.06m.
	merged.extra_cull_margin = 0.1 if kind == "foliage" else first.extra_cull_margin
	return merged
