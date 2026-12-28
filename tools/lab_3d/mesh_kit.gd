extends RefCounted
## 試作用的程式建模：旋轉體、超橢球（從圓球到圓角方塊）、水晶，再加彎曲等變形。
## 頂點全部共用，法線用面積加權算，所以變形之後表面仍然平滑。
## 三角形一律順時針（Godot 的正面），正面法線是 (c - a) × (b - a)。

var points := PackedVector3Array()
var faces := PackedInt32Array()


## 通過控制點的平滑曲線。相鄰兩個控制點相同，表示該處要折角。
static func spline(ctrl: Array, per := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var last := ctrl.size() - 1
	for i in last:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(i + 2, last)]
		if p1.is_equal_approx(p2):
			out.append(p1)
			continue
		for k in per:
			var t := float(k) / per
			var q := 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)
			out.append(Vector2(maxf(q.x, 0.0), q.y))
	out.append(ctrl[last])
	return out


## 繞 Y 軸的旋轉體。profile 是（半徑, 高度），從底部中心往外、往上、再往內走；半徑 0 的點收成單一頂點。
static func lathe(profile: PackedVector2Array, segments := 28, closed := false):
	var rows := []
	for p: Vector2 in profile:
		var row := PackedVector3Array()
		if p.x < 0.0005:
			row.append(Vector3(0.0, p.y, 0.0))
		else:
			for j in segments:
				var a := TAU * j / segments
				row.append(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
		rows.append(row)
	return _skin(rows, segments, closed)


## 半徑 1 的超橢球。power 2 是圓球，4 左右是圓角方塊，小於 2 往菱形收。用節點縮放決定各軸大小。
static func blob(power := 2.0, rings := 16, segments := 32):
	var m := 2.0 / power
	var rows := []
	for i in rings + 1:
		var v := -PI * 0.5 + PI * i / rings
		var row := PackedVector3Array()
		if i == 0 or i == rings:
			row.append(Vector3(0.0, -1.0 if i == 0 else 1.0, 0.0))
		else:
			var flat := pow(cos(v), m)
			var height := signf(sin(v)) * pow(absf(sin(v)), m)
			for j in segments:
				var u := TAU * j / segments
				row.append(Vector3(
					flat * signf(cos(u)) * pow(absf(cos(u)), m), height,
					flat * signf(sin(u)) * pow(absf(sin(u)), m)))
		rows.append(row)
	return _skin(rows, segments)


## 雙錐水晶，高度 -1 到 1，腰線在 waist。配合 bake(true) 烘成一面一面的切面。
static func gem(sides := 6, waist := 0.0):
	var ring := PackedVector3Array()
	for j in sides:
		var a := TAU * j / sides
		ring.append(Vector3(cos(a), waist, sin(a)))
	return _skin([PackedVector3Array([Vector3.DOWN]), ring, PackedVector3Array([Vector3.UP])], sides)


static func _skin(rows: Array, segments: int, closed := false):
	var kit = new()
	var all := PackedVector3Array()
	var index := PackedInt32Array()
	var starts := PackedInt32Array()
	var counts := PackedInt32Array()
	for row: PackedVector3Array in rows:
		starts.append(all.size())
		counts.append(row.size())
		all.append_array(row)
	var total := rows.size()
	for i in (total if closed else total - 1):
		var k := (i + 1) % total
		for j in segments:
			var a := starts[i] + j % counts[i]
			var b := starts[i] + (j + 1) % counts[i]
			var c := starts[k] + j % counts[k]
			var d := starts[k] + (j + 1) % counts[k]
			if a != b:
				index.append(a)
				index.append(b)
				index.append(c)
			if c != d:
				index.append(c)
				index.append(b)
				index.append(d)
	kit.points = all
	kit.faces = index
	return kit


## 高度 from 到 to 之間逐漸彎向 -X，到 to 共轉 angle 弧度；更高的部分沿最後的方向延伸。
func bend(angle: float, from: float, to: float):
	var steps := 48
	var length := to - from
	var spine := PackedVector2Array([Vector2.ZERO])
	for k in steps:
		var mid := angle * (k + 0.5) / steps
		spine.append(spine[k] + Vector2(-sin(mid), cos(mid)) * length / steps)
	for i in points.size():
		var p := points[i]
		if p.y <= from:
			continue
		var s := minf((p.y - from) / length, 1.0)
		var f := s * steps
		var k := mini(int(f), steps - 1)
		var a := angle * s
		var centre := spine[k].lerp(spine[k + 1], f - k) + Vector2(-sin(a), cos(a)) * maxf(p.y - to, 0.0)
		points[i] = Vector3(centre.x + p.x * cos(a), from + centre.y + p.x * sin(a), p.z)
	return self


## 逐點變形。f 收一個 Vector3、回傳新的位置。
func warp(f: Callable):
	for i in points.size():
		points[i] = f.call(points[i])
	return self


func bake(flat := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	if flat:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		for t in range(0, faces.size(), 3):
			var a := points[faces[t]]
			var b := points[faces[t + 1]]
			var c := points[faces[t + 2]]
			var normal := (c - a).cross(b - a).normalized()
			for p: Vector3 in [a, b, c]:
				vertices.append(p)
				normals.append(normal)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
	else:
		var normals := PackedVector3Array()
		normals.resize(points.size())
		for t in range(0, faces.size(), 3):
			var a := faces[t]
			var b := faces[t + 1]
			var c := faces[t + 2]
			var normal := (points[c] - points[a]).cross(points[b] - points[a])
			normals[a] = normals[a] + normal
			normals[b] = normals[b] + normal
			normals[c] = normals[c] + normal
		for i in normals.size():
			normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0 else Vector3.UP
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
