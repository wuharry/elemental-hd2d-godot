extends Resource
## 紙娃娃素材庫。每部件存 30 格站走和 9 格翻滾，換裝才合成。
const Rig := preload("res://src/player/character_animation.gd")
const SIZE := Rig.FRAME_SIZE * Vector2i(Rig.COLUMNS, Rig.ROWS)
const ROLL_SIZE := Rig.FRAME_SIZE * Vector2i(len(Rig.ROLL_ANGLES), 1)
const PATH := "res://assets/characters/wardrobe.res"
const SLOTS := {
	"hair": {"bob": "黑色短髮", "braids": "栗色雙辮", "pony": "金色馬尾"},
	"hat": {"pointed": "紫晶尖帽", "hood": "緋紅兜帽", "cowl": "月牙兜帽", "none": "不戴帽"},
	"outfit": {"robe": "紫羅蘭袍", "jacket": "琥珀旅裝", "nightcoat": "夜行輕甲"},
	"cape": {"none": "無披肩", "mantle": "赤霞披肩"},
	"gloves": {"bare": "不戴手套", "cuffs": "皮革手套"},
	"boots": {"leather": "短皮靴", "trim": "金邊長靴"},
}
const DEFAULT := {"hair": "bob", "hat": "pointed", "outfit": "robe", "cape": "none",
	"gloves": "bare", "boots": "leather"}
const SHADOW_DEFAULT := {"hair": "bob", "hat": "cowl", "outfit": "nightcoat", "cape": "none",
	"gloves": "cuffs", "boots": "leather"}
const MAX_CACHED := 4

# 每份無損 PNG 橫排顏色、法線、材質。直接保存原始通道，避開材質 A 被當作透明度修邊。
@export var layers: Dictionary[String, PackedByteArray] = {}
@export var rolls: Dictionary[String, PackedByteArray] = {}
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


func _compose(order: Array[String], rolling := false) -> Array[Texture2D]:
	var size := ROLL_SIZE if rolling else SIZE
	var source := rolls if rolling else layers
	var output: Array[Image] = []
	for i in 3:
		output.append(Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8))
	output[1].fill(Color(0.5, 0.5, 1))
	for part in order:
		var strip := Image.new()
		if not source.has(part) or strip.load_png_from_buffer(source[part]) != OK \
				or strip.get_size() != Vector2i(size.x * 3, size.y) or strip.get_format() != Image.FORMAT_RGBA8:
			return []
		var rect := Rect2i(Vector2i.ZERO, size)
		var mask := strip.get_region(rect)
		for i in 3:
			var plane := mask if i == 0 else strip.get_region(Rect2i(Vector2i(i * size.x, 0), size))
			output[i].blit_rect_mask(plane, mask, rect, Vector2i.ZERO)
	# 頭飾有不同外輪廓。合成後才對齊每一格的最低像素，避免無帽時浮空。
	if rolling:
		for i in Rig.ROLL_ANGLES.size():
			var frame := Rect2i(i * Rig.FRAME_SIZE.x, 0, Rig.FRAME_SIZE.x, Rig.FRAME_SIZE.y)
			var used := output[0].get_region(frame).get_used_rect()
			var dy := int(Rig.FEET.y) - used.end.y
			if dy != 0:
				for image in output:
					var cell := image.get_region(frame)
					image.fill_rect(frame, Color.TRANSPARENT)
					image.blit_rect(cell, used, frame.position + used.position + Vector2i(0, dy))
	var textures: Array[Texture2D] = []
	for image in output:
		textures.append(ImageTexture.create_from_image(image))
	return textures


func roll_textures(look: Dictionary) -> Array[Texture2D]:
	var parts := body_layers(look)
	parts.append("hand_" + look.gloves)
	return _compose(parts, true)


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
