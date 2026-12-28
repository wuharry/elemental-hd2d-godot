// 三渲二共用的打光。先反推場景最後的色調映射，調色盤寫什麼顏色，森林日光下看到的就是什麼顏色。
// 數值對應 src/world/time_of_day.gd：ACES、白點 6、日間對比 1.12、飽和 1.18、太陽 2.5、環境光 0.75。
const float KEY = .275;
const float FILL = .215;
const vec3 STEADY = vec3(.300,.340,.415); // 日光下補光加環境光佔的比例，亮面和暗面都有。

varying vec3 dusk;      // 暗面收到的直射光比例。
varying float shelter;  // 被頭髮、帽簷或下巴擋住直射光的程度。

vec3 to_scene(vec3 screen) {
	float grey = dot(screen,vec3(.2126,.7152,.0722));
	screen = .5+(mix(vec3(grey),screen,.90)-.5)*.92;
	vec3 t = pow(clamp(screen,vec3(.002),vec3(.950)),vec3(2.2))*.97701;
	vec3 v = vec3(dot(t,vec3(.64304,.31119,.04578)),dot(t,vec3(.05927,.93144,.00929)),
			dot(t,vec3(.00596,.06393,.93012)));
	vec3 a = vec3(.0245786)-.432951*v;
	vec3 k = 1.-.983729*v;
	vec3 c = (sqrt(a*a+4.*k*(vec3(.000090537)+.238081*v))-a)/(2.*k);
	return max(vec3(.0002),vec3(dot(c,vec3(1.76474,-.67578,-.08896)),dot(c,vec3(-.14703,1.16025,-.01322)),
			dot(c,vec3(-.03634,-.16244,1.19877)))/1.8);
}

// 亮面、暗面都直接給畫面上的顏色。兩者的差額全部由直射光負責，天黑後會一起變暗。
void cel(vec3 bright, vec3 dark, out vec3 albedo, out vec3 emission, out vec3 ratio) {
	vec3 lit = to_scene(bright);
	ratio = clamp((to_scene(dark)/lit-STEADY)/(1.-STEADY),vec3(0.),vec3(1.));
	albedo = lit*KEY;
	emission = lit*FILL;
}

// 遊戲的太陽多半在角色背後。明暗分界往鏡頭借一點方向，正面才不會整張臉都是暗的。
vec3 key_light(vec3 sun, vec3 eye, float lean) {
	return normalize(sun+eye*lean);
}
