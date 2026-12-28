extends RefCounted
## 只整理原本能生長的花草，不另外在橋板、河面、冰壁或房屋上取樣。
## 與地表共用路口投影，兩邊各做半段。工作執行緒只讀主執行緒準備好的鄰區資料。

const Biome := preload("res://src/world/route_biome.gd")

var bounds: Rect2
var gate: Vector2
var normal: Vector2
var half_width: float
var direction: float
var native: SceneDef
var neighbor: SceneDef
var native_grass: String
var other_grass: String
var mix_grass := true
var blooms: bool
var thinning: float


func _init(scene: SceneDef, edge: Dictionary) -> void:
	native = scene
	neighbor = edge.other
	gate = edge.gate
	normal = edge.normal
	half_width = edge.half_width
	# 轉彎過區也用同一組紋理座標。兩側的出門方向、左右手各相反。
	direction = 1.0 if scene.id < neighbor.id else -1.0
	var shoulder := normal.orthogonal() * Biome.WIDTH
	bounds = Rect2(gate - shoulder, shoulder * 2.0 - normal * Biome.REACH).abs()
	native_grass = scene.grass_atlas
	other_grass = neighbor.grass_atlas
	blooms = scene.outer_ground and neighbor.outer_ground and neighbor.flower_count > 0
	thinning = 0.0
	if not scene.outer_ground or not neighbor.outer_ground:
		# 洞內只保留原有苔床，洞口的草叢漸疏。洞外積雪時不把雪草帶進石室。
		mix_grass = scene.outer_ground == neighbor.outer_ground
		thinning = 0.74 if scene.outer_ground else 0.36
	elif scene.id == "frost_pass" and neighbor.id == "forest":
		native_grass = "grass_tuft_autumn"
	elif neighbor.id == "frost_pass":
		# 古道西段是秋林，北、東出口已積雪，不能用全區的綠草作為雪原的鄰草。
		if scene.id == "forest":
			other_grass = "grass_tuft_autumn"
		else:
			mix_grass = false
			thinning = 0.78
			blooms = false
	elif neighbor.id == "frost_belfry" and scene.id == "snow":
		thinning = 0.78


## 種植點和角度不變，成叢交錯兩套原生圖集。空字串表示此株在路肩退讓。
func species(point: Vector2, i: int, colors: Array[Color], variants: Array[float], flower: bool) -> String:
	var offset := point - gate
	var inward := -offset.dot(normal)
	var side := offset.cross(normal)
	var amount := Biome.blend(inward, side)
	# 路口可能一寬一窄，保留葉片擺動的距離，越往內越跟隨原本的彎道。
	if absf(side) < (half_width + 0.32) * (1.0 - smoothstep(0.0, 5.0, inward)):
		return ""
	var coord := Vector2(inward, side) * direction
	var patch := 0.5 + 0.5 * sin(coord.x * 1.28 + coord.y * 0.59) * cos(coord.y * 1.64 - coord.x * 0.42)
	# 以座標決定疏密、品種和花色，切季或重新進場不消耗種植亂數。
	var seed_value := hash(point)
	var density := float(seed_value & 255) / 256.0
	var choose := float((seed_value >> 8) & 255) / 256.0
	var pattern := float((seed_value >> 16) & 255) / 256.0
	var sparsity := 1.0 if flower and not blooms else thinning
	if density < amount * lerpf(sparsity, 1.0, 0.28 * patch):
		return ""
	# 同一塊斑紋在門兩側用互補比例。若這側混入三成鄰草，對面在此處便留下三成本地草。
	var incoming := choose < amount * (0.5 + direction * (patch - 0.5) * 0.5)
	if flower:
		if blooms and pattern < amount:
			variants[i] = floorf(patch * 3.99)
		return neighbor.flower_atlas if blooms and incoming else native.flower_atlas
	# 洞內外草種不同，雪原對面若是古道冰坡，也不從全區色票抽出暖綠色。
	if not mix_grass:
		return native.grass_atlas
	var tints := neighbor.grass_tints if incoming else native.grass_tints
	var tint: Color = (tints[0] as Color).lerp(tints[1], patch).lerp(tints[2], 0.22)
	colors[i] = colors[i].lerp(tint * colors[i].a, amount)
	if incoming:
		return other_grass
	return native_grass if pattern < amount else native.grass_atlas
