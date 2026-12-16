extends SceneDef
## 村莊、河岸環線和森林共用季節。地形、橋面、樹位與碰撞沿用各區原本的配置。

const AUTUMN_TINTS := [Color("#ffdad0"), Color("#ffe8c0"), Color("#fff0b0"), Color("#f0c098")]
const BLOSSOM_TINTS := [Color("#ffffff"), Color("#ffeef4"), Color("#ffdce8")]
var summer_greenery := Color("#e6f0c0")


func _init() -> void:
	supports_seasons = true


func apply_season(season_name: String) -> void:
	super.apply_season(season_name)
	# Scenes.make 每次切季都從場景的夏季設定建立新實例。各區依各自的面積維持種植密度。
	var path_texture: String = ground["path"]
	var path_roughness: float = ground.get("path_roughness", 0.78)
	var grass_scale := grass_count / 68000.0
	var flower_scale := flower_count / 11000.0
	match season:
		"spring":
			ground = {
				"base": "grass_ground_spring", "base_tint": Color("#e4f5c8"),
				"dirt": "dirt", "dirt_tint": Color("#f4e8d8"),
				"path": path_texture, "path_tint": Color("#f6f2eb"),
				"side": "stone_wall", "side_tint": Color("#aca89a"),
			}
			grass_atlas = "grass_tuft"
			grass_count = roundi(72000 * grass_scale)
			grass_tints = [Color("#8ed870"), Color("#caf29a"), Color("#f0f2a8")]
			flower_atlas = "flowers_spring"
			flower_count = roundi(17500 * flower_scale)
			backdrop = {
				"kind": "terraces", "cliff_tint": Color("#aca89a"),
				"top": "grass_ground_spring", "tree_tint_a": Color("#b2da96"),
				"tree_tint_b": Color("#80b27c"), "snow": false,
			}
			ambient = {
				"dust": true, "fireflies": true, "clouds": true, "birds": 6, "snow": false,
				"petals": true,
				"leaf_ramp": [Color("#ffd4e4"), Color("#fff0f6"), Color("#f29cb8")],
				"leaf_amount": 20,
			}
		"autumn":
			ground = {
				"base": "grass_ground_autumn", "base_tint": Color("#f4e6c6"),
				"dirt": "dirt", "dirt_tint": Color("#d8b694"),
				"path": path_texture, "path_tint": Color("#eae0cc"),
				"side": "stone_wall", "side_tint": Color("#9c8f7e"),
			}
			grass_atlas = "grass_tuft_autumn"
			grass_count = roundi(56000 * grass_scale)
			grass_tints = [Color("#f0d8a0"), Color("#e8be76"), Color("#d69254")]
			flower_atlas = "flowers_autumn"
			flower_count = roundi(3800 * flower_scale)
			backdrop = {
				"kind": "terraces", "cliff_tint": Color("#a09280"),
				"top": "grass_ground_autumn", "tree_tint_a": Color("#b4a460"),
				"tree_tint_b": Color("#807c4a"), "snow": false,
			}
			ambient = {
				"dust": true, "fireflies": false, "clouds": true, "birds": 5, "snow": false,
				"leaf_ramp": [Color("#d9442a"), Color("#f0882e"), Color("#f6c648")],
				"leaf_amount": 22,
			}
		"winter":
			ground = {
				"base": "snow", "base_tint": Color.WHITE,
				"dirt": "snow", "dirt_tint": Color("#c4d2e8"),
				"path": path_texture, "path_tint": Color("#cad5e8"),
				"side": "stone_wall", "side_tint": Color("#8e9ab4"),
				"base_roughness": 0.8,
			}
			grass_atlas = "grass_tuft_frost"
			grass_count = roundi(16000 * grass_scale)
			grass_tints = [Color("#f2efe6"), Color("#ffffff"), Color("#f6eed8")]
			flower_count = 0
			var snowy_houses: Array = []
			for h: Dictionary in houses:
				var copy := h.duplicate()
				copy["roof_tint"] = ROOF_SNOW
				copy["snow"] = true
				snowy_houses.append(copy)
			houses = snowy_houses
			backdrop = {
				"kind": "terraces", "cliff_tint": Color("#aeb8cc"),
				"top": "snow", "tree_tint_a": Color("#8fb09a"),
				"tree_tint_b": Color("#6a8f86"), "snow": true,
			}
			ambient = {"dust": false, "fireflies": false, "clouds": true, "birds": 3, "snow": true}
	ground["path_roughness"] = path_roughness


func populate(_world: GameWorld) -> void:
	match season:
		"spring":
			TownPieces.set_greenery("leaves", Color("#d2f0a4"))
		"autumn":
			TownPieces.set_greenery("leaves_autumn", Color("#ffe0b8"))
		"winter":
			TownPieces.set_greenery("leaves_winter", Color("#d0e0ec"), true)
		_:
			TownPieces.set_greenery("leaves", summer_greenery)


## 固定樹種和樹幹尺寸，只改樹冠圖集、風動落葉和積雪。
func season_tree(w: GameWorld, p: Vector2, size: float, summer_tint: Color, blossom := true, variant := -1) -> void:
	var i := variant if variant >= 0 else hash(p)
	match season:
		"spring":
			if blossom:
				w.tree(p, size, BLOSSOM_TINTS[i % BLOSSOM_TINTS.size()], 0.0, "leaves_blossom")
			else:
				w.tree(p, size, Color("#dcf4a8").lerp(Color.WHITE, 0.35))
		"autumn":
			w.tree(p, size, AUTUMN_TINTS[i % AUTUMN_TINTS.size()], 0.0, "leaves_autumn")
		"winter":
			w.tree(p, size, Color("#dce8f2"), 0.0, "leaves_winter", true)
		_:
			w.tree(p, size, summer_tint)


func butterfly_home(w: GameWorld, p: Vector2, height: float) -> void:
	if season == "winter" or (season == "autumn" and w.butterfly_homes.size() >= 2):
		return
	w.butterfly_homes.append(w.v3(p, height))
