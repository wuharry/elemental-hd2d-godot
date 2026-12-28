// 一隻眼睛的開口。x 由內眼角 -1 到眼尾 1，y 以半高為 1，anime_face.gd 有同一組公式。
uniform vec4 eye_region = vec4(.0775,.193,.0460,.0330); // 單眼中心的左右距離、高度、半寬、半高
uniform float blink = 0.;
uniform float focus = 0.;
uniform vec2 response = vec2(0.); // 微笑量、左右差
uniform vec2 feeling = vec2(0.);  // 眉梢、上瞼開合
uniform float joy = 0.; // 閉眼時往上彎成笑眼

const float INNER = -.42;
const float OUTER = .24;

float bow(float x, float peak, float crest, vec4 curve) {
	float side = x<peak ? (peak-x)/(1.+peak) : (x-peak)/(1.-peak);
	float edge = x<peak ? INNER : OUTER;
	vec2 c = x<peak ? curve.xy : curve.zw;
	return edge+(crest-edge)*pow(max(0.,1.-pow(clamp(side,0.,1.),c.x)),c.y);
}

float upper_open(float x) { return bow(x,.0,.92,vec4(2.2,.66,2.2,.80)); }
float lower_open(float x) { return bow(x,.15,-.88,vec4(2.2,.90,2.6,.85)); }

// 專注時內側壓低、眼神變銳利；微笑時下眼瞼往上推；閉眼收成一道向下的弧線，開懷時往上彎。
vec2 lids(float x) {
	float arc = 1.-x*x;
	float up = upper_open(x)-focus*(.26*smoothstep(.70,-.75,x)+.07)*pow(max(arc,0.),.35);
	up += (.70*feeling.y-.10*response.x)*pow(max(arc,0.),.5);
	float low = lower_open(x)+(.30*response.x+.10*focus)*pow(max(arc,0.),.6);
	float shut = mix(INNER,OUTER,.5+.5*x)+mix(-.60,.78,joy)*pow(max(arc,0.),.85);
	return vec2(mix(max(up,low),shut+.012,blink),mix(low,shut,blink));
}
