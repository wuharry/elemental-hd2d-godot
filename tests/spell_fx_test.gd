extends SceneTree
## godot --headless --path . --script res://tests/spell_fx_test.gd
## 法術粒子池與雙平台火花契約：固定容量、不逐顆建節點、水反層隔離、HDR <= 1.95、會自行消失。
## 畫面好不好看仍要看 tools/capture.sh 與實機渲染截圖。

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


func _check_graphics_profiles() -> void:
	var fp := GraphicsProfile.for_method("forward_plus")
	_check(not fp.is_mobile and fp.supports_gpu_particles and fp.ssao_enabled and fp.ssil_enabled
		and fp.ssr_enabled and fp.volumetric_fog_enabled
		and fp.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		and is_equal_approx(fp.water_reflection_scale, 0.5)
		and fp.spark_collision_enabled and fp.spark_ribbon_shape == RibbonTrailMesh.SHAPE_CROSS
		and is_equal_approx(fp.spark_ribbon_size(), 1.5 / 32.0)
		and fp.spark_fixed_fps == 60,
		"Forward+ profile 保留完整後製、4 級陰影、1.5 體素十字絲帶與地板碰撞")

	var mob := GraphicsProfile.for_method("mobile")
	_check(mob.is_mobile and mob.supports_gpu_particles and not mob.ssao_enabled and not mob.ssil_enabled
		and not mob.ssr_enabled and not mob.volumetric_fog_enabled
		and mob.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		and mob.water_reflection_scale > 0.0 and mob.water_reflection_scale < fp.water_reflection_scale
		and not mob.spark_collision_enabled and mob.spark_ribbon_shape == RibbonTrailMesh.SHAPE_FLAT
		and mob.spark_burst_count < fp.spark_burst_count
		and is_equal_approx(mob.spark_ribbon_size(), 1.45 / 32.0)
		and mob.spark_fixed_fps == 60,
		"Mobile profile 停用不支援的後製與粒子碰撞、降為單面 1.45 體素扁平絲帶並維持 60Hz")

	var compat := GraphicsProfile.for_method("gl_compatibility")
	_check(not compat.supports_gpu_particles and not compat.spark_collision_enabled
		and is_zero_approx(compat.water_reflection_scale) and compat.spark_burst_count == 0,
		"gl_compatibility profile 安全停用 GPU 粒子與水反")

	# Layer 6 (32) 不可落入 WaterReflection.CULL_MASK（避免水面倒影重複畫細碎火花）
	_check((WaterReflection.CULL_MASK & GraphicsProfile.VFX_SPARK_LAYER) == 0
		and GraphicsProfile.VFX_SPARK_LAYER != 2,
		"火花專用層 Layer 6 (32) 避開 Layer 2 主角且不在水面倒影 CULL_MASK 內")

	var clamped := GraphicsProfile.clamp_hdr(Color(4.6, 2.3, 1.15, 1.0))
	_check(is_equal_approx(clamped.r, GraphicsProfile.MAX_HDR)
		and is_equal_approx(clamped.g, GraphicsProfile.MAX_HDR * 0.5)
		and is_equal_approx(clamped.b, GraphicsProfile.MAX_HDR * 0.25),
		"clamp_hdr 等比例壓至 1.95 上限且不偏色")


func _check_profile_variants() -> void:
	# Mobile 實例：單面絲帶、關閉剛體碰撞與地板碰撞盒
	var mob_fx := SpellFx.new(GraphicsProfile.for_method("mobile"))
	root.add_child(mob_fx)
	var mob_floor := mob_fx.get_node("SparkFloorCollider") as GPUParticlesCollisionBox3D
	var mob_spark := mob_fx.get_node("SparkBurst0") as GPUParticles3D
	var mob_proc := mob_spark.process_material as ParticleProcessMaterial
	var mob_ribbon := mob_spark.draw_pass_1 as RibbonTrailMesh
	_check(not mob_floor.visible and mob_proc.collision_mode == ParticleProcessMaterial.COLLISION_DISABLED
		and mob_ribbon.shape == RibbonTrailMesh.SHAPE_FLAT
		and mob_spark.layers == GraphicsProfile.VFX_SPARK_LAYER,
		"Mobile SpellFx 關閉碰撞盒、改單面絲帶並維持 Layer 6 隔離")
	mob_fx.spark_burst(Elements.Type.FIRE, Vector3(1, 0.5, 1), 1.0)
	_check(mob_fx.active_spark_bursts() == 1, "Mobile SpellFx 仍可正常發射火花池")
	mob_fx.free()

	# Compatibility 實例：安全停用、不噴錯不發射
	var compat_fx := SpellFx.new(GraphicsProfile.for_method("gl_compatibility"))
	root.add_child(compat_fx)
	var compat_spark := compat_fx.get_node("SparkBurst0") as GPUParticles3D
	compat_fx.spark_burst(Elements.Type.FIRE, Vector3(1, 0.5, 1), 1.0)
	_check(not compat_spark.visible and compat_fx.active_spark_bursts() == 0,
		"Compatibility SpellFx 安全停用 GPU 火花不報錯")
	compat_fx.free()


func _run() -> void:
	_check_graphics_profiles()
	_check_profile_variants()

	var fx := SpellFx.new(GraphicsProfile.for_method("forward_plus"))
	root.add_child(fx)
	var expected_nodes := 4 + SpellFx.MAX_LIGHTS + SpellFx.MAX_SPARK_BURSTS + 1
	var nodes := fx.get_child_count()
	_check(nodes == expected_nodes, "三個 MultiMesh、固定閃光燈、火花池與地板碰撞盒共 %d 個子節點，實際 %d" % [expected_nodes, nodes])
	for light: Node in fx.get_children():
		if light is OmniLight3D:
			_check(not light.shadow_enabled and light.light_volumetric_fog_energy == 0.0
				and light.is_in_group("magic_lights") and not light.visible,
				"%s 無陰影、不進體積霧、登記魔法光、平時關閉" % light.name)

	var floor_box := fx.get_node("SparkFloorCollider") as GPUParticlesCollisionBox3D
	_check(floor_box.visible and is_equal_approx(floor_box.size.y, SpellFx.SPARK_FLOOR_THICKNESS)
		and is_equal_approx(floor_box.position.y + floor_box.size.y * 0.5, 0.0),
		"Forward+ 地板粒子碰撞盒厚 2.0m 且頂面精準貼齊地面 y=0")

	var all_sparks_valid := true
	var shared_mat: Material = null
	for i in SpellFx.MAX_SPARK_BURSTS:
		var sp := fx.get_node("SparkBurst%d" % i) as GPUParticles3D
		var ribbon := sp.draw_pass_1 as RibbonTrailMesh
		var proc := sp.process_material as ParticleProcessMaterial
		if shared_mat == null and ribbon != null:
			shared_mat = ribbon.material
		if sp.layers != GraphicsProfile.VFX_SPARK_LAYER \
			or sp.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
			or ribbon == null or ribbon.shape != RibbonTrailMesh.SHAPE_CROSS \
			or not is_equal_approx(ribbon.size, 1.5 / 32.0) \
			or ribbon.material != shared_mat \
			or proc == null or proc.collision_mode != ParticleProcessMaterial.COLLISION_RIGID:
			all_sparks_valid = false
	_check(all_sparks_valid, "全部 %d 格火花池共用單一材質、對齊 1.5 體素寬、啟用剛體彈跳與 Layer 6" % SpellFx.MAX_SPARK_BURSTS)

	var all_hdr_safe := true
	for e in Elements.Type.size():
		_check(SpellFx.palette(e).size() == 2, "%s 有主色與亮色" % Elements.display_name(e))
		var ramp := SpellFx.spark_ramp(e)
		if ramp.size() != 4:
			all_hdr_safe = false
		for c: Color in ramp:
			if c.r > GraphicsProfile.MAX_HDR + 0.0001 or c.g > GraphicsProfile.MAX_HDR + 0.0001 \
				or c.b > GraphicsProfile.MAX_HDR + 0.0001 or c.r < 0.0 or c.g < 0.0 or c.b < 0.0:
				all_hdr_safe = false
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
	_check(all_hdr_safe, "19 種元素的火花色階全數 <= 1.95（雙平台 HDR 安全上限）")
	_check(fx.particle_count() > 0 and fx.segment_count() > 0 and fx.active_spark_bursts() > 0,
		"各元素的特效確實發出粒子、光束線段與火花爆發")
	_check(fx.particle_count() <= SpellFx.MAX_AIR + SpellFx.MAX_GROUND
		and fx.segment_count() <= SpellFx.MAX_SEGMENTS
		and fx.active_spark_bursts() <= SpellFx.MAX_SPARK_BURSTS,
		"19 種元素同時全放也不超過容量：粒子 %d、線段 %d、火花池 %d" % [fx.particle_count(), fx.segment_count(), fx.active_spark_bursts()])
	_check(fx.get_child_count() == nodes, "發射特效不新增節點")

	var air := fx.get_node("AirParticles") as MultiMeshInstance3D
	_check(air.multimesh.visible_instance_count <= SpellFx.MAX_AIR and air.multimesh.mesh is QuadMesh,
		"空中粒子是面片實例，顯示數量受上限約束")
	_check((fx.get_node("BeamSegments") as MultiMeshInstance3D).multimesh.mesh is BoxMesh, "光束線段是方塊實例（A3）")
	for i in 240:
		fx.call("_process", 1.0 / 60.0)
	_check(fx.particle_count() == 0 and fx.segment_count() == 0 and fx.active_spark_bursts() == 0,
		"四秒後全部自行消失，實際剩 %d 顆、%d 段、%d 格火花" % [fx.particle_count(), fx.segment_count(), fx.active_spark_bursts()])
	_check(fx.get_children().all(func(n: Node) -> bool: return not (n is OmniLight3D) or not (n as OmniLight3D).visible),
		"閃光結束後燈全部關閉")
	_check(fx.get_children().all(func(n: Node) -> bool: return not (n is GPUParticles3D) or not (n as GPUParticles3D).emitting),
		"火花爆發結束後全部粒子發射器停止發射")
	for path: String in ["res://shaders/fx_particle.gdshader", "res://shaders/fx_beam.gdshader", "res://shaders/spell_orb.gdshader"]:
		var text := FileAccess.get_file_as_string(path)
		_check(not text.contains("blend_add") and not text.contains("blend_mix"), "%s 不用半透明混色（淡出走像素抖動）" % path.get_file())
	fx.free()
	print("spell fx: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
