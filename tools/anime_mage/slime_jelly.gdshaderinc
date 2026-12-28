// 軟泥的身體怎麼晃。身體和描線共用同一套變形，線才會貼著身體走。
// 編號要寫死：兩個材質掛在同一個網格上，讀的是同一排數值。
instance uniform vec4 squash : instance_index(0) = vec4(1.,1.,0.,0.); // 高度、寬度倍率，頂端往 x、z 傾多少公尺
instance uniform vec4 crest : instance_index(1) = vec4(0.);           // 浪尖往 x、z 甩多少公尺，波紋幅度、相位

vec3 jelly(vec3 p, float tip) {
	float top = smoothstep(.02,.60,p.y);
	// 壓扁時底部攤得最開，頂端只跟著一半。
	float wide = squash.y*(1.-top)+mix(1.,squash.y,.55)*top;
	wide += crest.z*sin(p.y*12.-crest.w)*(1.-.4*top);
	vec3 q = vec3(p.x*wide,p.y*squash.x,p.z*wide);
	q.xz += squash.zw*top*top;
	float flex = tip*tip;
	q.xz += crest.xy*flex;
	q.y -= dot(crest.xy,crest.xy)*flex*2.2;
	return q;
}

// 法線用兩個鄰點重算，壓扁、前傾、擺動都不會讓明暗跑掉。
void wobble(inout vec3 vertex, inout vec3 normal, float tip) {
	vec3 side = normalize(abs(normal.y)<.9 ? cross(normal,vec3(0.,1.,0.)) : cross(normal,vec3(1.,0.,0.)));
	vec3 along = cross(normal,side);
	vec3 at = jelly(vertex,tip);
	normal = normalize(cross(jelly(vertex+side*.004,tip)-at,jelly(vertex+along*.004,tip)-at));
	vertex = at;
}

// 果凍垂到裙邊上，九道圓弧對著裙邊的九個凸起。
float hem_line(vec3 p) {
	return .120-.034*abs(cos(atan(p.x,p.z)*4.5));
}

// 浪沫蓋住頭頂，邊緣往下滴。
float foam_line(vec3 p) {
	float a = atan(p.x,p.z);
	return .486-.034*abs(cos(a*3.5+.5))-.012*cos(a*2.+1.1);
}
