extends SceneTree
## godot --headless --path . --script res://tests/spell_fx_test.gd
## 法術粒子池的契約：固定容量、不逐顆建節點、會自己消失。畫面好不好看仍要看 tools/capture.sh。

var _passed := 0
var _failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", label)


func _run() -> void:
	var fx := SpellFx.new()
	root.add_child(fx)
	var nodes := fx.get_child_count()
	_check(nodes == 3 + SpellFx.MAX_LIGHTS, "三個 MultiMesh 加固定數量的閃光燈，實際 %d 個子節點" % nodes)
	for light: Node in fx.get_children():
		if light is OmniLight3D:
			_check(not light.shadow_enabled and light.light_volumetric_fog_energy == 0.0
				and light.is_in_group("magic_lights") and not light.visible,
				"%s 無陰影、不進體積霧、登記魔法光、平時關閉" % light.name)
	for e in Elements.Type.size():
		_check(SpellFx.palette(e).size() == 2, "%s 有主色與亮色" % Elements.display_name(e))
		fx.muzzle(e, Vector3.UP, Vector3.RIGHT)
		fx.cast_circle(e, Vector3.ZERO)
		fx.impact(e, Vector3(2, 0.9, 0))
		fx.beam(e, Vector3.UP, Vector3(4, 1, 0))
		fx.pulse(e, Vector3.ZERO, 1.4)
		fx.raise(e, Vector3(1, 0, 1))
		fx.trail(e, Vector3.UP, Vector3.RIGHT, 0.1, 0.5)
		fx.zone_ambient(e, Vector3.ZERO, 1.5, 0.1)
		fx.spray(e, Vector3.UP, Vector3.RIGHT, PackedFloat32Array([3.0, 4.0, 4.5]), 0.38, 0.1)
		fx.call("_process", 1.0 / 60.0)
	_check(fx.particle_count() > 0 and fx.segment_count() > 0, "各元素的特效確實發出粒子與光束線段")
	_check(fx.particle_count() <= SpellFx.MAX_AIR + SpellFx.MAX_GROUND and fx.segment_count() <= SpellFx.MAX_SEGMENTS,
		"19 種元素同時全放也不超過容量：粒子 %d、線段 %d" % [fx.particle_count(), fx.segment_count()])
	_check(fx.get_child_count() == nodes, "發射特效不新增節點")
	var air := fx.get_node("AirParticles") as MultiMeshInstance3D
	_check(air.multimesh.visible_instance_count <= SpellFx.MAX_AIR and air.multimesh.mesh is QuadMesh,
		"空中粒子是面片實例，顯示數量受上限約束")
	_check((fx.get_node("BeamSegments") as MultiMeshInstance3D).multimesh.mesh is BoxMesh, "光束線段是方塊實例（A3）")
	for i in 240:
		fx.call("_process", 1.0 / 60.0)
	_check(fx.particle_count() == 0 and fx.segment_count() == 0, "四秒後全部自行消失，實際剩 %d 顆、%d 段" % [fx.particle_count(), fx.segment_count()])
	_check(fx.get_children().all(func(n: Node) -> bool: return not (n is OmniLight3D) or not (n as OmniLight3D).visible),
		"閃光結束後燈全部關閉")
	for path: String in ["res://shaders/fx_particle.gdshader", "res://shaders/fx_beam.gdshader", "res://shaders/spell_orb.gdshader"]:
		var text := FileAccess.get_file_as_string(path)
		_check(not text.contains("blend_add") and not text.contains("blend_mix"), "%s 不用半透明混色（淡出走像素抖動）" % path.get_file())
	fx.free()
	print("spell fx: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
