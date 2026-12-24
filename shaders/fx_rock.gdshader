shader_type spatial;
render_mode cull_back, fog_disabled;
// 命中崩開的碎石（BLUEPRINT 第 2 節法術例外）。網格由 SoftMesh 產生，顏色跟投擲的石塊一致。
// COLOR = 離三條稜線的距離；INSTANCE_CUSTOM = 亂數、壽命進度、剛從法術裡崩出來的餘溫。

#include "res://shaders/fx_light.gdshaderinc"

varying vec3 ridge_at;
varying vec3 inside;
varying flat vec4 data;

void vertex() {
	ridge_at = COLOR.rgb;
	data = INSTANCE_CUSTOM;
	inside = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec3 p = inside * 16.0 + data.x * 53.0;
	float grain = 0.6 * noise(p.xy + p.z * 0.8) + 0.4 * noise(p.yz * 2.3 - p.x);
	float edge = min(ridge_at.x, min(ridge_at.y, ridge_at.z));
	float worn = (1.0 - smoothstep(0.0, 0.16, edge)) * grain;
	vec3 stone = mix(vec3(0.185, 0.130, 0.086), vec3(0.40, 0.295, 0.195), grain) * mix(0.8, 1.2, fract(data.x * 7.3));
	ALBEDO = mix(stone, vec3(0.48, 0.37, 0.25), worn * 0.45);
	// 斷面粗糙，打散平整的面，才不會像一顆骰子。
	vec3 rough = vec3(noise(p.xy * 0.8), noise(p.yz * 0.8 + 7.0), noise(p.zx * 0.8 + 13.0)) - 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(rough, 0.0)).xyz * 0.9);
	EMISSION = vec3(1.0, 0.50, 0.14) * data.z * smoothstep(0.62, 0.85, grain) * 0.6;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
