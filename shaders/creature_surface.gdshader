shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One material per moving part. The two UV channels carry finish and glow.
// Coating belongs to the instance, including when several enemies share a mesh.
instance uniform int coating = 0;
instance uniform float charge : hint_range(0.0, 1.0) = 0.0;
varying float local_height;

void vertex() {
	local_height = VERTEX.y;
}

void fragment() {
	vec3 pigment = pow(COLOR.rgb, vec3(2.2));
	float shine = UV.x;
	float glow = UV.y;
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	bool brass = shine < 0.0;
	bool gel = shine > 0.7;
	// Keep the water gradient continuous across intersecting facets.
	if (gel && glow == 0.0) {
		pigment *= mix(vec3(0.30, 0.36, 0.85), vec3(1.35, 1.05, 1.02), smoothstep(-0.24, 0.26, local_height));
	}
	float gloss = abs(shine);
	if (coating == 1) {
		pigment *= vec3(0.56, 0.78, 0.95);
		gloss = max(gloss, 0.82);
	} else if (coating >= 2) {
		vec3 surface = coating == 2 ? vec3(0.16, 0.064, 0.029) : vec3(0.35, 0.31, 0.24);
		pigment = surface * (0.65 + dot(pigment, vec3(0.28, 0.5, 0.22)));
		glow = 0.0;
		gloss = 0.12;
		brass = false;
		gel = false;
	}
	ALBEDO = pigment;
	METALLIC = brass ? 0.33 : 0.0;
	ROUGHNESS = 0.91 - gloss * 0.8;
	SPECULAR = 0.28 + gloss * 0.38;
	vec3 light = pigment * glow * (1.0 + charge * charge * 4.0);
	if (gel) {
		light += (pigment + vec3(0.09, 0.14, 0.15)) * (0.12 + rim * 0.64);
	}
	EMISSION = light;
}
