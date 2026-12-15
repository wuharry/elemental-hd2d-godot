shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

instance uniform vec4 primary_color : source_color = vec4(1.0, 0.45, 0.18, 1.0);
instance uniform vec4 accent_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
instance uniform float effect_time = 0.0;
instance uniform float fade_alpha = 1.0;
instance uniform float pulse_speed = 2.0;

varying vec2 local_xy;

void vertex() {
	local_xy = UV * 2.0 - 1.0;
}

void fragment() {
	// 32 px/m pixel-quantized magic barrier seal on the ground beneath the player.
	vec2 q = (floor(local_xy * 26.0) + 0.5) / 26.0;
	float r = length(q);
	if (r > 0.98) {
		discard;
	}
	float a = atan(q.y, q.x);
	float t = effect_time;

	// 細弧順著護盾流動，護盾將盡時提高脈動頻率。
	float phase = a - t * 1.4;
	float swell = sin(phase * 3.0 + sin(a * 2.0 + t)) + 0.45 * sin(a * 7.0 + t * 2.3);
	float ridge = 0.8 + 0.044 * swell;
	float crest = smoothstep(-0.8, 1.2, swell);
	float wisp = 1.0 - smoothstep(0.0, 0.035 + 0.085 * crest, abs(r - ridge));
	float curl = smoothstep(0.65, 1.0, sin(2.0 * phase - r * 10.0)) * smoothstep(0.4, 0.75, r);
	float wash = smoothstep(0.2, 0.78, r) * (1.0 - smoothstep(0.8, 0.97, r));
	float pulse = 0.82 + 0.18 * sin(t * pulse_speed);
	ALBEDO = mix(primary_color.rgb * 1.35, accent_color.rgb * 2.8, crest * wisp) * pulse;
	ALPHA = (0.18 * wash + 0.66 * wisp * crest + 0.36 * curl * wash) * fade_alpha;
}
