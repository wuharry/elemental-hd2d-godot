shader_type spatial;
render_mode cull_back;
// 全 3D 試作用的柔和卡通渲染。
// 亮面與暗面之間是一段柔邊而不是硬切；亮側邊緣帶一圈輪廓光；高光是一小塊柔邊亮斑。
// 泥濘、石化與潮濕沿用像素紙片的換色規則，每隻怪物各自設定。

uniform vec3 tint : source_color = vec3(0.8);
// span.y > span.x 時，依部件自身高度從 tint 漸層到 top。
uniform vec3 top : source_color = vec3(0.8);
uniform vec2 span = vec2(0.0);
uniform float soft = 0.2;
uniform float gloss = 0.0;
uniform float shine = 24.0;
uniform float rim = 0.35;
uniform float glow = 0.0;
// 果凍與水晶的邊緣透光。
uniform float edge = 0.0;
// 暗面保留的固有色，讓背光處不會變成一片灰黑。
uniform float shade = 0.1;
instance uniform vec4 coat : source_color = vec4(0.0);
instance uniform float wet = 0.0;
instance uniform float charge = 0.0;
varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	vec3 base = span.y > span.x ? mix(tint, top, smoothstep(span.x, span.y, local_y)) : tint;
	float tone = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(base, base * vec3(0.72, 0.84, 0.98), wet);
	base = mix(base, coat.rgb * (0.35 + tone * 1.5), coat.a);
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float facing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = base * (glow * (1.0 + charge * 1.2) * (1.0 - coat.a) + edge * facing * facing);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-soft, soft, ndl);
	float core = smoothstep(0.3, 0.9, ndl);
	vec3 energy = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += energy * mix(shade, 1.0, lit * 0.86 + core * 0.14);
	float facing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float halo = smoothstep(0.45, 0.85, facing) * lit * rim;
	vec3 half_dir = normalize(LIGHT + VIEW);
	float spark = smoothstep(0.4, 0.62, pow(max(dot(NORMAL, half_dir), 0.0), shine)) * (gloss + wet * 0.5);
	// 亮斑只留給太陽與月亮；路燈、杖光這些點光源各打一塊會變成一身雜斑。
	if (!LIGHT_IS_DIRECTIONAL) {
		spark *= 0.12;
		halo *= 0.6;
	}
	SPECULAR_LIGHT += energy * (halo * (ALBEDO * 0.7 + vec3(0.3)) + vec3(spark));
}
