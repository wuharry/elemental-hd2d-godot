extends SceneTree
## 全 3D 試作的試玩版：照常執行遊戲，只把主角與四種怪物換成柔和卡通的 3D 模型。
## godot --path . --screen 0 --script res://tools/lab_3d/play.gd -- --dev --scene=forest
## 省略 -- 之後的參數會從村莊開始。玩法、碰撞、判定、場景與特效都是正式遊戲的，沒有存檔。
const Driver := preload("res://tools/lab_3d/lab_driver.gd")


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("試玩要開視窗，不能加 --headless。")
		quit(1)
		return
	_start.call_deferred()


func _start() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	root.add_child(Driver.new(game))
