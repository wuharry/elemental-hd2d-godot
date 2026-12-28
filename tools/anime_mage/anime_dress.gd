extends RefCounted
## 把既有服裝換成動漫色票、收窄四肢並掛上三渲二材質。剪裁和版片仍由各套服裝的程式負責。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Toon := preload("res://tools/anime_mage/anime_toon.gdshader")
const Outline := preload("res://tools/anime_mage/anime_outline.gdshader")
const KIND := {"cloth":0,"skin":1,"leather":2,"metal":3,"jewel":4,"glow":5,"ink":6,"iris":6}
const WEIGHT := {"cloth":.62,"skin":.42,"leather":.62,"metal":.34,"jewel":.34}

# 原本十多階深淺先歸成幾種用途，再由每套服裝各自配色。
const ROLES := {
	"21162f":"deep","332042":"deep","211937":"deep","271731":"deep","382042":"lining",
	"3c2556":"trim","42326b":"trim","392047":"main",
	"502960":"main","502961":"main","693b79":"main",
	"8c559f":"light","926bac":"light","92569e":"light","ac79c1":"light",
	"520f2e":"wine_dark","892141":"wine","b53552":"wine","ce6174":"wine_light","490e2f":"wine_dark",
	"b4662c":"brass","e5ad62":"gold","ffc264":"gold","ebca8a":"gold_light","fff0aa":"gold_light",
	"493751":"knit","73342f":"hide","ae5d37":"hide","492431":"hide_dark","c27848":"hide",
	"ff7938":"amber","bc2c24":"amber_mid","940f26":"amber_dark","ffb744":"amber_light","e56b1d":"amber",
	"ffdf86":"gold_light","c47339":"brass","a35230":"brass"
}
const VIOLET := {
	"deep":"251844","lining":"2e1c56","trim":"41297c","main":"6236a3","light":"9a68d6",
	"wine_dark":"691034","wine":"b61f42","wine_light":"e2506a",
	"brass":"c87a34","gold":"f8c25c","gold_light":"ffea9e","knit":"3c2b56",
	"hide_dark":"572f2e","hide":"a85a33","amber":"ff8f3a","amber_mid":"dd4a2c","amber_dark":"a81f33","amber_light":"ffc057"
}
# 這些部位的深淺原本是漸層，不是配色。整段收成同一塊，避免變成橫條紋。
const PLAIN := {
	"arm":{"deep":"main","trim":"main","lining":"main"},
	"fore":{"332042":"main","211937":"trim"},
	"thigh":{"deep":"knit","main":"knit","lining":"knit"},
	"shin":{"deep":"knit","main":"knit","lining":"knit","hide_dark":"hide"},
	"foot":{"deep":"hide_dark","trim":"hide_dark","main":"hide_dark","lining":"hide_dark","wine_dark":"hide_dark",
		"wine":"hide","brass":"hide","knit":"hide_dark"},
	"chest":{"deep":"trim"}
}
# 其餘四套：原本的顏色對應到平塗色。all 為整件共用，各部位可另外指定。
const FOREST := {
	"all":{
		"49232a":"4d2b2f","6e3524":"7f4531","a25831":"ab633d","d69448":"e3a75a","ffddac":"fbe7ca","c5976a":"f0cfa4",
		"263731":"2f4d3d","48513a":"4f7048","778154":"4f7048","792023":"8d2632","be3e22":"d24d2e","ed7030":"ee7d3e",
		"493751":"46343f","332042":"46343f","21162f":"46343f"},
	"arm":{"49232a":"fdeed8","c5976a":"fdeed8","ffddac":"fdeed8"},
	"skirt":{"263731":"3d5b40"},
	"hat":{"2e1e29":"38222a","402226":"4d2b2f","603329":"7c4233","894d2d":"7c4233","b87546":"b97a4c","661d25":"7f2331",
		"ae341f":"c6432d","dc6130":"c6432d","892323":"a02e2e","da5321":"e4662f","ffbd48":"ffc862"}
}
const TIDE := {
	"all":{
		"222440":"28305c","313760":"33458a","357592":"3b88ba","53b7bc":"63c3d8","76dace":"8ae2de","b8ebec":"c8f1f4",
		"fffaea":"fcfaff","e4e2f6":"f4f2fd","d7d6ed":"f4f2fd","b5b5d7":"d3d2ec","aaaacb":"d3d2ec","827fb4":"9391ca",
		"dea353":"f6c05e","ffecad":"fff0b4","935039":"b9743a","334975":"33458a"},
	"chest":{"222440":"2e3f7e","313760":"2e3f7e"},
	"arm":{"222440":"2e3f7e","313760":"2e3f7e","357592":"2e3f7e"},
	"fore":{"222440":"2e3f7e","313760":"2e3f7e"},
	"thigh":{"aaaacb":"f4f2fd","334975":"f4f2fd","222440":"f4f2fd","fffaea":"f4f2fd"},
	"shin":{"fffaea":"fcfaff","d7d6ed":"fcfaff","aaaacb":"f4f2fd"},
	"hat":{"182341":"202e5a","203454":"283d70","395979":"3c69a8","4a8799":"3c69a8","99ebdf":"a4e6ea","867da9":"a8a1d4",
		"f7ede2":"fcfaff","fff8ed":"fcfaff","4e97ae":"4f9fc4","b6e8df":"bcecec","fff4dd":"fff8ea"}
}
const MOON := {
	"all":{
		"1b192c":"2a2549","302948":"3a3266","524c6b":"4a4180","534073":"6549a0","482533":"5d3138","5a3038":"723d3e","986042":"aa6c43",
		"909ebc":"a4b4d8","d8efff":"eaf6ff","60697d":"717d9e","90a0aa":"a9bccb","201b30":"2a2549","12101d":"1d1a33",
		"bd2139":"cf2f49","65132a":"7f1c37","430c1c":"5a1228","aa8142":"b98a4a","aaa071":"c9b778",
		"151428":"241f3c","202443":"2f3464"},
	"chest":{"302948":"3a3266","524c6b":"3a3266"},
	"arm":{"1b192c":"3a3266","524c6b":"3a3266"},
	"thigh":{"1b192c":"3a3266","524c6b":"3a3266"},
	"hat":{"2c2346":"443678","514267":"443678","181626":"241f3c","b18a58":"cfa267","d6eefb":"eaf6ff"}
}
# 試衣間的服裝。皮件共用一組紅棕，三種靴子可以和任何一套衣服混搭。
const LEATHER := {
	"361f2a":"5a333a","241e2f":"3a2838","673638":"944a38","c48063":"df9f70","502637":"733a39","824130":"944a38","b46842":"c26c3c",
	"e7ac50":"f8c25c","ffe9a8":"ffea9e","c77834":"d3843a"
}
const PUPIL := {
	"all":{
		"173049":"26598a","165169":"26598a","208095":"26598a","121932":"1d3d68","8dd8cc":"a9eadb",
		"c3b8ae":"f9f7fd","fff1d4":"f9f7fd","f8d6c2":"f8d6c2"},
	"chest":{"121932":"26598a"}
}
const STAR := {
	"all":{
		"263960":"31489a","182240":"31489a","11182f":"23306c","244588":"31489a","fff1d4":"f9f7fd","f4f5ff":"f9f7fd","b9b3ad":"f9f7fd",
		"681432":"7c1b3a","b4203a":"c92f45","f64345":"ee4f4e","41d6ce":"4fe0e2","99fae7":"b6fbf0"},
	"skirt":{"11182f":"31489a"}
}
const BOOTS := {
	"all":{
		"202443":"2b3a72","151428":"2b3a72","334975":"2b3a72","4c2631":"733a39","76372f":"944a38","a55538":"c26c3c","a86436":"c26c3c",
		"c27848":"dd8d4c","c67849":"dd8d4c","de9e63":"efb67a","e6a76e":"efb67a","e7ac50":"f8c25c","ffe7a1":"ffea9e","fff1d4":"f9f7fd",
		"e7dbcf":"f9f7fd","b6adc1":"f9f7fd","b4203a":"c92f45"},
	"foot":{"151428":"32253a","202443":"32253a","334975":"2b3a72"}
}
# 頭上的飾品：軍帽、紅羽、星砂羽梳、絲帶、耳墜。
const FINERY := {
	"hat":{
		"182240":"26356f","142445":"26356f","122344":"26356f","314879":"3a57a6","354b80":"3a57a6","273965":"3a57a6","253259":"3a57a6",
		"243358":"3a57a6","b4203a":"c92f45","9d193a":"a62440","e83f40":"ee4f4e","ff4d43":"ee4f4e","feb961":"f5bf64","fff2ae":"fff0b6",
		"783e32":"8a4c3a","d19849":"d99f50","f7f3e5":"fffaf0","e1e5f1":"e9f0fb","9baac8":"c5d3ec","2b889e":"3fa0b8","77d2de":"7edbe4",
		"a2ebeb":"a8ecec","abd6dd":"a8ecec","28f2ed":"4fe6ea","b4fff5":"c4fff6","1889c1":"2f9bd6"}
}
const WARDROBE := [{},FOREST,TIDE,MOON,MOON,PUPIL,STAR,BOOTS,FINERY]
const CROWN := [["6236a3","4f2b87"],["7c4233","5f322b"],["3c69a8","315692"]] # 三頂尖帽的布色、褶環色
enum Set { TIDE = 2, PUPIL = 5, STAR, BOOTS, FINERY }
const OMBRE := [Set.TIDE,Set.FINERY] # 整套都是漸層染色

static var _materials := {}


# 一個材質種類配一種輪廓粗細，全身共用同一份，換裝不會重複建立。
static func material(style: String, weight: float) -> ShaderMaterial:
	var key := "%s_%.2f"%[style,weight]
	if _materials.has(key): return _materials[key]
	var paint := ShaderMaterial.new()
	paint.shader = Toon
	paint.set_shader_parameter("kind",KIND[style])
	if weight>0.:
		var contour := ShaderMaterial.new()
		contour.shader = Outline
		contour.set_shader_parameter("weight",weight)
		contour.set_shader_parameter("dye",0. if style=="skin" else 1.)
		contour.set_shader_parameter("ink",Vector3(.62,.33,.34))
		paint.next_pass = contour
	_materials[key] = paint
	return paint


static func style_of(surface: ShaderMaterial) -> String:
	if surface.get_shader_parameter("leather"): return "leather"
	return Geo.Styles[surface.get_shader_parameter("kind")]


# 找出最接近的原色，再換成這套服裝在這個部位的顏色。原本沿橫向漸變的深淺會落進相鄰兩塊。
static func swatch(tint: Color, look: int, slot: String, cache: Dictionary) -> Color:
	var key := "%d%s%s"%[look,slot,tint.to_html(false)]
	if cache.has(key): return cache[key]
	var own: Dictionary = WARDROBE[look].get("all",{})
	if look>=Set.PUPIL and look<=Set.STAR: own = own.merged(LEATHER)
	var local: Dictionary = WARDROBE[look].get(slot,{})
	var best := INF
	var source := ""
	# 帽冠的漸層只在帽子自己的顏色裡找，避免混進衣服或皮革的顏色。
	var pools: Array = [local] if slot=="hat" and local.size()>3 else [local,own,ROLES]
	for exact: Dictionary in [local,own,ROLES]:
		if exact.has(tint.to_html(false)): source = tint.to_html(false)
	if source=="":
		for pool: Dictionary in pools:
			for code: String in pool:
				var c := Color(code)
				var d := Vector3(c.r-tint.r,c.g-tint.g,c.b-tint.b)
				var gap := d.length_squared()+.6*pow(d.x-d.z,2)
				if gap<best:
					best = gap
					source = code
	if local.has(source):
		cache[key] = Color(local[source])
	elif own.has(source):
		cache[key] = Color(own[source])
	else:
		var plain: Dictionary = PLAIN.get(slot,{})
		cache[key] = Color(VIOLET[plain.get(source,plain.get(ROLES[source],ROLES[source]))])
	return cache[key]


# 裙片依角度和高度配色，和 wizard_robe.gd 的褶數相同。褶谷整條同色，褶線不會鋸齒。
static func pleat(p: Vector3, tint: Color) -> Color:
	if tint not in [Color(VIOLET.main),Color(VIOLET.trim),Color(VIOLET.deep)]: return tint
	var a := atan2(p.x,p.z/.808)
	var f := cos(a)
	var hem := -.319+.046*f-.012*cos(8.*a)-.011*pow(absf(f),22.)
	var v := (p.y+.058-hem)/(.12-hem)
	var spread := .146+(.251+.024*cos(8.*a)-.008*cos(16.*a))*pow(clampf(1.-v,0.,1.),1.38)
	if Vector2(p.x,p.z/.808).length()<.972*spread: return Color(VIOLET.deep)
	if absf(f)>.930: return Color(VIOLET.trim)
	var valley := -cos(8.*a)>.45
	if v<.155: return Color(VIOLET.deep if valley else VIOLET.trim)
	return Color(VIOLET.trim if valley else VIOLET.main)


# 帽冠整頂同色，只有褶環那一圈深一階。原本是沿著帽尖漸變，歸到最近的色票後會碎成一塊塊方格。
# 褶環是 wizard_hat.gd 帽冠的第六圈，整圈落在同一個斜面上，用斜面的距離挑出來。
static func crown(p: Vector3, _tint: Color, look: int) -> Color:
	var gap := p.y-.097-.26602*(p.x+.023)-.0675*(p.z+.0088)
	return Color(CROWN[look][1 if absf(gap)<.0008 else 0])


# 平塗取三角形的第一個頂點上色。把每格的兩個三角形都改由同一角起頭，色塊邊緣才不會出現鋸齒。
static func _square(index: PackedInt32Array) -> PackedInt32Array:
	for i in range(0,index.size()-5,6):
		if index[i+3]!=index[i+2] or index[i+4]!=index[i+1]: continue
		var side := index[i+2]
		index[i+2] = index[i+5]
		index[i+3] = index[i]
		index[i+4] = index[i+5]
		index[i+5] = side
	return index


# 手肘彎起來時，袖管收口和前臂頂端會互相穿過。兩端都用袖子的白色，交界就看不到雜色。
static func elbow(p: Vector3, tint: Color, lower: bool) -> Color:
	return Color("f9f7fd") if (p.y>-.03 if lower else p.y<-.262) else tint


# 重寫一件網格的頂點和顏色，保留抬肩、抬膝用的變形資料。recolor 依位置微調配色。
static func rework(part: MeshInstance3D, look: int, slot: String, cache: Dictionary, fit := Callable(), recolor := Callable()) -> void:
	var mesh := part.mesh as ArrayMesh
	var result := ArrayMesh.new()
	result.blend_shape_mode = mesh.blend_shape_mode
	for i in mesh.get_blend_shape_count(): result.add_blend_shape(mesh.get_blend_shape_name(i))
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in colors.size(): colors[i] = swatch(colors[i],look,slot,cache)
		if recolor.is_valid():
			var base: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in colors.size(): colors[i] = recolor.call(base[i],colors[i])
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = _square(arrays[Mesh.ARRAY_INDEX])
		if fit.is_valid():
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size(): points[i] = fit.call(points[i])
			arrays[Mesh.ARRAY_VERTEX] = points
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,mesh.surface_get_blend_shape_arrays(s))
	part.mesh = result
	if look in OMBRE or (look==Set.STAR and slot=="skirt"): part.set_instance_shader_parameter("ombre",1.)
