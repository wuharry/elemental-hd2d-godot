class_name FieldKit
extends RefCounted
## 影行者腰帶。買斷與選用的鏢種跟著存檔，攜帶量在回到村莊時補滿。
signal changed

enum Item { MOUSE, SMOKE, STAR, POISON, SLEEP, CONFUSE }
const CAPACITY := 2
const NAMES := ["發條鼠", "煙幕瓶", "手裡劍", "毒鏢", "睡眠鏢", "混亂鏢"]
const KEYS := ["mouse", "smoke", "star", "poison", "sleep", "confuse"]
const MARKS := [7, 8, 10, 11, 12, 13]
const PRICES := [0, 0, 30, 20, 25, 25]
const INITIAL_GOLD := 30
const REWARD := 10
const REACH := 5.0
const SMOKE_RADIUS := 2.2
const SMOKE_SECONDS := 4.5
const NONE := -1

var gold := INITIAL_GOLD
var owned: Array[int] = [Item.MOUSE, Item.SMOKE]
var needle := Item.POISON
var stock: Array[int] = [CAPACITY, CAPACITY, 0, 0, 0, 0]
var selected := NONE
var source := ""
var aim := Vector3.ZERO
var released := false
var landing := Vector3.INF


func earn() -> void:
	gold += REWARD
	changed.emit()


func buy(item: int) -> bool:
	if item < Item.STAR or item >= NAMES.size() or item in owned or gold < PRICES[item]:
		return false
	gold -= PRICES[item]
	owned.append(item)
	stock[item] = CAPACITY
	if item >= Item.POISON:
		needle = item
	changed.emit()
	return true


func cycle_needle() -> bool:
	if selected != NONE:
		return false
	var count := NAMES.size() - Item.POISON
	for i in range(1, count):
		var next := Item.POISON + (needle - Item.POISON + i) % count
		if next in owned:
			needle = next
			changed.emit()
			return true
	return false


func export_data() -> Dictionary:
	var purchases := []
	for id in owned:
		if id >= Item.STAR:
			purchases.append(KEYS[id])
	return {"gold": gold, "purchases": purchases, "needle": KEYS[needle]}


func restore(data: Variant) -> void:
	cancel()
	gold = INITIAL_GOLD
	owned.assign([Item.MOUSE, Item.SMOKE])
	needle = Item.POISON
	stock.fill(0)
	if data is Dictionary:
		var amount: Variant = data.get("gold")
		if (amount is float or amount is int) and is_finite(amount) and amount >= 0:
			gold = int(amount)
		if data.get("purchases") is Array:
			for key in data.purchases:
				var item := KEYS.find(key)
				if item >= Item.STAR and item not in owned:
					owned.append(item)
					if item >= Item.POISON:
						needle = item
		var active := KEYS.find(data.get("needle"))
		if active >= Item.POISON and active in owned:
			needle = active
	refill()


func refill() -> bool:
	cancel()
	var used := false
	for item in owned:
		used = used or stock[item] < CAPACITY
		stock[item] = CAPACITY
	return used


func begin(item: int, owner: String) -> bool:
	if selected != NONE or owner.is_empty() or item not in owned or stock[item] <= 0:
		return false
	if item >= Item.POISON and item != needle:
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
