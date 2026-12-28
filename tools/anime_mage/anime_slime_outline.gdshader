shader_type spatial;
render_mode cull_front, shadows_disabled, specular_disabled, depth_draw_opaque;
#include "res://tools/anime_mage/anime_light.gdshaderinc"
#include "res://tools/anime_mage/slime_jelly.gdshaderinc"
// 和人物同一種描線：粗細隨距離變，線色取自身體再壓暗，不用純黑。
instance uniform vec4 coat : instance_index(4) = vec4(0.); // 泥、石化、結霜、受擊
uniform float weight = 1.;
uniform float depth_bias = 1.7;
varying vec3 p;

void vertex() {
	p = VERTEX;
	wobble(VERTEX,NORMAL,COLOR.r);
	vec4 view = MODELVIEW_MATRIX*vec4(VERTEX,1.);
	vec3 normal = normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	float depth = max(.01,-view.z);
	float width = clamp(.0021+depth*.00040,.0024,.0105)*weight*COLOR.b;
	view.z -= width*depth_bias;
	view.xy += normal.xy*width;
	POSITION = PROJECTION_MATRIX*view;
}

void fragment() {
	vec3 ink = mix(vec3(.035,.180,.330),vec3(.060,.330,.440),step(foam_line(p),p.y));
	ink = mix(ink,vec3(.030,.100,.225),1.-step(hem_line(p),p.y));
	ink = mix(ink,vec3(.235,.135,.110),step(.5,coat.x));
	ink = mix(ink,vec3(.215,.205,.235),step(.5,coat.y));
	ink = mix(ink,vec3(.250,.430,.660),.7*coat.z);
	vec3 ratio;
	cel(ink,ink,ALBEDO,EMISSION,ratio);
	ROUGHNESS = 1.;
}

void light() {
	DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? 1. : .3)*min(LIGHT_COLOR/PI*ATTENUATION,vec3(2.6));
}
