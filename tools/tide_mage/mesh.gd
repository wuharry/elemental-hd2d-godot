extends RefCounted
## 同一個活動部位與材質共用網格。衣摺、髮束與金工都以截面放樣。
const Contour := preload("res://tools/tide_mage/contour.gdshader")
const Toon := preload("res://tools/tide_mage/enamel.gdshader")
const Styles := ["cloth","skin","hair","metal","jewel","glow","ink","iris"]
static var _library := {}
var _parent: Node3D
var _style: String
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()


func _init(parent: Node3D, style := "cloth") -> void:
	_parent = parent
	_style = style


func _point(p: Vector3, n: Vector3, tint: Color) -> void:
	_v.append(p)
	_n.append(n)
	_c.append(tint)


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	if n.length_squared() < 0.001: return
	var base := _v.size()
	_point(a, n, col)
	_point(b, n, col)
	_point(c, n, col)
	_i.append_array(PackedInt32Array([base,base+2,base+1]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	tri(a,b,c,col)
	tri(a,c,d,col)


func grid(rows: Array, colors: Variant) -> void:
	var count: int = rows[0].size()
	var levels := rows.size()
	var first := _v.size()
	for r in levels:
		var row = rows[r]
		var looped: bool = row[0].distance_squared_to(row[count-1]) < 0.0000000001
		var shade = colors if colors is Color else colors[r]
		for k in count:
			var before := k-1 if k else (count-2 if looped else 0)
			var after := k+1 if k<count-1 else (1 if looped else count-1)
			var dx: Vector3 = row[after]-row[before]
			var lo := maxi(0, r-1)
			var hi := mini(levels-1,r+1)
			var dy: Vector3 = rows[hi][k]-rows[lo][k]
			if dx.length_squared()<0.0000000001:
				var other = rows[hi if r==0 else lo]
				dx = other[after]-other[before]
			var normal := dx.cross(dy).normalized()
			if normal.is_zero_approx(): normal = Vector3.UP
			_point(row[k],normal,shade if shade is Color else shade[k])
			if k+1<count and r+1<levels:
				var a := first + r*count + k
				_i.append_array(PackedInt32Array([a,a+count,a+1,a+1,a+count,a+count+1]))


func loft(rows: Array, colors: Variant, sides := 24) -> void:
	var points := []
	for section: Vector4 in rows:
		var ring := []
		for i in sides+1:
			var a := TAU*i/sides
			ring.append(Vector3(section.y*sin(a),section.x,section.w+section.z*cos(a)))
		points.append(ring)
	grid(points, colors)


func ellipsoid(center: Vector3, radii: Vector3, color: Color, slices := 20, rings := 12, rotation := Vector3.ZERO) -> void:
	var mat := Basis.from_euler(rotation)
	var points := []
	for j in rings+1:
		var b := PI*(float(j)/rings-0.5)
		var row := []
		for i in slices+1:
			var a := TAU*i/slices
			row.append(center+mat*(radii*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))))
		points.append(row)
	grid(points, color)


func tube(points: Array, radii: Variant, colors: Variant, sides := 8) -> void:
	var rows := []
	var axis := Vector3.ZERO
	var looped: bool = points[0].distance_squared_to(points[-1]) < 0.00000001
	for j in points.size():
		var lo := j-1 if j else (points.size()-2 if looped else 0)
		var hi := j+1 if j<points.size()-1 else (1 if looped else j)
		var tangent: Vector3 = (points[hi]-points[lo]).normalized()
		if tangent.is_zero_approx(): tangent = Vector3.UP
		if j==0 or absf(axis.dot(tangent))>0.9999:
			axis = Vector3.FORWARD if absf(tangent.z)<0.9 else Vector3.UP
		axis = axis.slide(tangent).normalized()
		var binormal := tangent.cross(axis)
		var radius: float = radii if (radii is int or radii is float) else radii[j]
		var row := []
		for i in sides+1:
			var a := TAU*i/sides
			row.append(points[j]+(axis*cos(a)+binormal*sin(a))*radius)
		rows.append(row)
	grid(rows, colors)


# 只調整這一件的輪廓，保留同材質的其他部位及試衣間預設值。
func finish_with_outline(weight: float, ink: Color) -> MeshInstance3D:
	var shape := finish()
	var material := shape.material_override.duplicate()
	var outline: ShaderMaterial = shape.material_override.next_pass.duplicate()
	outline.set_shader_parameter("weight",weight)
	outline.set_shader_parameter("ink",ink)
	material.next_pass = outline
	shape.material_override = material
	return shape


func bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	if not _uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func finish() -> MeshInstance3D:
	if _v.is_empty(): return null
	var mi := MeshInstance3D.new()
	mi.mesh = bake()
	mi.name = _style.capitalize()
	if not _library.has(_style):
		var mat := ShaderMaterial.new()
		mat.shader = Toon
		var base := "cloth" if _style=="leather" else _style
		mat.set_shader_parameter("kind",maxi(0,Styles.find(base)))
		mat.set_shader_parameter("leather",_style=="leather")
		if base in ["cloth", "hair", "skin", "metal", "jewel"]:
			var outline := ShaderMaterial.new()
			outline.shader = Contour
			var weights := {"cloth": 1.0, "skin": 0.58, "hair": 0.48, "metal": 0.54, "jewel": 0.5}
			var inks := {"cloth": "373047", "skin": "8d5451", "hair": "514b70", "metal":"885337", "jewel":"153346"}
			outline.set_shader_parameter("weight", weights[base])
			outline.set_shader_parameter("ink", Color(inks[base]))
			if _style == "hair":
				outline.set_shader_parameter("depth_bias", 8.5)
			mat.next_pass = outline
		_library[_style] = mat
	mi.material_override = _library[_style]
	if _style in ["glow","ink","iris"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(mi)
	return mi
