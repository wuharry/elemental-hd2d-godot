// 內層和細髮以不同速度跟隨頭部，填色與外輪廓共用同一次變形。
uniform vec4 hair_motion = vec4(0.);
uniform vec4 hair_tips = vec4(0.);

void sway_locks(inout vec3 pos, inout vec3 n, float t, vec2 lock) {
	if (t <= .22 || (all(equal(hair_motion,vec4(0.))) && all(equal(hair_tips,vec4(0.))))) return;
	float light_lock = 1.-smoothstep(.09,.60,lock.x);
	float fringe = smoothstep(.088,.237,pos.z);
	float lock_weight = smoothstep(.22,1.,t)*(1.-smoothstep(.20,.387,pos.y));
	lock_weight *= (.82+.26*lock.y)*(1.-.77*fringe);
	// 先帶動髮腰，末端柔順地延後；貼臉的部分只允許小幅度側擺。
	float delay = smoothstep(.34,1.,t)*(.32+.47*light_lock+.21*lock.y);
	vec4 offset = mix(hair_motion,hair_tips,delay)*lock_weight;
	float yaw = offset.x;
	mat2 twist = mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)));
	pos.xz = twist*pos.xz;
	n.xz = twist*n.xz;
	vec3 bend = vec3(offset.y,offset.z,-offset.w*(1.-fringe));
	pos += bend;
	n.y += dot(n.xz,bend.xz)*3.5;
}
