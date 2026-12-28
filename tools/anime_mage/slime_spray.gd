extends MultiMeshInstance3D
## 軟泥濺出的水珠。每隻一份、數量固定，落地或時間到就收起來，不新增節點。
const Toon := preload("res://tools/anime_mage/anime_toon.gdshader")
const Outline := preload("res://tools/anime_mage/anime_outline.gdshader")
const MAX := 14
const GRAVITY := 7.6
const DYE := [Color("8feee4"),Color("45c6d6"),Color("d2fff4")]
static var _drop: SphereMesh
static var _paint: ShaderMaterial
var _at := PackedVector3Array()
var _go := PackedVector3Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _dice := RandomNumberGenerator.new()
var _next := 0
var _busy := 0


func _init() -> void:
	name = "Spray"
	top_level = true
	_dice.seed = get_instance_id()
	if _drop==null:
		_drop = SphereMesh.new()
		_drop.radius = 1.
		_drop.height = 2.
		_drop.radial_segments = 10
		_drop.rings = 6
		_paint = ShaderMaterial.new()
		_paint.shader = Toon
		_paint.set_shader_parameter("kind",4)
		var line := ShaderMaterial.new()
		line.shader = Outline
		line.set_shader_parameter("ink",Vector3(.075,.300,.480))
		line.set_shader_parameter("weight",.55)
		_paint.next_pass = line
		_drop.material = _paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _drop
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = MAX
	custom_aabb = AABB(Vector3(-2.5,-1.5,-2.5),Vector3(5,4,5))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_life.resize(MAX)
	_size.resize(MAX)
	_at.resize(MAX)
	_go.resize(MAX)
	for i in MAX:
		multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*.0001),Vector3.ZERO))
		multimesh.set_instance_color(i,DYE[i%DYE.size()])
	visible = false
	set_process(false)


## 從身體腰線往外噴一圈。height 是離地高度，force 是初速。
func burst(from: Node3D, count: int, height: float, force: float) -> void:
	if not is_inside_tree() or not from.is_visible_in_tree(): return
	global_transform = Transform3D(Basis.IDENTITY,from.global_position)
	for i in count:
		var turn := TAU*(i+_dice.randf()*.7)/count
		var out := Vector3(sin(turn),0,cos(turn))
		_at[_next] = out*_dice.randf_range(.30,.42)+Vector3.UP*height*_dice.randf_range(.25,1.)
		_go[_next] = out*force*_dice.randf_range(.55,1.)+Vector3.UP*force*_dice.randf_range(.75,1.35)
		_life[_next] = _dice.randf_range(.42,.62)
		_size[_next] = _dice.randf_range(.015,.031)
		_next = (_next+1)%MAX
	visible = true
	set_process(true)


func idle() -> bool:
	return not visible


func _process(delta: float) -> void:
	_busy = 0
	for i in MAX:
		if _life[i]<=0.: continue
		_life[i] -= delta
		_go[i].y -= GRAVITY*delta
		_at[i] += _go[i]*delta
		if _at[i].y<.012: _life[i] = 0.
		if _life[i]<=0.:
			multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*.0001),Vector3.ZERO))
			continue
		_busy += 1
		# 飛行中順著速度拉長一點，看得出是水不是珠子。
		var speed := _go[i].length()
		var up := _go[i]/maxf(speed,.001)
		var side := up.cross(Vector3.RIGHT if absf(up.x)<.9 else Vector3.BACK).normalized()
		var r := _size[i]*smoothstep(0.,.14,_life[i])
		var pull := 1.+minf(speed*.16,.55)
		multimesh.set_instance_transform(i,Transform3D(Basis(side*r,up*r*pull,side.cross(up)*r),_at[i]))
	if _busy==0:
		visible = false
		set_process(false)
