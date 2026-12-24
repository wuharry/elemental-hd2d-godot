extends RefCounted
## 圖集欄位給 HUD 與 gen_ui_atlas 共用。基本狀態沿用元素鍵的像素圖。
const EXTRA := ["sleep", "confused", "petrified", "mud", "slow", "bleeding", "vulnerable",
	"conductive", "rooted", "halted", "heavy_burning", "coin"]
const ELEMENTS := {
	"wet": Elements.Type.WATER, "frozen": Elements.Type.ICE, "burning": Elements.Type.FIRE,
	"paralyzed": Elements.Type.LIGHTNING, "poisoned": Elements.Type.POISON, "mist": Elements.Type.MIST,
}
const ORDER := ["petrified", "frozen", "sleep", "paralyzed", "rooted", "confused", "heavy_burning",
	"burning", "poisoned", "bleeding", "vulnerable", "conductive", "mud", "wet", "halted", "slow"]


static func active(state: CombatState) -> Array[String]:
	var marks: Array[String] = []
	if state.statuses.is_empty() and not state.is_concealed:
		return marks
	# 硬控優先。冰封與泥濘自帶水，解除定身後才顯示殘留的緩速。
	for key: String in ORDER:
		if not state.has_status(key):
			continue
		if key == "wet" and ("frozen" in marks or "mud" in marks):
			continue
		if key == "slow" and (state.is_immobilized() or "halted" in marks):
			continue
		if key == "burning" and "heavy_burning" in marks:
			continue
		marks.append(key)
	if state.is_concealed:
		marks.append("mist")
	return marks


static func draw_element(canvas: CanvasItem, element: int, center: Vector2, magnification: float, tint := Color.WHITE) -> void:
	var atlas: Texture2D = preload("res://assets/ui/element_icons.png")
	var col := Elements.ICON_ORDER.find(element)
	if col < 0:
		col = Elements.FUSED_ICON_ORDER.find(element)
		atlas = preload("res://assets/ui/fused_element_icons.png")
	if col < 0:
		return
	var tile := Vector2.ONE * atlas.get_height()
	var size := (tile * magnification).round()
	var dst := Rect2((center - size * 0.5).round(), size)
	var src := Rect2(Vector2(col * tile.x, 0), tile)
	canvas.draw_texture_rect_region(atlas, dst, src, tint)


static func draw(canvas: CanvasItem, strip: Texture2D, key: String, center: Vector2, zoom: float) -> void:
	if ELEMENTS.has(key):
		draw_element(canvas, ELEMENTS[key], center, zoom)
		return
	var column := EXTRA.find(key)
	var tile := strip.get_height()
	var size := Vector2.ONE * roundf(tile * zoom)
	canvas.draw_texture_rect_region(strip, Rect2((center - size * 0.5).round(), size),
		Rect2(column * tile, 0, tile, tile))
