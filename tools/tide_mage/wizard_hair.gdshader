shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
#include "res://tools/tide_mage/wizard_locks.gdshaderinc"

varying vec3 p;

void vertex() {
	p = VERTEX;
	sway_locks(VERTEX,NORMAL,UV.y,COLOR.ba);
}

// 橫向抗鋸齒，縱向從零漸寬再收成尖端。遠景優先留下大束的亮面。
float brush(float x, float t, vec2 span, float radius, float aa) {
	float along = clamp((t-span.x)/(span.y-span.x),0.,1.);
	float taper = 4.*along*(1.-along);
	float size = radius*taper;
	return taper*(1.-smoothstep(size*.3,size+max(.003,aa*.64),abs(x)));
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	if(dot(normal,VIEW)<0.) normal = -normal;
	NORMAL = normal;
	float a = atan(p.x,p.z);
	float u = UV.x;
	float t = UV.y;
	float phase = COLOR.a;
	float broad = smoothstep(.12,.71,COLOR.b);
	float front = smoothstep(.02,.21,p.z);
	float edge = smoothstep(.045,.38,abs(dot(normal,VIEW)));
	float root = smoothstep(.315,.435,p.y);
	float strand = smoothstep(.04,.22,t)*(1.-smoothstep(.86,1.,t));
	float flow = u+.135*sin(5.*t+phase*6.);
	float aa = fwidth(flow);
	float detail = strand*(1.-smoothstep(.095,.34,aa));
	// 跨束的明暗先決定整體體積，再沿每束髮流畫出少量緩轉的色面。
	float curl = a+.44*(p.y-.17)+.071*sin(5.*a+9.*p.y);
	float mass = .5+.5*cos(5.*curl+.65*cos(8.*curl));
	float plane = smoothstep(-.47,-.19,flow+.70*phase-.31)*(1.-smoothstep(.54,.93,u));
	float sweep = smoothstep(.09,.24,abs(p.x))*(1.-smoothstep(.15,.22,abs(p.z)));
	float value = smoothstep(.39,.94,dot(COLOR.rg,vec2(.41,.59)));
	float shade = .48+.13*mass+.09*value+strand*(.096*plane+.085*phase-.095);
	shade += strand*(1.-broad)*(.023+.074*phase)+.056*sweep;
	shade *= mix(.65,1.,edge)*(1.-.40*root);
	vec3 color = mix(vec3(.045,.033,.078),vec3(.247,.245,.330),shade);
	// 斷續的天光跟著大髮束走。用不等長的尖角打斷色帶，髮尾保留較淡的反光。
	float height = p.y-.280-.026*cos(5.*a)-.009*sin(2.*a)+.009*u+.018*(phase-.5)+.007*sweep*cos(11.*a);
	float stroke = 1.-smoothstep(.055,.29+aa,abs(flow-.44+.82*phase));
	float width = .004+.005*phase+.009*stroke+.003*cos(7.*flow);
	float band = 1.-smoothstep(width,width+.006+fwidth(height),abs(height));
	float haze = 1.-smoothstep(.002,.047,abs(height));
	float notch = smoothstep(-.60,.14,cos(4.4*flow+phase*8.+a*6.));
	float sparkle = (.26+.74*mass)*edge*mix(.82,1.,front)*mix(.23,1.,notch);
	color += vec3(.111,.131,.173)*sparkle*(.51*haze+strand*band*(.53+.68*stroke));
	// 筆觸順著束面延伸，寬束分出深色夾縫與一高一低兩條反光。
	float line = flow-.68+.98*phase+.14*sin(t*7.+3.*phase);
	float cut = brush(flow+.56-.42*phase+.30*t,t,vec2(.09,.88),.077,aa);
	float low = brush(line+.34-.54*t,t,vec2(.17+.20*phase,.99),.044,aa);
	color *= 1.-detail*(.39*cut+.30*low)*(.5+.5*broad);
	float glint = brush(line,t,vec2(.08+.25*phase,.64+.29*phase),.041,aa);
	float split = brush(flow+.74-.48*t,t,vec2(.35,.84+.11*phase),.030,aa);
	float blade = brush(flow-.57+.28*t+.07*sin(8.*t),t,vec2(.23,.88),.067,aa);
	color += vec3(.083,.094,.145)*detail*(glint*(.43+.57*phase)+broad*(.49*split+.39*blade))*(.75+.25*front+.055*sweep);
	color += vec3(.063,.074,.099)*detail*haze*(split+.53*blade);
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
