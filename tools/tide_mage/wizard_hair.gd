extends "res://tools/tide_mage/coiffure.gd"
## 延用短髮的分線，露出眼尾與頦下。只建短髮，不帶試衣間的耳飾、髮針與長髮。


func build(head: Node3D, shape_id := Features.ROUND) -> void:
	face = Features.attach(head,0,shape_id)
	portrait = head.get_node("Portrait")
	# 耳朵藏在厚髮下，避免耳輪穿出一小段亮線。
	head.get_node("Skin").scale.x = .915
	face_meshes[shape_id] = portrait.mesh
	for index in [1,2,Features.ROUND]:
		if index!=shape_id: face_meshes[index] = Features.sculpt(index)
	locks_root = _node(head,Vector3.ZERO,"Hair")
	_bob(locks_root)
	face.set_shader_parameter("hair_tone",3)
	face.set_shader_parameter("cut",0)


func _hair_pin() -> void:
	pass


# 紀錄每束髮絲的橫截面與長度，讓色帶順著頭髮彎曲。
func _lock(g: RefCounted, path: Array, widths: Array, normal: Vector3, base := Color("e6f4ff"), end := Color("9ec5ef"), thickness := .50, rays := true) -> void:
	var first: int = g._v.size()
	g._uv.resize(first)
	super(g,path,widths,normal,base,end,thickness,rays)
	const RING := 17
	var length: int = (g._v.size()-first)/RING-1
	for i in length+1:
		for j in RING:
			g._uv.append(Vector2(sin(TAU*j/(RING-1)),float(i)/length))


func _finish_hair(part: Geo) -> void:
	for i in part._v.size():
		var p := part._v[i]
		var w := smoothstep(.115,.175,absf(p.x))
		var sweep := 1.-smoothstep(.110,.31,p.y)
		p.z -= .044*sweep*w*smoothstep(-.010,.16,p.z)
		p.y += .029*(1.-smoothstep(-.15,-.08,p.x))*(1.-smoothstep(.215,.34,p.y))
		p.z += .035*(1.-smoothstep(.022,.20,p.y))*(1.-smoothstep(-.24,-.07,p.z))
		part._v[i] = p
	var mesh := part.finish_with_outline(.46,Color("120f1d"))
	hair_material = mesh.material_override
	hair_material.shader = preload("res://tools/tide_mage/wizard_hair.gdshader")


func sway(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var tuck := smoothstep(.02,.23,roll)*(1.-smoothstep(.73,.96,roll))
	face.set_shader_parameter("focus",sin(PI*cast))
	face.set_shader_parameter("blink",maxf(1.-smoothstep(.013,.097,absf(fposmod(t+.47,3.47)-1.90)),tuck))
	cropped.rotation.x = -.012*sin(2.*stride-.56)*motion-.009*sin(PI*cast)
