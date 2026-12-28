class_name ShopStation
extends Node3D
## 店內可施法的工作台。這個子樹獨立於靜態合批，隨房間卸載。
signal changed(mode: String)

var body: StaticBody3D
var key: String
var source: Vector3
var radius: float
var state: String
var _responses: Dictionary
var _variants := {}


static func attach(parent: Node3D, collider: StaticBody3D, station_id: String, at: Vector3,
		reach: float, responses: Dictionary, initial: String) -> ShopStation:
	var station := ShopStation.new()
	station.body = collider
	station.key = station_id
	station.source = at
	station.radius = reach
	station._responses = responses
	station.state = initial
	parent.add_child(station)
	station.add_to_group("shop_stations")
	return station


func add_variant(mode: String, model: Node3D) -> void:
	add_child(model)
	_variants[model] = mode
	model.visible = state == mode


## 回房時直接呈現上次的外觀。只有實際命中才通知工序動畫。
func show_state(mode: String) -> void:
	state = mode
	for model: Node3D in _variants:
		model.visible = _variants[model] == state


## 以法術主元素為先，混招的主元素無對應時再看配方。一次命中只切換一種外觀。
func react(spell: Dictionary) -> int:
	var element := int(spell.dominant)
	if not _responses.has(element):
		for part: int in spell.elements:
			if _responses.has(part):
				element = part
				break
	if not _responses.has(element) or _responses[element] == state:
		return -1
	show_state(_responses[element])
	changed.emit(state)
	return element
