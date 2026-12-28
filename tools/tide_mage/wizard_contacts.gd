extends Node3D
## 森林試穿的靴底接觸陰影。以鞋跟、前掌各自離地的距離控制濃淡。
const Steps := preload("res://tools/tide_mage/wizard_steps.gd")
const SHADER := preload("res://tools/tide_mage/wizard_contacts.gdshader")
const HEEL := Vector3(0,-Steps.SOLE,Steps.HEEL)
const TOE := Vector3(0,-Steps.SOLE,Steps.TOE)
const FADE := .062 # 離地這麼高就看不到影子，約為鞋底長度的四成
var _patches: Array[MeshInstance3D] = []


func _ready() -> void:
	name = "BootContacts"
	var volume := BoxMesh.new()
	volume.size = Vector3(.30,.28,.46)
	for side in ["Right","Left"]:
		var patch := MeshInstance3D.new()
		patch.name = side
		patch.mesh = volume
		patch.layers = 2
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		patch.material_override = mat
		patch.hide()
		add_child(patch)
		_patches.append(patch)


func advance(wizard: Node3D, player: Player, roll: float) -> void:
	if not player.motion_3d or not player.is_on_floor() or player.gliding or not wizard.is_visible_in_tree():
		for patch in _patches: patch.hide()
		return
	var up := player.get_floor_normal()
	var weight := smoothstep(.69,.985,up.y)*(1.-smoothstep(.01,.14,roll)+smoothstep(.86,.99,roll))
	_contact(_patches[0],wizard.j.foot_r,player.global_position,up,weight)
	_contact(_patches[1],wizard.j.foot_l,player.global_position,up,weight)


func _contact(patch: MeshInstance3D, boot: Node3D, floor_at: Vector3, up: Vector3, weight: float) -> void:
	var heel := boot.to_global(HEEL)
	var toe := boot.to_global(TOE)
	var rear := 1.-smoothstep(.002,FADE,absf((heel-floor_at).dot(up)))
	var front := 1.-smoothstep(.002,FADE,absf((toe-floor_at).dot(up)))
	var axis := (toe-heel).slide(up)
	patch.visible = maxf(rear,front)*weight>.01 and axis.length_squared()>.001
	if not patch.visible: return
	var forward := axis.normalized()
	var center := floor_at+((toe+heel)*.5-floor_at).slide(up)
	patch.global_transform = Transform3D(Basis(up.cross(forward),up,forward),center)
	patch.material_override.set_shader_parameter("sole",Vector3(rear*weight,front*weight,.5*axis.length()))
