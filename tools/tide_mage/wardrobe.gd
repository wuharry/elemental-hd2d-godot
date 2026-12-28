extends Control
## 獨立試裝架。只有這個區域接收點選，右側以外保留角色操作。
signal selected(item: int, step: int)
const ORDER := [0,7,1,2,3,4,5,6]
const LABELS := ["髮型","髮色","表情","頭飾","服裝","披肩","靴子","法杖","臉型"]
enum Action { SHAPE = 8, BASE, DEFAULT, DEPART, CLOSE, ZOOM }
# 臉型放在表情下方。穿搭仍用原有的 1–8，臉型獨立於套裝。
const ROWS := [0,1,2,Action.SHAPE,3,4,5,6,7]
const NAVY := Color("101a32f6")
const GOLD := Color("eaca8d")
const FAINT := Color("70859f")
const ICE := Color("9beadf")
const PAPER := Color("fff4dc")
const WIDTH := 492
const HEIGHT := 882
const START := 190
const GAP := 60
var model: Node3D
var font := SystemFont.new()
var hot := -1
var close_up := false
const FACE_BUTTON := Rect2(282,32,126,47)


func _ready() -> void:
	font.font_names = PackedStringArray(["Microsoft JhengHei UI","Microsoft JhengHei","Noto Sans CJK TC","PingFang TC"])
	font.font_weight = 600
	set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	size = Vector2(WIDTH,HEIGHT)
	offset_left = -WIDTH-64.
	offset_right = -64.
	offset_top = -HEIGHT*.5
	offset_bottom = HEIGHT*.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_leave)


func _leave() -> void:
	hot = -1
	queue_redraw()


func _row(idx: int) -> float:
	return START+GAP*idx+(30 if idx>3 else 0)


func _text(word: String, x: float, y: float, px: int, color: Color, width := -1) -> void:
	draw_string(font,Vector2(x,y),word,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,px,color)


func _star(center: Vector2, r: float, tint: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(center+Vector2.UP.rotated(TAU*i/8.)*r*(1. if i%2==0 else .34))
	draw_colored_polygon(pts,tint)


func _arrow(center: Vector2, side: int, glow: bool) -> void:
	var wing := Vector2(6*side,0)
	draw_polyline(PackedVector2Array([center-wing+Vector2.UP*10,center+wing,center-wing+Vector2.DOWN*10]),
		ICE if glow else GOLD,3.,true)


func _hit(p: Vector2) -> int:
	if not Rect2(Vector2.ZERO,size).has_point(p): return -1
	if FACE_BUTTON.has_point(p): return Action.ZOOM
	if p.y<94 and p.x>410: return Action.CLOSE
	if p.y>99 and p.y<162: return Action.BASE if p.x<WIDTH*.5 else Action.DEFAULT
	if p.y>768 and p.y<850: return Action.DEPART
	for i in ROWS.size():
		if absf(p.y-_row(i)-20.)<30. and p.x>117: return ROWS[i]
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		hot = _hit(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot>=0 else CURSOR_ARROW
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and hot>=0:
			selected.emit(hot,-1 if event.position.x<217. else 1)
		queue_redraw()
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(4,7,WIDTH,HEIGHT),Color("050b18a0"))
	draw_rect(Rect2(0,0,WIDTH,HEIGHT),NAVY)
	draw_rect(Rect2(0,0,WIDTH,HEIGHT),GOLD,false,2)
	draw_rect(Rect2(8,8,WIDTH-16,HEIGHT-16),Color("6c624e"),false,1)
	for d in [Vector2(8,8),Vector2(WIDTH-8,8),Vector2(8,HEIGHT-8),Vector2(WIDTH-8,HEIGHT-8)]: _star(d,9,GOLD)
	draw_arc(Vector2(57,56),21,0,TAU,48,GOLD,1.5,true)
	_star(Vector2(57,56),28,GOLD)
	_star(Vector2(57,56),10,ICE)
	_text("星潮試衣間",94,68,33,PAPER)
	var color := ICE if hot==Action.ZOOM or close_up else GOLD
	draw_rect(FACE_BUTTON,Color("27575e") if close_up else Color("20394e"))
	draw_rect(FACE_BUTTON,color,false,1.5)
	draw_arc(Vector2(301,53),8,0,TAU,28,color,2.,true)
	draw_line(Vector2(307,59),Vector2(314,66),color,2.,true)
	draw_line(Vector2(297,53),Vector2(305,53),color,1.5,true)
	if not close_up: draw_line(Vector2(301,49),Vector2(301,57),color,1.5,true)
	_text("全身 F" if close_up else "臉部 F",319,64,22,color,81)
	var c := Vector2(WIDTH-53,56)
	for s in [-1,1]: draw_line(c+Vector2(-10,-10*s),c+Vector2(10,10*s),ICE if hot==Action.CLOSE else GOLD,2.,true)
	for i in 2:
		var x := 34.+i*217.
		var active: bool = model.style==(model.DEFAULT if i==1 else model.BASE)
		draw_rect(Rect2(x,101,207,55),Color("20394e") if not active else Color("27575e"))
		draw_rect(Rect2(x,101,207,55),ICE if active or hot==Action.BASE+i else FAINT,false,1.5)
		_text("見習套裝" if i==0 else "月潮套裝",x,137,24,ICE if active else PAPER,207)
	for row in ROWS.size():
		var i: int = ROWS[row]
		var y := _row(row)
		if row==4:
			draw_line(Vector2(35,y-25),Vector2(WIDTH-35,y-25),Color("786747"),1.)
			_star(Vector2(WIDTH*.5,y-25),9,GOLD)
		draw_rect(Rect2(34,y+4,29,31),Color("2b3a53"))
		_text(str(i+1),34,y+27,19,Color("b2c7dd"),29)
		_text(LABELS[i],77,y+29,23,Color("c2cedf"))
		draw_rect(Rect2(158,y-7,300,54),Color("283e55") if i==hot else Color("1c2b44"))
		_arrow(Vector2(184,y+20),-1,hot==i)
		_arrow(Vector2(431,y+20),1,hot==i)
		var word: String
		if i==Action.SHAPE:
			word = model.face_name()
		else:
			var item: int = ORDER[i]
			word = model.CHOICES[item][model.style[item]]
		_text(word,185,y+29,25,PAPER,246)
		if i==1:
			var tone: Color = [Color("c7e6ff"), Color("c1683d"), Color("424577")][model.style[ORDER[i]]]
			draw_circle(Vector2(251,y+20),10,GOLD,true,-1.,true)
			draw_circle(Vector2(251,y+20),9,tone,true,-1.,true)
	draw_rect(Rect2(34,774,424,64), Color("ffe7a7") if hot==Action.DEPART else GOLD)
	_text("穿這套出發   ·   C",34,817,26,Color("1d2137"),424)
