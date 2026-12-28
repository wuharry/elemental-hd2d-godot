extends MultiMeshInstance3D
## 凍住軟泥的一圈冰晶。從腳邊一根一根長出來，解凍時縮回去，不遮住臉。
const Ice := preload("res://tools/anime_mage/anime_ice.gdshader")
const Outline := preload("res://tools/anime_mage/anime_outline.gdshader")
const GROW := .26
const MELT := .16
## 方位角、離中心、高度、粗細、往外倒幾度。0 度是臉的正前方，高的放在身後和兩側。
const SHARDS := [
	[12.,.47,.17,.060,24.],[-26.,.46,.25,.075,20.],[48.,.45,.31,.082,17.],[-61.,.45,.20,.065,25.],
	[80.,.44,.47,.098,13.],[-92.,.44,.41,.092,15.],[113.,.45,.26,.074,23.],[-122.,.43,.55,.106,11.],
	[146.,.43,.62,.112,9.],[-153.,.45,.31,.080,20.],[177.,.45,.43,.092,15.],
]
static var _crystal: ArrayMesh
var _grow := 0.
var _goal := 0.


func _init() -> void:
	name = "Ice"
	if _crystal==null: _crystal = _cut()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _crystal
	multimesh.instance_count = SHARDS.size()
	custom_aabb = AABB(Vector3(-.8,-.1,-.8),Vector3(1.6,1.,1.6))
	visible = false


## 六角柱加偏一邊的尖頂。每面各自打光，描線另外用平滑法線的一層，稜角處才不會裂開。
static func _cut() -> ArrayMesh:
	const SIDES := 6
	const WAIST := .62
	var tip := Vector3(.22,1.,.10)
	var flat := SurfaceTool.new()
	flat.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(i: int, r: float, y: float) -> Vector3:
		var a := TAU*i/SIDES
		return Vector3(sin(a)*r,y,cos(a)*r)
	for i in SIDES:
		var a: Vector3 = ring.call(i,.80,-.08)
		var b: Vector3 = ring.call(i+1,.80,-.08)
		var c: Vector3 = ring.call(i,1.,WAIST)
		var d: Vector3 = ring.call(i+1,1.,WAIST)
		var left := Color(0,1,0)
		var right := Color(1,0,0)
		for face: Array in [[a,b,d,left,right,right],[a,d,c,left,right,left],[c,d,tip,left,right,Color(0,0,0)]]:
			# 柱子細長，法線先照實際高寬比算，縮放之後才對。
			var normal: Vector3 = ((face[1]-face[0])*Vector3(1,5,1)).cross((face[2]-face[0])*Vector3(1,5,1))
			normal = (normal*Vector3(1,1,1)).normalized()
			if normal.dot(Vector3(face[0].x+face[1].x,.2,face[0].z+face[1].z))<0.: normal = -normal
			for k: int in [0,2,1]:
				flat.set_normal(normal)
				flat.set_color(face[3+k])
				flat.set_uv(Vector2(0,face[k].y))
				flat.add_vertex(face[k])
				shell.set_normal((Vector3(face[k].x,.0,face[k].z).normalized() if face[k]!=tip else Vector3.UP))
				shell.set_color(Color.WHITE)
				shell.set_uv(Vector2.ZERO)
				shell.add_vertex(face[k])
	var paint := ShaderMaterial.new()
	paint.shader = Ice
	var line := ShaderMaterial.new()
	line.shader = Outline
	line.set_shader_parameter("ink",Vector3(.090,.330,.560))
	line.set_shader_parameter("weight",.85)
	var mesh := flat.commit()
	mesh.surface_set_material(0,paint)
	shell.commit(mesh)
	mesh.surface_set_material(1,line)
	return mesh


func freeze(on: bool) -> void:
	_goal = 1. if on else 0.


func advance(delta: float) -> void:
	if _grow==_goal and visible==(_goal>0.): return
	_grow = move_toward(_grow,_goal,delta/(GROW if _goal>_grow else MELT))
	visible = _grow>0.
	for i in SHARDS.size():
		var shard: Array = SHARDS[i]
		var t := clampf(_grow*1.7-.7*fmod(i*.618,1.),0.,1.)
		# 冒出來時衝過頭一點再收回。
		var s := t*(1.+1.5*(1.-t)*t) if _goal>0. else t
		var turn := deg_to_rad(shard[0])
		var basis := Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,deg_to_rad(shard[4]))*Basis(Vector3.UP,i*1.9)
		basis = basis.scaled_local(Vector3(shard[3],shard[2],shard[3])*maxf(s,.0001))
		multimesh.set_instance_transform(i,Transform3D(basis,Vector3(sin(turn),0,cos(turn))*float(shard[1])))
