class_name TimeOfDay
extends Node
## 四個時段的光影（BLUEPRINT A7）：所有跟「現在幾點」有關的數值都在 PRESETS。
## 切換時段會在 transition_time 秒內平滑過渡。

signal changed(time_name: String)
signal weather_changed(weather_name: String)

const ORDER := ["morning", "day", "dusk", "night"]
const LABELS := {"morning": "晨", "day": "日", "dusk": "昏", "night": "夜"}
const WEATHERS := ["clear", "rain"]
const WEATHER_LABELS := {"clear": "晴", "rain": "雨"}
## 天冷的場景（冬天的村莊、雪原）裡，「雨」這個天氣落下來的是雪。
const SNOW_LABEL := "雪"
const REFLECTION_SUN_LAYER := 1 << 3
const MAIN_SUN_LAYER := 1 << 4
const REFLECTION_CAPTURE_DISTANCE := 40.0
const NEIGHBOR_RANGE := 11.0

## sun_yaw／sun_pitch：太陽（夜晚是月亮）的方向，單位度。yaw 135 = 從右後方照向鏡頭。
## win0／win1／win2：三種窗戶的發光強度。lamps：路燈與門燈的強度倍率。
const PRESETS := {
	"orrery": {"energy": 1.65, "range": 5.3},
	"tailor_lamp": {"energy": 2.6, "range": 7.6},
	"indoor_light": {"color": Color("#ffedac"), "energy": 3.8, "range": 5.5, "seconds": 6.0},
	"hearth": {"color": Color("#ff8835"), "energy": 4.5, "range": 8.0, "fog": 0.26},
	"guest_stove": {"color": Color("#ff9a48"), "energy": 2.4, "range": 5.5, "fog": 0.24},
	"inn_door": {"energy": 1.25, "range": 6.2},
	# 太陽、天空按這些時刻穿過四組原色。深夜保持原有月光，清晨提早熄燈，日落前才點燈。
	"cycle": {
		"hours": [3.5, 6.5, 12.0, 20.0, 22.5],
		"periods": ["night", "morning", "day", "dusk", "night"],
		"lights_off": 5.25, "lights_on": 17.75,
		"cloud_seconds": 3.0, "rain_after_cover": 0.4, "rain_seconds": 1.8,
		"wet_seconds": 4.0, "dry_seconds": 16.0, "lamp_fog_fade": Vector2(0.019, 0.02),
	},
	# 祭壇的局部魔法光只照亮近處石座；不投影、不注入體積霧。
	"altar_fx": {
		Elements.Type.FIRE: {"color": Color("#ff8a30"), "energy": 0.95, "range": 2.1},
		Elements.Type.WATER: {"color": Color("#40ccf5"), "energy": 0.65, "range": 1.9},
		Elements.Type.LIGHTNING: {"color": Color("#a970ff"), "energy": 0.78, "range": 1.9},
		Elements.Type.ICE: {"color": Color("#7ce4ff"), "energy": 0.58, "range": 1.8},
		Elements.Type.EARTH: {"color": Color("#f5c25b"), "energy": 0.65, "range": 1.8},
		Elements.Type.ARCANE: {"color": Color("#dc4ea0"), "energy": 0.72, "range": 1.9},
		Elements.Type.LIFE: {"color": Color("#7ef29e"), "energy": 0.65, "range": 1.9},
	},
	"morning": {
		"sun_yaw": 128.0, "sun_pitch": -20.0, "sun_color": Color("#ffc890"), "sun_energy": 2.3,
		"ambient_color": Color("#93a6c9"), "ambient_energy": 0.55,
		"sky_top": Color("#6f93c4"), "sky_horizon": Color("#f2c9a4"),
		"fog_color": Color("#f0cfae"), "fog_density": 0.004, "vol_density": 0.014, "vol_albedo": Color("#ffe6c8"),
		"win0": 1.3, "win1": 0.0, "win2": 0.0, "lamps": 0.0, "night": 0.0,
		"rain_wetness": 0.0, "rain_intensity": 0.0,
		"exposure": 1.0, "glow": 0.8, "saturation": 1.12, "contrast": 1.06,
	},
	"day": {
		"sun_yaw": 152.0, "sun_pitch": -50.0, "sun_color": Color("#fff4e2"), "sun_energy": 2.5,
		"ambient_color": Color("#a9c2e6"), "ambient_energy": 0.85,
		"sky_top": Color("#4f8fd8"), "sky_horizon": Color("#cfe4f4"),
		"fog_color": Color("#d6e6f0"), "fog_density": 0.0015, "vol_density": 0.005, "vol_albedo": Color("#ffffff"),
		"win0": 0.0, "win1": 0.0, "win2": 0.0, "lamps": 0.0, "night": 0.0,
		"rain_wetness": 0.0, "rain_intensity": 0.0,
		"exposure": 1.0, "glow": 0.7, "saturation": 1.18, "contrast": 1.12,
	},
	"dusk": {
		"sun_yaw": -128.0, "sun_pitch": -19.0, "sun_color": Color("#ffb074"), "sun_energy": 1.9,
		"ambient_color": Color("#7c86c8"), "ambient_energy": 0.85,
		"sky_top": Color("#3d4a8a"), "sky_horizon": Color("#f0a878"),
		"fog_color": Color("#a99ab4"), "fog_density": 0.003, "vol_density": 0.007, "vol_albedo": Color("#ffe2d0"),
		"win0": 2.4, "win1": 1.6, "win2": 0.0, "lamps": 1.3, "night": 0.4,
		"rain_wetness": 0.0, "rain_intensity": 0.0,
		"exposure": 1.0, "glow": 0.85, "saturation": 1.12, "contrast": 1.08,
	},
	"night": {
		"sun_yaw": 160.0, "sun_pitch": -48.0, "sun_color": Color("#8fb2ff"), "sun_energy": 0.5,
		"ambient_color": Color("#2a3a66"), "ambient_energy": 0.8,
		"sky_top": Color("#0a1024"), "sky_horizon": Color("#1c2a4c"),
		"fog_color": Color("#1b2644"), "fog_density": 0.004, "vol_density": 0.016, "vol_albedo": Color("#b9c8ff"),
		"win0": 2.8, "win1": 2.3, "win2": 0.35, "lamps": 1.8, "night": 1.0,
		"rain_wetness": 0.0, "rain_intensity": 0.0,
		"exposure": 1.05, "glow": 0.8, "saturation": 1.1, "contrast": 1.06,
	},
	# 場景微調也集中在同一份 PRESETS；"*" 套所有時段，再套個別時段。
	"scene_overrides": {
		"inn_west": {"*": {"ambient_color": Color("#94bfda"), "ambient_energy": 1.12}},
		"inn_middle": {"*": {"ambient_color": Color("#a6b6e0"), "ambient_energy": 1.13}},
		"inn_east": {"*": {"ambient_color": Color("#baaadb"), "ambient_energy": 1.16}},
		"tailor": {"*": {"ambient_color": Color("#c6a6ec"), "ambient_energy": 1.12, "lamps": 0.90}},
		"apothecary": {"*": {"ambient_color": Color("#73b2d3"), "ambient_energy": 1.08, "win0": 0.15}},
		"bakery": {"*": {"ambient_color": Color("#ceb9b4"), "ambient_energy": 1.02, "lamps": 0.92}},
		"dyeworks": {"*": {"ambient_color": Color("#97bfdc"), "ambient_energy": 1.18, "win0": 0.36}},
		"clocktower": {"*": {"ambient_color": Color("#9d9bf1"), "ambient_energy": 1.12, "win0": 0.12}},
		"tavern": {
			"*": {
				"sky_top": Color("#030411"), "sky_horizon": Color("#080817"),
				"ambient_color": Color("#909ad0"), "ambient_energy": 0.94,
				"fog_color": Color("#1b2038"), "fog_density": 0.001,
				"vol_density": 0.0035, "vol_albedo": Color("#8987b2"),
				"win0": 0.24, "win1": 0.27, "lamps": 0.78, "glow": 0.66, "saturation": 1.03, "contrast": 1.05,
			},
			"morning": {"sun_yaw": 148.0, "sun_pitch": -32.0, "sun_color": Color("#ffe5af"), "sun_energy": 3.6, "win0": 0.87},
			"day": {"sun_yaw": 233.0, "sun_pitch": -52.0, "sun_color": Color("#fff4dd"), "sun_energy": 3.45, "win0": 0.62, "win1": 0.07, "lamps": 0.61},
			"dusk": {"sun_yaw": 237.0, "sun_pitch": -23.0, "sun_color": Color("#ff9e55"), "sun_energy": 3.5, "win1": 0.72},
			"night": {"sun_yaw": 202.0, "sun_pitch": -40.0, "sun_color": Color("#83b7ff"), "sun_energy": 1.5, "ambient_energy": 0.74, "lamps": 0.95, "win0": 0.09, "win1": 0.86},
		},
		"forest": {
			"morning": {"vol_density": 0.022},
			"day": {"vol_density": 0.009, "ambient_energy": 0.75},
			"dusk": {"vol_density": 0.011},
		},
		"snow": {
			"*": {"saturation": 1.04},
			"morning": {"ambient_color": Color("#a9b8dc"), "fog_color": Color("#f2dcd0"), "vol_density": 0.012, "sun_energy": 1.9},
			"day": {"ambient_color": Color("#aec7ef"), "ambient_energy": 0.77, "fog_color": Color("#dae7f7"), "fog_density": 0.002, "sun_energy": 1.72, "vol_density": 0.005},
			"dusk": {"ambient_color": Color("#8a8fd0"), "sun_energy": 1.6},
			"night": {"ambient_color": Color("#34487e"), "ambient_energy": 0.95, "sun_energy": 0.7},
		},
		# 霜林古道：森林到雪原的過渡，強化《歧路旅人2》冷暮藍暗部與暖火光反差，霧保持 S5 安全上限內。
		"frost_pass": {
			"*": {"saturation": 1.12, "contrast": 1.1},
			"morning": {"vol_density": 0.016, "fog_color": Color("#eed6c6"), "sun_color": Color("#ffc68a")},
			"day": {"vol_density": 0.008, "ambient_color": Color("#afc4e6"), "ambient_energy": 0.76, "sun_energy": 2.1},
			"dusk": {"vol_density": 0.013, "ambient_color": Color("#7882c8"), "sky_top": Color("#334282"), "sky_horizon": Color("#f09e6e"), "lamps": 1.5, "glow": 0.88},
			"night": {"ambient_color": Color("#2d4078"), "ambient_energy": 0.92, "lamps": 1.9, "glow": 0.86},
		},
		# 寒崖前庭：西側鋼藍冷雪光對撞東側石窟暖橘火盆，保留清楚水面與濕石板反光。
		"cavern_entry": {
			"*": {"saturation": 1.1, "contrast": 1.1},
			"morning": {"ambient_color": Color("#9fb2da"), "fog_color": Color("#dfd4d6"), "vol_density": 0.012, "sun_energy": 1.95, "lamps": 0.9},
			"day": {"ambient_color": Color("#acc4ea"), "ambient_energy": 0.78, "fog_color": Color("#d6e2f2"), "fog_density": 0.004, "sun_energy": 1.95, "vol_density": 0.008, "lamps": 0.75},
			"dusk": {"ambient_color": Color("#7682c4"), "sun_energy": 1.55, "lamps": 1.55, "glow": 0.88},
			"night": {"ambient_color": Color("#30447c"), "ambient_energy": 0.95, "sun_energy": 0.75, "lamps": 1.95, "glow": 0.88},
		},
		# 熔岩礦坑：室內三色溫——頂部與西翼冷石板藍、木橋暖金油燈、谷底橘紅熔岩上打光（不再整片死黑偏紅）。
		"lava_mine": {
			"*": {
				"sun_yaw": 162.0, "sun_pitch": -58.0,
				"ambient_color": Color("#4e5ea4"), "ambient_energy": 1.28,
				"sky_top": Color("#050710"), "sky_horizon": Color("#0c1020"),
				"fog_color": Color("#181a2c"), "fog_density": 0.0025,
				"vol_density": 0.008, "vol_albedo": Color("#ccd8ff"),
				"lamps": 1.35, "night": 0.0, "saturation": 1.15, "contrast": 1.1, "glow": 0.92,
			},
			"morning": {"sun_color": Color("#cfe0ff"), "sun_energy": 2.4},
			"day": {"sun_color": Color("#e2ecff"), "sun_energy": 2.8},
			"dusk": {"sun_color": Color("#b8c8f8"), "sun_energy": 2.1},
			"night": {"sun_color": Color("#92b2f8"), "sun_energy": 1.7},
		},
		# 室內：四個時段只改天窗那道光，其餘固定。
		"workshop": {
			"*": {
				"sun_yaw": 182.0, "sun_pitch": -65.0, "sky_top": Color("#223c5b"), "sky_horizon": Color("#345c57"),
				"ambient_color": Color("#809cc1"), "ambient_energy": 1.25,
				"fog_color": Color("#283c51"), "fog_density": 0.002,
				"vol_density": 0.009, "vol_albedo": Color("#c3ebe0"),
				"lamps": 0.88, "night": 0.2, "glow": 0.64, "saturation": 1.04,
			},
			"morning": {"sun_color": Color("#ffdbb0"), "sun_energy": 2.65},
			"day": {"sun_color": Color("#fff6cf"), "sun_energy": 3.3},
			"dusk": {"sun_color": Color("#ffae72"), "sun_energy": 2.1},
			"night": {"sun_color": Color("#9eceff"), "sun_energy": 1.3, "ambient_energy": 0.92, "night": 1.0},
		},
		"shadow_court": {
			"*": {
				"sun_yaw": 179.0, "sun_pitch": -67.0, "sky_top": Color("#080916"), "sky_horizon": Color("#15172b"),
				"ambient_color": Color("#636e99"), "ambient_energy": 1.02,
				"fog_color": Color("#191934"), "fog_density": 0.002,
				"vol_density": 0.007, "vol_albedo": Color("#c2bcd9"),
				"lamps": 0.94, "night": 0.0, "glow": 0.65, "saturation": 1.06,
			},
			"morning": {"sun_color": Color("#e1b69c"), "sun_energy": 2.35},
			"day": {"sun_color": Color("#bcdfff"), "sun_energy": 3.05},
			"dusk": {"sun_color": Color("#ffac83"), "sun_energy": 2.1},
			"night": {"sun_color": Color("#8a9fec"), "sun_energy": 1.4, "ambient_energy": 0.84},
		},
		"wind_gorge": {
			"*": {"fog_color": Color("#92a6d8"), "fog_density": 0.006},
			"day": {"ambient_color": Color("#a0bae6"), "sun_color": Color("#ffdfa9")},
			"dusk": {"fog_color": Color("#ce829b")},
			"night": {"fog_color": Color("#283862")},
		},
		"root_hollow": {
			"*": {
				"sun_yaw": 180.0, "sun_pitch": -71.0,
				"sky_top": Color("#080c21"), "sky_horizon": Color("#0e2237"),
				"ambient_color": Color("#6278a8"), "ambient_energy": 1.28,
				"fog_color": Color("#164055"), "fog_density": 0.006,
				"vol_density": 0.011, "vol_albedo": Color("#85cdda"),
				"lamps": 1.09, "glow": 0.78, "saturation": 1.1, "night": 0.55,
			},
			"morning": {"sun_color": Color("#a1e9db"), "sun_energy": 2.15},
			"day": {"sun_color": Color("#84deff"), "sun_energy": 3.4},
			"dusk": {"sun_color": Color("#ec968b"), "sun_energy": 2.3},
			"night": {"sun_color": Color("#8a96f9"), "sun_energy": 1.5, "ambient_energy": 1.05},
		},
		"sewer": {
			"*": {
				"sun_yaw": 180.0, "sun_pitch": -70.0,
				"sky_top": Color("#07111d"), "sky_horizon": Color("#142534"),
				"ambient_color": Color("#526795"), "ambient_energy": 1.15,
				"fog_color": Color("#1a3045"), "fog_density": 0.002,
				"vol_density": 0.009, "vol_albedo": Color("#a3c8ee"),
				"lamps": 1.0, "glow": 0.76, "saturation": 1.1, "night": 0.0,
			},
			"morning": {"sun_color": Color("#fbe4c4"), "sun_energy": 2.1},
			"day": {"sun_color": Color("#cdefff"), "sun_energy": 3.2},
			"dusk": {"sun_color": Color("#ffb381"), "sun_energy": 1.8},
			"night": {"sun_color": Color("#85b3ff"), "sun_energy": 1.1, "ambient_energy": 0.9},
		},
		"dungeon": {
			"*": {
				"sun_yaw": 180.0, "sun_pitch": -62.0,
				"ambient_color": Color("#3a4272"), "ambient_energy": 0.85,
				"sky_top": Color("#04050a"), "sky_horizon": Color("#080a12"),
				"fog_color": Color("#141a2a"), "fog_density": 0.003,
				"vol_density": 0.01, "vol_albedo": Color("#c8d4ff"),
				"lamps": 1.2, "night": 0.0, "saturation": 1.12, "glow": 0.9,
			},
			"morning": {"sun_color": Color("#ffd2a0"), "sun_energy": 3.0},
			"day": {"sun_color": Color("#fff6e8"), "sun_energy": 3.6},
			"dusk": {"sun_color": Color("#ff9a5a"), "sun_energy": 2.6},
			"night": {"sun_color": Color("#9ab8ff"), "sun_energy": 1.4},
		},
		# 星環楔石主殿：雲海之上的古石聖殿，強化高空清冽天光、深暮靛藍與中央楔火盆／四座拱心石碑的色溫張力（嚴守 S5 vol_density <= 0.02）。
		"astral_nexus": {
			"*": {"saturation": 1.12, "contrast": 1.1},
			"morning": {"ambient_color": Color("#96acd6"), "fog_color": Color("#ead6d8"), "vol_density": 0.014, "sun_color": Color("#ffd09c"), "sun_energy": 2.15, "lamps": 0.85, "glow": 0.86},
			"day": {"ambient_color": Color("#adc6ec"), "ambient_energy": 0.82, "fog_color": Color("#dce8f6"), "fog_density": 0.0028, "vol_density": 0.007, "sun_energy": 2.35, "glow": 0.78},
			"dusk": {"ambient_color": Color("#7680c8"), "sky_top": Color("#2f3d80"), "sky_horizon": Color("#f29d6c"), "vol_density": 0.013, "lamps": 1.55, "glow": 0.9},
			"night": {"ambient_color": Color("#2c3f78"), "ambient_energy": 0.92, "sun_color": Color("#98baff"), "sun_energy": 0.72, "vol_density": 0.015, "lamps": 1.9, "glow": 0.9},
		},
		# 稜光晶窟：紫藍洞光，營火與火盆點出路線。
		"prism_vault": {
			"*": {
				"sun_yaw": 176.0, "sun_pitch": -70.0,
				"sky_top": Color("#070818"), "sky_horizon": Color("#141838"),
				"ambient_color": Color("#6a74b8"), "ambient_energy": 1.5,
				"fog_color": Color("#1e2048"), "fog_density": 0.004,
				"vol_density": 0.01, "vol_albedo": Color("#b8b0ff"),
				"lamps": 1.25, "night": 0.0, "glow": 0.86, "saturation": 1.12,
			},
			"morning": {"sun_color": Color("#c4d8ff"), "sun_energy": 2.2},
			"day": {"sun_color": Color("#d8e4ff"), "sun_energy": 3.0},
			"dusk": {"sun_color": Color("#e0a0c8"), "sun_energy": 2.0},
			"night": {"sun_color": Color("#8a90ff"), "sun_energy": 1.3},
		},
		# 鳴雷高地：延續風峽秋金，雲層壓低。
		"storm_terrace": {
			"*": {"saturation": 1.08, "contrast": 1.08},
			"day": {"ambient_color": Color("#a8b0d8"), "sun_color": Color("#ffe6b0")},
			"dusk": {"sky_horizon": Color("#e8a060"), "fog_color": Color("#a08098")},
			"night": {"ambient_color": Color("#2e3a70")},
		},
		# 霜鐘斷崖棧道：承接風峽秋金與雪原鋼藍高空冷光，突顯古鐘樓營火與冰面反光。
		"frost_belfry": {
			"*": {"saturation": 1.08, "contrast": 1.1},
			"morning": {"ambient_color": Color("#a4b6dc"), "fog_color": Color("#efd8ce"), "vol_density": 0.013, "sun_energy": 1.95, "lamps": 0.75},
			"day": {"ambient_color": Color("#b6ccf0"), "ambient_energy": 0.8, "fog_color": Color("#dfe9f6"), "fog_density": 0.0038, "vol_density": 0.007, "sun_energy": 2.0},
			"dusk": {"ambient_color": Color("#8288cc"), "fog_color": Color("#be90a6"), "vol_density": 0.012, "sun_energy": 1.65, "lamps": 1.5, "glow": 0.88},
			"night": {"ambient_color": Color("#32467c"), "ambient_energy": 0.94, "sun_energy": 0.72, "vol_density": 0.014, "lamps": 1.88, "glow": 0.88},
		},
		# 沉水古墓水脈：西承垂燈根窟青藍天井水光，東接地下城暖橘火把與幽紫石棺暗影。
		"sunken_crypt": {
			"*": {
				"sun_yaw": 176.0, "sun_pitch": -66.0,
				"sky_top": Color("#060a1c"), "sky_horizon": Color("#0d1d30"),
				"ambient_color": Color("#566aa0"), "ambient_energy": 1.28,
				"fog_color": Color("#153146"), "fog_density": 0.0042,
				"vol_density": 0.01, "vol_albedo": Color("#9ad4e6"),
				"lamps": 1.16, "night": 0.35, "saturation": 1.12, "glow": 0.86,
			},
			"morning": {"sun_color": Color("#b4eadc"), "sun_energy": 2.35},
			"day": {"sun_color": Color("#9ce2ff"), "sun_energy": 3.35},
			"dusk": {"sun_color": Color("#f09c84"), "sun_energy": 2.35},
			"night": {"sun_color": Color("#8da4fa"), "sun_energy": 1.45, "ambient_energy": 0.98},
		},
		# 黑曜灰燼熔爐：東端天光井灑落冷銀藍光束，對比中段熔鐵橘紅上打光與白灰玄武岩地面。
		"ash_foundry": {
			"*": {
				"sun_yaw": 168.0, "sun_pitch": -62.0,
				"ambient_color": Color("#5462a6"), "ambient_energy": 1.28,
				"sky_top": Color("#060812"), "sky_horizon": Color("#0e1326"),
				"fog_color": Color("#1a1c30"), "fog_density": 0.0024,
				"vol_density": 0.008, "vol_albedo": Color("#d2dcff"),
				"lamps": 1.35, "night": 0.0, "saturation": 1.14, "contrast": 1.1, "glow": 0.92,
			},
			"morning": {"sun_color": Color("#d4e2ff"), "sun_energy": 2.45},
			"day": {"sun_color": Color("#e8f0ff"), "sun_energy": 2.95},
			"dusk": {"sun_color": Color("#bccaf8"), "sun_energy": 2.2},
			"night": {"sun_color": Color("#96b4f8"), "sun_energy": 1.75},
		},
	},
	# 季節光影覆寫（村莊與河岸環線共用，夏季維持基準值）。
	"season_overrides": {
		"spring": {
			"morning": {"sun_color": Color("#ffd6b6"), "fog_color": Color("#f5d9cc"), "sky_horizon": Color("#f8d6cc"), "saturation": 1.16},
			"day": {"sun_color": Color("#fff7ea"), "sky_top": Color("#5aa0e4"), "sky_horizon": Color("#dceefb"), "ambient_color": Color("#b2cce8"), "saturation": 1.2},
			"dusk": {"sun_color": Color("#ffb68c"), "fog_color": Color("#bfa4be")},
		},
		"autumn": {
			"morning": {"sun_color": Color("#ffbe78"), "fog_color": Color("#efd0a4"), "vol_density": 0.016, "saturation": 1.16},
			"day": {"sun_pitch": -40.0, "sun_color": Color("#ffe4be"), "sun_energy": 2.35, "ambient_color": Color("#9eb2d8"), "sky_top": Color("#467ec4"), "sky_horizon": Color("#e4d8c4"), "fog_color": Color("#e4d6c0"), "saturation": 1.22, "contrast": 1.14},
			"dusk": {"sun_color": Color("#ff9854"), "sun_energy": 2.05, "sky_horizon": Color("#f49a60"), "fog_color": Color("#b88e8c"), "saturation": 1.18},
			"night": {"ambient_color": Color("#28345e"), "fog_color": Color("#1b223e")},
		},
		"winter": {
			"*": {"saturation": 1.04},
			"morning": {"ambient_color": Color("#a8b8dc"), "fog_color": Color("#efdce0"), "vol_density": 0.012, "sun_energy": 1.95},
			"day": {"sun_pitch": -38.0, "sun_color": Color("#f4f7ff"), "sun_energy": 1.95, "ambient_color": Color("#bcd0f0"), "ambient_energy": 0.82, "sky_top": Color("#5a8cc4"), "sky_horizon": Color("#dce8f6"), "fog_color": Color("#e2ecf8"), "fog_density": 0.0035, "vol_density": 0.007},
			"dusk": {"ambient_color": Color("#888fd0"), "sun_energy": 1.65, "win0": 2.6, "win1": 1.8, "lamps": 1.45},
			"night": {"ambient_color": Color("#34487e"), "ambient_energy": 0.92, "sun_energy": 0.65, "win0": 2.9, "win1": 2.4, "lamps": 1.95},
		},
	},
	# 天氣光影覆寫（僅套於室外場景；暖燈開啟時維持 vol_density <= 0.02 避免過曝）。
	"weather_overrides": {
		"rain": {
			"*": {"rain_wetness": 1.0, "rain_intensity": 1.0},
			"morning": {
				"sun_color": Color("#c0d2ea"), "sun_energy": 0.78,
				"ambient_color": Color("#768eb8"), "ambient_energy": 0.68,
				"sky_top": Color("#465a7a"), "sky_horizon": Color("#8ea2bc"),
				"fog_color": Color("#8296b0"), "fog_density": 0.0055, "vol_density": 0.015, "vol_albedo": Color("#b8cae2"),
				"win0": 1.9, "win1": 1.0, "lamps": 0.85, "glow": 0.85, "saturation": 1.04, "contrast": 1.08,
			},
			"day": {
				"sun_color": Color("#d2e0f2"), "sun_energy": 0.88,
				"ambient_color": Color("#7a94be"), "ambient_energy": 0.78,
				"sky_top": Color("#4a6486"), "sky_horizon": Color("#9ab0c8"),
				"fog_color": Color("#92a8be"), "fog_density": 0.0045, "vol_density": 0.014, "vol_albedo": Color("#c2d4e8"),
				"win0": 1.7, "win1": 0.8, "lamps": 0.75, "glow": 0.8, "saturation": 1.06, "contrast": 1.1,
			},
			"dusk": {
				"sun_color": Color("#e4a688"), "sun_energy": 0.65,
				"ambient_color": Color("#5a6ca6"), "ambient_energy": 0.74,
				"sky_top": Color("#263464"), "sky_horizon": Color("#7c7498"),
				"fog_color": Color("#6a7294"), "fog_density": 0.0055, "vol_density": 0.014, "vol_albedo": Color("#c2cae4"),
				"win0": 2.6, "win1": 1.9, "win2": 0.25, "lamps": 1.5, "glow": 0.9, "saturation": 1.08, "contrast": 1.1,
			},
			"night": {
				"sun_color": Color("#7ca4f4"), "sun_energy": 0.3,
				"ambient_color": Color("#1e2e58"), "ambient_energy": 0.72,
				"sky_top": Color("#070d1e"), "sky_horizon": Color("#152240"),
				"fog_color": Color("#15203a"), "fog_density": 0.005, "vol_density": 0.016, "vol_albedo": Color("#9ab4ee"),
				"win0": 2.9, "win1": 2.4, "win2": 0.45, "lamps": 2.0, "glow": 0.92, "saturation": 1.08, "contrast": 1.08,
			},
		},
	},
}

@export var transition_time := 2.5

var current := "day"
var weather := "clear"
## 環境音與天空共用插值進度，current 則在正式時段分界才變更。
var cycle_active := false
var cycle_from := "day"
var cycle_to := "day"
var cycle_weight := 0.0
var _cycle_lamps := 0.0
var _cycle_hour := -1.0
var _weather_delta := 0.0
var _cloud_cover := 0.0
var _precipitation := 0.0
var _wet_ground := 0.0
var rain_wetness := 0.0
var rain_intensity := 0.0
## 降雪強度 0–1。下雪時 rain_wetness 與 rain_intensity 都是 0：沒有雨絲、水窪和漣漪。
var snow_intensity := 0.0
var _cold := false
var _scene_id := "village"
var _season := "summer"
var _outdoor := true
var sun: DirectionalLight3D
var reflection_sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial

## 目前場景實際使用的數值 = 四時段基底 + PRESETS.scene_overrides。
var _clear_presets: Dictionary = _base_presets()
var _rain_presets: Dictionary = resolve("village", "summer", "rain")
var _rain_light: Dictionary = {}
var _from: Dictionary = {}
var _to: Dictionary = {}
var _now: Dictionary = {}
var _t := 1.0
var _profile: GraphicsProfile


## 鄰區與本區共用時鐘、天空和光源，分開保存兩邊的原色，避免移動時反覆混入前一幀的結果。
class Neighbor:
	var palette: Mats.Palette
	var clear: Dictionary
	var rain: Dictionary
	var outdoor: bool
	var yaw_degrees: float
	var weight := 0.0
	var start: Dictionary
	var now: Dictionary = {}
	var mixed: Dictionary = {}


var _neighbor: Neighbor


func _ready() -> void:
	_profile = GraphicsProfile.current()
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = _profile.directional_shadow_mode
	sun.directional_shadow_max_distance = 90.0
	# 分級交界不做混合：混合區要取樣兩級陰影，量到約 1.5 ms；斜俯視的固定鏡頭下交界不明顯。
	sun.directional_shadow_blend_splits = false
	sun.light_angular_distance = 1.2
	sun.shadow_blur = 1.2
	sun.light_volumetric_fog_energy = 1.0 if _profile.volumetric_fog_enabled else 0.0
	sun.layers = MAIN_SUN_LAYER
	add_child(sun)
	# 反射探針一次畫六面。近景倒影用單張方向光陰影，遊戲鏡頭仍用四級陰影。
	reflection_sun = sun.duplicate() as DirectionalLight3D
	reflection_sun.layers = REFLECTION_SUN_LAYER
	reflection_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	reflection_sun.directional_shadow_max_distance = REFLECTION_CAPTURE_DISTANCE
	add_child(reflection_sun)

	env = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	if _profile.ssao_enabled:
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 2.4
		env.ssao_power = 1.6
	if _profile.ssil_enabled:
		env.ssil_enabled = true
		env.ssil_radius = 4.0
		env.ssil_intensity = 1.0
	if _profile.ssr_enabled:
		env.ssr_enabled = true
		env.ssr_max_steps = 96
		env.ssr_fade_in = 0.08
		env.ssr_fade_out = 1.6
		env.ssr_depth_tolerance = 0.25
	env.glow_enabled = true
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.3
	if _profile.volumetric_fog_enabled:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_anisotropy = 0.7
		env.volumetric_fog_length = 90.0
		env.volumetric_fog_ambient_inject = 0.4
		env.volumetric_fog_temporal_reprojection_enabled = true
	env.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	_now = PRESETS[current].duplicate()
	_apply(_now)


## 只複製四個時段，不把場景索引當成第五個時段。
static func _base_presets() -> Dictionary:
	var presets: Dictionary = {}
	for time_name in ORDER:
		presets[time_name] = PRESETS[time_name].duplicate(true)
	return presets


static func _apply_override_layer(presets: Dictionary, overrides: Dictionary, source_name: String) -> void:
	for time_name in ORDER:
		for scope in ["*", time_name]:
			var extra: Dictionary = overrides.get(scope, {})
			for key in extra:
				if presets[time_name].has(key):
					presets[time_name][key] = extra[key]
				else:
					push_error("%s 用了 PRESETS 沒有的欄位：%s" % [source_name, key])


## 某個場景四個時段實際生效的數值 = 基底 + scene_overrides + season_overrides + weather_overrides。
## 只接受四時段基底已有的欄位；風格測試也用這個函式檢查每個場景的數值範圍。
static func resolve(scene_id: String, season: String = "summer", weather_name: String = "clear", outdoor: bool = true) -> Dictionary:
	var presets := _base_presets()
	# 店屋共用旅店的遮光、窗格日照和夜色，再依各室的材質調整。
	if scene_id in SceneDef.SHOPS and scene_id != "tavern":
		_apply_override_layer(presets, PRESETS.scene_overrides.tavern, "scene_overrides")
	_apply_override_layer(presets, PRESETS["scene_overrides"].get(scene_id, {}), "scene_overrides")
	if outdoor and season != "summer":
		_apply_override_layer(presets, PRESETS["season_overrides"].get(season, {}), "season_overrides")
	if outdoor and weather_name != "clear":
		_apply_override_layer(presets, PRESETS["weather_overrides"].get(weather_name, {}), "weather_overrides")
	return presets


## 換場景或換季節時依 id 與季節查同一份 PRESETS。
func apply_scene(def: SceneDef) -> void:
	_neighbor = null
	_scene_id = def.id
	_season = def.season if def.supports_seasons else "summer"
	_outdoor = def.outer_ground
	_cold = _season == "winter" or bool(def.ambient.get("snow", false))
	_clear_presets = resolve(_scene_id, _season, "clear", _outdoor)
	_rain_presets = resolve(_scene_id, _season, "rain", _outdoor)
	if cycle_active:
		_draw_cycle(_cycle_hour)
		_refresh_water_reflections()
	else:
		set_time(current, true)


func set_neighbor(def: SceneDef, palette: Mats.Palette, yaw: float) -> void:
	var next := Neighbor.new()
	next.palette = palette
	next.outdoor = def.outer_ground
	var season := def.season if def.supports_seasons else "summer"
	next.clear = resolve(def.id, season, "clear", next.outdoor)
	next.rain = resolve(def.id, season, "rain", next.outdoor)
	# 兩邊的太陽先在各自座標中取短弧，再疊加地圖旋轉。折返時固定正反向，
	# 讓相同的半圈旋轉以 +π 或 -π 表示時，仍得到同一側的夕陽。
	if is_equal_approx(absf(yaw), PI):
		yaw = PI if _scene_id < def.id else -PI
	next.yaw_degrees = rad_to_deg(yaw)
	_neighbor = next
	if cycle_active:
		_cycle_light(next.now, next.clear, next.rain, next.outdoor)
	else:
		next.start = _from
		_neighbor_time(smoothstep(0.0, 1.0, _t))
	_apply_light()


func blend_neighbor(distance: float) -> void:
	if not _neighbor:
		return
	# 整段長 22m，兩邊各走半條曲線，過分界時色調和變化速度都相同。
	var weight := smoothstep(-NEIGHBOR_RANGE, NEIGHBOR_RANGE, -maxf(distance, 0.0))
	if is_equal_approx(_neighbor.weight, weight):
		return
	_neighbor.weight = weight
	_apply_light()


func clear_neighbor() -> void:
	if _neighbor:
		_neighbor = null
		_apply_light()


static func period_at(hour: float) -> String:
	if hour < 5.0 or hour >= 22.0:
		return "night"
	if hour < 9.0:
		return "morning"
	return "day" if hour < 19.0 else "dusk"


## 由遊戲時鐘驅動，讀檔可直接定位。換區不重播雨前收暗及地面乾燥的過渡。
func sync_cycle(hour: float, weather_name: String, strength: float, instant: bool = false, delta: float = -1.0) -> void:
	if weather_name not in WEATHERS:
		return
	hour = fposmod(hour, 24.0)
	var period := period_at(hour)
	var period_changed := period != current
	var sky_changed := weather_name != weather
	# 每遊戲日 48 分鐘，平時約每 0.24 秒更新一次。降水變化快，單獨提高更新頻率。
	var redraw := instant or not cycle_active or period_changed or sky_changed or absf(hour - _cycle_hour) >= 0.002
	var target := clampf(strength, 0.0, 1.0) if weather_name == "rain" else 0.0
	if instant:
		_cloud_cover = target
		_precipitation = target
		_wet_ground = target
		_weather_delta = 0.0
	elif _cloud_cover != target or _precipitation != target or _wet_ground != target:
		_weather_delta += delta if delta >= 0.0 else get_process_delta_time()
		if _weather_delta >= 1.0 / 15.0:
			_advance_weather(target, _weather_delta)
			_weather_delta = 0.0
			redraw = true
	if not redraw:
		return
	cycle_active = true
	_t = 1.0
	current = period
	weather = weather_name
	_draw_cycle(hour)
	if period_changed:
		changed.emit(current)
	if sky_changed:
		weather_changed.emit(weather)


func _advance_weather(target: float, delta: float) -> void:
	var timing: Dictionary = PRESETS["cycle"]
	# 先讓雲影遮住日光，雨滴出現後才累積地面水分。雨歇後濕地仍能短暫映出燈光。
	var delay := 0.0
	if _precipitation == 0.0:
		delay = maxf(target * timing.rain_after_cover - _cloud_cover, 0.0) * timing.cloud_seconds
	_cloud_cover = move_toward(_cloud_cover, target, delta / timing.cloud_seconds)
	var falling := maxf(delta - delay, 0.0)
	_precipitation = move_toward(_precipitation, target, falling / timing.rain_seconds)
	var duration: float = timing.wet_seconds if _precipitation > _wet_ground else timing.dry_seconds
	_wet_ground = move_toward(_wet_ground, _precipitation, falling / duration)


func _draw_cycle(hour: float) -> void:
	_cycle_hour = hour
	var timing: Dictionary = PRESETS["cycle"]
	var hours: Array = timing.hours
	var index := clampi(hours.bsearch(hour) - 1, 0, hours.size() - 2)
	cycle_from = timing.periods[index]
	cycle_to = timing.periods[index + 1]
	cycle_weight = smoothstep(hours[index], hours[index + 1], hour)
	_cycle_lamps = cycle_weight
	if cycle_from == "day":
		_cycle_lamps = smoothstep(timing.lights_on, hours[index + 1], hour)
	elif cycle_from == "night":
		_cycle_lamps = smoothstep(hours[index], timing.lights_off, hour)
	_cycle_light(_now, _clear_presets, _rain_presets, _outdoor)
	if _neighbor:
		_cycle_light(_neighbor.now, _neighbor.clear, _neighbor.rain, _neighbor.outdoor)
	_now.rain_intensity = _precipitation if _outdoor else 0.0
	_now.rain_wetness = _wet_ground if _outdoor else 0.0
	_apply(_now)


func _cycle_light(result: Dictionary, clear: Dictionary, rain: Dictionary, outdoor: bool) -> void:
	_blend(result, clear[cycle_from], clear[cycle_to], cycle_weight, _cycle_lamps)
	if outdoor and _cloud_cover > 0.0:
		_blend(_rain_light, rain[cycle_from], rain[cycle_to], cycle_weight, _cycle_lamps)
		_blend(result, result, _rain_light, _cloud_cover, _cloud_cover)


## 目前的壞天氣是不是雪：露天、天冷，而且天氣是「雨」。陰天的光影照用雨天那一套。
func is_snowing() -> bool:
	return weather == "rain" and _cold and _outdoor


func weather_label() -> String:
	return SNOW_LABEL if is_snowing() else WEATHER_LABELS[weather]


func set_weather(weather_name: String, instant: bool = false) -> void:
	if not WEATHERS.has(weather_name):
		return
	weather = weather_name
	set_time(current, instant)
	weather_changed.emit(weather)


func toggle_weather(instant: bool = false) -> void:
	set_weather("rain" if weather == "clear" else "clear", instant)


func _exit_tree() -> void:
	rain_wetness = 0.0
	rain_intensity = 0.0
	snow_intensity = 0.0
	RenderingServer.global_shader_parameter_set("rain_wetness", 0.0)
	RenderingServer.global_shader_parameter_set("rain_intensity", 0.0)


func set_time(time_name: String, instant: bool = false) -> void:
	if not ORDER.has(time_name):
		return
	cycle_active = false
	current = time_name
	_from = _now.duplicate()
	_to = _rain_presets[time_name] if weather == "rain" else _clear_presets[time_name]
	_t = 1.0 if instant else 0.0
	if _neighbor:
		_neighbor.start = _neighbor.now.duplicate()
		_neighbor_time(_t)
	if instant:
		_now = _to.duplicate()
		_apply(_now)
		_refresh_water_reflections()
	changed.emit(time_name)


func next_time() -> void:
	set_time(ORDER[(ORDER.find(current) + 1) % ORDER.size()])


func _process(delta: float) -> void:
	if _t >= 1.0:
		return
	_t = minf(_t + delta / transition_time, 1.0)
	var k := _t * _t * (3.0 - 2.0 * _t)
	_blend(_now, _from, _to, k, k)
	if _neighbor:
		_neighbor_time(k)
	_apply(_now)
	if _t >= 1.0:
		_refresh_water_reflections()


func _neighbor_time(k: float) -> void:
	var target: Dictionary = _neighbor.rain[current] if weather == "rain" else _neighbor.clear[current]
	if k >= 1.0:
		_neighbor.now = target.duplicate()
	else:
		_blend(_neighbor.now, _neighbor.start, target, k, k)


static func _blend(result: Dictionary, start: Dictionary, finish: Dictionary, weight: float, lamps: float) -> void:
	for key: String in finish:
		var a: Variant = start[key]
		var b: Variant = finish[key]
		if a is Color:
			result[key] = (a as Color).lerp(b, weight)
		elif key == "sun_yaw":
			result[key] = rad_to_deg(lerp_angle(deg_to_rad(a), deg_to_rad(b), weight))
		else:
			result[key] = lerpf(a, b, lamps if key in ["lamps", "win0", "win1", "win2", "night"] else weight)


func _refresh_water_reflections() -> void:
	if is_inside_tree():
		get_tree().call_group("water_reflections", "refresh", _now)


func _apply_light() -> void:
	var p := _now
	if _neighbor and _neighbor.weight > 0.0:
		p = _neighbor.mixed
		_blend(p, _now, _neighbor.now, _neighbor.weight, _neighbor.weight)
		p.sun_yaw += _neighbor.yaw_degrees * _neighbor.weight
	sun.rotation_degrees = Vector3(p["sun_pitch"], p["sun_yaw"], 0.0)
	sun.light_color = p["sun_color"]
	sun.light_energy = p["sun_energy"]
	reflection_sun.rotation = sun.rotation
	reflection_sun.light_color = sun.light_color
	reflection_sun.light_energy = sun.light_energy
	env.ambient_light_color = p["ambient_color"]
	env.ambient_light_energy = p["ambient_energy"]
	sky_mat.sky_top_color = p["sky_top"]
	sky_mat.sky_horizon_color = p["sky_horizon"]
	sky_mat.ground_horizon_color = p["sky_horizon"]
	sky_mat.ground_bottom_color = (p["sky_top"] as Color).darkened(0.3)
	env.fog_light_color = p["fog_color"]
	env.fog_density = p["fog_density"]
	if _profile == null or _profile.volumetric_fog_enabled:
		env.volumetric_fog_density = p["vol_density"]
		env.volumetric_fog_albedo = p["vol_albedo"]
	env.tonemap_exposure = p["exposure"]
	env.glow_intensity = p["glow"]
	env.adjustment_saturation = p["saturation"]
	env.adjustment_contrast = p["contrast"]

	# 森林晴晨的濃霧會和雨天或鄰區亮燈重疊，合成後再套一次 S5 上限。
	var lamps := float(p.lamps)
	if cycle_active or (_neighbor and _neighbor.weight > 0.0):
		var fade: Vector2 = PRESETS.cycle.lamp_fog_fade
		lamps *= 1.0 - smoothstep(fade.x, fade.y, p.vol_density)
	_apply_palette(Mats.active, p, lamps)
	if _neighbor:
		_apply_palette(_neighbor.palette, p, lamps)
	if is_inside_tree():
		for light: Light3D in get_tree().get_nodes_in_group("warm_lights"):
			light.light_energy = float(light.get_meta("base_energy")) * lamps
			# 能量為零的燈仍可能提交陰影；只在完全熄滅時隱藏，過場亮起即恢復。
			light.visible = light.light_energy > 0.0


static func _apply_palette(palette: Mats.Palette, p: Dictionary, lamps: float) -> void:
	var wins := [p["win0"], p["win1"], p["win2"]]
	for i in palette.windows.size():
		palette.windows[i].emission_energy_multiplier = wins[i]
	for m in palette.lamps:
		m.emission_energy_multiplier = lamps * 5.0


func _apply(p: Dictionary) -> void:
	_apply_light()
	rain_wetness = float(p["rain_wetness"]) if _outdoor else 0.0
	rain_intensity = float(p["rain_intensity"]) if _outdoor else 0.0
	# 天冷時同一份天氣強度改用來下雪；雨的兩個數值歸零，地面不積水、不起漣漪。
	snow_intensity = 0.0
	if _cold and _outdoor:
		snow_intensity = rain_intensity
		rain_wetness = 0.0
		rain_intensity = 0.0
	RenderingServer.global_shader_parameter_set("rain_wetness", rain_wetness)
	RenderingServer.global_shader_parameter_set("rain_intensity", rain_intensity)
	var snowing := snow_intensity > 0.15
	var raining := rain_intensity > 0.15
	if is_inside_tree():
		_set_particles("night_only", p["night"] > 0.3 and not raining)
		_set_particles("rain_only", raining, rain_intensity if cycle_active else 1.0)
		_set_particles("snow_only", snowing, snow_intensity if cycle_active else 1.0)
		var dry := not (raining or snowing)
		for n in get_tree().get_nodes_in_group("dry_only"):
			if n is GPUParticles3D:
				if n.emitting != dry:
					n.emitting = dry
			elif n is Node3D:
				(n as Node3D).visible = dry


## 調整發射比例即可改變雨雪密度，不重建粒子池。
func _set_particles(group: StringName, active: bool, ratio := 1.0) -> void:
	for effect: GPUParticles3D in get_tree().get_nodes_in_group(group):
		if not is_equal_approx(effect.amount_ratio, ratio):
			effect.amount_ratio = ratio
		if effect.emitting != active:
			effect.emitting = active
