extends Node3D
## 兩區共用一個 3D 空間。只實例化門外可見的網格、草叢和燈，分享原資源。
## 鄰區本身仍在樹外，不會提前啟動碰撞、敵人、法術、互動或反射鏡頭。

const CUT_SHADERS := [
	"res://shaders/ground.gdshader", "res://shaders/batched_triplanar.gdshader",
	"res://shaders/foliage_block.gdshader", "res://shaders/foliage_card.gdshader",
	"res://shaders/water.gdshader", "res://shaders/route_roof.gdshader",
]
const EXTENT := 37.0
var action: String
var other: SceneDef
var palette: Mats.Palette
var gate: Vector2
var angle: float
var _flank := 0.0
var _cut: Dictionary = {}
var _far_roof := Mats.route_roof().duplicate() as ShaderMaterial
var _hidden: Array[Node3D] = []
var _roofs: Dictionary = {}


static func point(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


## 把鄰區的入口貼到本區的出口，並讓兩個法向量相對。交換兩端即為逆變換。
static func placement(here: SceneDef, there: SceneDef) -> Transform3D:
	var out := "go_" + there.id
	var back := "go_" + here.id
	var facing := here.exit_normal(out)
	var inward := -there.exit_normal(back)
	var spin := Basis(Vector3.UP, facing.angle_to(inward))
	return Transform3D(spin, point(here.exit_point(out)) - spin * point(there.exit_point(back)))


func _init(source: GameWorld, materials: Mats.Palette, home: SceneDef) -> void:
	other = source.def
	palette = materials
	action = "go_" + other.id
	gate = home.exit_point(action)
	transform = placement(home, other)
	angle = transform.basis.get_euler().y
	if is_equal_approx(absf(angle), PI):
		angle = PI if home.id < other.id else -PI
	var back := "go_" + home.id
	if home.walk_thresholds.has(action):
		_flank = 1.0
	elif other.walk_thresholds.has(back):
		_flank = -1.0
	_slice(source, Transform3D.IDENTITY, other.exit_point(back), other.exit_normal(back), true)


func connect_home(home: GameWorld) -> void:
	_slice(home, Transform3D.IDENTITY, gate, home.def.exit_normal(action), false)


func restore() -> void:
	for mat: ShaderMaterial in _cut:
		mat.set_shader_parameter("route_plane", Vector3.ZERO)
		mat.set_shader_parameter("route_flank", Vector2.ZERO)
	for visual in _hidden:
		if is_instance_valid(visual):
			visual.show()
	for roof: GeometryInstance3D in _roofs:
		if is_instance_valid(roof):
			roof.material_override = _roofs[roof]
	_cut.clear()
	_hidden.clear()
	_roofs.clear()


func _slice(root: Node3D, frame: Transform3D, edge: Vector2, normal: Vector2, preview: bool) -> void:
	for child in root.get_children():
		if not child is Node3D or child is SpellRuntime or child is CollisionObject3D:
			continue
		var item := child as Node3D
		if not item.visible and not item.is_in_group("warm_lights"):
			continue
		var pose := frame * item.transform
		if item is MeshInstance3D or item is MultiMeshInstance3D:
			_geometry(item, pose, edge, normal, preview)
		elif item is OmniLight3D or item is SpotLight3D:
			_light(item, pose, edge, normal, preview)
		if item.get_child_count() > 0:
			_slice(item, pose, edge, normal, preview)


## 與 route_cut.gdshaderinc 同一條折線。洞口外兩翼留給原有的山壁與屋舍。
func _offset(distance: float, preview: bool) -> float:
	return clampf((distance - 7.5) * 3.0, 0.0, 20.0) * (-_flank if preview else _flank)


func covers_player(position_xz: Vector2, normal: Vector2) -> bool:
	var diff := position_xz - gate
	return _flank != 0.0 and diff.dot(normal) > _offset(absf(diff.cross(normal)), false) + 0.8


func _light(light: Light3D, pose: Transform3D, edge: Vector2, normal: Vector2, preview: bool) -> void:
	var delta := Vector2(pose.origin.x, pose.origin.z) - edge
	if delta.dot(normal) > _offset(absf(delta.cross(normal)), preview):
		if not preview and light.visible and not light.is_in_group("warm_lights"):
			_hidden.append(light)
			light.hide()
		return
	if not preview or delta.length() > EXTENT:
		return
	var lamp := light.duplicate(0) as Light3D
	lamp.transform = pose
	if light.is_in_group("warm_lights"):
		lamp.add_to_group("warm_lights")
	add_child(lamp)


func _geometry(item: GeometryInstance3D, pose: Transform3D, edge: Vector2, normal: Vector2, preview: bool) -> void:
	var bounds := pose * item.get_aabb()
	var center := bounds.get_center()
	var delta := Vector2(center.x, center.z) - edge
	var radius := Vector2(bounds.size.x, bounds.size.z) * 0.5
	var side := absf(delta.cross(normal))
	var half_span := radius.dot(normal.orthogonal().abs())
	var inner := _offset(side - half_span, preview)
	var outer := _offset(side + half_span, preview)
	var depth := delta.dot(normal)
	var extent := radius.dot(normal.abs())
	# 轉彎時前方十多公尺內的門柱、拱頂也可能進入鏡頭與角色之間。
	if not preview and depth + extent < minf(inner, outer) - 14.0:
		return
	if preview:
		if delta.abs().x - radius.x > EXTENT or delta.abs().y - radius.y > EXTENT:
			return
	var mat := item.material_override
	if mat == null and item is MeshInstance3D and item.mesh and item.mesh.get_surface_count() > 0:
		mat = item.get_active_material(0)
	var roof := item.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var cut: bool = roof or (mat is ShaderMaterial and mat.shader != null and mat.shader.resource_path in CUT_SHADERS)
	if depth - extent > maxf(inner, outer) + 0.001 or (not cut and depth > _offset(side, preview)):
		if not preview:
			_hidden.append(item)
			item.hide()
		return
	var visual := item
	if preview:
		if item is MultiMeshInstance3D:
			var field := MultiMeshInstance3D.new()
			field.multimesh = item.multimesh
			visual = field
		else:
			var part := MeshInstance3D.new()
			part.mesh = item.mesh
			visual = part
		visual.transform = pose
		visual.layers = item.layers
		# 兩岸共用目前的反射鏡頭。原區被釋放時不能繼續取樣舊的 ViewportTexture。
		if item.is_in_group("water_surfaces") and mat is ShaderMaterial:
			mat.set_shader_parameter("has_reflection", 0.0)
			mat.set_shader_parameter("reflection_tex", null)
			visual.add_to_group("water_surfaces")
		visual.material_override = mat
		visual.cast_shadow = item.cast_shadow
		visual.extra_cull_margin = item.extra_cull_margin
		if mat is ShaderMaterial and mat.shader and mat.shader.resource_path == "res://shaders/ground.gdshader":
			visual.set_instance_shader_parameter("slab_center", Vector2(pose.origin.x, pose.origin.z))
		add_child(visual)
	if not cut:
		return
	if roof:
		if not preview:
			_roofs[item] = item.material_override
		mat = _far_roof if preview else Mats.route_roof()
		visual.material_override = mat
	if _cut.has(mat):
		return
	var clip_normal := transform.basis * point(normal) if preview else point(normal)
	mat.set_shader_parameter("route_plane", Vector3(clip_normal.x, clip_normal.z, clip_normal.dot(point(gate))))
	if _flank != 0.0:
		var tangent := Vector2(-clip_normal.z, clip_normal.x)
		mat.set_shader_parameter("route_flank", Vector2(tangent.dot(gate), -_flank if preview else _flank))
	_cut[mat] = true
