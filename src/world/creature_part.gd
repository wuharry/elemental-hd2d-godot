extends RefCounted
## 把同一關節上的方塊與三角柱合成一個表面。尺寸在 primitive 上設定，不縮放節點。
## 頂點色是顏料，UV 存表面光澤與自發光強度，沒有烘焙光影。
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _finish := PackedVector2Array()
var _indices := PackedInt32Array()


func _add(shape: PrimitiveMesh, at: Vector3, basis: Basis, color: Color, polish: float, glow: float) -> void:
	var data := shape.get_mesh_arrays()
	var base := _vertices.size()
	for index in data[Mesh.ARRAY_INDEX]:
		_indices.append(base + index)
	for v: Vector3 in data[Mesh.ARRAY_VERTEX]:
		_vertices.append(basis * v + at)
		_colors.append(color)
		_finish.append(Vector2(polish, glow))
	for n: Vector3 in data[Mesh.ARRAY_NORMAL]:
		_normals.append(basis * n)


func _box(size: Vector3) -> BoxMesh:
	var shape := BoxMesh.new()
	shape.size = size
	return shape


func _wedge(size: Vector3, ridge: float) -> PrismMesh:
	var shape := PrismMesh.new()
	shape.size = size
	shape.left_to_right = ridge
	return shape


func box(at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, polish := 0.12, glow := 0.0) -> void:
	_add(_box(size), at, Basis.from_euler(rot * PI / 180.0), color, polish, glow)


func wedge(at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, polish := 0.12, glow := 0.0, ridge := 0.5) -> void:
	_add(_wedge(size, ridge), at, Basis.from_euler(rot * PI / 180.0), color, polish, glow)


## 正面朝 +Z 的切角厚板，三個方塊和四塊直角三角柱共用邊線。
func slab(at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, polish := 0.12, glow := 0.0, bevel := 0.26) -> void:
	var basis := Basis.from_euler(rot * PI / 180.0)
	var cut := minf(size.x, size.y) * bevel
	var side := Vector3(cut, size.y - 2.0 * cut, size.z)
	_add(_box(Vector3(size.x - 2.0 * cut, size.y, size.z)), at, basis, color, polish, glow)
	for x: float in [-1.0, 1.0]:
		var edge := Vector3(x * (size.x - cut) * 0.5, 0, 0)
		_add(_box(side), at + basis * edge, basis, color, polish, glow)
		var corner := _wedge(Vector3(cut, cut, size.z), 0.0 if x > 0 else 1.0)
		for y: float in [-1.0, 1.0]:
			var pos := edge + Vector3(0, y * (size.y - cut) * 0.5, 0)
			var tilt := Basis(Vector3.RIGHT, PI) if y < 0 else Basis.IDENTITY
			_add(corner, at + basis * pos, basis * tilt, color, polish, glow)


func bake() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_TEX_UV] = _finish
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh
