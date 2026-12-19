extends SceneTree
## Verify merge transforms, local texture coordinates, foliage origins, and excluded dynamic nodes.

const Batcher := preload("res://src/world/mesh_batcher.gd")
var _passed := 0
var _failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", message)


func _xyz(values: PackedFloat32Array, index: int) -> Vector3:
	return Vector3(values[index * 4], values[index * 4 + 1], values[index * 4 + 2])


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var pivot := Node3D.new()
	pivot.position = Vector3(2.3, 1.2, 3.4)
	pivot.rotation_degrees = Vector3(10, 36, 3)
	world.add_child(pivot)
	var a := Build.box(pivot, Vector3(1.2, 0.4, 2.3), Vector3(1, 2, 1), Mats.tri("roof", Color("#9d5839")), Vector3(30, 90, 0))
	var b := Build.box(pivot, Vector3(0.3, 1.4, 0.5), Vector3(2, 2, 2), Mats.tri("roof", Color("#567093")))
	var sources := [a, b]
	var expected_vertices := PackedVector3Array()
	var expected_locals := PackedVector3Array()
	var expected_normals := PackedVector3Array()
	for source: MeshInstance3D in sources:
		var arrays := source.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in vertices.size():
			expected_vertices.append(source.global_transform * vertices[i])
			expected_locals.append(vertices[i])
			expected_normals.append(source.global_basis * normals[i])
	var collider := Build.collider(pivot, Vector3.ONE, Vector3.ZERO)
	var collision_transform := collider.global_transform
	var spinning := Node3D.new()
	spinning.set_script(load("res://src/world/spin.gd"))
	world.add_child(spinning)
	var moving := Build.box(spinning, Vector3.ONE, Vector3.ZERO, Mats.tri("roof"))
	var unknown_material := ShaderMaterial.new()
	unknown_material.shader = load("res://shaders/water.gdshader")
	var unknown := Build.box(world, Vector3.ONE, Vector3.ZERO, unknown_material)
	var shadows := Build.box(world, Vector3.ONE, Vector3(5, 1, 1), Mats.tri("roof"))
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var stats := Batcher.batch(world, 24.0, true)
	_check(stats["sources"] == 2 and stats["batches"] == 1, "Only the two compatible static roof boxes merge, including different tints")
	_check(is_instance_valid(moving) and moving.get_parent() == spinning, "Animated subtree remains intact")
	_check(is_instance_valid(unknown), "Unknown shader remains intact")
	_check(is_instance_valid(shadows), "Different shadow modes never share one batch")
	_check(collider.global_transform.is_equal_approx(collision_transform), "Collision shape transform is unchanged")
	var merged := world.get_node("StaticBatch") as MeshInstance3D
	var data := merged.mesh.surface_get_arrays(0)
	var merged_vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var merged_normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var local_data: PackedFloat32Array = data[Mesh.ARRAY_CUSTOM1]
	var transform_ok := merged_vertices.size() == expected_vertices.size()
	var local_ok := true
	var normals_ok := true
	for i in merged_vertices.size():
		transform_ok = transform_ok and (merged.global_transform * merged_vertices[i]).distance_to(expected_vertices[i]) < 0.0001
		local_ok = local_ok and _xyz(local_data, i).distance_to(expected_locals[i]) < 0.0001
		normals_ok = normals_ok and merged_normals[i].distance_to(expected_normals[i]) < 0.001
	_check(transform_ok, "Centered cells and nested rotated boxes retain every world-space vertex")
	_check(local_ok, "Triplanar positions retain original local coordinates")
	_check(normals_ok, "Normals follow each source rotation")
	_check(absf(local_data[3] - Color("#9d5839").srgb_to_linear().r) < 0.000001, "Source tint retains linear float precision")
	_check((Batcher.batch(world)["sources"] as int) == 0, "Batching is idempotent")
	world.free()

	var trees := Node3D.new()
	root.add_child(trees)
	var leaf_a := Build.box(trees, Vector3.ONE, Vector3(2, 3, 4), Mats.foliage(Color("#a0c070"), 0.03))
	Build.box(trees, Vector3.ONE, Vector3(3, 4, 5), Mats.foliage(Color("#668842"), 0.06), Vector3(0, 45, 0))
	var leaf_center := leaf_a.position
	stats = Batcher.batch(trees, 24.0, true)
	_check(stats["sources"] == 2 and stats["batches"] == 1, "Foliage tint and sway variants share one batch")
	merged = trees.get_node("StaticBatch") as MeshInstance3D
	data = merged.mesh.surface_get_arrays(0)
	var center_data: PackedFloat32Array = data[Mesh.ARRAY_CUSTOM0]
	_check((_xyz(center_data, 0) + merged.position).is_equal_approx(leaf_center), "Wind uses the original block center")
	_check(is_equal_approx(center_data[3], 0.03) and is_equal_approx(center_data[24 * 4 + 3], 0.06), "Each block retains its own sway amplitude")
	_check((merged.material_override as ShaderMaterial).get_shader_parameter("batched") == true, "Batched foliage enables its vertex metadata path")
	_check(merged.extra_cull_margin >= 0.06, "Foliage bounds include maximum wind displacement")
	trees.free()
	_check_quads()
	for wind: bool in [false, true]:
		_check_rotor(wind)
	Mats.reset()
	print("mesh batching: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed else 0)


func _check_quads() -> void:
	var wall := Node3D.new()
	var glass := Mats.flat(Color.WHITE)
	var a := Build.quad(wall, Vector2(2, 0.5), Vector3(1, 2, 3), glass)
	var b := Build.quad(wall, Vector2(0.3, 1.6), Vector3(4, 0, 1), glass, Vector3(0, 60, 0))
	var c := Build.quad(wall, Vector2.ONE, Vector3(1, 1, 1), glass)
	(c.mesh as QuadMesh).subdivide_width = 2
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for part: MeshInstance3D in [a, b, c]:
		var arrays := part.mesh.surface_get_arrays(0)
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			positions.append(part.transform * vertex)
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			normals.append(part.basis * normal)
		uvs.append_array(arrays[Mesh.ARRAY_TEX_UV])
	var stats := Batcher.batch(wall)
	_check(stats.sources == 3 and stats.batches == 1, "Distinct window sizes and a subdivided quad merge")
	var merged := wall.get_node("StaticBatch") as MeshInstance3D
	var data := merged.mesh.surface_get_arrays(0)
	var matches: bool = positions.size() == data[Mesh.ARRAY_VERTEX].size()
	for i in positions.size():
		matches = matches and positions[i].distance_to(data[Mesh.ARRAY_VERTEX][i]) < 0.0001 \
			and normals[i].distance_to(data[Mesh.ARRAY_NORMAL][i]) < 0.001
	_check(matches and uvs == data[Mesh.ARRAY_TEX_UV], "Batched windows retain geometry, normals and texture coordinates")
	wall.free()


func _check_rotor(wind: bool) -> void:
	var frame := SetPieces.wind_tower(2.58) if wind else SetPieces.dye_mill()
	root.add_child(frame)
	var rotor := get_first_node_in_group("mill_rotors") as Node3D
	_check(rotor != null and frame.is_ancestor_of(rotor), "Mill owns a separate moving wheel")
	if rotor:
		var counts := Batcher.batch(rotor, 16.0, true)
		_check(counts.sources > counts.batches and counts.batches > 0, "Wheel meshes batch around the axle")
		Batcher.batch(frame, 64.0, true)
		var hub := rotor.global_position
		var tip := rotor.to_global(Vector3.RIGHT)
		rotor.call("_process", 0.5)
		var moved := rotor.to_global(Vector3.RIGHT)
		_check(rotor.global_position.is_equal_approx(hub) and moved.distance_to(tip) > 0.1
			and is_equal_approx(moved.z, tip.z), "Wheel spins in the vertical plane around a fixed hub")
	frame.free()
