// 水的表面著色，水的序列幀、水滴與水柱光帶共用。要先引入 fx_light.gdshaderinc。
// 清水沒有自己的顏色：背景被折射、依厚度染上水色，邊緣與亮點靠場景裡真正的燈。

#ifdef SOFT_CONTACT
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
#endif

// tilt 是表面朝向（畫面右、上），thick 厚度，wet 覆蓋，murk 混濁度（0 清水、1 不透光的泥漿）。
// 回傳 rgb 自發光（含折射的背景）與 a 遮蔽；tint 是要被燈照亮的部分。
vec4 water(vec2 tilt, float thick, float wet, float murk, float heat, vec3 hue, vec3 soot, vec2 uv, vec2 viewport, out vec3 tint) {
	float z = sqrt(max(1.0 - dot(tilt, tilt), 0.0));
	float rim = pow(1.0 - z, 3.0);
	// 朝上的面映著天光、朝下的面暗，水才有體積；光靠邊緣發亮會像保鮮膜。
	float sky = smoothstep(0.10, 0.95, tilt.y) * (0.35 + 0.65 * (1.0 - z));
	float belly = smoothstep(0.05, 0.95, -tilt.y);
	// 薄到幾乎沒有厚度的地方是打進空氣的飛沫，不透明、偏白。
	float spray = 1.0 - smoothstep(0.01, 0.075, thick);
	float dull = clamp(max(murk, spray * 0.75), 0.0, 1.0);
	vec3 through = vec3(0.0);
#ifdef SOFT_CONTACT
	vec2 bend = tilt * (0.35 + thick) * 26.0 * vec2(-1.0, 1.0) / viewport;
	through = textureLod(screen_tex, clamp(uv + bend * min(viewport.y / 720.0, 2.0), vec2(0.001), vec2(0.999)), 0.0).rgb;
	// 水越厚，紅光被吃掉越多。
	through *= exp((hue - 1.05) * (0.9 + 4.2 * thick)) * (1.0 - dull) * (1.0 - 0.45 * belly);
	float alpha = wet;
#else
	// 手機不讀畫面，改用半透明的水色。
	float alpha = wet * clamp(dull + 0.30 + 0.35 * thick + 0.3 * rim, 0.0, 1.0);
#endif
	tint = mix(soot, vec3(0.86, 0.95, 1.0) * peak(soot) * 1.5, spray * (1.0 - murk)) * (0.22 + 0.78 * dull) * alpha;
	// 水自己帶一點法術的光，暗處才讀得到。
	vec3 glow = through * alpha + (hue * hue * (0.10 + 0.26 * thick) * (1.0 - 0.6 * belly) + sqrt(hue) * (rim * 0.42 + spray * 0.20) + vec3(0.80, 0.94, 1.0) * sky * 0.62) * heat * alpha;
	return vec4(glow, alpha);
}
