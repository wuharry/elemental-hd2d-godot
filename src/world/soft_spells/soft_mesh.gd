class_name SoftMesh
extends RefCounted
## 柔邊法術用的立體碎塊網格：冰晶與碎石（BLUEPRINT 第 2 節法術例外）。
## 每個面各自一個法線，稜角才銳利；頂點色記「離三條邊多遠」，著色器用它磨亮稜線。

static var _crystal: ArrayMesh
static var _rubble: ArrayMesh
static var _lance: ArrayMesh
static var _hail: ArrayMesh
static var _casing: ArrayMesh


## 六角冰晶，長軸是 Y，寬與長都是 1；尖端朝 +Y，根部較短。
static func crystal() -> ArrayMesh:
	if _crystal == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_crystal(tool, Transform3D.IDENTITY)
		_crystal = tool.commit()
	return _crystal


## 投擲用的冰錐：一根主晶，尾端並生幾根短晶，全部朝 -Z（飛行方向）。長 1.15 公尺。
static func lance() -> ArrayMesh:
	if _lance == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ahead := Basis(Vector3.RIGHT, -PI * 0.5)
		_add_crystal(tool, Transform3D(ahead * Basis.from_scale(Vector3(0.25, 1.15, 0.25)), Vector3(0, 0, -0.10)))
		for i in 4:
			var around := Basis(Vector3.BACK, i * TAU / 4.0 + 0.4)
			var length := 0.46 + 0.10 * (i % 3)
			_add_crystal(tool, Transform3D(around * Basis(Vector3.RIGHT, -PI * 0.5 + 0.20) * Basis.from_scale(Vector3(0.13, length, 0.13)),
				around * Vector3(0, 0.10, 0.20)))
		_lance = tool.commit()
	return _lance


## 冰雹巨石：一大塊不規則的冰，表面凍出幾根短刺。直徑約 0.8 公尺。
static func hail() -> ArrayMesh:
	if _hail == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_rubble(tool, 0.74)
		for way: Vector3 in [Vector3(0.9, 0.5, 0.2), Vector3(-0.6, 0.8, 0.5), Vector3(-0.8, -0.4, -0.6), Vector3(0.3, -0.9, 0.4), Vector3(0.2, 0.3, -1.0), Vector3(-0.1, -0.2, 1.0), Vector3(0.7, -0.4, -0.7)]:
			var out := way.normalized()
			var turn := Basis(Quaternion(Vector3.UP, out))
			_add_crystal(tool, Transform3D(turn * Basis.from_scale(Vector3(0.20, 0.34, 0.20)), out * 0.29))
		_hail = tool.commit()
	return _hail


## 凍住身體的冰殼：腳邊一圈往外斜的冰晶，四高四矮，上半身露在外面。配合 1.5 公尺高的身體。
static func casing() -> ArrayMesh:
	if _casing == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			var tall := i % 2 == 0
			var length := (1.02 + 0.10 * (i % 3)) if tall else (0.50 + 0.07 * (i % 5))
			var wide := 0.25 if tall else 0.30
			var out := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0 + 0.22 * sin(i * 2.7))
			var up := (Vector3.UP + out * ((0.14 if tall else 0.42) + 0.05 * (i % 3))).normalized()
			var turn := Basis(Quaternion(Vector3.UP, up))
			_add_crystal(tool, Transform3D(turn * Basis.from_scale(Vector3(wide, length, wide)), out * (0.30 if tall else 0.38) + up * length * 0.42))
		_casing = tool.commit()
	return _casing


## 不規則的碎石，直徑約 1。
static func rubble() -> ArrayMesh:
	if _rubble == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_rubble(tool, 1.0)
		_rubble = tool.commit()
	return _rubble


static func _add_rubble(tool: SurfaceTool, size: float) -> void:
	var g := (1.0 + sqrt(5.0)) * 0.5
	var corners := [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
		Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	# 每個角推遠或拉近，才不會是一顆規則的二十面體。
	var push := [0.92, 0.70, 0.98, 0.78, 0.66, 1.0, 0.86, 0.72, 1.0, 0.68, 0.76, 0.94]
	for i in corners.size():
		corners[i] = (corners[i] as Vector3).normalized() * 0.52 * float(push[i]) * size
	for face: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		_triangle(tool, Vector3.ZERO, [corners[face[0]], corners[face[1]], corners[face[2]]], [Color.RED, Color.GREEN, Color.BLUE])


static func _add_crystal(tool: SurfaceTool, place: Transform3D) -> void:
	var tip := place * Vector3(0.04, 0.5, 0.02)
	var root := place * Vector3(0, -0.5, 0)
	var lower: Array[Vector3] = []
	var upper: Array[Vector3] = []
	for i in 6:
		var a := i * TAU / 6.0 + (0.16 if i % 2 == 0 else -0.08)
		var wide := 0.5 if i % 3 != 1 else 0.40
		lower.append(place * Vector3(cos(a) * wide * 0.80, -0.30 + 0.05 * (i % 2), sin(a) * wide * 0.80))
		upper.append(place * Vector3(cos(a) * wide, 0.02 + 0.09 * ((i * 2) % 3), sin(a) * wide))
	for i in 6:
		var j := (i + 1) % 6
		# 四邊形拆兩片，拆開的那條對角線不算稜線，所以對角線對面那個分量固定為 1。
		_triangle(tool, place.origin, [lower[i], upper[i], upper[j]], [Color(1, 1, 0), Color(0, 1, 0), Color(0, 1, 1)])
		_triangle(tool, place.origin, [lower[i], upper[j], lower[j]], [Color(1, 0, 1), Color(0, 1, 1), Color(0, 0, 1)])
		_triangle(tool, place.origin, [upper[i], tip, upper[j]], [Color.RED, Color.GREEN, Color.BLUE])
		_triangle(tool, place.origin, [lower[j], root, lower[i]], [Color.RED, Color.GREEN, Color.BLUE])


## 頂點順序不對就對調（Godot 以順時針為正面），呼叫端不用管；center 是這塊東西的中心。
static func _triangle(tool: SurfaceTool, center: Vector3, at: Array, edge: Array) -> void:
	var a: Vector3 = at[0]
	var b: Vector3 = at[1]
	var c: Vector3 = at[2]
	var normal := (c - a).cross(b - a).normalized()
	var order := [0, 1, 2]
	if normal.dot(a + b + c - center * 3.0) < 0.0:
		normal = -normal
		order = [0, 2, 1]
	for i: int in order:
		tool.set_normal(normal)
		tool.set_color(edge[i])
		tool.add_vertex(at[i])
