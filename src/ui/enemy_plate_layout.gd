extends RefCounted
## 全部使用 HUD 座標。先排鎖定目標，再排警戒怪與其餘小血條。
## 每次移動的是整組圖示，保留上一幀仍合用的位置，避免怪物交錯時來回跳動。

var bounds: Rect2
var occupied: Array[Rect2] = []
var heads: Array[Rect2] = []
var _previous := {}
var _current := {}
const LANES := [
	Vector2(0, -20), Vector2(-24, 0), Vector2(24, 0),
	Vector2(0, -40), Vector2(-24, -20), Vector2(24, -20),
	Vector2(-24, -40), Vector2(24, -40), Vector2(0, -60),
	Vector2(-56, 0), Vector2(56, 0), Vector2(-56, -20), Vector2(56, -20),
	Vector2(-56, -40), Vector2(56, -40), Vector2(-56, -60), Vector2(56, -60),
	Vector2(0, -80), Vector2(-56, -80), Vector2(56, -80),
	Vector2(-84, 0), Vector2(84, 0), Vector2(-84, -40), Vector2(84, -40),
	Vector2(-84, -80), Vector2(84, -80), Vector2(0, -100),
]


func begin(view: Rect2) -> void:
	bounds = view
	occupied.clear()
	heads.clear()
	_previous = _current
	_current = {}


func free_at(box: Rect2, avoid_heads := true) -> bool:
	if not bounds.encloses(box):
		return false
	for other in occupied:
		if box.intersects(other):
			return false
	if avoid_heads:
		for head in heads:
			if box.intersects(head):
				return false
	return true


func _inside(box: Rect2) -> Vector2:
	return box.position.clamp(bounds.position, bounds.end - box.size) - box.position


func place(id: int, box: Rect2, focus: bool) -> Vector2:
	var shift := _inside(box)
	var candidate := Rect2(box.position + shift, box.size)
	var previous: Vector2 = _previous.get(id, Vector2.ZERO)
	# 回到頭頂需要多一點餘裕，避免只差一個像素就切換。
	if free_at(candidate.grow(0.0 if previous.is_zero_approx() else 5.0)):
		return _keep(id, box, shift)
	if not focus and not previous.is_zero_approx() and previous.length() <= 160.0 and free_at(Rect2(box.position + previous, box.size)):
		return _keep(id, box, previous)
	# 只在頭頂附近有限搜尋，不把後排血條一路往下推到角色身上。
	for lane: Vector2 in LANES:
		if focus and absf(lane.x) > 24:
			continue
		var offset := shift + lane
		if free_at(Rect2(box.position + offset, box.size)):
			return _keep(id, box, offset)
	if not focus:
		# 多隻怪正好疊在同一點時，沿鎖定框兩側向上排。警示圖示占左邊的空間。
		var anchor_x := box.end.x - 26.0
		for row in 5:
			for x: float in [anchor_x - 64.0 - box.size.x, anchor_x + 64.0]:
				var origin := Vector2(x, box.position.y - row * 24.0)
				if free_at(Rect2(origin, box.size)):
					return _keep(id, box, origin - box.position)
	else:
		# 邊緣或搖桿旁，優先保留鎖定資訊。此時允許掠過怪物，仍避開操作鍵。
		for distance in range(0, 337, 24):
			for direction in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
				var offset: Vector2 = shift + direction * distance
				if free_at(Rect2(box.position + offset, box.size), false):
					return _keep(id, box, offset)
	# 空間耗盡時收起低優先度小條，避免錯指遠處的怪。
	return Vector2.INF


func _keep(id: int, box: Rect2, offset: Vector2) -> Vector2:
	_current[id] = offset
	occupied.append(Rect2(box.position + offset, box.size).grow(4.0))
	return offset
