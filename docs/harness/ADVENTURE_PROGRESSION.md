# 冒險場景風格、生成 Prompt 與漸層串聯 harness

修改或新增野外冒險／地牢場景、調整過圖路線，或用 AI 產生新場景概念圖前，先讀這份與 [BLUEPRINT.md](../BLUEPRINT.md)（第 2、8 節硬規則優先：方塊與三角柱 A3、32 px／公尺 A1、貼圖不畫光影 A4、光影數值只放 `TimeOfDay.PRESETS` A7）。

---

## 1. 五大視覺美學支柱（只取場景風格與光影，不照抄既有作品構圖）

本作所有場景與概念圖生成 Prompt 統一融合以下五種視覺表達：

1. **《歧路旅人 II》的立體微縮盒庭（Living Diorama & Tilt-Shift）**
   - 固定 `33°` 斜俯角、`25°` 窄長焦視角壓縮空間，以前後兩段強散景（Bokeh）把焦點鎖在中景可玩平面。
   - **三層縱深鐵則（S10）**：極前景必放焦外遮擋框景（垂落楓枝、覆雪松枝、斷裂石柱、礦坑木樑與垂鏈）；中景是引導動線的折線道路＋一眼認出的核心地標；遠景用高差台地、雪崖或窟壁封死地平線。
   - **極端暖冷色溫張力（A8）**：營火、路燈、火盆、油燈一律暖琥珀／金橘色；環境暗部、夜空、石窟頂部一律冷靛藍／石板紫。
2. **《The Last Night》的真 3D 方向色光與濕面長反射**
   - 在破石板路、火盆前、融雪池畔刻意配置低粗糙度水窪、淺水或薄冰，把暖色火光拉長成像素對齊的波紋倒影。
   - 低濃度體積霧（亮燈時嚴守 `vol_density ≤ 0.02`）搭配天窗／洞口斜射光束，讓 2 頭身像素角色走過明暗交界時呈現銳利的即時 3D 輪廓光（Rim Light）。
3. **《LONG GONE：遠逝》的荒廢時間感與環境敘事密度**
   - 拒絕空曠死板的大平地（S11）：每一區都用「時間留下的痕跡」填滿故事感——傾倒的方塊石柱、橫樑垂落的像素藤蔓苔蘚、半埋地面的碎石、探險者留下的補給木箱與帳篷、脫軌或載滿發光礦石的廢棄礦車。
4. **溫馨治癒微縮景觀的色彩層次與呼吸感**
   - 村莊與林地保留飽滿溫暖的季節色票（春櫻粉、夏翠綠、秋金橘、冬霜藍白），搭配隨風搖曳的花草樹冠、飄落葉片／雪粒、蝴蝶、飛鳥、炊煙與洞頂滴水（A10）。
5. **《Minecraft Dungeons II》×《楓之谷》的獨立盒庭與視覺漸層預告（Biome Graduation）**
   - 一般道路和跨區橋面延伸到地圖外緣，入口兩側用木拱、燈旗或山壁標示方向。中央不放橫木，鐵柵收在門楣下。角色朝外走過分界就自動換區，原地停留或從旁經過不觸發。魔法傳送門、黑曜符文門、職業據點、村井、石碑和機關仍按 `E` 或點互動鍵。
   - [SceneDef.exit_point()](../../src/world/scene_def.gd) 把分界設在 `play_half` 外緣往內 0.65 m，留出角色碰撞半徑和移動餘量。分界外保留防越界碰撞。三處北向岩壁門用 `walk_thresholds` 指定實際門檻，XZ 座標分別是雪原東岸石門 `(40.5, -6.3)`、寒崖前庭神殿門 `(33.5, -11.95)`、前庭紫晶裂隙 `(5.5, -11.95)`。
   - 步行路口沿用兩側的 `exit_point()` 與 `exit_normal()`。用同一個座標變換接上地面、橋面、鏡頭與腳步，保留橫向位置。跨線前先看到鄰區，過線後仍看得到來路。門柱和崖壁都要讓開行走與轉鏡的視線，不加遮幕。需操作的門才依 `entry_directions` 設置落點。
   - **交界材質預告**：在出口前 `8–14m` 提前滲入下一張地圖的地表材質、植被與色溫（如森林東口轉秋黃並見初雪堆、雪原東岸鑿出火把石門、地下城北門嵌上咬合銅齒輪），消除切圖割裂感。

---

## 2. 標準場景生成 Prompt 規範（Master Prompt System）

產生任何新場景概念圖時，**必須將「共用風格鎖定骨架（Master Style Anchor）」接在最前面**，再接各場景描述與負面提示詞。生成圖僅供構圖、色溫與漸層核對，進 Godot 時一律由 `SceneDef`＋`SetPieces` 以純方塊／三角柱組裝。

### 2.1 共用風格鎖定骨架（Master Style Anchor — 必貼最前面）

```text
Original HD-2D voxel-diorama fantasy action-RPG environment, viewed from an elevated three-quarter perspective camera (33 degrees downward pitch, rotated 22 degrees, narrow 25-degree telephoto lens compression), strong tilt-shift macro photography depth of field with heavily blurred extreme foreground framing elements (branches, broken pillars, timber beams, or hanging chains) and soft bokeh terraced background sealing the horizon.
Visual style synthesis:
1) Octopath Traveler II's multi-layered miniature diorama depth and dramatic warm-amber practical firelight against cool slate-indigo ambient shadows;
2) The Last Night's crisp real-time 3D directional lighting, edge rim highlights, atmospheric diagonal light shafts in controlled low-density mist, and elongated warm reflections across wet flagstones, puddles, and water ripples;
3) LONG GONE's rich post-ruin environmental storytelling density — mossy leaning square colonnades, hanging voxel vines, cracked flagstones, scattered wooden supply crates, fallen logs, and time-worn expedition remnants with zero empty flat ground;
4) Warm miniature landscape color harmony with living particle details (drifting leaves, square pixel snow, rising embers, glowing spores).
Strict geometry & texture rules: Everything is constructed exclusively from chunky cubic voxel blocks and angular triangular prisms with crisp 32-pixels-per-meter nearest-neighbor pixel-art textures and tactile pixel normal-map relief. Strictly NO smooth cylinders, NO spheres, NO round curved arches, NO painterly gradients. Chibi architectural scale (one storey 1.6m, doors 1.5m, arches ~3m). ACES filmic tone mapping, subtle HDR bloom. No UI, no HUD, no text, no characters, no watermarks.
```

### 2.2 分區場景 Prompt 模板

#### A. 霜林古道遺蹟（`frost_pass`：森林 → 雪原漸層）
```text
Scene: "Frostwood Ruin Pass" — an expansive wide mountain pass showing a three-stage left-to-right biome graduation from golden-green autumn forest on the left, across a sunken wet flagstone ruin plaza in the center, up to a snow-blanketed alpine gate on the right.
- Left zone (Forest entry): Golden-amber broadleaf trees, mossy fallen logs, wooden trail arch with a glowing warm-amber iron lantern.
- Center zone (Overgrown Sanctuary): Cracked sunken flagstones with rain puddles reflecting a warm explorer's campfire in long pixelated ripples; twin square stone pillars connected by vine-draped lintels, glowing cyan mushrooms in damp moss, stacked wooden crates, diagonal dusk sunbeam.
- Right zone (Alpine Snow exit): Decorative stepped snow-capped stone terraces flanking the ascending road as grass turns to frost tufts and layered blocky snowdrifts; snow-laden tiered conifers; monumental angular basalt mountain-pass archway flanked by twin roaring bronze braziers and drifting square snowflakes.
```

#### B. 寒崖地底前庭（`cavern_entry`：露天雪崖 → 地底石窟漸層）
```text
Scene: "Frostcliff Cavern Antechamber" — an expansive left-to-right transition from an outdoor moonlit snow gorge on the left into a sheltered subterranean stone temple gate on the right.
- Left zone (Outdoor Snow Gorge): Layered white voxel snowbanks, faceted turquoise-cyan ice spikes, stacked stone cairns, warm trail lantern, and square snowflakes falling strictly in the outdoor left sky under steel-blue moonlight.
- Center zone (Meltwater Threshold): Decorative stepped stone stairs descending beside a dark-teal sunken meltwater pool dotted with square floating ice floes; a glowing violet-magenta crystal fissure carved into the north rock cliff casting cool magical rim light.
- Right zone (Subterranean Temple Gate): Sheltered under a dark cavern overhang (no snow inside), dressed brick pilasters and stepped stone cornice framing an iron portcullis dungeon gate, flanked by crimson banners and roaring bronze braziers casting long warm orange reflections across wet flagstones, with rusted iron chains blurred in the upper-right foreground.
```

#### C. 深淵熔岩礦坑（`lava_mine`：古石地牢 → 火山深淵三色溫漸層）
```text
Scene: "Abyssal Lava Mine" — a grand subterranean cavern progressing left-to-right from cool slate-lit dungeon masonry across a deep magma gorge to an obsidian rune sanctum on the eastern cliff.
- Left zone (Dungeon Masonry Wing): Cool silver-blue skylight shaft illuminating cracked slate-grey flagstones, iron portcullis entrance framed by interlocking octagonal bronze voxel gears, mossy broken pillars, and wooden crates.
- Center zone (Volcanic Chasm Crossing): A 5.5-meter-deep jagged basalt gorge with staggered rock ledges and a bright molten orange-gold pixel lava river below; spanned by a wooden plank suspension bridge and a parallel minecart rail trestle bridge with timber supports, tipped ore carts, and warm honey-gold oil lanterns.
- Right zone (Obsidian Sanctum Ledge): Dark basalt terrace with iron minecart switchyard, glowing ember ore piles, and a monumental stepped obsidian gate inlaid with glowing crimson angular runes and rising square spark particles. Tri-tone lighting: cool slate-indigo upper cavern, honey-gold bridge lanterns, fiery orange-crimson chasm uplight.
```

#### D. 星環楔石主殿（`astral_nexus`：城鎮之外的超然遠征中樞）
```text
Scene: "Astral Archstone Nexus" — an ancient semi-ruined circular cliffside stone sanctuary suspended high above a misty sea of clouds. Left stepped stone causeway with warm bronze lanterns and a distant miniature blue-tiled clocktower spire and snowy mountain peak far below through clouds; center sunken flagstone astrolabe plaza with shallow reflective water channels surrounding a warm roaring amber Nexus hearth brazier; upper stepped semi-circular dais with four monumental angular voxel Archstone monoliths (emerald-cyan moss, frost-blue ice, mystic-violet root, ember-crimson obsidian); right massive stone wall housing a locked iron portcullis abyssal return elevator cage with taut vertical bronze chains.
```

#### E. 霜鐘斷崖棧道／沉水古墓水脈／黑曜灰燼熔爐（三大《黑魂 1／3》跨區閉環樞紐）
- `frost_belfry`（對照 [ref5_frostbell_bastion.jpg](../reference/adventure/ref5_frostbell_bastion.jpg)）：左崖俯瞰銅羽風峽旋轉藍帆風輪與直降絞盤吊籠 → 中段覆雪方塊石鐘樓、手輪鐵柵與營火融雪水窪 → 右側銅扣引水槽、跨谷雙橋與霜藍界碑。
- `sunken_crypt`（對照 [ref6_sunken_root_crypt.jpg](../reference/adventure/ref6_sunken_root_crypt.jpg)）：左承垂燈根窟巨根、六瓣暖金垂花燈與城鎮方形銅排水管＋水閘捷徑 → 中段天光斜射淺水石棺迴廊與幽紫界碑 → 右接地下城西翼磚石鐵柵門。
- `ash_foundry`（對照 [ref7_obsidian_ash_foundry.jpg](../reference/adventure/ref7_obsidian_ash_foundry.jpg)）：左承黑曜紅符文門與發光礦車軌 → 中段熔鐵雙渠、方格鐵格柵橋與懸吊熔鐵坩堝龍門架 → 右端銀藍天光井下的上古星環升降籠與緋紅界碑。

### 2.3 共用負面提示詞（Negative Prompt）

```text
photorealistic, smooth high-poly curves, cylinders, spheres, rounded arches, round barrels, soft painterly brushstrokes, blurry pixel textures, flat unlit shading, washed-out grey fog, empty barren floor, isometric grid lines, UI, HUD, text, letters, logos, characters, watermark
```

---

## 3. 漸層概念參考圖對照（`docs/reference/adventure/`）

| 檔案 | 對應場景 | 實作對齊重點 |
| --- | --- | --- |
| [ref1_frostwood_pass.jpg](../reference/adventure/ref1_frostwood_pass.jpg) | `frost_pass` | 前景焦外楓樹與斷柱框景、中央藤蔓石柱列＋營火水窪長反光、東側階梯式覆雪石台夾道升向雙火盆山隘門 |
| [ref2_frostcliff_cavern.jpg](../reference/adventure/ref2_frostcliff_cavern.jpg) | `cavern_entry` | 降雪嚴格限制在西側露天雪谷（洞內不飄雪）、中央融雪浮冰池與石階、北壁紫晶裂隙、東側神殿磚柱門面＋火盆濕地反光＋前景垂鏈 |
| [ref3_abyssal_lava_mine.jpg](../reference/adventure/ref3_abyssal_lava_mine.jpg) | `lava_mine` | 三色溫分明（西翼冷藍天光石板、中段木橋暖金油燈、谷底 `-5.5m` 亮橘金熔岩上打光）、東岸階梯黑曜紅符文大門＋前景木樑垂鏈框景 |
| [ref4_astral_nexus.jpg](../reference/adventure/ref4_astral_nexus.jpg) | `astral_nexus` | 西崖遠眺雲下青瓦鐘塔與雪峰、中央星盤水渠映楔火盆、北弧四座元素拱心石碑、東壁深淵回環升降鐵籠 |
| [ref5_frostbell_bastion.jpg](../reference/adventure/ref5_frostbell_bastion.jpg) | `frost_belfry` | 西崖藍帆風輪與直降風峽吊籠、中央覆雪方塊古鐘樓與營火水窪、東岸銅扣引水槽與霜藍界碑 |
| [ref6_sunken_root_crypt.jpg](../reference/adventure/ref6_sunken_root_crypt.jpg) | `sunken_crypt` | 西翼六瓣垂花巨根與方形銅排水管＋水閘古梯、中央沉水石棺橋廊與幽紫界碑、東翼地下城磚石鐵柵門 |
| [ref7_obsidian_ash_foundry.jpg](../reference/adventure/ref7_obsidian_ash_foundry.jpg) | `ash_foundry` | 西翼黑曜紅符文門與礦車軌、中央熔鐵渠鐵格柵橋與懸吊坩堝、東端銀藍天光井星環升降籠與緋紅界碑 |

---

## 4. 全線七張場景擴大後規模與串聯表

為確保探索縱深與戰鬥走位空間充裕，全線 7 張場景均已擴大（面積約為原版 `1.7×–2.6×`），並同步擴展 `GroundBuilder` 遮罩解析度／背景台地、`FoliageField` 植被分塊與 `AmbientLife` 粒子範圍：

| 順序 | 場景 ID | 名稱 | 擴大後 `play_half`（可走尺寸） | `world_size` | 雙向出口 |
| --- | --- | --- | --- | --- | --- |
| 1 | `village` | 村莊 | `(38, 28)` → **`76m × 56m`** | `120.0` | 西口 `to_altar`（`waygate` 往 `forest`） |
| 2 | `forest` | 森林河谷 | `(44, 25)` → **`88m × 50m`** | `128.0` | 祭壇 `to_village` ↔ 東北古道口 `go_frost_pass` |
| 3 | `frost_pass` | 霜林古道遺蹟 | `(46, 24)` → **`92m × 48m`** | `136.0` | 西口木拱門 `go_forest` ↔ 東口覆雪山隘門 `go_snow` |
| 4 | `snow` | 雪原吊橋 | `(45, 25)` → **`90m × 50m`** | `136.0` | 西口山隘石門 `go_frost_pass` ↔ 東岸崖壁石門 `go_cavern_entry` |
| 5 | `cavern_entry` | 寒崖地底前庭 | `(44, 22)` → **`88m × 44m`** | `132.0` | 西口雪谷道 `go_snow` ↔ 東側神殿鐵柵門 `go_dungeon` |
| 6 | `dungeon` | 地下城大廳 | `(31, 18)` → **`62m × 36m`** | `96.0` | 南口斷柱門廊 `go_cavern_entry` ↔ 北牆正中齒輪鐵門 `go_lava_mine` |
| 7 | `lava_mine` | 深淵熔岩礦坑 | `(33, 19)` → **`66m × 38m`** | `96.0` | 西北地牢鐵門 `go_dungeon` ↔ 東岸黑曜紅符文門 `go_ash_foundry`（需互動） |

---

## 河岸環線

原七區主線保留。村莊東口到彩棚市集，兩區各有一座往南的橋，分別通到河岸鐘塔廣場西北和東北側。廣場西行可進螢光瀑谷，再往北進森林河谷，沿祭壇傳送門回村。所有連接皆可往返。

| 區域 | 可走範圍外框 | 路標 |
| --- | --- | --- |
| 村莊 `village` | 76 × 56 m | 東口木拱、南橋 |
| 彩棚市集 `market` | 50 × 36 m | 條紋棚、南橋 |
| 河岸鐘塔廣場 `plaza` | 48 × 36 m | 北岸兩座橋、鐘樓、西口青旗 |
| 螢光瀑谷 `falls` | 50 × 34 m | 東口鋪磚、木橋、吊橋、通往森林的北口 |
| 森林河谷 `forest` | 88 × 50 m | 東岸南行至螢菇、青旗和側邊掛燈的木門 |

沿跨區橋面向前走過橋心 0.35 m 即自動換區。兩側以同一條分界對準橋板接縫與扶手，角色繼續走完後半座橋。

森林與村莊、河岸三區共用四季。兩端傳送門的花叢隨季節開花、轉紅或積雪。瀑谷北口與森林南口沿土路排入約 10 m 的螢光菇和低灌木，門楣中央留空，側邊掛燈，讓鏡頭看得到落點。森林東端延續霜林古道的秋葉和初雪，冬季再由積雪覆蓋整片森林。

從森林進瀑谷時，南口土路要對上瀑谷的北口，過線後不跳步，從側邊走也不能撞進瀑布西崖。入口對照用 `bash tools/capture.sh --scene=forest --season=winter --pos=14,20.95 --shots=day,dusk --tag=forest_gate_in --nohud`，再換成 `--scene=falls --pos=-13,-12.95 --tag=falls_gate_center`。回村門的春景用 `--scene=forest --pos=7,-8.5 --season=spring` 對照 `--scene=village --pos=-34.7,2.1 --season=spring`。執行 `tests/river_seasons_test.gd` 確認往返時延續天氣與季節、原地換季時保留訓練進度。

### 染坊環線

| 場景 | 活動範圍 | 過渡與地標 |
| --- | --- | --- |
| 風染水巷 `dye_quay` | 44 × 30 m | 市集門外先看見菱紋布。中橋對著水車，南邊卸貨橋可繞回。東口岩柱上露出第一座風輪。 |
| 銅羽風峽 `wind_gorge` | 46 × 30 m | 西岸保留曬布架。中央風輪立在兩橋之間，水面落在橋下 5.1 m。東岸看得見跨過花門的垂根。 |
| 垂燈根窟 `root_hollow` | 34 × 26 m | 西口藍晶、橋面天光、東北角銅齒輪與排水管。石橋兩側都能繞池。東牆上半只投影，避免斜視角擋住角色。 |

水巷和風峽跟村莊同步四季與天氣，根窟使用室內天光。改動根窟時，另拍 `--pos=-13,0` 和 `--pos=10.5,-9`，檢查前景垂根與東牆會不會蓋住回程中的角色。拍刺客庭院的總表圖要加 `--physical` 才能進入。

## 5. 驗收標準

1. `style_test.gd`、`adventure_route_test.gd`、`water_reflection_test.gd`、`season_weather_lighting_test.gd`、`hud_input_test.gd`、`mesh_batch_test.gd`、`run_tests.gd` 全數 `0 FAIL`。
2. 開真實視窗拍攝擴大後場景的四時段與交界口畫面，親眼核對：
   - 擴大後外圍區域草木、碎石、遺跡、燈火密度與中央一致，無空曠死地（S11）；
   - `cavern_entry` 東側石窟內無飄雪；
   - `lava_mine` 清楚呈現「西翼冷石板 × 中橋暖油燈 × 谷底亮橘紅熔岩 × 東岸黑曜符文門」三色溫層次，地板不再死黑偏紅。
