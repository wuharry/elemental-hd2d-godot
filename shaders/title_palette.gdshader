shader_type canvas_item;
render_mode unshaded, blend_disabled;

// 只在主選單最後一層收色。字的反鋸齒、星光與舊圖集也共用同一組色票。
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 palette[5] : source_color;

void fragment() {
	vec3 pixel = textureLod(scene, SCREEN_UV, 0.0).rgb;
	// 暖白字的半透明邊緣直接落在墨色和金色之間，避開橘色雜邊。
	if (pixel.r > pixel.b && pixel.g > pixel.r * 0.76) {
		pixel = pixel.r > 0.52 ? palette[4].rgb : palette[0].rgb;
	}
	float best = 4.0;
	vec3 ink = palette[0].rgb;
	for (int i = 0; i < 5; i++) {
		vec3 delta = pixel - palette[i].rgb;
		float score = dot(delta, delta);
		if (score < best) {
			best = score;
			ink = palette[i].rgb;
		}
	}
	COLOR = vec4(ink, 1.0);
}
