shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
#include "res://tools/tide_mage/wizard_locks.gdshaderinc"

varying vec3 p;

void vertex() {
	p = VERTEX;
	sway_locks(VERTEX,NORMAL,UV.y,COLOR.a);
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	if(dot(normal,VIEW)<0.) normal = -normal;
	NORMAL = normal;
	float a = atan(p.x,p.z);
	float u = UV.x;
	float t = UV.y;
	float phase = COLOR.a;
	float front = smoothstep(.02,.21,p.z);
	float edge = smoothstep(.045,.38,abs(dot(normal,VIEW)));
	float root = smoothstep(.315,.435,p.y);
	float strand = smoothstep(.04,.22,t)*(1.-smoothstep(.86,1.,t));
	float flow = u+.135*sin(5.*t+phase*6.);
	float aa = fwidth(flow);
	float detail = strand*(1.-smoothstep(.065,.25,aa));
	// 跨束的明暗先決定整體體積，再沿每束髮流畫出少量緩轉的色面。
	float curl = a+.44*(p.y-.17)+.071*sin(5.*a+9.*p.y);
	float mass = .5+.5*cos(5.*curl+.65*cos(8.*curl));
	float plane = smoothstep(-.47,-.19,flow+.70*phase-.31)*(1.-smoothstep(.54,.93,u));
	float value = smoothstep(.39,.94,dot(COLOR.rgb,vec3(.35,.52,.13)));
	float shade = .48+.13*mass+.09*value+strand*(.12*plane+.093*phase-.115);
	shade *= mix(.70,1.,edge)*(1.-.48*root);
	vec3 color = mix(vec3(.045,.033,.078),vec3(.237,.231,.316),shade);
	// 斷續的天光跟著大髮束走。用不等長的尖角打斷色帶，髮尾保留較淡的反光。
	float height = p.y-.275-.020*cos(5.*a)-.014*sin(2.*a)+.008*u+.013*(phase-.5);
	float stroke = 1.-smoothstep(.055,.29+aa,abs(flow-.44+.82*phase));
	float width = .004+.005*phase+.009*stroke+.003*cos(7.*flow);
	float band = 1.-smoothstep(width,width+.006+fwidth(height),abs(height));
	float haze = 1.-smoothstep(.002,.047,abs(height));
	float notch = smoothstep(-.60,.14,cos(4.4*flow+phase*8.+a*6.));
	float sparkle = (.20+.80*mass)*edge*mix(.82,1.,front)*mix(.31,1.,notch);
	color += vec3(.111,.131,.173)*sparkle*(.56*haze+strand*band*(.52+.58*stroke));
	// 只在部分受光髮束留下細筆，高光的首尾隨長度漸收。
	float taper = smoothstep(.12+.22*phase,.32+.28*phase,t)*(1.-smoothstep(.44+.19*phase,.67+.19*phase,t));
	float line = abs(flow-.68+.98*phase+.09*sin(t*6.+phase));
	float glint = 1.-smoothstep(.006,.036+aa,line);
	color += vec3(.070,.080,.119)*detail*glint*taper*(.22+.78*phase)*(.68+.32*front);
	float reflected = abs(flow+.51-.48*t);
	color += vec3(.047,.045,.076)*detail*phase*haze*(1.-smoothstep(.014,.069+aa,reflected));
	float tip = smoothstep(.65,.95,t)*smoothstep(.20,.86,phase);
	color += vec3(.025,.030,.044)*tip*edge;
	vec3 dye = pow(color,vec3(2.2));
	EMISSION = dye*.50;
	ALBEDO = dye*.45;
	ROUGHNESS = 1.;
}

void light() {
	vec3 light = ATTENUATION * LIGHT_COLOR / PI;
	float lit = smoothstep(-.14,.13,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += light*mix(vec3(.32,.30,.44),vec3(.86,.82,.94),lit);
}
