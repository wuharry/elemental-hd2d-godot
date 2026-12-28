shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
uniform int kind = 0;
uniform int hair_tone = 0;
uniform bool leather = false;
instance uniform bool outdoors_model = false;
instance uniform bool under_chin = false;
instance uniform bool woven = false;
// 分別控制織物、臉、髮、鎏金、水晶、自發光、眼線與虹膜。
void fragment() {
	vec3 paint = pow(max(COLOR.rgb,vec3(0.001)),vec3(2.2));
	if(kind==2) {
		// 所有髮色沿用同一束頭髮的手繪色階，保留髮絲高光與深色髮根。
		float l = dot(COLOR.rgb,vec3(.42,.44,.14));
		vec3 tone = COLOR.rgb * vec3(.963,.949,.995);
		float halo = smoothstep(.938,1.,l);
		if(hair_tone==1){
			tone = mix(vec3(.165,.056,.112),vec3(.865,.377,.155),smoothstep(.38,.991,l));
			tone += vec3(.145,.234,.152)*halo;
		} else if(hair_tone==2){
			tone = mix(vec3(.105,.091,.168),vec3(.301,.281,.409),smoothstep(.33,.982,l));
			tone += vec3(.115,.106,.148)*halo;
		}
		paint = pow(max(tone,vec3(.001)),vec3(2.2));
	}
	vec3 n = normalize(NORMAL);
	// 頦下法線刻意朝下。視線越過切面時仍保留暗面，避免轉頭時亮出三角形。
	if(!under_chin && dot(n,VIEW)<0.0) n *= -1.0;
	NORMAL = n;
	float edge = 1.0 - max(0.0,dot(n,VIEW));
	float outline = smoothstep(0.69,0.94,edge);
	vec3 shade = mix(vec3(1.0),kind==1 ? vec3(.86,.74,.74) : (kind==2 ? vec3(.78,.73,.85) : vec3(.58,.51,.69)),outline);
	paint *= shade;
	vec3 lift = paint * vec3(.40,.383,.476) + vec3(.013,.008,.015);
	if(kind==1) {
		lift = paint * vec3(.52,.45,.43);
	} else if(kind==2) {
		lift = paint * vec3(.423,.410,.53);
	} else if(kind==3) {
		float glint = smoothstep(0.22,0.34,n.y) - smoothstep(0.38,0.48,n.y);
		lift = paint * (vec3(.48,.39,.36)+glint*vec3(.49,.59,.35));
	} else if(kind==4) {
		lift = paint * (.54 + .39*edge);
	} else if(kind==5) {
		lift = paint * 1.19;
	} else if(kind>=6) {
		lift = paint * .76;
	}
	if(outdoors_model) {
		// 帽簷底、袖口與摺痕保留冷色暗面。金屬亮線隨光移動，減少固定亮帶。
		float upper = (INV_VIEW_MATRIX * vec4(n,0.)).y;
		if(kind==0) {
			float bounce = smoothstep(-.85,.48,upper);
			lift = paint*mix(vec3(.215,.197,.308),vec3(.39,.368,.46),bounce);
			lift += mix(vec3(.004,.003,.008),vec3(.010,.006,.012),bounce);
			if (woven) lift *= vec3(.89,.94,1.03);
		} else if(kind==1 && under_chin) {
			// 森林角色的頸部單獨接續頦底暗面，避免月光下脖子比臉亮。
			lift = paint*vec3(.242,.218,.250)*mix(.79,1.,smoothstep(-.75,.0,upper));
		} else if(kind==3) {
			lift = mix(lift,paint*vec3(.42,.36,.36),.68);
		}
	}
	EMISSION = lift;
	ALBEDO = paint * (kind>=6 ? 0.14 : (kind==1 ? .30 : .47));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	float facing = max(0.0,dot(NORMAL,VIEW));
	float angle = dot(NORMAL,LIGHT);
	float lit = smoothstep(-.127,-.035,angle);
	float curved = smoothstep(.06,.98,angle);
	vec3 lights = LIGHT_COLOR / PI * ATTENUATION;
	float strength = kind>=5 ? .1 : (kind==1 ? .58 : (kind==2 ? .47 : .726));
	vec3 shadow_col = kind==1 ? vec3(.64,.49,.54) : vec3(.178,.153,.305);
	vec3 tint = mix(shadow_col,vec3(1.0), lit*.82+curved*.18);
	if (woven) {
		// 寬褶的中間色較長，摺底保留藍紫陰影。避開窄而亮的塑膠高光。
		float fold = .48*smoothstep(-.19,.09,angle)+.52*smoothstep(.16,.86,angle);
		tint = mix(vec3(.22,.20,.40),vec3(.97,.93,.98),fold);
	}
	DIFFUSE_LIGHT += lights * strength * tint;
	float metal = (kind==3||kind==4) ? 1.0 : 0.0;
	float fresnel = (1.0-smoothstep(.10,.33,facing))*lit;
	float gloss = dot(NORMAL,normalize(VIEW+LIGHT));
	float flash = smoothstep(.945,.99,gloss) * metal;
	if(outdoors_model && kind==0) {
		// 絨布只有柔和的逆光輪廓，皮革多一層寬而低的亮面。
		fresnel *= leather ? .48 : .21;
		flash = leather ? .112*smoothstep(.83,.995,gloss)*lit : 0.;
		if (woven) {
			fresnel = .34*smoothstep(.40,.93,1.-facing)*lit;
			flash = .026*smoothstep(.64,.98,gloss)*lit;
		}
	}
	if(outdoors_model && kind==3) {
		flash = .24*smoothstep(.855,.984,gloss)+.96*smoothstep(.978,.999,gloss);
		fresnel *= .64;
	}
	if(kind==2) flash += smoothstep(.961,.995,gloss)*(hair_tone==2 ? .022 : .059);
	if(kind<5) SPECULAR_LIGHT += lights * (LIGHT_IS_DIRECTIONAL ? 1.0 : 0.16) * (flash * .41 + fresnel * (.058+metal*.15));
}
