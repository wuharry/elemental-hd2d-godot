extends Node3D
## 三渲二的潮汐軟泥。外形、表情和晃動都在這裡，遊戲狀態由 slime_layer.gd 每幀餵進來。
## 只管看起來怎麼動，不碰碰撞、判定和數值。
const BODY := preload("res://tools/anime_mage/slime_body.res")
const SKIN := preload("res://tools/anime_mage/anime_slime.gdshader")
const LINE := preload("res://tools/anime_mage/anime_slime_outline.gdshader")
const Spray := preload("res://tools/anime_mage/slime_spray.gd")
const Ice := preload("res://tools/anime_mage/slime_ice.gd")
enum Mood {CALM, WARY, ANGRY, ASLEEP, DIZZY}
enum Coat {NONE, WET, MUD, STONE}
const MELT := .46
## 跳一下的身高變化：落地壓扁、蹬起拉長、頂點放鬆、下落再拉長。最後一格接回第一格。
const HOP := [[0.,.74],[.10,.90],[.24,1.17],[.52,1.03],[.80,1.13],[.93,1.05],[1.,.80]]

static var _paint: ShaderMaterial
var shape := MeshInstance3D.new()
var spray := Spray.new()
var ice := Ice.new()
var mood := Mood.CALM
var coat := Coat.NONE
var held := false      # 冰凍、石化、麻痺時整隻停住
var frozen := false
var shocked := false
var gaze := 0.         # 玩家在正前方的哪一側，-1..1
var melting := 0.      # 被打倒後癱成一灘
var height := 1.
var _speed := 0.
var _tilt := Vector2.ZERO
var _tilt_speed := Vector2.ZERO
var _sway := Vector2.ZERO
var _sway_speed := Vector2.ZERO
var _ripple := 0.
# 自己的骰子。用全域的會打亂遊戲裡其他人的隨機順序。
var _dice := RandomNumberGenerator.new()
var _clock := 0.
var _blink := 0.
var _until_blink := 2.
var _face := Vector4.ZERO
var _look := 0.
var _hurt := 0.
var _flash := 0.
var _mud := 0.
var _stone := 0.
var _frost := 0.
var _hop := -1.


func _init() -> void:
	name = "AnimeSlime"
	_dice.seed = get_instance_id()
	_clock = _dice.randf()*40.
	_until_blink = _dice.randf_range(1.,4.)
	if _paint==null:
		_paint = ShaderMaterial.new()
		_paint.shader = SKIN
		_paint.next_pass = ShaderMaterial.new()
		_paint.next_pass.shader = LINE
	shape.name = "Body"
	shape.mesh = BODY
	shape.material_override = _paint
	# 變形在著色器裡做，剔除範圍要留出拉高、前撲和攤平的空間。
	shape.extra_cull_margin = .35
	add_child(shape)
	add_child(spray)
	add_child(ice)
	_push()


static func hop_height(phase: float) -> float:
	# 身體反應慢一點點，曲線提早一些，落地那一刻才壓得最扁。
	phase = fposmod(phase+.07,1.)
	for i in HOP.size()-1:
		if phase<=HOP[i+1][0]:
			return lerpf(HOP[i][1],HOP[i+1][1],smoothstep(HOP[i][0],HOP[i+1][0],phase))
	return HOP[-1][1]


## 挨打：閃亮、皺臉、往受力方向凹一下，濺出幾滴。
func hit(push: Vector2, strength := 1.) -> void:
	_hurt = .38
	_flash = 1.
	_speed -= 5.2*strength
	_tilt_speed += push.normalized()*1.9*strength
	_ripple = maxf(_ripple,.045*strength)
	spray.burst(self,roundi(4+3*strength),.34,1.5)


## 持續扣血只皺臉，不會一直彈。
func ache() -> void:
	_hurt = maxf(_hurt,.12)


## 被打倒：先癱成一灘再縮掉，水珠往外噴。
func melt() -> void:
	melting = .0001
	held = false
	frozen = false
	shocked = false
	_hurt = 1.
	_flash = 1.
	_ripple = .07
	spray.burst(self,11,.30,2.3)


## hop 是跳躍相位 0..1，站著給 -1。impact 是出手後的餘勢 1→0，windup 是出手前的蓄勢 0→1。
func advance(delta: float, hop: float, impact: float, windup: float, drift: Vector2) -> void:
	if delta<=0.: return
	if held and melting==0.:
		_settle(delta)
		_push()
		return
	_clock += delta
	var landed := hop>=0. and _hop>hop+.4
	var stopped := hop<0. and _hop>=0.
	var goal := 1.+.022*sin(_clock*2.5)
	var stiff := 20.
	var damp := .19
	if hop>=0.:
		goal = hop_height(hop)
		stiff = 58.
		damp = .62
	elif mood==Mood.WARY: goal = 1.12+.012*sin(_clock*7.)
	elif mood==Mood.ASLEEP: goal = .88+.030*sin(_clock*1.3)
	if landed or stopped:
		_ripple = maxf(_ripple,.030)
		spray.burst(self,3,.40,1.0)
	_hop = hop
	# 出手前往後縮、壓低；命中那一刻往前撲直，再彈回來。
	goal = lerpf(goal,.80,windup*(1.-impact))
	goal = lerpf(goal,1.10,smoothstep(.45,1.,impact))
	if melting>0.:
		melting += delta/MELT
		goal = lerpf(.62,.10,smoothstep(0.,.62,melting))
		stiff = 34.
		damp = .7
	if impact>.02 or windup>.02:
		stiff = 46.
		damp = .5
	var lean := Vector2(0.,-.085*windup*(1.-impact)+.150*impact*impact)-drift*.012
	var left := delta
	while left>0.:
		var step := minf(left,1./120.)
		left -= step
		_speed += ((goal-height)*stiff*stiff-_speed*2.*damp*stiff)*step
		height = clampf(height+_speed*step,.09,1.34)
		_tilt_speed += ((lean-_tilt)*26.*26.-_tilt_speed*2.*.30*26.)*step
		_tilt = (_tilt+_tilt_speed*step).limit_length(.24)
		# 浪尖比身體慢一拍：跟著傾斜和上下速度甩。
		var drag := -_tilt*.85-drift*.018+Vector2(.010*sin(_clock*2.1),-.040*_speed*.1)
		_sway_speed += ((drag-_sway)*17.*17.-_sway_speed*2.*.16*17.)*step
		_sway = (_sway+_sway_speed*step).limit_length(.13)
	_ripple *= exp(-delta*5.5)
	_hurt = maxf(0.,_hurt-delta)
	_flash = maxf(0.,_flash-delta/.11)
	_until_blink -= delta
	if _until_blink<=0.:
		_blink = 1.
		_until_blink = _dice.randf_range(1.8,5.2)
	_blink = maxf(0.,_blink-delta/.17)
	var wary := 1. if mood==Mood.WARY else 0.
	var angry := 1. if mood==Mood.ANGRY else 0.
	var shut := 1. if mood==Mood.ASLEEP else smoothstep(0.,.35,_blink)*smoothstep(1.,.70,_blink)
	# 出手前瞇眼瞄準，撲出去的瞬間張口。
	var bite := maxf(smoothstep(.30,.80,impact),.30*wary)
	var want := Vector4(shut,maxf(angry,windup),wary,bite)
	var rate := 1.-exp(-delta*22.)
	_face = _face.lerp(want,rate)
	_face.x = shut
	_look = lerpf(_look,clampf(gaze,-1.,1.),1.-exp(-delta*9.))
	_settle(delta)
	_push()


## 裹泥、石化、結霜會慢慢蓋上來；停住的時候也要繼續變。
func _settle(delta: float) -> void:
	_mud = move_toward(_mud,1. if coat==Coat.MUD else 0.,delta/.32)
	_stone = move_toward(_stone,1. if coat==Coat.STONE else 0.,delta/.38)
	_frost = move_toward(_frost,1. if frozen else 0.,delta/.22)
	ice.freeze(frozen)
	ice.advance(delta)
	if held:
		_flash = maxf(0.,_flash-delta/.11)
		_ripple *= exp(-delta*9.)


func _push() -> void:
	var fade := 1.-smoothstep(.62,1.,melting)
	# 壓扁多少就攤開多少，但癱掉時也不超過平常的一倍半，才不會蓋到旁邊的東西。
	var wide := minf(pow(maxf(height,.2),-.5),1.38)
	var wince := 0.
	if melting>.24: wince = 3.
	elif _stone<.5: wince = 1. if _hurt>0. or shocked else 2. if mood==Mood.DIZZY else 0.
	shape.set_instance_shader_parameter("squash",Vector4(height*fade,wide*lerpf(.12,1.,fade),_tilt.x,_tilt.y))
	shape.set_instance_shader_parameter("crest",Vector4(_sway.x,_sway.y,_ripple,_clock*22.))
	shape.set_instance_shader_parameter("mood",_face)
	shape.set_instance_shader_parameter("gaze",Vector4(_look,0.,wince,_clock))
	shape.set_instance_shader_parameter("coat",Vector4(_mud,_stone,_frost,_flash*_flash))


func finished() -> bool:
	return melting>=1. and spray.idle()
