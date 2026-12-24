class_name FieldKit
extends RefCounted
## 影武者戰術配置。八格、買斷與選用的鏢種跟著存檔，攜帶量在回到村莊時補滿。
signal changed
signal layout_changed

enum Item { MOUSE, SMOKE, STAR, POISON, SLEEP, CONFUSE }
const CAPACITY: Array[int] = [3, 2, 8, 5, 2, 3]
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

# 欄位只記動作代號，不複製庫存或冷卻。dart 跟著換鏢鍵，其餘三種鏢固定。
const DEFAULT_SLOTS: Array[String] = ["rush", "spin", "heavy", "roll", "mouse", "smoke", "star", "dart"]
const BUTTONS := ["1", "2", "3", "4", "Q", "F", "Z", "X"]
const CODES := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_Q, KEY_F, KEY_Z, KEY_X]
const SKILLS := {
	"rush": PhysicalCombat.Action.RUSH, "spin": PhysicalCombat.Action.SPIN,
	"heavy": PhysicalCombat.Action.HEAVY, "roll": PhysicalCombat.Action.ROLL,
}

var slots: Array[String] = DEFAULT_SLOTS.duplicate()

var gold := INITIAL_GOLD
var owned: Array[int] = [Item.MOUSE, Item.SMOKE]
var needle := Item.POISON
var stock: Array[int] = []
## 這一趟已付過賞金的怪物。回村補給時清空，不寫入存檔。
var _paid := {}
var selected := NONE
var source := ""
var aim := Vector3.ZERO
var released := false
var landing := Vector3.INF


func _init() -> void:
	stock.resize(NAMES.size())
	refill()


func item_for(binding: String) -> int:
	return needle if binding == "dart" else KEYS.find(binding)


func valid_slots(values: Variant) -> bool:
	if not values is Array or values.size() != DEFAULT_SLOTS.size():
		return false
	var used := {}
	for key in values:
		if not key is String or used.has(key):
			return false
		if key not in DEFAULT_SLOTS and KEYS.find(key) not in owned:
			return false
		used[key] = true
	return true


func set_slots(values: Array) -> bool:
	if not valid_slots(values):
		return false
	if values != slots:
		cancel()
		slots.assign(values)
		layout_changed.emit()
		changed.emit()
	return true


## bounty 是怪物在該區的固定編號，同一趟只付一次。空字串代表沒有編號的臨時怪物，照常付款。
func earn(bounty := "") -> bool:
	if not bounty.is_empty():
		if _paid.has(bounty):
			return false
		_paid[bounty] = true
	gold += REWARD
	changed.emit()
	return true


func buy(item: int) -> bool:
	if item < Item.STAR or item >= NAMES.size() or item in owned or gold < PRICES[item]:
		return false
	gold -= PRICES[item]
	owned.append(item)
	stock[item] = CAPACITY[item]
	if item >= Item.POISON:
		needle = item
	changed.emit()
	return true


func cycle_needle() -> bool:
	if selected != NONE or "dart" not in slots:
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
	return {"gold": gold, "purchases": purchases, "needle": KEYS[needle], "slots": slots.duplicate()}


func restore(data: Variant) -> void:
	cancel()
	gold = INITIAL_GOLD
	owned.assign([Item.MOUSE, Item.SMOKE])
	needle = Item.POISON
	stock.fill(0)
	slots = DEFAULT_SLOTS.duplicate()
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
		if valid_slots(data.get("slots")):
			slots.assign(data.slots)
	refill()
	layout_changed.emit()


func refill() -> bool:
	cancel()
	_paid.clear()
	var used := false
	for item in owned:
		used = used or stock[item] < CAPACITY[item]
		stock[item] = CAPACITY[item]
	return used


func begin(item: int, owner: String) -> bool:
	if selected != NONE or owner.is_empty() or item not in owned or stock[item] <= 0:
		return false
	if KEYS[item] not in slots and not (item == needle and "dart" in slots):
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
