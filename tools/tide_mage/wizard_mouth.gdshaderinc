// 臉面和描邊共用頂點位移。以角色自己的唇縫為中心，不隨鏡頭開合。
uniform float mouth_y = .096;
uniform float release = 0.;
// 眼線至下巴為 100。半寬、抬角、左右差、圓唇量。
uniform vec4 lip_shape = vec4(15.8,0.,0.,0.);
const float FACE_UNIT = .00184;

float corner_lift(float side) {
	return FACE_UNIT*(lip_shape.y+lip_shape.z*side)*(1.-release);
}

void part_lips(inout vec3 v) {
	if ((release<=0. && lip_shape.y==0. && lip_shape.z==0.) || v.z <= .048) return;
	float dy = v.y-mouth_y;
	float x = abs(v.x);
	// 嘴角抬起時帶動兩側頰肉。上緣在下瞼前歸零，眼睛和鼻翼不跟著位移。
	if (dy>=.102) return;
	float cheek = smoothstep(.028,.081,x)*(1.-smoothstep(.103,.157,x))
		*smoothstep(-.013,.054,dy)*(1.-smoothstep(.054,.102,dy))*smoothstep(.048,.146,v.z);
	float smile = max(0.,corner_lift(sign(v.x)))*cheek;
	v.y += smile*.67;
	v.z += smile*.49;
	v.x += sign(v.x)*smile*.26;
	if (dy>=.035) return;
	float front = smoothstep(.048,.176,v.z);
	float hinge = front*(1.-smoothstep(.033,.119,x));
	float jaw = hinge*(1.-smoothstep(-.029,.002,dy));
	float width = 1.-smoothstep(.009,.041,x);
	float lips = width*smoothstep(.16,.19,v.z);
	float top = smoothstep(-.0048,.0048,dy);
	float band = (1.-smoothstep(.004,.024,abs(dy)))*smoothstep(.14,.19,v.z);
	float corner = smoothstep(.005,.029,x)*(1.-smoothstep(.030,.068,x))*band;
	v.y += corner_lift(sign(v.x))*corner;
	v.x += sign(v.x)*corner*FACE_UNIT*(lip_shape.x-15.8)*.57;
	v.z += lip_shape.w*band*width*.003;
	// 下巴往下、往耳側帶一點。上唇僅抬起少許，唇縫兩邊的頂點向內收。
	float lift = .0068*top*(1.-smoothstep(.004,.028,dy));
	float drop = .0093*(1.-top)*smoothstep(-.031,-.006,dy);
	float fold = (1.-smoothstep(.0002,.006,abs(dy)))*(1.-smoothstep(.009,.031,x));
	v.y += release*((lift-drop)*lips-.009*jaw);
	v.z -= release*(.004*jaw+(.0045*fold+.0027*(1.-top))*lips);
}
