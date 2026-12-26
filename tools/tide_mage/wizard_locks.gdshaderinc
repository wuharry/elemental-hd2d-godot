// 內層和細髮以不同速度跟隨頭部，填色與外輪廓共用同一次變形。
uniform vec4 hair_motion = vec4(0.);
uniform vec4 hair_tips = vec4(0.);
uniform vec4 hair_fringe = vec4(0.);
uniform vec4 hair_left = vec4(0.);
uniform vec4 hair_right = vec4(0.);
uniform vec4 hair_shoulder_l = vec4(0.);
uniform vec4 hair_shoulder_r = vec4(0.);

void sway_locks(inout vec3 pos, inout vec3 n, float t, vec2 lock) {
	// 其餘服裝共用輪廓材質，只有頭髮帶有肩線資料。固定髮根和帽簷內的部分。
	if (t <= .22 || pos.y >= .387 || hair_shoulder_l.w <= 0.) return;
	vec3 rest = pos;
	float light_lock = 1.-smoothstep(.09,.60,lock.x);
	float fringe = smoothstep(.088,.237,pos.z);
	float lock_weight = smoothstep(.22,1.,t)*(1.-smoothstep(.20,.387,pos.y));
	lock_weight *= (.82+.26*lock.y)*(1.-.77*fringe);
	// 交界沿原本髮流漸變，避免同束兩側各走一個方向。
	float side = smoothstep(-.185,-.022,pos.z);
	vec4 temple_motion = mix(hair_right,hair_left,smoothstep(-.10,.10,pos.x));
	vec4 motion = mix(hair_motion,temple_motion,side);
	motion = mix(motion,hair_fringe,fringe*smoothstep(.10,.19,pos.y));
	// 先帶動髮腰，末端柔順地延後；貼臉的部分只允許小幅度側擺。
	float temple = smoothstep(.028,.155,pos.z)*smoothstep(.060,.148,pos.y);
	lock_weight *= 1.-.61*temple;
	float delay = smoothstep(.34,1.,t)*(.32+.47*light_lock+.21*lock.y);
	vec4 offset = mix(motion,hair_tips,delay*(1.-.68*side)*(1.-.74*fringe))*lock_weight;
	float yaw = offset.x;
	mat2 twist = mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)));
	pos.xz = twist*pos.xz;
	n.xz = twist*n.xz;
	vec3 bend = vec3(offset.y,offset.z,-offset.w*(1.-fringe));
	pos += bend;
	// 將靠近衣服的髮尾推到肩線外側，頸邊保留空隙，但不撐開原本收尖的髮型。
	if (rest.y < .18) {
		vec3 axis = hair_shoulder_l.xyz-hair_shoulder_r.xyz;
		float along = clamp(dot(pos-hair_shoulder_r.xyz,axis)/dot(axis,axis),0.,1.);
		vec4 shoulder = mix(hair_shoulder_r,hair_shoulder_l,along);
		vec3 away = pos-shoulder.xyz;
		float d = max(.001,length(away));
		pos += away*max(0.,shoulder.w/d-1.);
		float neck = min(.145,length(rest.xz));
		pos.xz *= max(1.,neck/max(.001,length(pos.xz)));
	}
	n.y += dot(n.xz,pos.xz-twist*rest.xz)*3.5;
}
