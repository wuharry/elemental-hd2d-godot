extends SceneTree
## 檢查實際 PNG 的接縫、部位連接與拆件，不以產生器回傳值代替輸出驗證。
## godot --headless --path . --script res://tests/character_layers_test.gd

const SIZE := Vector2i(56, 48)
const NEIGHBORS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var _passed := 0
var _failed := 0


func _init() -> void:
	var body := Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/mage_atlas.png"))
	var hands := Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/mage_hand_atlas.png"))
	var staff := Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/mage_staff.png"))
	_check(body != null and hands != null and staff != null, "身體、握手、武器都有獨立輸出")
	if body == null or hands == null or staff == null:
		quit(1)
		return
	_check(body.get_size() == Vector2i(560, 144) and hands.get_size() == body.get_size(),
		"身體與握手使用相同30格索引")
	_check(staff.get_size() == SIZE, "法杖只輸出一份基準素材，不複製30份")
	_check(not _has_color(body, Color("#ed812b")) and not _has_color(hands, Color("#ed812b")),
		"琥珀晶石沒有烘焙在身體或握手圖集")
	_check(not _has_color(staff, Color("#ffe2c6")) and not _has_color(staff, Color("#f5bca3")),
		"獨立法杖沒有殘留手指")
	var palette := {}
	var crisp := true
	for layer: Image in [body, hands, staff]:
		for y in layer.get_height():
			for x in layer.get_width():
				var pixel := layer.get_pixel(x, y)
				crisp = crisp and (pixel.a == 0.0 or pixel.a == 1.0)
				if pixel.a > 0.0:
					palette[pixel.to_rgba32()] = true
	_check(crisp and palette.size() <= 21, "拆件維持硬邊與既有21色色數上限")
	for row in 3:
		for column in 10:
			var region := Rect2i(Vector2i(column * 56, row * 48), SIZE)
			var frame := body.get_region(region)
			var hand := hands.get_region(region)
			if row == 1:
				frame.flip_x()
				hand.flip_x()
			var label := "方向%d／姿勢%d" % [row, column]
			# 帽與頭重疊帶：包含原來跑步與呼吸會穿空的96個像素。
			_check(_solid(frame, Rect2i(34, 17, 7, 6)), label + " 帽內襯到髮頂沒有穿空")
			_check(_enclosed_holes(frame) == 0, label + " 領口、髮尾、衣襬沒有封閉破洞")
			_check(_component_count(frame) == 1, label + " 身體、帽子與雙靴沒有分離")
			frame.blend_rect(hand, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
			_check(_component_count(frame) == 1, label + " 延遲握手仍接在袖口")
	_check_wardrobe(body)
	print("Character layers: %d PASS, %d FAIL" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", label)


func _has_color(img: Image, color: Color) -> bool:
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y) == color:
				return true
	return false


func _solid(img: Image, region: Rect2i) -> bool:
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			if img.get_pixel(x, y).a == 0.0:
				return false
	return true


# 只檢查不含武器的身體：帽尖彎鉤、兩腿與手臂外側留白都連到外部。
func _enclosed_holes(img: Image) -> int:
	var visited := {}
	var pending: Array[Vector2i] = []
	var transparent := 0
	for y in SIZE.y:
		for x in SIZE.x:
			if img.get_pixel(x, y).a > 0.0:
				continue
			transparent += 1
			if x == 0 or x == SIZE.x - 1 or y == 0 or y == SIZE.y - 1:
				var point := Vector2i(x, y)
				visited[point] = true
				pending.append(point)
	while not pending.is_empty():
		var point: Vector2i = pending.pop_back()
		for direction: Vector2i in NEIGHBORS:
			var next := point + direction
			if Rect2i(Vector2i.ZERO, SIZE).has_point(next) and not visited.has(next) \
					and img.get_pixelv(next).a == 0.0:
				visited[next] = true
				pending.append(next)
	return transparent - visited.size()


func _component_count(img: Image) -> int:
	var remaining := {}
	for y in SIZE.y:
		for x in SIZE.x:
			if img.get_pixel(x, y).a > 0.0:
				remaining[Vector2i(x, y)] = true
	var count := 0
	while not remaining.is_empty():
		count += 1
		var seed: Vector2i = remaining.keys()[0]
		remaining.erase(seed)
		var pending: Array[Vector2i] = [seed]
		while not pending.is_empty():
			var point: Vector2i = pending.pop_back()
			for y in range(-1, 2):
				for x in range(-1, 2):
					var next := point + Vector2i(x, y)
					if remaining.has(next):
						remaining.erase(next)
						pending.append(next)
	return count

# 逐部件合成所有搭配，直接檢查遊戲讀取的圖層。相同的透明輪廓只做一次洪水填色。
func _check_wardrobe(original: Image) -> void:
	var doll := Player.WARDROBE
	var parts := Player.PaperDoll.body_layers(Player.PaperDoll.DEFAULT)
	var rebuilt := doll._compose(parts)
	_check(not rebuilt.is_empty() and rebuilt[0].get_image().get_data() == original.get_data(),
		"拆件重新組出原版 30 格，每個像素不變")
	var library := Player.PaperDoll.new()
	_check(library.textures(Player.PaperDoll.normalize({"hair":"pony"})).is_empty(),
		"缺少圖層時拒絕整套預覽，不回傳半身")
	var outfits: Array[Dictionary] = [{}]
	for slot in Player.PaperDoll.SLOTS:
		var combinations: Array[Dictionary] = []
		for current in outfits:
			for id in Player.PaperDoll.SLOTS[slot]:
				var look := current.duplicate()
				look[slot] = id
				combinations.append(look)
		outfits = combinations
	var seen := {}
	for look in outfits:
		var maps := doll.textures(look)
		_check(not maps.is_empty(), "可合成 " + str(look))
		if maps.is_empty():
			continue
		for key in ["body", "hand"]:
			for texture: Texture2D in maps[key]:
				_check(texture.get_size() == Vector2(Player.PaperDoll.SIZE), key + " 三張貼圖與骨架格數一致")
		var body: Image = maps.body[0].get_image()
		var hands: Image = maps.hand[0].get_image()
		var ok := true
		for row in 3:
			for column in 10:
				var region := Rect2i(Vector2i(column * 56, row * 48), SIZE)
				var frame := body.get_region(region)
				var mask: Image = frame.duplicate()
				mask.convert(Image.FORMAT_LA8)
				var bytes := mask.get_data()
				for i in range(0, bytes.size(), 2):
					bytes[i] = 0
				if not seen.has(bytes):
					seen[bytes] = _enclosed_holes(frame) == 0 and _component_count(frame) == 1 \
						and frame.get_used_rect().end.y == 47
				ok = ok and seen[bytes]
				var grip := Player.CharacterAnimation.pose(row, column).main_hand
				if row == Player.Facing.BACK:
					grip.x = SIZE.x - grip.x
				ok = ok and hands.get_pixelv(Vector2i(grip) + region.position).a > 0.0
		_check(ok, "衣物無破洞、雙腳接地、握點有手掌 " + str(look))
		var roll := doll.roll_textures(look)
		var grounded := roll.size() == 3
		if grounded:
			var strip := roll[0].get_image()
			for f in Player.CharacterAnimation.ROLL_ANGLES.size():
				var bounds := strip.get_region(Rect2i(f * SIZE.x, 0, SIZE.x, SIZE.y)).get_used_rect()
				grounded = grounded and bounds.end.y == 47 and bounds.size.y >= 16 and bounds.position.x > 0 and bounds.end.x < SIZE.x
		_check(grounded, "翻滾九格腳底或肩背著地，衣物沒有左右裁切 " + str(look))
	_check(doll._cache.size() <= Player.PaperDoll.MAX_CACHED, "合成快取有上限")
	print("Validated %d outfits x 30 frames" % outfits.size())
