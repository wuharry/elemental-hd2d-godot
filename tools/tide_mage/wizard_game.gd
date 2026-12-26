extends SceneTree
## 另開一場實際冒險，保留 main 的地圖、存檔規則、操作、敵人、施法與鏡頭。
## godot --path . --script res://tools/tide_mage/wizard_game.gd -- --dev --scene=forest
const Driver := preload("res://tools/tide_mage/wizard_driver.gd")


func _init() -> void:
	_start.call_deferred()


func _start() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	root.add_child(Driver.new(game))
