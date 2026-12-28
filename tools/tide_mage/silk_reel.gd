extends "res://tools/tide_mage/reel.gd"
## 近鏡沿頭部中線構圖。轉身時先動眼睛，再帶動下顎、肩膀和額髮。
## 8.6 秒後使用同一片森林、路線、法術、翻滾與音效，便於對照試作。
# 加 --bob 可用和試衣間 B 鍵相同的裝束，保持動作和時間軸不變。
func _prepare() -> void:
	super._prepare()
	if OS.get_cmdline_user_args().has("--bob"):
		hero.dress(hero.INK_BOB)


func _pan(t: float) -> float:
	return -82.*smoothstep(.67,2.57,t)+129.*smoothstep(2.84,5.67,t)-16.*smoothstep(5.79,6.63,t)


func _shot_at(seconds: float) -> void:
	if seconds >= 8.6:
		super._shot_at(seconds)
		return
	if seconds < 6.2:
		var shoulders := _pan(seconds-.17)
		var face := _pan(seconds)
		var look := _pan(seconds+.115)
		_animate(seconds,base,22.+shoulders)
		hero.wand.hide()
		var head: Node3D = hero.j.head
		var tilt := deg_to_rad(.12*(face-shoulders))
		head.basis = Basis.from_euler(Vector3(.008*sin(seconds*2.),deg_to_rad(face-shoulders),tilt))*head.basis
		hero.hair.face.set_shader_parameter("glance",Vector2((look-face)*.015,.009*sin(seconds*2.)))
		var center := head.to_global(Vector3(0,.210,.055))
		_camera(center,22.,3.4+1.1*sin(seconds*1.7),.93+.097*smoothstep(1.15,2.91,seconds),.158)
	else:
		var u := smoothstep(6.2,8.6,seconds)
		_animate(seconds,base,53.+19.*u)
		_camera(base+Vector3.UP*.74,25.+73.*u,8.+4.*u,4.09+.31*u)
