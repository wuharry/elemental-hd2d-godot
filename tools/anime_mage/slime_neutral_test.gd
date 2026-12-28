extends "res://tools/anime_mage/slime_test.gd"
## 換外觀不能動到玩法。godot --headless --path . --fixed-fps 60 --script res://tools/anime_mage/slime_neutral_test.gd -- --dev --scene=forest


# 開著和關掉 3D 外觀各跑一次同樣的遭遇，怪物的位置、血量和狀態必須完全相同。
func _replay(shown: bool) -> Array:
	seed(20261229)
	_open(shown)
	game._place_player(Vector2(22.4,-2.4))
	var log := []
	for i in 260:
		await physics_frame
		if i==90: _slimes()[0].combat_state.apply([Elements.Type.ICE] as Array[int],6.)
		if i==200: _slimes()[1].combat_state.apply([Elements.Type.WATER,Elements.Type.EARTH] as Array[int],6.)
		if i%10==0:
			for mob: ElementalEnemy in game.spell_runtime.enemies:
				log.append([mob.global_position,mob.combat_state.health,mob.awareness.state,mob._attack_cd])
	log.append(game.player.combat_state.health)
	await _close()
	return log


func _run() -> void:
	var plain := await _replay(false)
	var solid := await _replay(true)
	var first: Array = plain[0]
	var last: Array = plain[-4]
	_check(plain.size()>60 and first[0].distance_to(last[0])>.3 and last[1]<first[1],"這段遭遇裡怪物有移動、有受傷")
	_check(plain==solid,"3D 外觀不影響怪物的行動和數值")
	_finish("slime_neutral_test")
