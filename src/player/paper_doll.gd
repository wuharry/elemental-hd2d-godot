extends Resource
## 紙娃娃素材庫。各部件只存一份 30 格圖集，換裝才合成，遊戲仍只畫本體、持物與握手。
const Rig := preload("res://src/player/character_animation.gd")
const SIZE := Rig.FRAME_SIZE * Vector2i(Rig.COLUMNS, Rig.ROWS)
const PATH := "res://assets/characters/wardrobe.res"
const SLOTS := {
	"hair": {"bob": "黑色短髮", "braids": "栗色雙辮", "pony": "金色馬尾"},
	"hat": {"pointed": "紫晶尖帽", "hood": "緋紅兜帽", "none": "不戴帽"},
	"outfit": {"robe": "紫羅蘭袍", "jacket": "琥珀旅裝"},
	"cape": {"none": "無披肩", "mantle": "赤霞披肩"},
	"gloves": {"bare": "不戴手套", "cuffs": "皮革手套"},
	"boots": {"leather": "短皮靴", "trim": "金邊長靴"},
}
const DEFAULT := {"hair": "bob", "hat": "pointed", "outfit": "robe", "cape": "none",
	"gloves": "bare", "boots": "leather"}
const SHADOW_DEFAULT := {"hair": "bob", "hat": "hood", "outfit": "jacket", "cape": "mantle",
	"gloves": "cuffs", "boots": "leather"}
const MAX_CACHED := 4

# 每份無損 PNG 橫排顏色、法線、材質。直接保存原始通道，避開材質 A 被當作透明度修邊。
@export var layers: Dictionary[String, PackedByteArray] = {}
# 試衣簿只讀小樣，不為了顯示選項解壓整套動作。
@export var swatches: Dictionary[String, PackedByteArray] = {}
var _cache := {}


static func normalize(data: Variant) -> Dictionary:
	var result := DEFAULT.duplicate()
	if data is Dictionary:
		for slot in SLOTS:
			var id: Variant = data.get(slot)
			if id is String and SLOTS[slot].has(id):
				result[slot] = id
	return result


static func body_layers(look: Dictionary) -> Array[String]:
	var order: Array[String] = ["boots_" + look.boots, "sleeve_" + look.gloves, look.outfit]
	if look.cape != "none":
		order.append(look.cape)
	if look.hat == "pointed":
		order.append("lining")
	order.append(look.hair)
	order.append("face")
	if look.hat != "none":
		order.append(look.hat)
	return order


## 生成器與測試共用同一份清單，不展開所有穿搭排列。
static func all_layers() -> Array[String]:
	var names := body_layers(DEFAULT)
	for slot in SLOTS:
		for id in SLOTS[slot]:
			var look := DEFAULT.duplicate()
			look[slot] = id
			for part in body_layers(look):
				if not names.has(part):
					names.append(part)
	names.append("hand_cuffs")
	return names


func swatch(slot: String, id: String) -> Texture2D:
	var key := slot + "_" + id
	var image := Image.new()
	if swatches.has(key) and image.load_png_from_buffer(swatches[key]) == OK:
		return ImageTexture.create_from_image(image)
	return null


func _compose(order: Array[String]) -> Array[Texture2D]:
	var output: Array[Image] = []
	for i in 3:
		output.append(Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8))
	output[1].fill(Color(0.5, 0.5, 1))
	for part in order:
		var strip := Image.new()
		if not layers.has(part) or strip.load_png_from_buffer(layers[part]) != OK \
				or strip.get_size() != Vector2i(SIZE.x * 3, SIZE.y) or strip.get_format() != Image.FORMAT_RGBA8:
			return []
		var rect := Rect2i(Vector2i.ZERO, SIZE)
		var mask := strip.get_region(rect)
		for i in 3:
			var plane := mask if i == 0 else strip.get_region(Rect2i(Vector2i(i * SIZE.x, 0), SIZE))
			output[i].blit_rect_mask(plane, mask, rect, Vector2i.ZERO)
	var textures: Array[Texture2D] = []
	for image in output:
		textures.append(ImageTexture.create_from_image(image))
	return textures


func textures(look: Dictionary) -> Dictionary:
	var parts := body_layers(look)
	var key := ",".join(parts)
	if _cache.has(key):
		return _cache[key]
	var body: Array[Texture2D]
	if look == DEFAULT:
		body = [preload("res://assets/characters/mage_atlas.png"),
			preload("res://assets/characters/mage_atlas_n.png"), preload("res://assets/characters/mage_atlas_m.png")]
	else:
		body = _compose(parts)
	var hand: Array[Texture2D]
	if look.gloves == "bare":
		hand = [preload("res://assets/characters/mage_hand_atlas.png"),
			preload("res://assets/characters/mage_hand_atlas_n.png"), preload("res://assets/characters/mage_hand_atlas_m.png")]
	else:
		hand = _compose(["hand_cuffs"])
	if body.is_empty() or hand.is_empty():
		return {}
	if _cache.size() >= MAX_CACHED:
		_cache.erase(_cache.keys()[0])
	_cache[key] = {"body": body, "hand": hand}
	return _cache[key]
