extends Node3D
## 同一件模型由掌心移交給場上的投擲節點。飛行時間、碰撞和命中由 FieldGadgets 決定。
const Items := preload("res://tools/tide_mage/wizard_items.gd")
const Item := FieldKit.Item
var item := FieldKit.NONE
var _grip := Basis.IDENTITY
var _heading := 0.
var _held := false


static func make(id: int) -> Node3D:
	var prop := new()
	prop.item = id
	prop.set_meta("clearance",Items.clearance(id))
	prop.add_child(Items.make(id))
	return prop


func carry(socket: Node3D, facing: float, _lag: float) -> void:
	_held = true
	_heading = facing
	# 慣性由手腕帶動，轉向時手指和接觸點一起走。
	_grip = socket.global_basis.orthonormalized()
	global_transform = Transform3D(_grip,socket.global_position)


func fly(direction: Vector3, age: float, t: float) -> void:
	if absf(direction.x)+absf(direction.z)>.0001:
		_heading = atan2(direction.x,direction.z)
	var pose := Basis(Vector3.UP,_heading)
	match item:
		Item.MOUSE:
			pose *= Basis(Vector3.RIGHT,-.39*sin(TAU*t))
		Item.SMOKE:
			pose *= Basis(Vector3.RIGHT,TAU*t)
		Item.STAR:
			pose *= Basis(Vector3.BACK,-.37)
		_:
			pose *= Basis(Vector3.BACK,TAU*age*2.)
	if _held:
		pose = _grip.slerp(pose,smoothstep(0.,.065,age))
	if item==Item.STAR:
		pose *= Basis(Vector3.UP,-TAU*age*5.5)
	global_basis = pose


func settle(rest: float) -> void:
	# 落地輕晃，四足站穩後只留小幅擺頭。壽命末段漸隱。
	var wobble := .18*sin(36.*rest)*exp(-rest*14.)
	global_basis = Basis(Vector3.UP,_heading+.085*sin(rest*9.))*Basis(Vector3.RIGHT,wobble)
	if rest>2.25:
		var mesh := get_child(0).get_child(0) as MeshInstance3D
		mesh.transparency = smoothstep(2.25,2.60,rest)
