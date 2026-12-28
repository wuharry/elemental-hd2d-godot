extends SceneTree
## 三渲二軟泥的檢查。全部在實際的森林裡做，怪物、碰撞和狀態都用遊戲本身的。
## godot --headless --path . --fixed-fps 60 --script res://tools/anime_mage/slime_test.gd -- --dev --scene=forest
const Driver := preload("res://tools/tide_mage/wizard_driver.gd")
const Slime := preload("res://tools/anime_mage/anime_slime.gd")
const State := EnemyAwareness.State
var game: Node
var driver: Driver
var passed := 0
var failures := 0


## 排在模型更新之後取樣，量到的才是這一幀真正畫出來的樣子。
class Probe extends Node:
	var sample: Callable
	func _init(action: Callable) -> void:
		process_priority = 200
		sample = action
	func _process(_delta: float) -> void: sample.call()


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
		push_error(label)
		print("沒過：",label)


func _frames(count: int) -> void:
	for i in count: await process_frame


func _open(shown := true) -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	driver = Driver.new(game)
	root.add_child(driver)
	driver.slimes.show_models(shown)
	game.player.accept_keyboard = false
	game.player.combat_state.health = 9999.


func _close() -> void:
	driver.queue_free()
	game.queue_free()
	await _frames(4)


func _slimes() -> Array[ElementalEnemy]:
	var out: Array[ElementalEnemy] = []
	for mob: ElementalEnemy in game.spell_runtime.enemies:
		if is_instance_valid(mob) and mob.kind=="mire_slime": out.append(mob)
	return out


func _cure(mob: ElementalEnemy) -> void:
	mob.combat_state.statuses.clear()
	mob.combat_state.statuses["wet"] = 4.
	mob.combat_state.changed.emit()


# 網格：貼地、置中、大小和人物合理，左右兩眼的位置都在曲面上。
func _shape() -> void:
	var box := Slime.BODY.get_aabb()
	var mage: Node3D = driver.wizard
	var tall: float = (mage.j.head.global_position.y-mage.global_position.y)+.54*mage.scale.y
	_check(absf(box.position.y)<.004,"腳底貼地")
	_check(absf(box.get_center().x)<.02 and absf(box.get_center().z)<.02,"身體置中")
	_check(box.size.y/tall>.42 and box.size.y/tall<.60,"約人物一半高，實際 %.2f"%(box.size.y/tall))
	# 像素版身體 0.98 公尺寬。輪廓差不多大，遊戲裡的距離感才不會變。
	_check(absf(box.size.x-.98)<.06,"和原本的紙片同寬")


# 只換軟泥，其他怪物維持紙片。切回像素要一項不差地還原。
func _swapping() -> void:
	var layer := driver.slimes
	var others := 0
	for mob: ElementalEnemy in game.spell_runtime.enemies:
		var card: Sprite3D = mob._body.sprite
		if mob.kind=="mire_slime":
			_check(layer.model_of(mob)!=null and layer.model_of(mob).is_visible_in_tree(),"軟泥換成 3D")
			_check(card.layers==0 and card.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"紙片和影子收起來")
		else:
			others += 1
			_check(layer.model_of(mob)==null and card.layers!=0 and mob._body.find_children("AnimeSlime*","",true,false).is_empty(),
					"其他怪物不動："+mob.kind)
	_check(_slimes().size()==2 and others>0,"森林東口有軟泥也有別的怪")
	driver.show_model(false)
	await _frames(2)
	for mob in _slimes():
		var fresh := Sprite3D.new()
		var card: Sprite3D = mob._body.sprite
		_check(card.layers==fresh.layers and card.cast_shadow==fresh.cast_shadow and not layer.model_of(mob).visible,"P 切回像素紙片")
		_check((mob._freeze_root.get_child(0) as MeshInstance3D).layers!=0,"原本的冰柱還原")
		fresh.free()
	driver.show_model(true)
	await _frames(2)
	for mob in _slimes():
		_check(mob._body.find_children("AnimeSlime*","",true,false).size()==1,"切換後沒有多掛一份")


# 位置跟著遊戲走：跳的高度和紙片相同，轉身有過程，警覺時腳不離地。
func _motion() -> void:
	var mob := _slimes()[0]
	var model := driver.slimes.model_of(mob)
	var seen := {"gap":0.,"hops":0,"top":0.,"low":0.,"spin":0.,"yaw":model.global_rotation.y}
	var probe := Probe.new(func() -> void:
		if not is_instance_valid(model): return
		var column := mob._body.sprite.frame_coords.x
		# 警覺時紙片整張抬高 9 公分，立體版改成踮高，不比這一段。
		if column>=4 and column<10 and mob.awareness.state!=State.SUSPICIOUS:
			seen.hops += 1
			seen.gap = maxf(seen.gap,absf(model.global_position.y-mob._body.global_position.y))
			seen.top = maxf(seen.top,model.global_position.y)
		seen.low = minf(seen.low,model.global_position.y)
		seen.spin = maxf(seen.spin,absf(angle_difference(seen.yaw,model.global_rotation.y)))
		seen.yaw = model.global_rotation.y)
	root.add_child(probe)
	await _frames(200)
	probe.free()
	_check(seen.hops>20 and seen.top>.12,"追人時有跳，最高 %.2f"%seen.top)
	_check(seen.low>-.004,"沒有陷進地面，最低 %.3f"%seen.low)
	_check(seen.gap<.05,"跳的高度和遊戲一致，最多差 %.3f"%seen.gap)
	_check(seen.spin<.60,"轉身不是一瞬間，單幀最多 %.2f 弧度"%seen.spin)
	_check(absf(angle_difference(model.global_rotation.y,mob._body.global_rotation.y))<.10,"轉完朝向同一邊")
	_check(model.mood==Slime.Mood.ANGRY,"追人時是生氣的臉")


func _statuses() -> void:
	var mob := _slimes()[0]
	var model := driver.slimes.model_of(mob)
	var pillar: MeshInstance3D = mob._freeze_root.get_child(0)
	_cure(mob)
	mob.combat_state.apply([Elements.Type.ICE] as Array[int],1.)
	await _frames(24)
	_check(mob.combat_state.has_status("frozen") and model.held and model.ice.visible and model._frost>.9,"冰凍時停住、結霜、長出冰晶")
	_check(mob._freeze_root.visible and pillar.layers==0,"擋住身體的冰柱收起來")
	var still: Vector4 = model.shape.get_instance_shader_parameter("squash")
	await _frames(10)
	_check(still.is_equal_approx(model.shape.get_instance_shader_parameter("squash")),"凍住時身體不動")
	_cure(mob)
	await _frames(24)
	_check(not model.held and not model.ice.visible and model._frost<.05,"解凍後恢復")
	mob.combat_state.apply([Elements.Type.WATER,Elements.Type.EARTH] as Array[int],1.)
	await _frames(30)
	_check(model._mud>.95 and not model.held,"裹泥")
	mob.combat_state.apply([Elements.Type.FIRE] as Array[int],1.)
	await _frames(40)
	_check(mob.combat_state.has_status("petrified") and model._stone>.95 and model.held,"石化時變石頭並停住")
	_cure(mob)
	await _frames(40)
	_check(model._stone<.05 and model._mud<.05,"石化和泥會退掉")
	mob.combat_state.statuses["paralyzed"] = 1.
	await _frames(3)
	_check(model.shocked and model.held,"麻痺")
	_cure(mob)
	mob.combat_state.statuses["confused"] = .4
	await _frames(4)
	_check(model.mood==Slime.Mood.DIZZY and not model.held,"混亂")
	_cure(mob)
	mob.combat_state.statuses["sleep"] = .6
	await _frames(30)
	_check(model.mood==Slime.Mood.ASLEEP and model._face.x>.9 and model.position.y<.01,"睡著閉眼、留在地上")
	_cure(mob)


func _hits() -> void:
	var mob := _slimes()[0]
	var model := driver.slimes.model_of(mob)
	await _frames(60)
	# 持續扣血不能每幀都彈。
	model.spray.visible = false
	model._speed = 0.
	mob.combat_state.health -= .1
	await _frames(1)
	_check(model._hurt>0. and model._flash==0.,"小額扣血只皺臉")
	await _frames(30)
	mob.combat_state.health -= 9.
	await _frames(1)
	_check(model._flash>.5 and model.spray.visible,"挨打會閃、濺水")
	await _frames(70)
	_check(model._flash==0. and model._hurt==0. and not model.spray.visible,"反應會結束")
	var wide := 0.
	for i in 260:
		await process_frame
		wide = maxf(wide,model._face.w)
		if wide>.8: break
	_check(wide>.8,"出手時張口")


func _defeat() -> void:
	var layer := driver.slimes
	var mob := _slimes()[0]
	var model := layer.model_of(mob)
	mob.combat_state.apply([Elements.Type.ARCANE] as Array[int],999.)
	await _frames(4)
	_check(not is_instance_valid(mob) or mob._dead,"打倒")
	_check(is_instance_valid(model) and model.melting>0. and model.get_parent()==game.world,"留在原地癱掉")
	await _frames(20)
	_check(not is_instance_valid(model) or model.height<.6,"塌下去")
	await _frames(70)
	_check(not is_instance_valid(model) and layer._melting.is_empty() and layer._slimes.size()==1,"癱完收乾淨")
	mob = _slimes()[0]
	model = layer.model_of(mob)
	mob._falling = true
	await _frames(50)
	_check(not is_instance_valid(model) and layer._melting.is_empty(),"掉下裂谷不留水灘")
	_check(game.world.find_children("AnimeSlime*","",true,false).is_empty(),"場上沒有殘留")


# 走到別區，新的軟泥照樣換上，前一區的不留。
func _travel() -> void:
	var layer := driver.slimes
	game.switch_scene("frost_belfry")
	await _frames(6)
	# 打倒後水灘還沒收完就換區。
	_slimes()[0].combat_state.apply([Elements.Type.ARCANE] as Array[int],999.)
	await _frames(4)
	_check(layer._melting.size()==1,"正在癱掉")
	game.switch_scene("frost_pass")
	await _frames(6)
	_check(layer._melting.is_empty(),"換區後不留沒收完的水灘")
	var here := _slimes()
	_check(here.size()==2 and layer._slimes.size()==2,"霜徑的兩隻都接手，舊的清掉")
	for mob in here:
		_check(layer.model_of(mob)!=null and layer.model_of(mob).is_visible_in_tree() and mob._body.sprite.layers==0,"換區後是 3D")
	driver.show_model(false)
	game.switch_scene("forest")
	await _frames(6)
	for mob in _slimes():
		_check(mob._body.sprite.layers!=0 and not layer.model_of(mob).visible,"切成像素後換區，新怪也是像素")
	var mob := _slimes()[0]
	mob.combat_state.health -= 12.
	await _frames(2)
	driver.show_model(true)
	await _frames(1)
	_check(layer.model_of(mob)._flash==0. and not layer.model_of(mob).spray.visible,"切回 3D 不補演之前的挨打")


func _run() -> void:
	_open()
	game._place_player(Vector2(22.4,-2.4))
	await _frames(6)
	_shape()
	await _swapping()
	await _motion()
	await _statuses()
	await _hits()
	await _defeat()
	await _travel()
	await _close()
	_finish("slime_test")


func _finish(title: String) -> void:
	print("%s: PASS %d FAIL %d"%[title,passed,failures])
	quit(mini(failures,1))
