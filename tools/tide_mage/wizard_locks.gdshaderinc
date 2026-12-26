// 同一束髮的實色與輪廓共用位移。其他材質的參數保持為零。
uniform vec4 hair_motion = vec4(0.);

void sway_locks(inout vec3 pos, inout vec3 n, float t, float phase) {
	if (t <= .26 || all(equal(hair_motion,vec4(0.)))) return;
	// 固定髮根與髮帽。靠近眼睛的瀏海只跟隨一小部分的轉動。
	float free_end = smoothstep(.26,1.,t)*(1.-smoothstep(.175,.328,pos.y));
	float fringe = smoothstep(.055,.222,pos.z);
	float weight = free_end*mix(.73,1.,phase)*(1.-.72*fringe);
	float yaw = weight*(hair_motion.x+hair_motion.y*(.57+.86*phase));
	mat2 twist = mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)));
	pos.xz = twist*pos.xz;
	n.xz = twist*n.xz;
	pos.y += weight*hair_motion.z;
	pos.z -= weight*hair_motion.w*(1.-fringe);
}
