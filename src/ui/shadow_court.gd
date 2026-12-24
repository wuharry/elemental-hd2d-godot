extends "res://src/ui/portrait_menu.gd"
## 影武者的刺客庭院。選取不扣款，買斷後即可配置，回村補充。
signal closed(applied: bool)
signal tactics_requested

const ICONS := preload("res://assets/ui/physical.png")
const Item := FieldKit.Item
const SIZE := Vector2(1360, 836)
const StatusMarks := preload("res://src/ui/status_marks.gd")
const STATUS_ICONS := preload("res://assets/ui/status_marks.png")
const EFFECTS := ["halted", "poisoned", "sleep", "confused"]
const DETAILS := ["0.3 秒", "持續扣血", "受傷即醒", "亂走，暫停追擊"]
const GUIDE := [
	[0, "近身連擊", "連按普攻打出三段。突進接近，迴旋解圍，翻滾拉開。"],
	[5, "重擊與處決", "重擊後普通怪殘血，靠近等普攻轉紅，再按一次。"],
	[9, "潛行與背刺", "潛行到未察覺的怪物背後，等普攻換成背刺再按。"],
	[7, "發條鼠與煙幕瓶", "拖曳瞄準，拉回取消。鼠聲引開怪物，煙幕遮蔽視線。"],
	[10, "戰術腰帶", "輪換鏢可切換鏢種，也能把指定鏢種獨立放一格。"],
]

var _panel: Control
var _stock: Control
var _guide: Control
var _tip: Label
var _buy: Button
var _toggle: Button
var _rows: Array[Button] = []
var _chosen := Item.STAR
var _changed := false


func open(player: Player) -> void:
	if is_open() or not player.physical_enabled:
		return
	_panel = _open_panel(player, SIZE)
	_panel.draw.connect(_draw_room)
	_changed = false
	_label(_panel, "刺客庭院", Rect2(0, 28, SIZE.x, 65), 42, GOLD)
	_label(_panel, "黑市商人", Rect2(54, 376, 362, 56), 32, GOLD)
	_label(_panel, "道具存量", Rect2(54, 507, 362, 52), 27, GOLD)
	_label(_panel, "回村補滿", Rect2(54, 661, 362, 36), 22, Color("#e7d7bf"))
	_toggle = _button(_panel, "Guide", "戰術手冊", Rect2(63, 721, 165, 72), _show_guide)
	_button(_panel, "Configure", "戰術配置", Rect2(242, 721, 165, 72), tactics_requested.emit)
	_button(_panel, "Leave", "離開", Rect2(1150, 721, 156, 72), close)
	_stock = Control.new()
	_stock.size = SIZE
	_stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_stock)
	for i in 4:
		var item := i + Item.STAR
		var row := _button(_stock, "Offer%d" % item, "", Rect2(466, 124 + 127 * i, 830, 113), _select.bind(item))
		row.draw.connect(_draw_row.bind(row, item))
		_rows.append(row)
	_tip = _label(_stock, "", Rect2(466, 642, 830, 55), 26, Color("#ffe7b2"))
	_buy = _button(_stock, "Buy", "", Rect2(466, 721, 648, 72), _purchase, true)
	_buy.add_theme_stylebox_override("disabled", _style(DARK))
	_buy.add_theme_color_override("font_disabled_color", Color("#cca893"))
	_guide = Control.new()
	_guide.size = SIZE
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.hide()
	_guide.draw.connect(_draw_guide)
	_panel.add_child(_guide)
	_select(Item.STAR)


func close() -> void:
	if not is_open():
		return
	_close_panel()
	_rows.clear()
	closed.emit(_changed)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode if event.keycode else event.physical_keycode:
		KEY_ESCAPE, KEY_E: close()
		KEY_TAB: _show_guide()
		KEY_UP: _select(maxi(Item.STAR, _chosen - 1))
		KEY_DOWN: _select(mini(Item.CONFUSE, _chosen + 1))
		KEY_ENTER, KEY_KP_ENTER: _purchase()
		_: return
	get_viewport().set_input_as_handled()


func _show_guide() -> void:
	_guide.visible = not _guide.visible
	_stock.visible = not _guide.visible
	_toggle.text = "返回黑市" if _guide.visible else "戰術手冊"


func _select(item: int) -> void:
	_chosen = item
	var kit := _player.kit
	var price: int = FieldKit.PRICES[item]
	_tip.text = "擊倒敵人可獲得 %d 金幣" % FieldKit.REWARD
	if item == Item.STAR and item not in kit.owned and kit.gold >= price:
		_tip.text = "直線投擲，命中可短暫截停敵人"
	_buy.disabled = item in kit.owned or kit.gold < price
	if item in kit.owned:
		_buy.text = "已買斷"
	elif kit.gold < price:
		_buy.text = "還差 %d 金幣" % (price - kit.gold)
	else:
		_buy.text = "買斷%s　%d 金幣" % [FieldKit.NAMES[item], price]
	for row in _rows:
		row.queue_redraw()
	_panel.queue_redraw()


func _purchase() -> void:
	if not _stock.visible or _buy.disabled or not _player.kit.buy(_chosen):
		return
	_changed = true
	_select(_chosen)
	_tip.text = "到「戰術配置」裝上%s" % FieldKit.NAMES[_chosen]


func _icon(c: Control, id: int, center: Vector2, tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(ICONS, Rect2(center - Vector2(38, 38), Vector2(76, 76)), Rect2(19 * id, 0, 19, 19), tint)


func _draw_row(row: Button, item: int) -> void:
	var selected := _chosen == item
	var kit := _player.kit
	var color := GOLD if selected else Color("#efdcc4")
	if selected:
		row.draw_style_box(_style(PURPLE), Rect2(Vector2.ZERO, row.size))
		row.draw_rect(Rect2(Vector2.ZERO, row.size), GOLD, false, 3)
	_icon(row, FieldKit.MARKS[item], Vector2(62, 56))
	var font := row.get_theme_default_font()
	row.draw_string(font, Vector2(116, 66), FieldKit.NAMES[item], HORIZONTAL_ALIGNMENT_LEFT, 140, 31, color)
	var amount := "%d/%d" % [kit.stock[item], FieldKit.CAPACITY[item]] if item in kit.owned else "×%d" % FieldKit.CAPACITY[item]
	row.draw_string(font, Vector2(230, 65), amount, HORIZONTAL_ALIGNMENT_LEFT, 85, 23, Color("#ddc8a2"))
	StatusMarks.draw(row, STATUS_ICONS, EFFECTS[item - Item.STAR], Vector2(350, 56), 2.5)
	row.draw_string(font, Vector2(390, 65), DETAILS[item - Item.STAR], HORIZONTAL_ALIGNMENT_LEFT, 250, 24, Color("#eddbd2"))
	if item == Item.STAR:
		row.draw_string(font, Vector2(492, 65), "偶發", HORIZONTAL_ALIGNMENT_LEFT, 80, 24, Color("#eddbd2"))
		StatusMarks.draw(row, STATUS_ICONS, "bleeding", Vector2(570, 56), 2.5)
	if item in kit.owned:
		row.draw_texture_rect_region(ATLAS, Rect2(725, 29, 55, 55), Rect2(8 * 19, 0, 19, 19))
	else:
		StatusMarks.draw(row, STATUS_ICONS, "coin", Vector2(712, 56), 2.5)
		row.draw_string(font, Vector2(736, 66), str(FieldKit.PRICES[item]), HORIZONTAL_ALIGNMENT_RIGHT, 52, 28, GOLD)


func _draw_room() -> void:
	var c := _panel
	c.draw_style_box(_style(DARK), Rect2(Vector2.ZERO, SIZE))
	c.draw_style_box(_style(RED), Rect2(484, 22, 392, 76))
	c.draw_style_box(_style(PURPLE), Rect2(46, 124, 378, 580))
	for x in [65, 982]:
		c.draw_rect(Rect2(x, 60, 311, 2), Color("#af8354"))
	var look := Player.WARDROBE.textures(TrainingProps.BROKER)
	_draw_doll(c, look, null, Vector2(235, 362), 6, Rig.Facing.FRONT, 0)
	var kit := _player.kit
	StatusMarks.draw(c, STATUS_ICONS, "coin", Vector2(188, 461), 3)
	c.draw_string(c.get_theme_default_font(), Vector2(225, 472), str(kit.gold), HORIZONTAL_ALIGNMENT_LEFT, 172, 30, GOLD)
	for i in 4:
		var item := kit.needle if i == 3 else i
		var at := Vector2(109 + i * 84, 594)
		c.draw_style_box(_style(DARK), Rect2(at - Vector2(40, 40), Vector2(80, 80)))
		_icon(c, FieldKit.MARKS[item], at, Color.WHITE if item in kit.owned else Color("#685975"))
		if item in kit.owned:
			var amount := "%d/%d" % [kit.stock[item], FieldKit.CAPACITY[item]]
			c.draw_string(c.get_theme_default_font(), at + Vector2(-40, 65), amount, HORIZONTAL_ALIGNMENT_CENTER, 80, 22, GOLD)


func _draw_guide() -> void:
	var font := _guide.get_theme_default_font()
	for i in GUIDE.size():
		var row: Array = GUIDE[i]
		var y := 128 + 112 * i
		_icon(_guide, row[0], Vector2(503, y + 46))
		_guide.draw_string(font, Vector2(560, y + 34), row[1], HORIZONTAL_ALIGNMENT_LEFT, 738, 30, GOLD)
		_guide.draw_string(font, Vector2(560, y + 79), row[2], HORIZONTAL_ALIGNMENT_LEFT, 740, 24, Color.WHITE)
	var tips := "1–4、Q、F、Z、X 自由配置　C 潛行　Tab 換鏢"
	_guide.draw_string(font, Vector2(460, 769), "拖曳瞄準，放開投出，拉回取消。" if OS.has_feature("mobile") else tips,
			HORIZONTAL_ALIGNMENT_CENTER, 655, 24, GOLD)
