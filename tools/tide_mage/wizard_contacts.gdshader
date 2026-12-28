shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sole; // 後跟與前掌的濃度，鞋底在地面上的投影半長

void fragment() {
	// 只用方塊限定影響範圍，陰影落在真正可見的表面，避免與路面爭深度。
	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = depth * 2.0 - 1.0;
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz;
	vec3 p = (world - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX);
	// 森林路面高度為 0，木橋的可見板面高出碰撞面 9 cm。避開側壁與木板間的空隙。
	vec3 surface = cross(dFdx(p), dFdy(p));
	float facing = abs(surface.y) / max(length(surface), 1e-9);
	float fade = smoothstep(.60, .94, facing) * (1.0 - smoothstep(.091, .125, abs(p.y)));
	float t = smoothstep(-.65 * sole.z, .62 * sole.z, p.z);
	float width = mix(.082, .092, t) - .039 * t * (1.0 - t);
	float end = p.z - clamp(p.z, -.61 * sole.z, .58 * sole.z);
	vec2 q = vec2(p.x / width, end / .089);
	float edge = max(0.0, 1.0 - dot(q, q));
	// Compatibility 在 sRGB 混色，降低透明度以接近 Forward+ 的明暗落差。
	float opacity = OUTPUT_IS_SRGB ? .123 : .245;
	ALBEDO = vec3(.001, .002, .004);
	ALPHA = opacity * mix(sole.x, sole.y, t) * edge * edge * fade;
}
