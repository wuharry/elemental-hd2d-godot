class_name FieldKit
extends RefCounted
## 隨角色跨圖的攜帶量。按下只預覽，放開後由物理世界驗落點才扣一份。

enum Item { MOUSE, SMOKE }
const CAPACITY := 2
const NAMES := ["發條鼠", "煙幕瓶"]
const REACH := 5.0
const SMOKE_SECONDS := 4.5
const SMOKE_RADIUS := 2.2
const NONE := -1

var stock: Array[int] = [CAPACITY, CAPACITY]
var selected := NONE
var source := ""
var aim := Vector3.ZERO
var released := false
var landing := Vector3.INF


func refill() -> bool:
	cancel()
	var used: bool = stock.min() < CAPACITY
	stock.fill(CAPACITY)
	return used


func begin(item: int, owner: String) -> bool:
	if selected != NONE or owner.is_empty() or item < 0 or item >= stock.size() or stock[item] <= 0:
		return false
	selected = item
	source = owner
	return true


func release(owner: String) -> void:
	if selected != NONE and source == owner:
		released = true


func cancel() -> void:
	selected = NONE
	source = ""
	aim = Vector3.ZERO
	landing = Vector3.INF
	released = false


func consume() -> bool:
	if not released or selected == NONE or stock[selected] <= 0 or not landing.is_finite():
		return false
	stock[selected] -= 1
	cancel()
	return true
