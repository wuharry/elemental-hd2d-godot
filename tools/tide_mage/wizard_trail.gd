extends MeshInstance3D
## 影武者試穿。記錄銀刃掃過的世界座標，揮空也能從刃尖看出斬擊方向。
const Blade := preload("res://tools/tide_mage/shadow_blade.gd")
const Action := PhysicalCombat.Action
const EDGE_ROOT := Vector3(0, .222, .063) # shadow_blade._edge 護手外的銀刃
const LIFE := .085
const RECOVER := .065
const LIMIT := 16

class Sample:
	var base: Vector3
	var tip: Vector3
	var time: float

	func _init(blade: Blade, seconds: float) -> void:
		base = blade.to_global(EDGE_ROOT)
		tip = blade.tip()
		time = seconds

var _history: Array[Sample] = []
var _strip := ImmediateMesh.new()
var _action := PhysicalCombat.IDLE
var _combo := 0
var _elapsed := 0.
var _position := Vector3.ZERO
var _pitch := 0.


func _ready() -> void:
	name = "BladeTrail"
	top_level = true
	global_transform = Transform3D.IDENTITY
	layers = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mesh = _strip
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	# 保留深度測試。刃腹只留一層很淡的冷色，細亮線落在刀尖內側。
	material.shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float rim = 1. - smoothstep(.006, .048, abs(UV.x - .957));
	float steel = smoothstep(.08, .94, UV.x);
	ALBEDO = mix(vec3(.24, .48, .8), vec3(1.34, 1.18, .79), rim);
	ALPHA = (.15 * steel + .56 * rim) * UV.y * (1. - smoothstep(.98, 1., UV.x));
}
"""
	material_override = material
	hide()


func reset() -> void:
	_action = PhysicalCombat.IDLE
	_history.clear()
	if _strip.get_surface_count() > 0:
		_strip.clear_surfaces()
	hide()


func advance(wizard, player: Player, delta: float) -> void:
	var combat := player.physical
	var blade := wizard.wand as Blade
	if not player.motion_3d or not player.physical_enabled or not blade or not blade.is_visible_in_tree() \
			or combat.action in [PhysicalCombat.IDLE, Action.ROLL] or player.combat_state.health <= 0. \
			or player.combat_state.is_immobilized():
		reset()
		return
	if combat.action != _action or combat.combo != _combo or combat.elapsed < _elapsed \
			or delta > LIFE or absf(player.camera_pitch_deg - _pitch) > 1. \
			or player.global_position.distance_to(_position) > maxf(.8, 23. * delta):
		reset()
	_position = player.global_position
	_pitch = player.camera_pitch_deg
	if _action == combat.action and combat.elapsed == _elapsed:
		# 同一物理幀內轉身或手腕回彈，只更新當前刃線。
		if _history.is_empty() or blade.tip().is_equal_approx(_history[-1].tip):
			return
		_history.pop_back()
	_action = combat.action
	_combo = combat.combo
	_elapsed = combat.elapsed
	# 與 _casting 同步。命中前行至 42% 起筆，迴旋斬則隨轉身提早開始。
	var move: Dictionary = PhysicalCombat.MOVES[_action]
	var spin := _action == Action.SPIN
	var finish := lerpf(move.hit, move.total, .68 if spin else .42)
	if _elapsed < move.hit * (.34 if spin else .42) or _elapsed >= finish + RECOVER:
		reset()
		return
	_history.append(Sample.new(blade, _elapsed))
	while _history.size() > LIMIT or (_history.size() > 1 and _elapsed - _history[1].time >= LIFE):
		_history.pop_front()
	# 回收時整條淡出，亮線仍然接在真實刀尖上。
	_draw_strip(1. - smoothstep(finish, finish + RECOVER, _elapsed))


func _draw_strip(opacity: float) -> void:
	if _strip.get_surface_count() > 0:
		_strip.clear_surfaces()
	visible = _history.size() > 1
	if not visible:
		return
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(1, _history.size()):
		var a := _history[i - 1]
		var b := _history[i]
		var before := _history[maxi(0, i - 2)]
		var after := _history[mini(_history.size() - 1, i + 1)]
		# 對快速揮刀的長弦補點，保留每一幀真正的刃根、刃尖。
		var cuts := clampi(ceili(a.tip.distance_to(b.tip) / .14), 1, 6)
		for j in range(0 if i == 1 else 1, cuts + 1):
			var t := float(j) / cuts
			var stamp := lerpf(a.time, b.time, t)
			var fade := opacity * (1. - smoothstep(0., LIFE, _elapsed - stamp)) * smoothstep(0., .018, stamp - _history[0].time)
			_strip.surface_set_uv(Vector2(0., fade))
			_strip.surface_add_vertex(a.base.cubic_interpolate(b.base, before.base, after.base, t))
			_strip.surface_set_uv(Vector2(1., fade))
			_strip.surface_add_vertex(a.tip.cubic_interpolate(b.tip, before.tip, after.tip, t))
	_strip.surface_end()
