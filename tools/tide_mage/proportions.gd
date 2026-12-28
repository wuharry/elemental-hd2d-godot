extends SceneTree
## 量站姿下的身高、頭身比、眼線和三種臉型。試衣間和森林兩個角色要用同一組數字。
## 再把試衣間 81 種臉型、髮型、表情、髮色的組合換一輪，確認換裝不會動到臉。
## godot --headless --path . --script res://tools/tide_mage/proportions.gd
const Hero := preload("res://tools/tide_mage/hero.gd")
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const Face := Hero.Face
# 場景裡拿來對照的高度，單位公尺。木橋橫桿、門和路燈柱頂來自 field_gadgets.gd、town_pieces.gd。
const RAIL := .85
const DOOR := 1.50
const LAMP := 2.20
var failures := 0
var _head_size := 1.


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _points(part: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mesh: MeshInstance3D in part.find_children("*","MeshInstance3D",true,false):
		if mesh.is_visible_in_tree() and mesh.mesh is ArrayMesh:
			out.append_array(mesh.global_transform*mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	return out


# 身高由鞋底量到頭髮頂端，不算帽子。一個頭由頦尖量到頭髮頂端。
func _body(hero: Hero, label: String) -> Dictionary:
	for i in 3: hero.pose(.30+.01*i,0.,0.,0.,0.)
	var sole := INF
	for p in _points(hero): sole = minf(sole,p.y)
	var crown := -INF
	for p in _points(hero.hair.locks_root): crown = maxf(crown,p.y)
	var head: Node3D = hero.j.head
	var chin := head.to_global(Vector3.UP*(Face.CHIN+Face.FORMS[hero.face_shape].chin)).y
	var eyes := head.to_global(Vector3.UP*Face.tall(Face.FORMS[hero.face_shape].eye.y)).y
	var height := crown-sole
	var heads := height/(crown-chin)
	_head_size = hero.head_size.x
	var legs: float = (hero.j.thigh_l.global_position.y-sole)/height
	print("%s  身高 %.2f 公尺，%.1f 頭身，眼線 %.2f 公尺，腿長占 %.0f%%"%[label,height,heads,eyes-sole,100.*legs])
	_check(height>1.40 and height<1.50,label+" height")
	_check(heads>5.7 and heads<6.3,label+" head count")
	_check(legs>.50 and legs<.55,label+" leg length")
	# 橋的橫桿落在腰腹，門比人高，路燈明顯高過頭頂。
	var waist: float = (hero.j.body.global_position.y-sole)/height
	_check(RAIL>waist*height and RAIL<.70*height,label+" bridge rail at the waist")
	_check(height<DOOR and height<.70*LAMP,label+" fits the doorway")
	return {"height":height,"heads":heads}


# 換臉型只動腮、下巴和眼睛開合。頭骨、鼻樑、眼睛的高度與左右位置全部共用。
func _faces() -> void:
	var shared: Vector4 = Face.FORMS[Face.STANDARD].eye
	for shape in Face.FORMS.size():
		var points: PackedVector3Array = Face.sculpt(shape).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var box := AABB(points[0],Vector3.ZERO)
		var eye: Vector4 = Face.FORMS[shape].eye
		var width := 0. # 兩側臉頰在眼線高度的距離，不算上方較寬的頭骨
		for p in points:
			box = box.expand(p)
			if absf(p.y-Face.tall(eye.y))<.006: width = maxf(width,2.*absf(p.x))
		var line := Face.tall(eye.y)-box.position.y
		var drop := Face.tall(eye.y)-Face.tall(Face.mouth(shape)) # 眼線到嘴
		print("%s  臉寬 %.0f mm，眼線在頭高 %.0f%%，眼線到下巴 %.2f 個臉寬，嘴在眼線到下巴的 %.1f%%，兩眼相隔 %.2f 個眼寬"%[Face.NAMES[shape],
				1000.*width*Hero.SIZE*_head_size,100.*line/box.size.y,line/width,100.*drop/line,(eye.x-eye.z)/eye.z])
		_check(eye.x==shared.x and eye.y==shared.y,"eyes share one position")
		_check(line/box.size.y>.36 and line/box.size.y<.41,"eye line")
		_check(line/width>.57 and line/width<.63,"face length")
		# 下巴太短，嘴會貼到頦尖，正面看就是倒三角。FACE_GUIDE.md 六份參考量到 62.9–64.6%，三種臉型各放寬約 .5%。
		_check(drop/line>.624 and drop/line<.651,"room for the chin")


func _styles(hero: Hero) -> void:
	var look := hero.hair as Hero.Styles
	for shape in Face.FORMS.size():
		hero.set_face_shape(shape)
		for cut in 3:
			for mood in 3:
				for tone in 3:
					hero.dress([cut,mood,0,cut,int(cut==1),cut,1,tone])
					hero.pose(.31,0.,0.,0.,0.)
					var label := "%s %s"%[Face.NAMES[shape],hero.style]
					_check(look.portrait.mesh==look.face_meshes[shape] and look.face.get_shader_parameter("eye_region")==Face.FORMS[shape].eye,"dressing keeps the face "+label)
					_check(look.face.get_shader_parameter("bangs_map")==look._maps[cut] and look.expression==mood,"bangs and mood "+label)
					for paint: ShaderMaterial in [look.hair_material,look.loose]:
						_check(paint.get_shader_parameter("base")==Hero.Styles.TONES[tone].base,"hair colour "+label)
	hero.set_face_shape(Face.STANDARD)


func _run() -> void:
	var room := Hero.new()
	var forest := Wizard.new()
	var size: Array[Dictionary] = []
	for hero: Hero in [room,forest]:
		hero.scale = Vector3.ONE*Hero.SIZE
		root.add_child(hero)
		if hero==room: hero.dress(hero.INK_BOB) # 兩邊都量短髮，長髮頭頂比較蓬
		size.append(_body(hero,"試衣間" if hero==room else "森林"))
	_check(absf(size[0].height-size[1].height)<.03 and absf(size[0].heads-size[1].heads)<.15,"same body in both places")
	_faces()
	_styles(room)
	room.free()
	forest.free()
	print("Proportions: ","PASS" if failures==0 else "FAIL %d"%failures)
	quit(int(failures>0))
