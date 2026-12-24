shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform bool dry_smoke = false;
instance uniform float fade_alpha = 1.0;

void vertex() {
	if (!dry_smoke) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	// Layered billowing pixel-quantized mist cloud (no flat oval card look).
	vec2 grid = dry_smoke ? vec2(36.0) : vec2(80.0, 36.0);
	vec2 p = (floor(UV * grid) + 0.5) / grid;
	vec2 centered = (p - 0.5) * vec2(1.05, 1.55);
	float billow1 = sin(p.x * 14.0 + TIME * 0.85) * cos(p.y * 11.0 - TIME * 0.55);
	float billow2 = sin((p.x - p.y) * 20.0 + TIME * 1.15);
	float cloud_r = length(centered) - 0.09 * billow1 - 0.04 * billow2;
	float fringe = 1.0 - smoothstep(0.16, 0.48, cloud_r);
	float density = 0.72 + 0.28 * (0.5 + 0.5 * billow1);
	vec3 mist_tint = mix(vec3(0.15, 0.39, 0.72), vec3(0.72, 0.94, 1.0), 1.0 - smoothstep(0.18, 0.42, cloud_r));
	if (dry_smoke) {
		mist_tint = mix(vec3(0.19, 0.14, 0.26), vec3(0.54, 0.44, 0.55), fringe);
	} else {
		float curl = 0.065 * sin(p.x * 18.0 - TIME * 2.1 + billow2);
		float edge = length(vec2(centered.x, centered.y * 0.78 + curl)) + billow1 * 0.05;
		fringe = 1.0 - smoothstep(0.09, 0.48, edge);
		density += 0.32 * (1.0 - smoothstep(0.0, 0.085, abs(edge - 0.28)));
	}
	ALBEDO = mist_tint;
	EMISSION = mist_tint * (dry_smoke ? 0.22 : 0.52);
	ROUGHNESS = 1.0;
	ALPHA = fade_alpha * clamp(fringe * density * 0.44, 0.0, 0.58);
}
