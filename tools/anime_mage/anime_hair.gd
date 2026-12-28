extends "res://tools/tide_mage/coiffure.gd"
## 動漫短髮。大片髮束組成：中分瀏海、兩側長鬢、內彎的短後髮，轉身、跑動、風吹時由彈簧帶著擺。
## 髮束路徑用 [方位角, 高度, 離頭皮的距離] 描述。0 度為正前方，正值往角色左側。
const Face := preload("res://tools/anime_mage/anime_face.gd")
const Outline := preload("res://tools/anime_mage/anime_outline.gdshader")
const Strands := preload("res://tools/anime_mage/anime_hair.gdshader")
const AREA := Rect2(-.18,.02,.36,.32) # 瀏海落影圖涵蓋的臉部範圍
const MASK := Vector2i(288,256)
const BANGS := [
	[[[-8,.566,.012],[-2,.535,.032],[4,.500,.036],[-24,.415,.042],[-43,.325,.046],[-53,.258,.040],[-54,.200,.031]],[.008,.020,.030,.044,.046,.032,.0001]],
	[[[16,.566,.012],[21,.535,.032],[26,.495,.036],[50,.405,.044],[60,.320,.047],[62,.255,.041],[57,.200,.032]],[.008,.020,.028,.042,.041,.028,.0001]],
	[[[10,.566,.014],[14,.535,.034],[18,.500,.038],[34,.415,.046],[40,.330,.050],[38,.268,.043],[31,.216,.034]],[.008,.020,.028,.042,.041,.028,.0001]],
	[[[2,.566,.014],[4,.535,.035],[6,.500,.040],[-9,.420,.048],[-22,.330,.052],[-29,.265,.044],[-26,.213,.034]],[.008,.020,.028,.040,.042,.028,.0001]],
	[[[10,.566,.016],[12,.535,.037],[14,.500,.042],[20,.420,.050],[19,.335,.055],[14,.272,.047],[8,.226,.037]],[.008,.020,.024,.034,.033,.021,.0001]],
	[[[8,.566,.016],[9.5,.535,.038],[11,.500,.044],[7,.420,.053],[0,.330,.058],[-6,.262,.049],[-4,.200,.036]],[.008,.020,.026,.034,.034,.022,.0001]]
]
const WISPS := [
	[[[-10,.370,.056],[-17,.305,.060],[-16,.240,.050]],[.003,.009,.0001]],
	[[[28,.370,.054],[27,.305,.058],[21,.246,.048]],[.003,.009,.0001]],
	[[[-36,.375,.050],[-47,.290,.055],[-45,.208,.044]],[.003,.010,.0001]],
	[[[50,.370,.050],[53,.290,.055],[47,.214,.044]],[.003,.010,.0001]]
]


# 以阻尼彈簧的解析解更新。細髮比內層髮束更晚跟上，鬆開時會輕微回彈。
class Spring:
	var offset := Vector4.ZERO
	var velocity := Vector4.ZERO

	func advance(goal: Vector4, dt: float, frequency: float, decay: float) -> void:
		var x := offset-goal
		var c := cos(frequency*dt)
		var s := sin(frequency*dt)/frequency
		var fade := exp(-decay*dt)
		offset = goal+fade*((c+decay*s)*x+s*velocity)
		velocity = fade*((c-decay*s)*velocity-(frequency*frequency+decay*decay)*s*x)

	func reset() -> void:
		offset = Vector4.ZERO
		velocity = Vector4.ZERO


var face: ShaderMaterial
var portrait: MeshInstance3D
var face_meshes := {}
var locks_root: Node3D
var cropped: Node3D
var hair_material: ShaderMaterial
var travel := Vector3.BACK
var wind := Vector2.ZERO
var _locks := Spring.new()
var _tips := Spring.new()
var _fringe := Spring.new()
var _left := Spring.new()
var _right := Spring.new()
var _arm_l: Node3D
var _arm_r: Node3D
var _last_time := -1.
var _head := Transform3D.IDENTITY


func build(head: Node3D) -> void:
	_arm_l = head.get_node("../arm_l")
	_arm_r = head.get_node("../arm_r")
	face = Face.attach(head)
	_other_faces(head)
	locks_root = _node(head,Vector3.ZERO,"Hair")
	_cut(locks_root)


# 進場時就備好另外兩種臉型，按鍵切換不會停頓。
func _other_faces(head: Node3D) -> void:
	portrait = head.get_node("Portrait")
	for shape in Face.FORMS.size():
		face_meshes[shape] = portrait.mesh if shape==Face.STANDARD else Face.sculpt(shape)


func set_face_shape(index: int) -> void:
	portrait.mesh = face_meshes[index]
	Face.fit(face,index)


# 紀錄每束髮絲的橫截面與長度，讓色帶順著頭髮彎曲。
func _lock(g: RefCounted, path: Array, widths: Array, normal: Vector3, base := Color("e6f4ff"), end := Color("9ec5ef"), thickness := .50, _rays := true) -> void:
	var first: int = g._v.size()
	g._uv.resize(first)
	# 這套材質以髮流算即時光，不把試衣間的白色反光烘進頂點。
	super(g,path,widths,normal,base,end,thickness,false)
	const RING := 17
	var length: int = (g._v.size()-first)/RING-1
	# BA 保留束寬與相位，供擺動與描邊共用。RG 由 _strand 填內外層和髮尾染色。
	var variation := .5+.5*sin(39.*path[1].x+27.*path[1].z)
	var span := clampf(float(widths.max())/.07,0.,1.)
	var tip: Vector3 = path.back()
	var bangs := tip.z>.22 and absf(tip.x)<.11
	for i in length+1:
		var t := float(i)/length
		var center := _curve(path,t) if bangs else Vector3.ZERO
		for j in RING:
			g._uv.append(Vector2(sin(TAU*j/(RING-1)),t))
			var index := first+i*RING+j
			if bangs:
				g._v[index] = g._v[index].lerp(center,.54*smoothstep(.72,1.,t))
			g._c[index] = Color(0.,1.,span,variation)


# 頭皮外的一點。耳朵以下沿用同一圈，髮尾才會垂直落下，不跟著下顎收尖。
static func _at(spot: Array) -> Vector3:
	var a := deg_to_rad(float(spot[0]))
	var y: float = spot[1]
	var skull: Vector4 = Face.scalp(y)
	var depth := skull.z-skull.y if cos(a)>=0. else skull.y-skull.w
	var skin := Vector3(skull.x*sin(a),Face.tall(y),skull.y+depth*cos(a))
	# 越靠近頭頂越往上墊，剪影才是圓的。
	return skin+Vector3(sin(a),.85*smoothstep(.43,.55,y),cos(a))*float(spot[2])


func _sheaf(cut: Geo, spots: Array, widths: Array, thickness := .30, inner := false) -> void:
	var path := []
	for spot: Array in spots: path.append(_at(spot))
	var middle := deg_to_rad(float(spots[spots.size()/2][0]))
	_strand(cut,path,widths,Vector3(sin(middle),.12,cos(middle)),thickness,inner)


# R 記錄內外層，內層一律用暗色。G 是髮尾染色的多寡，紮起來的頭髮髮尾不外露，設為 0。
func _strand(cut: Geo, path: Array, widths: Array, outward: Vector3, thickness := .30, inner := false, tip := 1.) -> void:
	var first := cut._v.size()
	_lock(cut,path,widths,outward,MIST,BLUEGRAY,thickness)
	for i in range(first,cut._c.size()):
		cut._c[i].r = 1. if inner else 0.
		cut._c[i].g = tip


func _cut(root: Node3D) -> void:
	cropped = _node(root,Vector3.ZERO,"AnimeBob")
	var cut := Geo.new(cropped,"hair")
	_scalp(cut)
	_layers(cut)
	for spec: Array in BANGS: _sheaf(cut,spec[0],spec[1],.30)
	for spec: Array in WISPS: _sheaf(cut,spec[0],spec[1],.45)
	face.set_shader_parameter("bangs_map",_shadow_map(cut))
	_dress_hair(cut)


# 圓鮑伯的內外層、前鬢和翹束，不含瀏海。
func _layers(cut: Geo) -> void:
	# 內層墊在縫隙後面，髮尾比外層略長，轉頭時髮束之間不會透光。
	for k in range(-4,4):
		var az := 180.+27.*(k+.5)
		_sheaf(cut,[[az,.420,.026],[az,.300,.036],[az,.190,.052],[az,.100,.040],[az,.030+.016*(absi(k)%2),.004]],
				[.050,.066,.066,.044,.0001],.20,true)
	for s: float in [-1.,1.]:
		_sheaf(cut,[[s*66.,.400,.024],[s*68.,.290,.033],[s*68.,.180,.040],[s*66.,.095,.030],[s*63.,.030,.008]],
				[.040,.052,.048,.032,.0001],.20,true)
	# 圓鮑伯：臉頰高度最寬，往下收進頸側。外層只分七大束，長短錯開，髮尾往內彎。
	for spec: Array in [[180.,.010,.076,4.],[149.,-.004,.066,-5.],[211.,.004,.064,6.],[121.,.012,.062,5.],[238.,-.008,.064,-5.],[95.,-.012,.058,-4.],[264.,.002,.060,5.]]:
		var az: float = spec[0]
		var tip: float = spec[1]
		var width: float = spec[2]
		var sweep: float = spec[3]
		var near := smoothstep(125.,85.,minf(az,360.-az))
		_sheaf(cut,[[az*.97+5.4,.566,.011],[az*.98+3.,.535,.031],[az,.490,.038],[az,.400,.043],[az,.310,lerpf(.048,.056,near)],
				[az+sweep*.2,.220,lerpf(.064,.072,near)],[az+sweep*.5,.135,lerpf(.070,.074,near)],
				[az+sweep*.9,.066,lerpf(.050,.052,near)],[az+sweep*1.6,.022+tip,.008],[az+sweep*2.4,.006+tip,-.034]],
				[.010,.032,.052,width*.98,width*1.06,width*1.04,width*.90,width*.64,width*.28,.0001],.27)
	for s: float in [-1.,1.]:
		# 前鬢貼著臉頰外側往下，尾端朝下巴內彎，把臉框小。
		# 位置在耳朵前緣，正側面看得到整隻眼睛和臉頰。
		_sheaf(cut,[[s*50.,.566,.011],[s*56.,.535,.030],[s*63.,.480,.037],[s*71.,.390,.044],[s*77.,.295,.050],[s*78.,.205,.057],
				[s*77.,.125,.055],[s*72.,.056,.038],[s*63.,.006,.012],[s*52.,-.014,-.022]],
				[.010,.026,.040,.046,.050,.049,.042,.031,.016,.0001],.30)
		# 補在瀏海和前鬢之間，由上往下看不會露出頭皮。
		_sheaf(cut,[[s*26.,.566,.010],[s*34.,.535,.027],[s*45.,.470,.031],[s*56.,.390,.040],[s*61.,.310,.050],[s*60.,.232,.046]],
				[.008,.026,.046,.050,.036,.0001],.26)
		_sheaf(cut,[[s*61.,.350,.056],[s*65.,.255,.061],[s*64.,.165,.055],[s*58.,.085,.036],[s*51.,.050,.020]],[.004,.015,.014,.008,.0001],.40)
	# 兩三根翹出的細束，剪影不會是一條光滑的弧線。
	for spec: Array in [[84.,.040,1.],[-108.,.056,-1.],[136.,.050,1.],[-160.,.044,-1.]]:
		var az: float = spec[0]
		var y: float = spec[1]
		_sheaf(cut,[[az,.330,.064],[az+2.,.220,.084],[az+4.*spec[2],.130,.086],[az+9.*spec[2],y+.022,.068],[az+13.*spec[2],y,.058]],
				[.004,.017,.019,.011,.0001],.40)


# 底層下緣的高度。前額在瀏海後面，兩側往下蓋住耳朵。
func _hairline(az: float) -> float:
	return lerpf(.150,.345,smoothstep(.18,.62,cos(deg_to_rad(az))))


# 貼著頭皮的底層，髮束之間的縫看進去是深色，不會露出皮膚。
func _scalp(cut: Geo, hairline := _hairline) -> void:
	var rings := []
	for row in 30:
		var t := row/29.
		var ring := []
		for k in 73:
			var az := 360.*k/72.
			var front := maxf(0.,cos(deg_to_rad(az)))
			var y := lerpf(hairline.call(az),.560,1.-pow(1.-t,1.6))
			var lift := .018-.009*smoothstep(.50,.56,y)+.010*(1.-front)*(1.-smoothstep(.22,.40,y))
			ring.append(_at([az,y,lift]))
		rings.append(ring)
	# 頭頂收成圓弧，沒戴帽子時髮旋下面不會露出頭皮。
	var last: Array = rings[-1]
	for row in 5:
		var a := PI*.5*(row+1)/5.
		var ring := []
		for q: Vector3 in last: ring.append(Vector3(q.x*cos(a),q.y+.004*sin(a),lerpf(-.012,q.z,cos(a))))
		rings.append(ring)
	cut.grid(rings,Color(0,0,0,.5))


func _dress_hair(part: Geo) -> void:
	var mesh := part.finish()
	if not hair_material: hair_material = _dye()
	mesh.material_override = hair_material


func _dye() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Strands
	var contour := ShaderMaterial.new()
	contour.shader = Outline
	contour.set_shader_parameter("ink",Vector3(.085,.060,.145))
	contour.set_shader_parameter("weight",.50)
	contour.set_shader_parameter("depth_bias",5.)
	paint.next_pass = contour
	return paint


# 把臉前方的髮束由正面描成一張遮罩，額頭和臉頰上的落影就有髮束真正的形狀。
# 每個像素記錄到三角形邊緣的距離，著色器取中間值時斜線不會變成階梯。
func _shadow_map(part: Geo) -> ImageTexture:
	var mask := PackedByteArray()
	mask.resize(MASK.x*MASK.y)
	var scale := Vector2(MASK)/AREA.size
	for i in range(0,part._i.size(),3):
		var a := part._v[part._i[i]]
		var b := part._v[part._i[i+1]]
		var c := part._v[part._i[i+2]]
		if minf(a.z,minf(b.z,c.z))<.09: continue
		var p := (Vector2(a.x,a.y)-AREA.position)*scale
		var q := (Vector2(b.x,b.y)-AREA.position)*scale
		var r := (Vector2(c.x,c.y)-AREA.position)*scale
		# 只描朝前的面，背面必定被同一束的正面蓋住。
		if (q-p).cross(r-p)>-.0001: continue
		var u := (q-p).normalized()
		var v := (r-q).normalized()
		var w := (p-r).normalized()
		var low := Vector2i((p.min(q).min(r)-Vector2.ONE).floor()).clamp(Vector2i.ZERO,MASK-Vector2i.ONE)
		var high := Vector2i((p.max(q).max(r)+Vector2.ONE).ceil()).clamp(Vector2i.ZERO,MASK-Vector2i.ONE)
		for y in range(low.y,high.y+1):
			var line := (MASK.y-1-y)*MASK.x
			for x in range(low.x,high.x+1):
				var old := mask[line+x]
				if old==255: continue
				var at := Vector2(x+.5,y+.5)
				var gap := maxf(u.cross(at-p),maxf(v.cross(at-q),w.cross(at-r)))
				if gap<1.: mask[line+x] = maxi(old,int(255.*minf(1.,1.-gap)))
	return ImageTexture.create_from_image(Image.create_from_data(MASK.x,MASK.y,false,Image.FORMAT_R8,mask))


# 和披肩使用相同的抬臂量，將肩線兩端和袖山半徑轉到髮束所在的頭部座標。
func _shoulder(arm: Node3D, to_head: Transform3D) -> Vector4:
	var lift := smoothstep(-.955,-.47,-arm.basis.y.y)
	var center := to_head*(arm.position+Vector3.UP*.012*lift)
	return Vector4(center.x,center.y,center.z,(.088+.007*lift)*to_head.basis.y.length())


func sway(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var now := locks_root.global_transform.orthonormalized()
	var dt := t-_last_time
	# 比較兩次頭部姿勢，讓待機張望、轉身、加速與急停都有反應。切圖或跳幀不積累衝量。
	if dt>0. and dt<.15 and _head.origin.distance_to(now.origin)<1.6:
		var rate := (_head.basis.inverse()*now.basis).get_euler()/dt
		var turn := clampf(rate.y/4.,-1.,1.)
		var nod := clampf(rate.x/2.,-1.,1.)
		var sway_x := .007*sin(t*2.08)+.004*sin(t*3.73+.63)
		sway_x += motion*(.015*sin(stride-.46)-.029*travel.x)
		var lift := motion*(.008+.011*sin(2.*stride-.84))+.008*absf(turn)
		var drag := .031*motion*travel.z+.015*sin(PI*cast)-.013*nod
		# 風沿角色的 X、Z 軸吹，向前的風會抵消跑動時的後拖。
		var gust := wind.limit_length()
		var goal := Vector4(-.123*turn,sway_x+.033*gust.x,lift+.008*gust.length(),drag-.029*gust.y)
		goal *= 1.-.70*sin(PI*roll)
		_locks.advance(goal,dt,19.,16.)
		_tips.advance(goal*1.16,dt,15.,10.2)
		# 前額短束最先收住。+X 是角色左側，這側的鬢髮留得較長。
		_fringe.advance(goal,dt,31.,27.)
		_left.advance(goal,dt,21.,15.)
		_right.advance(goal,dt,25.,19.)
	else:
		_locks.reset()
		_tips.reset()
		_fringe.reset()
		_left.reset()
		_right.reset()
	_head = now
	_last_time = t
	var head: Node3D = locks_root.get_parent()
	var to_head := head.transform.affine_inverse()
	var shoulder_l := _shoulder(_arm_l,to_head)
	var shoulder_r := _shoulder(_arm_r,to_head)
	face.set_shader_parameter("fringe_motion",_fringe.offset)
	for mat: ShaderMaterial in [hair_material,hair_material.next_pass]:
		mat.set_shader_parameter("hair_motion",_locks.offset)
		mat.set_shader_parameter("hair_tips",_tips.offset)
		mat.set_shader_parameter("hair_fringe",_fringe.offset)
		mat.set_shader_parameter("hair_left",_left.offset)
		mat.set_shader_parameter("hair_right",_right.offset)
		mat.set_shader_parameter("hair_shoulder_l",shoulder_l)
		mat.set_shader_parameter("hair_shoulder_r",shoulder_r)
