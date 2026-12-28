// 角色紙片的 Y 軸看板。本體與被擋住時的輪廓共用同一個矩陣，兩層才會落在同一個深度。
// 陰影與倒影 pass 的 INV_VIEW_MATRIX 是光源或鏡像視角；紙片須始終對齊主攝影機。
mat4 character_billboard(mat4 model, mat4 main_camera) {
	vec2 fwd_xz = main_camera[2].xz;
	vec3 world_forward = length(fwd_xz) > 0.0001
		? normalize(vec3(fwd_xz.x, 0.0, fwd_xz.y))
		: vec3(0.0, 0.0, 1.0);
	vec3 world_up = vec3(0.0, 1.0, 0.0);
	vec3 world_right = normalize(cross(world_up, world_forward));
	return mat4(
		vec4(world_right * length(model[0].xyz), 0.0),
		vec4(world_up * length(model[1].xyz), 0.0),
		vec4(world_forward * length(model[2].xyz), 0.0),
		model[3]
	);
}
