shader_type canvas_item;
render_mode unshaded;

// 房門以角色所在處為中心。
uniform vec2 focus = vec2(0.5, 0.6);
uniform float cover : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 p = (floor(UV * aspect * 240.0) + 0.5) / 240.0;
	vec2 far_corner = max(focus, 1.0 - focus) * aspect;
	float d = 1.0 - length(p - focus * aspect) / length(far_corner);
	float edge = mix(-0.32, 1.32, cover);
	COLOR.a *= 1.0 - smoothstep(edge - 0.31, edge + 0.31, d);
}
