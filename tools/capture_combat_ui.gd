extends SceneTree
## godot --path . --fixed-fps 60 --script res://tools/capture_combat_ui.gd
## 在同一處重現組招、快捷與近戰。只用腳本角色，不讀寫玩家存檔。
const E := Elements.Type
var scene: Node
var hero: Player
var failed := false


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("戰鬥 HUD 截圖需要視窗")
		quit(1)
		return
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func _shot(tag: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var png := root.get_texture().get_image()
	var path := "res://test_output/combat_ui_%s_%s.png" % [tag, png.get_width()]
	if png.save_png(path) != OK:
		push_error("截圖失敗 " + path)
		failed = true
		return
	print(path)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.switch_scene("forest")
	hero = scene.player
	hero.accept_keyboard = false
	scene._place_player(Vector2(22.2, -1.8))
	for i in 60:
		await process_frame
	await _shot("idle")
	hero.combat_state.apply_physical(39)
	hero.combat_state.activate_shield(E.EARTH)
	for element in [E.ICE, E.WATER, E.FIRE]:
		hero.queue.add(element)
	for i in 10:
		await process_frame
	await _shot("mage")
	_check(hero.queue.can_fuse() and hero.combat_state.shield_hp > 0.0, "法師截圖缺少融合或石甲")
	_check(scene.hud._damage_tail > scene.hud._hp_fraction, "受傷時缺少扣血殘影")
	for i in 20:
		await process_frame
	scene.hud._show_keys = false
	await _shot("touch")
	_check(is_equal_approx(scene.hud._damage_tail, scene.hud._hp_fraction), "扣血殘影沒有收回")
	scene.hud._show_keys = true
	var spell: Array[int] = [E.FIRE, E.FIRE]
	var id: String = hero.knowledge.manual_spell(spell).id
	for i in SpellKnowledge.PROTOTYPE_MASTERY_USES:
		hero.knowledge.record_use(id)
	_check(hero.knowledge.equip_shortcut(0, spell) and hero.arm_shortcut(0), "快捷法術未就緒")
	await _shot("shortcut")
	_check(hero.queue.slots == [E.ICE, E.WATER, E.FIRE], "快捷選取改變了手動佇列")
	hero.cancel_cast_selection()
	hero.knowledge.start_cooldown(hero.knowledge.shortcut_spell(0))
	_check(hero.queue.fuse_last_two() and hero.queue.slots == [E.ICE, E.STEAM], "水火融合未收成一格")
	for i in 12:
		await process_frame
	await _shot("fused")
	hero.queue.clear()
	hero.combat_state.reset()
	hero.set_physical_enabled(true)
	hero.equip_outfit(Player.PaperDoll.SHADOW_DEFAULT)
	hero.combat_state.apply_physical(78)
	for i in 46:
		await process_frame
	hero.physical.cooldowns[PhysicalCombat.Action.RUSH] = 1.2
	hero.request_physical(PhysicalCombat.Action.ATTACK)
	for i in 8:
		await process_frame
	await _shot("shadow")
	_check(hero.physical.combo == 1 and hero.physical.cooldowns[PhysicalCombat.Action.RUSH] > 0.0, "影武者缺少連段或冷卻")
	hero.kit.gold = 100
	for item in [FieldKit.Item.STAR, FieldKit.Item.POISON, FieldKit.Item.SLEEP]:
		hero.kit.buy(item)
	scene.hud._show_keys = false
	await _shot("belt")
	scene.hud._show_keys = true
	hero.set_physical_enabled(false)
	hero.equip_outfit(Player.PaperDoll.DEFAULT)
	scene._place_player(scene.world.def.element_altars[E.EARTH])
	for i in 30:
		await process_frame
	for element in [E.WATER, E.ICE, E.WATER, E.FIRE]:
		hero.queue.add(element)
	hero.notice.emit("元素佇列已滿")
	await _shot("altar")
	_check(hero.queue.is_full() and scene.hud._altar_element == E.EARTH, "祭壇未和滿格佇列同時出現")
	scene.free()
	await process_frame
	if not failed:
		print("Combat HUD: PASS")
	quit(1 if failed else 0)
