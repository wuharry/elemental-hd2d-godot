shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// 柔和卡通渲染的描邊：把背面沿法線往外推一點，顏色是該部件的深色，不是純黑。
// 在視角空間推，粗細不受部件縮放影響。

uniform vec3 ink : source_color = vec3(0.1);
uniform float width = 0.011;

void vertex() {
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	at.xyz += normalize(MODELVIEW_NORMAL_MATRIX * NORMAL) * width;
	POSITION = PROJECTION_MATRIX * at;
}

void fragment() {
	ALBEDO = ink;
}
