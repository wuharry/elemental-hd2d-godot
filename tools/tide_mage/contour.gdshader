shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, depth_draw_opaque;

// 外輪廓的厚度取決於實際鏡頭距離，在近景限制最大值，遠景保住細線。
// 往深處讓一點，避免內側的袖口、金線等小面片塗黑原本的色塊。
uniform float weight = 1.;
uniform float depth_bias = 1.7;
uniform vec3 ink : source_color = vec3(.09, .068, .126);
void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX,1.);
	vec3 normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float depth = max(0.01,-view.z);
	float width = clamp(.0022 + depth * .00039,.00245,.010) * weight;
	view.xy += normal.xy * width;
	view.z -= width * depth_bias;
	POSITION = PROJECTION_MATRIX * view;
}
void fragment(){
	ALBEDO = ink;
}