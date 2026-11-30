# 交接：目前進度與下一步

規則看 [BLUEPRINT.md](BLUEPRINT.md)。這份記錄實際完成與驗證狀態；靜態截圖不能代替操作手感或手機實機測試。

最後更新：2026-11-30（動態元素粒子繞身、雙平台 GraphicsProfile 與 SpellFx 彈跳火花層）

## 效能優化第一輪：陰影檔位、反鋸齒與水面鏡像（2026-11-30）

Harvey 要求把效能優化整批做完。做法是用 `tools/benchmark.gd` 逐項量測，只留下量得到效果、而且同站位前後截圖看不出差別的項目。桌面 Forward+ 整體快了約四成。

採用的項目（每項單獨量到的效果，村莊日／森林夜，站立段中位數）：

| 項目 | 改了什麼 | 單項省下 |
| --- | --- | --- |
| 方向光陰影圖 | `project.godot` 由 8192 降到 4096 | 3.9／4.7 ms |
| 陰影柔邊取樣 | 方向光由 High 降到 Low、點光由 Medium 降到 Low | 2.0／2.6 ms |
| 陰影分級交界混合 | `TimeOfDay` 關閉 `directional_shadow_blend_splits` | 1.5／1.8 ms |
| MSAA | 移除 4× MSAA，保留 FXAA | 2.3／3.0 ms |
| 鏡像用精簡環境 | `WaterReflection` 的室外鏡像鏡頭改用自己的環境：沿用主環境的天空、環境光、霧色、色調，不重算 SSAO／SSIL／SSR／體積霧／glow | 約 2.2 ms |
| 看不到水就停畫 | 主鏡頭視錐內沒有任何水面（外擴 1.5 公尺）時，鏡像 viewport 停止更新 | 依視角，最多省下整個鏡像 |

陰影沒有關掉：四級方向光陰影、路燈與營火的點光陰影都還在，只是解析度與取樣檔位調低。

量過但沒有採用的項目：

| 項目 | 結果 |
| --- | --- |
| 鏡像解析度 0.5 → 0.35 | 量不出差別。鏡像的成本在幾何與陰影那一遍，不在像素數。 |
| 方向光陰影 4 級 → 2 級 | 量不出差別。 |
| 景深品質與散景形狀調低 | 量不出差別。 |
| 體積霧體積 96 → 64 | 量不出差別。 |
| FXAA 關閉 | 量不出差別。 |
| 關掉鏡像自己的方向光陰影 | 單獨量省 1.7／3.7 ms，但陰影圖降到 4096 之後只剩約 0.6 ms；保留，倒影裡的陰影不變。 |

最終基準（Apple M4／1600×900／有 HUD／Forward+，站立段中位數幀時間）：

| 情境 | 優化前 ms | 優化後 ms | 差距 |
| --- | --- | --- | --- |
| 村莊・日 | 24.30 | 13.85 | −43% |
| 村莊・夜 | 25.62 | 15.29 | −40% |
| 村莊・雨夜 | 26.91 | 16.13 | −40% |
| 村莊・冬雪・日 | 25.15 | 14.69 | −42% |
| 森林・日 | 26.75 | 14.75 | −45% |
| 森林・夜 | 27.59 | 15.56 | −44% |
| 雪原・日 | 16.13 | 10.85 | −33% |
| 地下城・夜 | 24.30 | 約 13.4 | 約 −45% |

地下城優化後的真實值剛好落在這台螢幕的更新週期（13.33 ms）附近，站立段因此被基準工具的「鎖更新率」偵測標為無效；表中數字取自同一情境有效的繞圈段（13.17）與施法段（13.55）。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（13 組） | PASS。合計 1,128 項、0 FAIL：水面反射 54（新增 12 項：精簡環境不含五種後製、跟隨主環境與時段、看得到水時維持、背對水時可停、鏡像 viewport 真的停畫與恢復）、場景風格 312、四季晴雨 207、法術粒子 48、戰鬥 runtime 55、HUD 47、繞身元素 21、網格合批 15、元素邏輯 19、戰鬥規則 105、戰鬥輸入 26、角色動畫 93、拆層接縫 126。祭壇兩組未跑。 |
| 實際畫面 | PASS。`tools/capture.sh` 同站位拍優化前後：村莊日／昏／夜、池塘日／夜、森林河流日／夜，並排檢視。陰影邊緣、建築輪廓與倒影看不出差別；池塘白天的平均色相同，夜晚倒影略暗（倒影不再有 glow 與體積霧）。 |
| Mobile renderer 與手機實機 | NOT RUN。這輪的設定是專案層級，Mobile renderer 也會吃到陰影圖與柔邊檔位，但沒有重量。 |

已知限制與下一步：

- 鏡像倒影不再含體積霧與 glow，夜晚燈火的倒影比之前略暗。
- 視錐判定用水面的包圍盒，被建築擋住但仍在視錐內的水面不會讓鏡像停下。
- 剩下最大的成本仍是陰影與鏡像的幾何那一遍。若還要更快，下一步是讓鏡像只畫水面附近的物件，以及 3D 場景的解析度縮放（手機上預期最有效，尚未做）。

## 效能基準與成本歸因（2026-11-30）

這個專案先前沒有真正的幀時間數字，只有 draw call 與 process 間隔。本輪新增固定路線的基準測試並取得第一組數字；**只做量測，沒有改任何遊戲設定**。

- **工具（`tools/benchmark.gd`）**：8 個情境（村莊日／夜／雨夜／冬雪、森林日／夜、雪原、地下城夜），各跑站立、繞圈走、連續施法三段，每段 4 秒。量相鄰兩次 `frame_post_draw` 的間隔，關閉垂直同步與幀率上限。結果寫到 `test_output/benchmark/<標籤>.json`。設定走環境變數（主場景會拒絕不認識的啟動參數）：`BENCH_LABEL`、`BENCH_COMPARE`（與另一份結果比較）、`BENCH_ONLY`（只補跑部分情境並併回）、`BENCH_SIZE`、`BENCH_OFF`（暫時關掉某項功能做歸因）。
- **數字可信的依據**：同一情境改視窗大小，幀時間跟著像素數走（800×450 為 14.3 ms、1600×900 為 24.3 ms、2400×1018 為 33.5 ms），所以量到的是 GPU 填色成本。
- **macOS 的坑**：視窗被切到背景時繪圖會被鎖在螢幕更新率（這台是 13.33 ms）。腳本會把視窗拉回前景、偵測鎖更新率並重量最多四次，仍無效的段落在表格標「背景，無效」。跑的時候不要切走視窗。

基準（Apple M4／1600×900／有 HUD，站立段的中位數幀時間；三段之間差距都在 0.5 ms 內）：

| 情境 | Forward+ ms | Mobile renderer ms | Forward+ draw calls |
| --- | --- | --- | --- |
| 村莊・日 | 24.30 | 9.34 | 882 |
| 村莊・夜 | 25.62 | 10.52 | 1115 |
| 村莊・雨夜 | 26.91 | 10.68 | 1102 |
| 村莊・冬雪・日 | 25.15 | 9.69 | 925 |
| 森林・日 | 26.75 | 10.61 | 1495 |
| 森林・夜 | 27.59 | 11.27 | 1608 |
| 雪原・日 | 16.13 | 5.34 | 546 |
| 地下城・夜 | 24.30 | 12.16 | 1039 |

逐項關閉一個功能後的 Forward+ 幀時間（站立段中位數；各項不能直接相加，例如鏡像那一遍自己也畫陰影）：

| 關掉的功能 | 村莊・日（基準 24.30） | 森林・夜（基準 27.59） |
| --- | --- | --- |
| 全部陰影（僅供歸因） | 15.96（−8.3） | 17.24（−10.4） |
| 水面即時鏡像 | 17.45（−6.9） | 21.27（−6.3） |
| 景深 | 21.77（−2.5） | 25.77（−1.8） |
| 體積霧 | 22.20（−2.1） | 26.31（−1.3） |
| SSIL | 22.51（−1.8） | 26.52（−1.1） |
| SSR | 23.14（−1.2） | 27.16（−0.4） |
| SSAO | 23.57（−0.7） | 27.50（−0.1） |
| glow | 23.73（−0.6） | 27.78（雜訊內） |
| 鏡像＋SSAO＋SSIL＋SSR＋體積霧＋景深 | 無效（視窗在背景） | 14.48（−13.1） |

讀法：

- **陰影與水面鏡像是兩個最大的項目**，各佔桌面幀時間的四分之一到三分之一；後製六項加起來才約 8 ms。
- **法術粒子不是瓶頸**：連續施法時同時約 500 顆粒子，幀時間與站立差不到 0.5 ms。
- **draw call 與幀時間關係不大**：森林的 draw call 幾乎是村莊的兩倍，幀時間只多一成。目前卡在 GPU 填色，不是提交數量。
- 沒有鏡像水面的雪原只要 16 ms，與「關掉鏡像」的結果互相印證。

| 驗證項目 | 結果 |
| --- | --- |
| Forward+ 基準 | PASS。24 段全部在前景完成。 |
| Mobile renderer 基準（同一台 Mac） | PASS。24 段有效；其中雪原與地下城第一次被鎖更新率，補跑後取得有效值。這是桌面 GPU 上的 Mobile renderer，**不能換算成手機幀率**。 |
| 成本歸因 | PASS（9 組中 8 組有效）。合併關閉那一組的村莊白天段落視窗在背景，標為無效，未採用。 |
| Android 實機 | NOT RUN。 |

下一步建議（尚未動手）：陰影只能做分級與距離預算，不得直接關（見「下一步」的限制）；水面鏡像可試隔幀更新、不在畫面內時停止、降低比例，每項都用 `BENCH_COMPARE` 對照。

## 天冷時的壞天氣是下雪（2026-11-30）

Harvey 指出冬天的雨天應該是下雪。原本冬天切到「雨」仍是雨絲、水花和地面水窪，疊在積雪的村莊上。

- **判定（`src/world/time_of_day.gd`）**：露天、天冷（村莊的冬季，或場景本身有飄雪，例如雪原）而且天氣是「雨」時視為下雪。`is_snowing()`、`weather_label()`、`snow_intensity` 是新的對外介面。下雪時 `rain_wetness` 與 `rain_intensity` 都歸零，所以雨絲、水花、地面水窪與漣漪都不出現；陰天的光影與白天亮燈沿用雨天那一套覆寫，沒有另開一份數值。
- **大雪粒子（`AmbientLife.snowstorm()`）**：2600 片、比平常的飄雪密而斜，放在 `snow_only` 群組由天氣開關；帶少量自發光，夜裡仍是灰白色。只有天冷的露天場景會建立。
- **介面**：HUD 天氣鍵與視窗標題在下雪時顯示「雪」；降雨法術在天冷時的提示改為說明雨落成了雪。
- **玩法（Harvey 2026-11-30 確認）**：下雪不會弄濕目標。下雪時 `rain_intensity` 是 0，露天目標與主角不會像雨天那樣逐漸潮濕、也不會被淋熄燃燒。雪是否該有自己的效果（例如緩速、結霜）尚未定，不要自行加上。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸 | PASS。四季／晴雨／光照 207（新增 6 項：冬天雨天是雪、放晴停雪、夏天仍是雨、雪原也是雪）、場景風格 312、HUD 47、戰鬥 runtime 55、戰鬥輸入 26，皆 0 FAIL。 |
| 實際畫面 | PASS（Apple M4／Metal Forward+／1600×900）。`tools/capture.sh` 拍並看過：冬天下雪的日／昏／夜、冬天晴天、夏天雨天、雪原下雪。冬天下雪時沒有雨絲與水窪，天氣鍵顯示「雪」；夏天雨天不變。 |
| 手機實機 | NOT RUN。大雪多一個 2600 顆的 GPU 粒子發射器，成本未量。 |

## 法術特效改為四層做法：序列幀主體、亮芯、黑煙、熱浪扭曲（2026-11-30）

Harvey 貼了 Magicka 噴火的四層拆法，要求所有元素的特效都照這個做，至少對標 Warframe；並補充亮的特效要夠亮、暗色系要夠暗，靠對比撐出質感。前一版的主體是 shader 算出來的幾何形狀（火舌、圓點），沒有一團團翻滾的體積感，也沒有夠暗的東西襯托亮部。

- **像素序列幀（`tools/gen_fx_flipbooks.gd` → `assets/fx/flipbooks.png`）**：8 種 × 8 格，每格 48×48：火團、煙、水冠、冰晶、電弧、漩渦、爆炸、綻放。圖裡只存亮度階（暗色描邊／本體／亮部／白熱芯），顏色由 shader 依元素色套上，所以同一張可以給同家族的元素共用。照 A5 由產生器輸出，不手改。
- **明暗對比（`shaders/fx_particle.gdshader`）**：形狀編號 16 以上播放序列幀。描邊壓到元素色的 7%（接近黑），白熱芯輸出 HDR。黑煙與焦痕的顏色再壓低，塵土與煙改用獨立的暗色。
- **熱浪與衝擊波（`shaders/fx_distort.gdshader`）**：新增第四個固定容量池（32 片），把後方畫面沿徑向推開，位移取整到螢幕 2 px 格。火球尾跡、火場、熔岩、蒸汽有熱浪；每次命中有一圈衝擊波。
- **全部元素套用（`src/world/spell_fx.gd`）**：出手、尾跡、命中、扇形噴射、地面場、脈衝、構造物冒出都改成「序列幀主體 → 飛濺碎屑 → 暗色的煙或殘痕 → 閃光與扭曲」。各家族的主體對應寫在 `_body()`。命中閃光能量由 2.4 提到 3.0。
- 疊在工作目錄中既有的 GPU 絲帶火花層之上，沒有改動它。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（10 組） | PASS。合計 690 項、0 FAIL：元素邏輯 19、戰鬥規則 105、戰鬥 runtime 55、戰鬥輸入 26、HUD 47、繞身元素 21、法術粒子池 48、場景風格 312、網格合批 15、水面反射 42。角色動畫、拆層接縫、四季光照、祭壇兩組本輪未跑。 |
| 實際畫面 | PASS（Apple M4／Metal Forward+／1600×900）。本機預覽腳本固定 60 fps 逐格拍森林訓練場的日、昏、夜，看過火、水、冰、蒸汽、雷、奧術、土、熔岩、治療、毒、水晶；`tools/capture.sh --shots=day,night` 四張也看過。火焰有橘色本體、白熱芯與暗紅描邊，後面跟著黑煙；白天草地與夜晚都讀得出輪廓。 |
| 繪製成本 | 桌面 draw call，不是手機效能：村莊有 HUD 日 882／夜 1107，滿佇列 910，夜間施法中 1136。 |
| 手機實機 | NOT RUN。扭曲層要讀螢幕貼圖，是這批裡手機成本最高的一項，尚未量測；`GraphicsProfile` 目前沒有關閉它的開關。 |

已知限制：序列幀最大畫到 48 px，與貼圖 1:1；較小的粒子是最近點縮小取樣，細節會少一些。這個 shader 的 HDR 亮芯沒有套 `GraphicsProfile` 的 1.95 上限，Mobile renderer 下可能截斷。蒸汽在夜裡是偏亮的灰白雲團。

## 池塘水面：天空倒影不再把水色洗白（2026-11-30）

Harvey 問水面反射是否合格。重拍後的判斷：夜晚池塘與森林河流成立；白天池塘是一片灰白平板，黃昏池塘接近過曝的粉白，岸石倒影很淡。

- **原因（A/B 確認）**：33° 俯角下整片水面都映著天空。把鏡像倒影與環境高光關掉後，同一個池塘立刻恢復藍綠水色與焦散；所以是天空倒影蓋掉了水色，不是水體本身的顏色不對。
- **修改（只動 `shaders/water.gdshader`）**：鏡像中亮而平的部分視為天空，染上水色並把佔比降到 0.42；岸石、樹、角色等較暗的倒影佔比提高到 1.15，對比才出得來。太陽與月亮的圓盤保留為水面亮點。「燈火提亮」改成要又亮又有彩度才觸發，黃昏的粉色天空不再被當成燈火再提亮一次。`SPECULAR` 由 1.0 降到 0.6，避免環境高光把天空再疊一次。五個參數是 shader uniform（`sky_luma_range`、`sky_tint_gain`、`sky_tint_floor`、`sky_reflection`、`object_reflection`）。

| 驗證項目 | 結果 |
| --- | --- |
| 修改前 | FAIL（看圖）。同一站位 `--pos=-7,10.8`，白天池面取樣約 (183,199,213)，接近灰白；關掉倒影後為 (106,135,144)。 |
| 實際畫面 | PASS（Apple M4／Metal Forward+／1600×900、無 HUD）。`tools/capture.sh` 拍並看過：池塘日／昏／夜、森林河流日／昏／夜、地下城水道日／夜、池塘雨天日／夜。白天池塘恢復藍色、看得到焦散與北岸石頭倒影；黃昏不再過曝；夜晚月光亮點與燈火碎光保留；地下城火盆倒影保留。 |
| 回歸 | PASS。水底與鏡像反射 42、場景風格 310、四季／晴雨／光照 201，皆 0 FAIL。 |
| 尚未解決 | 森林河流在黃昏仍偏粉白，該時段霧很重，沒有修改前的同站位圖可比，未判定是否為同一問題。Mobile renderer 與手機實機 NOT RUN。 |

## 動態元素粒子繞身（2026-11-30）

依 Harvey 要求把捏法術時繞身顯示由「靜態 9×9 像素圖示小靈」改為**動態元素粒子（小火苗／小電弧／小冰晶／旋轉水渦等）**：

- **純程式化動態元素核心（`shaders/element_orbit_core.gdshader`、`src/world/mats.gd`）**：以 14×14 像素格即時動畫涵蓋全部 19 種元素（跳動三舌小火苗、高頻分岔紫電弧、旋轉切面寒冰晶、旋轉水渦與飛濺水珠、金脈浮岩、紫紅漸層奧術球與星環、翡翠光葉，以及 12 種融合元素），不取樣靜態 UI 圖示、不帶光源、亮度安全壓在 `≤ 1.55`（相容 Mobile 2.0 上限且不造成角色周圍光害）。
- **繞身局部粒子池（`src/player/element_orbit.gd`）**：新增單一固定容量 `MultiMesh`（`MAX_PARTICLES = 160`，共用 `Mats.fx_particle(false)`），隨公轉持續飄出各元素專屬像素粒子（上升火星、微小閃跳電弧、飄落雪花、水珠、碎石、奧術星點、嫩葉、毒泡等）；軌道半徑調整為 `0.92` 避開大帽簷與法杖遮擋。施法或清空佇列立即歸零並停用 `_process`。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（5 組） | PASS。合計 452 項、0 FAIL：繞身動態元素 21（更新 `tests/element_orbit_test.gd` 驗 19 元素動態發射、零動態節點、零光源、安全亮度上限）、HUD 47、戰鬥輸入 26、法術粒子池與雙平台畫質 48、場景風格 310。 |
| 實機畫面 | PASS（Apple M4／Metal Forward+／1600×900）。先拍第一版發現半徑 `0.78` 背後槽位會被帽簷遮半且水仍偏水滴圖示，調整至 `0.92` 與旋轉水渦後重拍並親眼檢視：`test_output/orbit_particles_sheet.png`（四組基礎＋融合日／夜特寫並排）與 `tools/capture.sh --shots=day,night`（`shot_day_elements.png`、`shot_night_cast.png` 等 4 張，村莊有 HUD 日 877／夜 1104 draw calls）。驗收圖僅留於忽略的 `test_output/`。 |
| 手機實機手感 | NOT RUN。待實機檢視與 Harvey 確認視覺風格。 |

## 雙平台畫質分級與像素寬度彈跳火花層（2026-11-30）

依 Harvey 確認採納雙平台（Forward+／Mobile）特效分級與 Warframe 風格彈跳火花層，並與既有 [spell_fx.gd](../src/world/spell_fx.gd) 像素粒子系統整合：

- **集中式畫質分級（`src/world/graphics_profile.gd`、`src/world/time_of_day.gd`、`src/world/water_reflection.gd`）**：新增 `GraphicsProfile` 資源統一管理 `forward_plus`、`mobile`、`gl_compatibility` 三檔設定。Mobile 自動關閉不支援的 SSAO／SSIL／SSR／體積霧（啟動警告歸零）、方向光改 2 級陰影、平面水反降至 `0.35` 倍率，Forward+ 維持既有規格不變。
- **像素尺度彈跳火花物件池（`src/world/spell_fx.gd`）**：新增固定容量 6 格 `GPUParticles3D`＋`RibbonTrailMesh` 物件池、共用單一材質與進場隱形 PSO 預熱，戰鬥中零節點生滅。寬度對齊 `32 px/m`（Forward+ `1.5` 體素十字絲帶、72 顆、厚 `2.0 m` 貼地 `GPUParticlesCollisionBox3D` 剛體彈跳；Mobile `1.45` 體素扁平絲帶、52 顆、關閉碰撞、維持 60Hz 避免短拖尾斷點）。
- **HDR 安全上限與水反層隔離**：全部 19 元素火花色階均透過「短區間核心去飽和白化（`0.0 → 0.12`）＋高飽和元素本色」並以 `GraphicsProfile.clamp_hdr()` 鎖在 `≤ 1.95`（低於 Mobile `2.0` 截斷上限）。火花置於 **Layer 6（`1 << 5 = 32`）**，避開 Layer 2 主角水反並自動被 `WaterReflection.CULL_MASK` 剔除，不在水面重複繪製。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（11 組） | PASS。合計 891 項、0 FAIL：元素邏輯 19、戰鬥規則 105、戰鬥 runtime 55、戰鬥輸入 26、HUD 47、小靈 23、法術粒子池與雙平台畫質 48（新增 12 項分級／水反隔離／HDR `≤ 1.95`／碰撞盒／物件池契約）、水面反射 42、四季與光照 201、場景風格 310、網格合批 15。 |
| 實機雙後端畫面 | PASS（Apple M4／1600×900）。先以獨立腳本並排實拍 Forward+ 與 Mobile 的村莊池塘日／夜爆發與彈跳（確認 Layer 6 水反零重畫與 60Hz 連續絲帶）；整合後再以真實森林訓練場放招（火球／紫雷／奧術射線命中木樁與金屬標的）於 Forward+ 與 Mobile 拍日／夜共 4 張，另跑 `tools/capture.sh --shots=day,night --tag=spark_integrated` 兩張並逐張檢視。Mobile 啟動 0 條環境不支援警告；村莊有 HUD draw calls 日 875／夜 1102（與合入前一致）。驗收圖與腳本僅留於忽略的 `test_output/`。 |
| Android／iOS 實機幀時間與手感 | NOT RUN。本輪為 macOS Metal 上以 `--rendering-method mobile` 模擬 Mobile 渲染器，實機 GPU 幀時間與觸控手感待測。 |

## 元素小靈與法術粒子（2026-11-30）

Harvey 指出兩件事：詠唱時環繞身上的元素看不出是哪幾個，又不能亮到變成光害；技能特效太廉價。修改前，環繞的是 5×5 的染色光點，法術是方塊拼成的能量塊，0.26 秒後整組直接消失，熔岩與毒池的底圖是棋盤格。本輪只改畫面，戰鬥規則、傷害與碰撞沒有動。

- **元素小靈（`src/player/element_orbit.gd`、`shaders/element_wisp.gdshader`、`tools/gen_element_icons.gd`）**：每格佇列一隻 9×9 的像素小圖，19 種元素各有自己的剪影（水滴、火焰、閃電、雪花、岩塊、帶環星體、葉片……），墨色描邊，圖集欄位就是元素 ID。不輸出 HDR、不帶光源，所以不觸發 glow；後面拖兩格漸暗殘影，上下浮動取整到像素，出現或換元素時白閃 0.14 秒。軌道半徑由 0.94 收到 0.74，貼近角色。舊的 `orb.png`／`orb_arcane.png` 已移除。
- **法術粒子池（`src/world/spell_fx.gd`、`shaders/fx_particle.gdshader`、`shaders/fx_beam.gdshader`）**：三個固定容量的 MultiMesh（空中看板 720、地面貼花 48、光束方塊 192）加 6 盞無陰影閃光燈，發射特效不新增節點。16 種像素形狀在 shader 裡算，尺寸逐格取整到 1/32 公尺；淡出用有序抖動鏤空，不做半透明疊加。
- **每個法術的層次（`src/world/spell_runtime.gd`）**：出手有腳下法陣與杖尖爆閃；火球與土石有連續尾跡；命中有爆心、碎屑、衝擊環、局部閃光與短暫殘痕；光束會逐格收細，閃電在 0.3 秒內換折線重打四次；水、冰、蒸汽的扇形改為持續 0.45 秒的噴射，粒子壽命依各射線被牆擋住的距離截斷。火與土命中時鏡頭有輕微震動（上限約 7 公分）。
- **地面場（`shaders/spell_zone_pool.gdshader`）**：熔岩改為暗色岩殼加流動亮裂縫，毒池是濁液加冒泡，火場是焦痕加餘燼裂紋；像素格固定 32 px／公尺，不隨場的大小縮放。
- **本輪沒有動**：護盾、構造物本體、潮濕等狀態特效、磁力力場線。

| 驗證項目 | 結果 |
| --- | --- |
| 修改前基準 | FAIL（看圖）。`shot_day_elements.png` 的環繞光點在遊戲尺寸下幾乎看不見；`shot_night_cast.png` 拍不到任何法術畫面。 |
| 回歸測試（13 組） | PASS。合計 943 項、0 FAIL：元素邏輯 19、戰鬥規則 105、戰鬥 runtime 55、戰鬥輸入 26、HUD 47、小靈 23、法術粒子池 36（新增 `tests/spell_fx_test.gd`）、角色動畫 93、拆層接縫 126、場景風格 310、網格合批 15、祭壇動態 76、實際 HDR 發光 12。水面反射與四季光照兩組本輪未跑。 |
| 實際畫面 | PASS（Apple M4／Metal Forward+／1600×900）。`tools/capture.sh --shots=day,night` 四張已看；另以本機預覽腳本在森林訓練場固定 60 fps 逐格拍日、昏、夜三個時段，看過火、雷、水、連鎖、冰、蒸汽、奧術、土、熔岩、治療、電漿、光、水晶、毒，以及小靈的四元素與混合佇列。小靈在白天草地與夜晚都分得出元素，周圍沒有光暈。 |
| 繪製成本 | 桌面 draw call，不是手機效能：村莊有 HUD 日 875／夜 1102，滿佇列 917，夜間施法中 1144。同一次執行修改前為 873／1096／900／1127。預覽中同時存活的粒子最多約 170 顆。 |
| 手機實機與操作手感 | NOT RUN。Harvey 的美術驗收待記錄。 |

已知限制：粒子在 CPU 模擬（GDScript 逐顆更新後整包上傳），目前數量很輕；若之後要上千顆，應把同一個 shader 換到 `GPUParticles3D`。小靈與粒子都是 unshaded，夜裡不會跟著場景變暗，蒸汽已壓低亮度，其餘元素夜間偏亮的程度請 Harvey 實看。預覽腳本 `test_output/fx_preview.gd` 只留本機，執行時要加 `--fixed-fps 60`，否則存圖的耗時會讓粒子在兩張圖之間就過期。

## HD-2D 遊戲化 UI、七大元素祭壇、護盾與 Magicka 風格狀態特效（2026-11-26）

依 Harvey 回饋（工坊像後台介面、UI 與特效／護盾過於粗糙、七大元素祭壇須有各自鮮明特徵、潮濕狀態參考 Magicka 具水滴與濕透感），本輪在保留既有戰鬥規則與測試契約下全面升級視覺與呈現：

- **魔術師工坊實體法典 UI（`src/ui/mage_workshop.gd`）**：以翻開的紫紅皮面羊皮紙古書取代原本的灰底表單與可見原生下拉選單，具鍛金護角、疊頁厚度、書脊陰影與垂墜酒紅書籤帶。左頁為像素元素寶石配方列與帶紅火漆印章（`啟用`）的手動組招切換卡；右頁為金鍊相連的三枚快捷星槽（`I／II／III`）與星點熟練法典櫃；底部整合護盾徽章、晶石滑桿、快速預設顆粒（`1.0s–3.0s`）與酒紅鍛金封印鈕。操作設定模式改為精簡古紙捲軸視窗；隱藏同步代理維持既有自動化測試相容。
- **奇幻立體 HUD（`src/ui/hud.gd`）**：左上角改為紅寶石端扣鑲金血條、專屬元素護盾時長條與彩色狀態徽章；搖桿加羅盤菱紋與瞄準蓄能弧；元素鍵、融合鎖鏈、快捷星槽、齒輪設定與時段鍵統一為立體鍛金寶石徽章；待發法術、祭壇提示與互動鈕改為雙框鍛金銘牌。
- **七大元素祭壇升級（`src/world/element_altar_fx.gd`、`shaders/altar_*.gdshader`）**：火為三向像素跳動火舌、炭芯與螺旋火星；水為湧泉水柱、四道拱形噴泉弧線、飛濺水花與漣漪泉池（水泉）；冰為五簇棱角寒冰晶柱、低空寒氣雪花霧環與飄落霜屑；雷為紫色電漿核心、10 段高頻主電弧、6 叉分枝與 22 道飛射紫色電火花；土為金色地脈裂紋浮岩 monolith 與底座石環；奧術依指定改為**紫到紅色漸變能量圓球**（`altar_arcane_orb.gdshader` 像素化看板球體）配雙層傾斜漸變星環與光屑；生命為雙股翡翠藤蔓、舒展光葉、呼吸花冠與翠金光點。
- **元素護盾與場上法術特效（`src/world/spell_runtime.gd`、`shaders/shield_*.gdshader`、`shaders/spell_*.gdshader`）**：護盾改為腳下旋轉像素法陣（`shield_circle.gdshader`）＋中心透徹不擋臉的邊緣發光能量罩（`shield_aura.gdshader`，七元素各有波紋／火舌／電紋／冰晶／地紋／奧能漩渦／生命律動）＋屬性專屬 3D 環繞護符與局部魔力光，倒數 1.2 秒採柔和脈衝取代粗暴閃滅。法術升級為發光核心與尾跡、鋸齒分叉紫雷連鎖、紫紅螺旋奧術束、水／冰／蒸汽專屬扇面、熔岩／毒潭／火海地面動態場（`spell_zone_pool.gdshader`）與多段冰晶／魔晶／木／金屬構造。
- **Magicka 風格潮濕與元素狀態（`src/world/training_target.gd`、`src/world/spell_runtime.gd`、`shaders/status_wet_puddle.gdshader`、`shaders/pixel_character.gdshader`）**：潮濕目標與主角呈現深色低粗糙度濕亮反光、全身重力下墜藍青水滴、落地濺花與腳下擴散漣漪水窪；同步升級目標燃燒火舌、寒冰晶簇包覆、中毒螢光毒泡與纏繞木藤。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（12 組） | PASS。合計 974 項、0 FAIL：元素邏輯 19、戰鬥規則 105、戰鬥物理 runtime 55、戰鬥輸入與工坊 26、HUD 觸控與祭壇 47、光點 16、角色動畫 93、場景風格 309、網格合批 15、四季／晴雨／光照 201、祭壇動態 76、實際 HDR 發光 12（七元素皆達標，冰晶斜面藍內面＋亮邊回歸通過）。 |
| 實機畫面與檢視 | PASS（Apple M4／Metal Forward+／1600×900）。跑 `tools/capture.sh --altar-preview` 與本地展示腳本並逐張親眼檢視：七祭壇日／夜、火／奧術／冰護盾、紫色連鎖閃電、熔岩池／冰晶障／水霧、Magicka 風格潮濕滴水與燃燒／冰凍／中毒／纏繞狀態、翻開的魔術師工坊古書、操作設定捲軸與武裝快捷 HUD。驗收圖僅留於忽略的 `test_output/`。 |
| 手機實機與觸控手感 | NOT RUN。Mobile renderer 降級與 Android 實機幀時間／觸控手感待測。 |

## 即時平面鏡像水反（MC 光影風格）（2026-11-26）

依 Harvey 要求檢視並升級水面反射至接近 MC 光影（BSL / Complementary）水反質感，並納入主角走過水邊的即時倒影：

- **即時平面鏡像反射（`src/world/water_reflection.gd`、`src/world/water_surface.gd`）**：以每個場景單一共用的半解析度 `SubViewport`＋右手系鏡像 `Camera3D`（跨主水位 `y = surface_level` 鏡像，不翻轉背面剔除）取代原本的 `ReflectionProbe` 靜態 cubemap。鏡像鏡頭涵蓋世界幾何、主角層（Layer 2）與倒影方向光（`REFLECTION_SUN_LAYER`），排除水面自身與四級主方向光；關閉反射 viewport 的點光陰影圖集（`positional_shadow_atlas_size = 0`）並限制遠裁面（72 m）以控制繪製成本。室內無天花板場景（`dungeon`）改用深色穹頂背景，避免水渠倒映室外天空。
- **水下幾何精確裁切**：於 `project.godot` 新增全域參數 `water_reflection_y`，並在 `shaders/ground.gdshader` 與 `shaders/batched_triplanar.gdshader` 於鏡像鏡頭視角下剔除 `y < water_reflection_y - 0.02` 的水底與地底面，避免河床／草地底面遮擋水面以上的建築、樹冠與燈火。
- **MC 光影水 Shader（`shaders/water.gdshader`）**：32 px/m 像素格對齊的雙層波紋法線＋橫向交錯水波；`hint_screen_texture` 水下折射（含水面上方物體防暈邊保護）與 Beer-Lambert 深度吸色；淺水像素化焦散光網與有水深落差處的岸線泡沫；波紋橫向打散拉長的平面鏡像反射、針對 33° 俯角調校的藝術化菲涅爾曲線與自發光燈火提亮。
- **順帶消除 4.7.2/Metal 退出警告**：移除 `ReflectionProbe` 後，Metal 退出時原本的 `7 RIDs of type "Texture" were leaked` 警告不再出現。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（3 組） | PASS。水底與平面鏡像反射 42 項（含鏡像相機數學、各場景主水位、Layer 2 主角倒影層、場景釋放）、場景風格 309 項（含 A2 全 `filter_nearest`）、四季／晴雨／3D 光照 201 項，皆 0 FAIL。 |
| 實機畫面與繪製成本 | PASS（Apple M4／Metal Forward+／1600×900、無 HUD）。以 `tools/capture.sh` 實拍並逐張檢視村莊池塘（日 521／昏 791／夜 766 draw calls）、森林河道（日 675／夜 846）、地下城水渠（夜 658）。可見主角、樹冠、路燈、火盆與天空隨像素波紋晃動的即時倒影，以及淺水折射與焦散；退出 0 Texture RID 警告。驗收圖留於本機 `test_output/`。 |
| 手機實機與 Mobile renderer | NOT RUN。行動端半解析度鏡像成本與實機手感待測。 |

## 祭壇元素形態與發光（2026-11-26）

Harvey 指出祭壇元素缺少各自的特徵，並指定雷電為紫色、奧術為紫到紅的漸層；後續補充元素必須有亮度，不能像普通 3D 物件。本輪將原本六顆僅換顏色的靜態寶石換成獨立動態，保留共用石座、碰撞、圖示和靠近換裝操作。

- **六種形態**：火舌燃燒與上升火星；水流、水滴與波紋；冰晶切面、亮邊與飄落霜屑；帶發光裂紋的懸浮岩塊與碎屑；紫色瞬閃電弧、分支和火花；紫紅漸層的雙層旋轉符紋、核心與環繞光屑。
- **真正自發光**：火、雷、奧術與能量碎屑使用 HDR 輸出產生 glow；冰保留青色切面、以亮邊發光，岩石保留原有像素貼圖與法線。六座各有一盞局部色光，範圍 1.7–2.1 公尺，不開陰影、不注入體積霧，不提高全場曝光。
- **配色一致**：雷的基準紫色及奧術紫／紅兩端集中在 `Elements`；HUD 圖示由 `gen_element_icons.gd` 重產，奧術光點使用獨立的 5×5 漸層貼圖，切換回其他元素時重設貼圖與染色。
- **動態與效能邊界**：特效放在有腳本的子樹內，避免被靜態合批吃掉；粒子、電弧採固定容量 MultiMesh，不逐幀建立／刪除節點或材質。保留方塊／三角柱及節點縮放 1。本輪只修改現行六座祭壇，未實作生命元素或新融合配方；接手時已有的 `docs/design/rules.md` 未提交修改完整保留。

| 驗證項目 | 結果 |
| --- | --- |
| 原問題與因果 | FAIL → PASS。原六座只有靜態換色寶石；新增特效後的第一版仍因 `unshaded` 忽略 `EMISSION` 而沒有 HDR glow。隔離場景正／負控制先通過，六種實際效果修前均 0 halo pixels、6 FAIL；改為有效 HDR 輸出後全部通過。缺少水／土／冰局部燈的同一檢查由 3 FAIL 改為全過。冰晶初稿把整個斜面當成亮邊，已依面向修正；同鏡頭實際像素測試會拒絕舊遮罩並接受修正後的青藍內面與亮邊。 |
| 回歸（7 組） | PASS。共 479 項、0 FAIL：元素邏輯 19、HUD 45、光點 16、風格 307、合批 15、祭壇動態 66、實際發光 11。發光及 MultiMesh transform 測試必須用真實渲染器，headless 會明確回報 NOT RUN。另以錯誤的全域縮放注入，確認連續水流／電弧的端點檢查會攔下斷線。 |
| 正常遊戲鏡頭與動態 | PASS（桌面渲染與分時抽查）。最終 `tools/capture.sh --altar-preview --tag=altar_fx_glow_final` 產出並逐張檢視晨／日／昏／夜；另以真實主場景、原遊戲鏡頭錄製日夜各 96 幀／24 fps，抽看每段 6 個時間點及額外中間幀。六種形態與動態可區分，冰晶保留青藍內面，奧術可見紫紅兩端；同姿勢 glow 開／關確認外圍光暈。獨立 reviewer 複查日夜第 048 幀通過。 |
| 桌面繪製成本 | PASS（draw call 記錄，不是手機效能驗收）。Apple M4／Metal Forward+／1600×900、有 HUD：晨 587／日 569／昏 737／夜 715。固定容量粒子、每座一盞無陰影近距光；未改全場曝光。退出仍有既有的 7 Texture RID 警告。 |
| 手機實機與操作手感 | NOT RUN。本輪桌面渲染與觸控事件回歸不能代表手機 GPU 幀時間或實際觸控手感；Harvey 最終美術自審待記錄。 |

入口：`tools/capture.sh --altar-preview --tag=altar_fx_glow_final`；實玩可從村口傳送門前往森林。相關美術規則已補入 [元素 HUD 與祭壇 harness](harness/ELEMENT_HUD.md)。驗收 PNG／動畫與錄製腳本只留在忽略的 `test_output/`，不加入 Git。

## 村莊四季、下雨濕地反光與角色 3D 即時光照（2026-11-26）

依 Harvey 指示略過網頁版，實作原第一輪尚未補齊的**村莊四季切換**、**下雨天氣與濕地反光**，以及參考 *The Last Night*／像素角色真 3D 即時光照的**角色立體法線貼圖與即時輪廓光（Rim Light）**。

- **村莊四季（春／夏／秋／冬）**：同一座村莊可即時切換四種季節（預設維持「夏」，保留既有基準）。依 BLUEPRINT S12 由 `tools/gen_textures.gd` 產出獨立季節貼圖（`leaves_blossom`、`leaves_autumn`、`leaves_winter`、`grass_ground_spring`/`_n`、`grass_ground_autumn`/`_n`、`grass_tuft_autumn`、`flowers_spring`、`flowers_autumn`），並讓 `Mats.foliage()` 與 `MeshBatcher` 依葉片貼圖分批合併。春季把既有樹冠換成櫻花、加入粉白花灌木與全村飄落花瓣；秋季換成金黃枯草、楓紅樹冠與密落葉；冬季套用屋頂積雪覆層、積雪樹冠與灌木、雪堆、降雪並移除花箱。四季保持原有可行走區域碰撞配置，光影覆寫集中在 `TimeOfDay.PRESETS["season_overrides"]`。
- **下雨天氣與濕地水窪反光**：全域 shader 參數 `rain_wetness`／`rain_intensity` 由 `TimeOfDay` 控制並支援平滑過渡，室內場景（`dungeon`）自動維持乾燥。`ground.gdshader` 在 32 px/m 世界像素格上生成連片硬邊水窪與稀疏雨滴擴散波紋，壓低粗糙度讓 Forward+ SSR 即時映出暖色窗光、路燈與營火；`batched_triplanar.gdshader` 讓屋頂與上朝石木表面呈現濕潤反光；`water.gdshader` 加入像素對齊雨滴波紋；`foliage_block`/`foliage_card` 加強雨風擺動。`AmbientLife.rain()` 與 `rain_splashes()` 使用細長斜落方塊雨絲與地面水花（A3），雨天自動暫停蝴蝶／塵埃／螢火蟲，並於白天亮起路燈與窗光。所有晴雨光影集中在 `TimeOfDay.PRESETS["weather_overrides"]`。
- **進階像素角色 3D 即時光照**：`tools/gen_character.gd` 依各部位幾何（帽冠、帽簷上下側、球面髮型與柔和臉面、錐形袍袖、圓柱杖柄、切面琥珀晶石與金叉）自動輸出 30 格立體法線圖（`mage_atlas_n.png`、`mage_hand_atlas_n.png`、`mage_staff_n.png`）與材質遮罩圖（`*_m.png`：R 粗糙度、G 金屬度、B 輪廓光權重、A 自發光），維持原本 21 色本體圖集與硬邊不變。新增 `shaders/pixel_character.gdshader` 套用於身體、握手、獨立武器三層：保留 Y 軸看板與 `1/cos(pitch)` 俯角補償而不扭曲法線，依 `flip_sign` 正確翻轉左右曲率；由場景所有即時 3D 光源（太陽／月亮／路燈／營火／傳送門／法術）即時驅動包覆漫射、金屬高光與 1–2 px 側逆光輪廓光（Rim Light）；琥珀晶石具 HDR 自發光並於持杖側投射柔和暖色近距反光，卸下或不發光武器時歸零；角色層補光由 0.3 降至 0.16 以免洗白 3D 明暗。
- **操作與驗收入口**：HUD 右上角時段鍵下方新增 `春／夏／秋／冬` 與 `晴／雨` 按鍵；鍵盤支援 `G` 循環季節、`F9–F12` 直切四季、`R` 切換晴雨；截圖工具支援 `--season=spring|summer|autumn|winter` 與 `--weather=clear|rain`（`--capture` 模式下鎖定鍵盤與 HUD 點擊避免背景誤觸）。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（10 組） | PASS。全部 861 項、0 FAIL（元素邏輯 19、HUD 45、角色動畫 93、拆層接縫 126、光點 13、場景風格 296、網格合批 15、水底反射 48、四季／晴雨／角色 3D 光照 200、截圖腳本 6）。 |
| 實機截圖驗收 | PASS。提交前重新執行 `tools/capture.sh`，逐張檢視預設 HUD 六張、春／秋／冬白天、營火旁雨天日／夜，共 11 張修正後畫面；另保留同站位雨天日／夜兩張修前圖核對角色受光與陰影。HUD 間距、角色分層、四季與濕地反光正常。驗收圖只留本機 `test_output/`，不納入 Git。退出時仍有既有 Godot 4.7.2／Metal 反射探針 7 Texture RID 警告。 |
| 提交前審查修正 | PASS。截圖入口統一鎖定主場景快捷鍵、WASD 與 HUD；實際輸入回歸修前失敗、修後通過。移除春季額外樹幹並隔離積雪亂數，四季碰撞位置、大小、方向與既有夏季一致；原本換季會推開角色約 0.63 m 的站位修後保持不動。角色看板在陰影 pass 使用主攝影機方向。三張材質遮罩透過 Godot 匯入器關閉 Fix Alpha Border，原法杖 296 個匯入像素遭改寫（其中 43 個可見），修後三張圖的 RGBA 均與來源一致。 |
| 實玩手感與手機實機 | NOT RUN。Mobile renderer 降級與 Android 實機量測尚未執行。 |

已知限制：屋頂／石木表面的雨天濕潤效果目前只在合批 triplanar shader 中，`--no-batching` 或未合併的同類材質不會套用；雨天不可把這個除錯模式當成完整的視覺等價基準。地面與水面使用各自的雨天 shader。

## 清澈水面與真正的水底（2026-11-24）

依 Harvey 要求，水保留藍綠色與波光，淺處可以看見水底，深處仍有厚度，不是全透明。材質從深度緩衝重建實際水深，不透明度限制在 48%–82%。池塘移除原本貼著水面的泥面與下方草地，改成約 0.26 公尺的淺灘、0.68 公尺的池底及少量水下石子。森林河床沿原有河道組裝，岸邊、中間過渡、中央分別約深 0.3／0.6／1.0 公尺；橋下也有連續河床。既有水位、岸線、橋與碰撞保留。

池塘、河流、水道、井及水窪共用 `WaterSurface`。水片先做矩形聯集，材質只呈現方塊頂面，避免透明側面在內部接縫重複混色。半透明材質不走 SSR，改由局部反射探針提供附近景物與天空倒影；村莊／森林／雪原／地下城分別使用 1／3／0／4 個探針，捕捉時保留場景陰影，排除水自身和角色紙片。快取只在進場與日夜切換完成時更新，屬近似環境倒影，不能當成逐幀平面鏡射。

`project.godot` 的唯一新增設定是反射圖集容量 8（原預設 64），不降低桌面反射解析度。Apple M4、Metal／Forward+ 的獨立單探針場景比較，這項配置少預留 427 MiB 紋理記憶體；不是整個遊戲的實機效能測量。截圖入口另主動繪製 48 幀再存圖，讓被遮住的 macOS 視窗也完成反射與霧的歷史幀更新。

| 驗證項目 | 結果 |
| --- | --- |
| 水底、反射與場景回歸 | PASS。水底／反射 48 項、四場景風格 293 項、合批 15 項及截圖工具 6 項，均 0 FAIL。檢查包含池塘精確挖空、河床深淺、橋下連續性、反射拍攝點避開實體河岸／崖壁、日夜更新與場景釋放。匯入成功，程式審查無未解決問題。 |
| 實際畫面 | PASS。用 `tools/capture.sh` 拍池塘、森林河流、地下城水道的晨／日／昏／夜共 12 張並逐張檢視；可見水底深淺、保留的水色及反光，沒有水片內側暗接縫。[池塘](screenshots/water_clear_pond_day.png)・[河流](screenshots/water_clear_river_day.png)・[地下城夜間反光](screenshots/water_reflection_dungeon_night.png)。退出警告見下方。 |
| 手機實機 | NOT RUN。 |

已知引擎警告：Godot 4.7.2／Metal 在使用反射探針後退出，會報 7 個 Texture RID 未釋放。原生 `ReflectionProbe` 最小場景也能重現；關閉探針陰影、先釋放場景並繪圖後退出，或連續建立／釋放三次，數量都維持 7。此警告尚未修復，不能把成功產圖寫成完全沒有警告。

### 水面反射複驗（2026-11-26）

以包含四季與雨天的 `main`（`5ac7442`）重驗先前獨立提交的水面修改（`12ee496`）。

| 驗證項目 | 結果 |
| --- | --- |
| 自動回歸 | PASS。水底與反射 48 項、四季與雨天 200 項、場景風格 296 項。 |
| 遊戲畫面 | PASS。Apple M4／Metal Forward+ 檢視池塘、森林河流與地下城水道的四時段，以及池塘雨天的日／夜，共 14 張。白天可辨水底深淺，地下城仍可看到燈火倒影。另在同一台 Mac 用 Mobile renderer 檢視池塘日／夜兩張，水色與反光可見。 |
| 遊戲內操作 | PASS。以鍵盤沿池邊移動並切換日夜、雨天與春季。往返村莊、森林、雪原與地下城兩輪，各次進場的探針數正確，離場的探針節點均已釋放。退出仍報 7 個 Texture RID 警告，與單次進場一致。 |
| Android 實機與效能 | NOT RUN。 |

### 反射貼圖退出警告與持續遊玩量測（2026-11-26）

Godot 4.7.2 漏釋放反射圖集的一張立方體色彩貼圖與六個面向的貼圖 view。`RenderingDevice.finalize()` 在退出時列出剩餘 RID，並在最終清理中釋放。遊戲切場只重建 `GameWorld`，同一個 `World3D` 共用反射圖集。若改成反覆銷毀各自有反射圖集的 `World3D`，舊引擎的遺留 RID 會累加。[上游問題](https://github.com/godotengine/godot/issues/122498)・[引擎修正](https://github.com/godotengine/godot/commit/29d351f9eb0dd7582469ad38e215e9902204df12)

| 驗證項目 | 結果 |
| --- | --- |
| 最小重現 | PASS。4.7.2 在 Metal 下無探針為 0 個遺留 RID，同一世界重置三次探針為 7，改成三個獨立世界為 21。Vulkan 同一世界也為 7。相同三世界案例用官方 4.8 beta5 跑完，未再出現貼圖 RID 警告。 |
| 遊戲長跑 | PASS。以 `b6b0602` 在 Apple M4／Metal Forward+、1600×900 主動繪製約五分鐘，暖機後切換四場景 12 輪，共 48 次切場，維持同一個 World3D。7 個 RID 只在退出時列出。macOS 行程實體記憶體在前、後六輪的中位數為 1337.5、1333.3 MiB，未見每輪遞增。同一池邊站位的前後中位數為 1276.5、1309.7 MiB。 |
| 幀間隔與重拍 | 長跑前後固定站位繪製幀間隔中位數皆為 18.73 ms，P95 為 20.18、20.09 ms。48 次同站位重拍的前四幀內，最慢一幀的中位數由 19.70 升至 43.03 ms。關閉探針的 20 次對照為 19.48、19.84 ms。重拍有短暫尖峰，穩定畫面未見隨時間惡化。 |
| 量測限制 | 穩定畫面與重拍數字來自 `frame_post_draw` 間隔，4.7.2 的 Metal GPU 時戳無有效讀值。貼圖記憶體內建計數另有[回捲問題](https://github.com/godotengine/godot/issues/124407)，因此採 macOS 行程實體記憶體。Android 實機、畫面呈現幀時間與數小時長跑 NOT RUN。原始紀錄留於本機 `test_output/water_metal_profile/`。 |

### 降低水面反射重拍尖峰（2026-11-26）

Godot 仍為 4.7.2。有效光影相同時沿用探針快取，同一幀的多筆光影請求以最後一筆為準。需要重拍時，倒影方向光跟隨主光的角度、顏色和能量，採單級陰影。主鏡頭仍是四級陰影。花草以 12 公尺分區提交同一組實例，讓各探針面可剔除視錐外的區塊，包圍盒預留雨風擺幅。反射解析度 256、拍攝距離 40 公尺、圖集容量 8 和水材質維持原規格。

從 `b6b0602` 匯出前後測試版本，池邊站位 `(-7, 10.8)`、Apple M4／Metal Forward+、1600×900，採與上一輪相同的 0.45 秒視窗及 `frame_post_draw` 間隔。下表為各事件前四幀中最慢一幀的中位數。

| 量測 | 改前 | 改後 |
| --- | --- | --- |
| 重選相同的白天 48 次 | 40.60 ms | 19.49 ms |
| 同光影下強制重拍 48 次 | 38.57 ms | 32.46 ms |
| 日夜即時切換 12 次 | 51.84 ms | 44.02 ms |

| 驗證項目 | 結果 |
| --- | --- |
| 重拍與燈光回歸 | PASS。停用有效光影比對時，重選同時段及同一幀回到原光影的檢查失敗，恢復後通過。工作目錄的水底／反射 52、四季／雨天／角色光影 201、HUD 45、場景風格 307 項均通過。隔離版本另驗網格合批 15 項。 |
| 實際畫面 | PASS。用 `tools/capture.sh` 檢視池塘、森林河流、地下城水道四時段及池塘雨天日／夜，並與原版相同站位的日／夜比較。仍可見淺灘、橋下陰影、燈火倒影與雨紋。Mac Mobile renderer 的池塘日／夜也已檢視。 |
| 效能與限制 | PASS。強制重拍超過 33.3 ms 的事件從 48/48 降到 16/48。日夜即切仍有短暫尖峰。量測為桌面繪製間隔，Android 實機 NOT RUN。既有退出警告仍為 7 個貼圖 RID。原始幀紀錄、前後圖片留於 `test_output/water_refresh_perf/`。 |

## 靠近祭壇直接替換出戰格（2026-11-24）

西村口傳送門抵達森林的土祭壇前。水、冰、土、奧術、火、雷六座祭壇連在同一排石座上，各自使用與 HUD 相同的圖示。沿石座前方走，HUD 顯示最近的祭壇和亮起的出戰格。點一下或按對應的 1–4 鍵，即時替換該格。若目標元素已裝備，只亮對應格並顯示「已裝備」。換裝期間可移動，離開祭壇後出戰鍵恢復組招。已排好的法術與往返後的配置均保留。

| 驗證項目 | 結果 |
| --- | --- |
| 祭壇與觸控 | PASS。實際用測試搖桿走過六座祭壇，驗證直接換格、跨祭壇取消舊點按、避免重複裝備及回村後的新按鍵。HUD 回歸 45 項。 |
| 場景與回歸 | PASS。七套 Godot 回歸共 603 項，截圖工具回歸 6 項，皆 0 FAIL。 |
| 實際畫面 | PASS。用 `tools/capture.sh --altar-preview --tag=altar_row` 拍晨、日、昏、夜四張，並另拍水祭壇的已裝備狀態，均已檢視。共用工作目錄的渲染器在退出時有 Texture RID 警告，五張圖均正常產出。 |
| 手機實機 | NOT RUN。 |

## 從村莊走到元素祭壇（2026-11-21）

從村莊中央出生，沿石板路向西走過最後一間房屋，會在可行走區域西界內側 2 公尺看見傳送門。門前會出現互動圖示，點一下或按 E 可抵達森林祭壇。祭壇旁的回程門會送玩家回西村口，落在門朝村內的一側。

當時以六選四面板裝備，現已由上節的就近替換取代。換裝保留已排好的法術，往返保留配置，重啟時預設為水、火、雷、冰。戰鬥 HUD 的兩節鎖鏈代表融合，有有效配方時會提亮，輕點一次就融合。[元素 HUD 與祭壇操作規格](harness/ELEMENT_HUD.md)

門框包住位置較深的漩渦，十二枚立體光屑從門前旋入。紫色點光源照到門柱與石板，投下即時陰影。出發與抵達都會觸發一次光脈衝，照明半徑從 4.6 公尺擴至 5.75 公尺，約 0.55 秒後復原。[遊戲內傳送動態](screenshots/waygate_transit.webp)

| 驗證項目 | 結果 |
| --- | --- |
| 村外路線 | PASS。從出生點沿石板路至門心約 29.7 公尺，以角色膠囊檢查沿路 303 點均可通行。另以遊戲左搖桿實際走到門心、進入祭壇，再從回村落點沿原路走回出生點。回村距門 1.3 公尺，原地等候不會再傳送。 |
| 祭壇與觸控 | PASS。驗證融合、鎖定槽、六選四、確認與取消、多指移動、連點進門與往返保留配裝。七套 Godot 回歸共 595 PASS、0 FAIL，其中 HUD 與操作路線 37 項。 |
| 3D 光影 | PASS。實際檢視 Forward+ 四時段西村口與森林祭壇、配裝面板和回程門。以 Windows 上的 Godot Mobile 渲染器另拍白天與夜間村口，門幕及石板受光均可見。Mobile 模式會略過目前場景的 SSAO、SSIL、SSR 與體積霧。 |
| `tools/capture.sh` | NOT RUN。這台 Windows 沒有可用的 zsh，改用相同 Godot `--capture` 入口，逐張檢查檔案更新時間和實際畫面。 |
| Z Fold7 實機與參考遊戲 | NOT RUN。Windows「本機」能列出「浩維 的 Z Fold7」，這個工作階段未能列出該裝置下的儲存空間。另一路共用儲存可讀到 `Android/media` 和下載目錄，檢查其中五個 APK 的套件名稱，均不是《元素世界》。目前未取得該遊戲的手機資源或實機幀時間。 |

## 活動接縫與獨立武器（2026-11-19，Harvey 已確認本版）

Harvey 看過實際遊戲預覽後，確認此版並要求 commit、push 到 GitHub。本版包含下列接縫與武器拆分，以及同日的俯角補償、四方向六格動畫；原本已存在的 `project.godot` 編輯器設定差異保留在本機，不納入這次提交。

Harvey 指出移動／呼吸時帽子與頭部之間透出背景，也要求修正同類問題，並把法杖拆成獨立物件，供之後換法杖或魔導書。前一輪抽樣漏掉帽簷開縫，不能以當時的動畫 PASS 代表接縫驗收通過。

本輪在帽簷後方補內襯，補齊肩袖到握手、袍內到靴口的重疊，保留帽尖彎折、杖叉、雙靴之間的刻意留白。沿用 B 造型、21 色、人物尺寸與四方向六格走路。

本體圖集 `mage_atlas.png` 已移除武器與握持手；`mage_hand_atlas.png` 是手與袖口覆蓋層，`mage_staff.png` 是獨立法杖。遊戲使用 `HeldWeapon` 節點，`WeaponVisual` 資源指定貼圖、握點及可選光源；預設是 `assets/weapons/amber_staff.tres`。`Player.equip_weapon(resource)` 替換外觀，傳 `null` 卸下。武器在角色前、手指後，三層同步鏡像與俯角補償。武器光跟隨自身發光位置；完整待機參考 `mage_idle.png` 保留。

| 交付 | 驗證狀態 |
| --- | --- |
| 30 格接縫與拆層 | PASS。`character_layers_test.gd` 126 項直接檢查輸出 PNG：帽髮交界、封閉透明孔、身體連通、袖手接合及拆層色票。原圖 13 個姿勢的帽髮檢查帶共有 96 個透明像素，修補後 30 格均為 0；複審發現的兩個袍靴單像素孔也已修正。 |
| 換裝與握點 | PASS。角色回歸 93 項，含原法杖、16×12 測試書本、卸下與重新裝備；逐一核對 30 姿勢 × 兩種鏡像 × 0°／33°／55° 下的握點與發光位置。書本是測試圖，不是正式素材。 |
| 回歸 | PASS。接縫 126、角色 93、場景 292、HUD 19、光點 13、元素邏輯 19，共 562 項。 |
| 真實畫面與動態 | PASS（錄製與逐格檢視）。`tools/capture.sh` 產出四時段、滿佇列與夜間施法六張新圖，均已實際檢視。另以真實主場景和 `move_input` 錄製 150 格、約 6.3 秒，檢視其中 34 種姿勢／方向組合及前景遮擋；帽髮接縫與握杖正常。[實際遊戲動態](screenshots/mage_motion.webp)・[修補前後](screenshots/mage_seams_comparison.png)・[30 格合成圖集](screenshots/mage_motion_sheet.png)。操作手感與手機實機 NOT RUN。 |
| 正式魔導書素材／戰鬥差異 | NOT RUN。本輪建立可替換外觀介面；正式魔導書造型、攻擊與技能規則尚未製作。 |

## 角色畫面修正（2026-11-19，納入本版）

接手時已有俯角補償、補光與腳步的未提交修改。本輪依 Harvey 指示完成修正，並依他選定的「保留四方向、6 格走路」重做動畫。紙片以腳底為軸垂直拉長 1/cos(pitch)，水平像素保留 1.20/32 公尺。33° 時垂直倍率約 1.192，站立紙片高約 1.97 公尺，中心投影等效高度約 1.65 公尺。俯角每幀由 `main.gd` 傳入，調整後杖光立即重新定位。透視與螢幕取樣仍需實際看圖。

補光為 0.3。正面、背面與側面統一按水平朝向鏡像，方向正規化後水平分量超過 0.12 才切換左右。圖集是 10 欄 × 3 列，每列 3 個呼吸姿勢、1 格眨眼與 6 格跑步。呼吸週期 0.8 秒，每 3.2 秒眨眼。預設跑步 18 fps，步頻按實際位移速度調整，帽子與杖手比身體晚一格，衣襬與髮尾分開擺動。晶石、掌心與杖光共用每格位移資料。

| 交付 | 驗證狀態 |
| --- | --- |
| 俯角補償與補光 | PASS。實際透視投影測試涵蓋 0°、33°、55°，驗證像素比例、既定寬度、腳底接地與杖光。`tools/capture.sh` 四時段、滿佇列與夜間施法共六張截圖已產出並檢視。 |
| 左右翻面 | PASS。涵蓋淺左下、左上、側身、低幅度搖桿與垂直附近遲滯，另驗證往左走時朝右下瞄準。 |
| 回歸 | PASS。角色 81、元素邏輯 19、光點 13、HUD 19、場景 290，共 422 項。 |
| 跑步與像素素材 | PASS。30 格逐格驗證透明邊界、21 色、雙靴間隙、接地與騰空姿勢、握杖及光源位置。杖頭選擇性深色收邊、眼睫、領結與靴邊已細修。 |
| 實際動態 | PASS（錄製與逐格檢視）。以真實主場景和 `move_input` 錄下 150 張畫面，包括四格待機和每個跑步段的六個姿勢，移動時保留地面作接地參考。[村莊動態](screenshots/mage_motion.webp)・[30 格圖集](screenshots/mage_motion_sheet.png)・[前後截圖](screenshots/mage_motion_comparison.png)。前後截圖的舊畫面在眨眼格，供對照高度與接地。Harvey 操作手感驗收 NOT RUN。 |


## B 版角色與建築比例（2026-11-18）

Harvey 確認 B 版造型，要求人物相對建築再大一點。以角色腳底為基準將遊戲中的法師等比例放大 20%，待機從帽頂到鞋底由 1.375 m 增為 1.65 m。角色圖格仍是 56×48，維持 B 的臉型、頭身比與 21 色；建築尺寸及遊戲鏡頭沿用原值。

| 交付 | 驗證狀態 |
| --- | --- |
| 角色與門窗的相對尺寸 | PASS。用同一個村莊站位、鏡頭與裁切位置並排檢視白天截圖，兩版腳底、門窗位置對齊。[放大前後對照](screenshots/mage_b_village_scale.png) |
| 遊戲畫面與回歸 | PASS。實際看過四時段、滿佇列、夜間施法共六張截圖。角色 45、光點 13、HUD 19、場景 288、元素邏輯 19、網格 15、截圖工具 6，合計 405 項通過。手機實機 NOT RUN。 |
| 美術 harness | PASS。AGENTS.md 與 CLAUDE.md 均連到 [B 版規格](harness/MAGE_B.md)，已逐字比對原始生成 prompt 並核對三張輸入圖的順序。 |

## 角色重設草稿（2026-11-18）

Harvey 提供的風格說明含較修長與極 Q 兩種比例，並要求「兩種都生成，將共同點捏合」。本輪使用內建 ImageGen 分別生成 A、B，再以兩張實際輸出與 CQ 原始法師參考生成 C；三版均保留黑短鮑伯、紫帽紫袍、酒紅點綴及大型琥珀法杖。A 著重肩腰、袍身與雙腿；B 著重大頭方圓臉與短軀幹；C 保留 B 的簡潔五官，加入 A 的腰線、衣襬、靴子層次。法杖立於身旁，手掌覆在杖柄前方，握點上下均可見杖身。

| 交付 | 驗證狀態 |
| --- | --- |
| 三張透明造型草稿 | PASS（產圖與人工檢視）。[A 修長 Q 版](reference/characters/mage_variants/a_tall.png)・[B 極致 Q 版](reference/characters/mage_variants/b_chibi.png)・[C 融合版](reference/characters/mage_variants/c_fused.png)。生成圖不是精確原生像素圖集，提示詞中的頭身比與色數只是生成目標，未宣稱輸出已精確符合。 |
| 等高比較圖 | PASS（產圖與人工檢視）。[三版並排](reference/characters/mage_variants/comparison.png) 為 1500×650。用 alpha ≥128 的可見輪廓對齊總高度，保持各圖長寬比與 nearest 取樣；微弱透明邊緣仍完整繪出。臉、帽子、袍身、雙靴與握杖可一起比較。 |
| 參考造型偏好 | PASS。Harvey 從三張草稿中貼回 B「極致 Q 版」，表示這個比較好。遊戲圖集按 B 轉製；實際遊戲造型的主觀驗收另記。 |
| B 版遊戲圖集 | PASS。正面依 B 原稿轉為原生像素，背面與側面共用帽子、握杖與腳底基準。每格 56×48，站立可見高 44 px，保留既有 21 個不透明色。去帽顱頂至下巴為 14 px，下巴至鞋底為 13 px。 |
| 動畫與杖光 | PASS。角色測試 45 項通過。包括三方向共 18 格的姿勢、掌心上下的杖柄、腳底位置與四面向的晶石光源。另跑元素光點 12 項、場景規則 288 項，全部通過。 |
| Godot 視窗 | PASS。已執行 `tools/capture.sh` 並檢視村莊晨、日、昏、夜與元素滿載、夜間施放共六張截圖。[原稿、原生像素與遊戲截圖對照](screenshots/mage_b_comparison.png) |
| B 版遊戲造型 | PASS。Harvey 看過遊戲對照後肯定角色造型，要求調整與建築的相對大小。實玩手感 NOT RUN。 |

B 版完整提示詞收於[角色美術 harness](harness/MAGE_B.md)，A、C 兩稿則在[草稿提示詞索引](reference/characters/mage_variants/prompts.txt)。參考草稿放在受 `docs/.gdignore` 排除的目錄。

## 第四輪角色與元素顯示（2026-11-18）

Harvey 選定黑色齊瀏海短鮑伯、深紫法袍與大武器。前兩次稿件的臉、帽子與身體比例均未獲接受。本次先依使用者提供的遊戲圖量出露臉輪廓與帽簷、身軀的相對位置，再重建角色。原始生成稿只作髮型參考。[黑色短鮑伯](reference/characters/violet_mage_concept.png)

| 拆解部位 | 素材讀值與重畫依據 |
| --- | --- |
| 露臉 | 白髮參考的眼頰寬約 20 個來源像素、頷底約 16；尖帽法師約 17 與 13。近眼較寬，額頭只從瀏海間露出窄縫，嘴寬而低。[原圖](reference/characters/cq_face_proportions.png)・[判讀圖](reference/characters/cq_face_measurement.png) |
| 帽子 | 女巫左簷約在 (25, 61)，右端約在 (93, 45)，由左下往右上約 13°。中段壓住近側鬢髮，額側形成轉折，右端翻起露出帽底。[原圖](reference/characters/cq_mage_proportions.png) |
| 身體 | 女巫下巴約 y70，領口 y71–74，肩袖 y75–79，衣襬在 y88 平止。圖中鞋形無法獨立量測。重畫時，緊接下巴的窄領、斜肩和袍尾各自保留可辨認的形狀。[帽子與身體判讀圖](reference/characters/cq_hat_body_measurement.png) |
| 二頭身 | 原始需求明寫「2頭身像素腳色」。先前只對齊帽冠和衣襬，導致下巴到腳底只剩 11px，Harvey 指出身體太矮。最新畫稿改以去帽人偶的顱頂、下巴、腳底分別量兩段。[原始需求圖](reference/round1_brief.png) |

<details>
<summary>髮型參考的 ImageGen 提示詞</summary>

One original full body playable chibi mage sprite, facing slightly right toward viewer. Use the three supplied images exclusively as haircut references: black chin-length inward-curving bob with clear blunt slightly parted bangs, both framing cheeks. Classic very wide deep violet pointed witch hat, bent tip, antique gold small diamond buckle and a wine ribbon, matching deep violet flared robe with large sleeves and worn boots, small old wood wand with amber tip. Make a charming, confident, deliberately super-deformed pixel-art RPG adventurer, 1.8 heads tall including a generous face, tiny compact body, stout, dot eyes, single pixels of blush. Chunky expressive intentional clusters you could really draw on a tiny 56x48 grid, limited rich palette, nearest-neighbour pixel grid. Single small character enlarged to fill the picture on transparent background. No UI, text, shadow, guides or scenery. Aim for the appeal and bold silhouettes of high-quality Crusaders Quest pixel characters but an original character design.

</details>

| 第四輪交付 | 驗證狀態 |
| --- | --- |
| 前兩版造型 | FAIL。Harvey 指出臉形、帽子與身體比例都未到位，兩版均已撤換。 |
| 接手重畫後的遊戲圖集 | PASS（素材規格）。18 格、21 個不透明色，alpha 僅 0／255。正面眼頰 14px、頷底 11px（79%），近／遠眼寬 4／2px、眼距 9px。去帽顱頂 y14、下巴 y30、腳底 y46，按像素行中心量得頭長 16px、身長 16px。衣襬提高，靴底分成兩段。角色與動畫回歸共 37 項通過。[兩頭身實測圖](screenshots/iteration4_mage_body_check.png)・[角色對照，左為參考、右為遊戲圖集](screenshots/iteration4_mage_comparison.png) |
| 元素鍵 | PASS。水滴、火焰、閃電與雪花四種像素圖示都有對應觸控回歸，HUD 共 19 項通過。 |
| 環繞光點 | PASS。空佇列、重複元素、滿載、水火融合、移動跟隨、施放與清空共 12 項通過；取消瞄準保留光點另由 HUD 操作測試驗證。 |
| 遊戲視窗 | PASS。實際檢視村莊晨／日／昏／夜、白天滿佇列及夜間施法，共 6 張。另以遊戲鏡頭錄下水火融合、補入其他元素與施放。[四元素 HUD](screenshots/iteration4_day_elements.png)・[環繞動畫](screenshots/iteration4_mage_orbit.webp) |
| 造型驗收 | FAIL。Harvey 看過二頭身版本後仍認為缺少 Crusaders Quest 風格，要求先提供同高度的整體對照，並指出武器握持不清楚。目前帽冠偏扁，手掌、杖柄與袖口連成橫線，包握輪廓待重畫。 |
| 手機實機 | NOT RUN。尚無 Android 實機幀時間或觸控手感量測。 |

第四輪回歸合計 396 PASS、0 FAIL（19 邏輯、19 HUD、12 光點、37 角色、288 場景、15 網格、6 截圖腳本）。

## 0. 第三輪（2026-11-17 下午）

目標：保證之後的場景跟村莊風格一致，而且是測試會擋，不只是寫在文件裡；同時把明顯偏離村莊的雪原、地下城修掉。角色、角色產生器與 34 色盤都沒動。

| 項目 | 做了什麼 | 驗證 |
| --- | --- | --- |
| 基準 | HANDOFF 第 6 節全部實跑 | PASS：19／17／29／40／15／6 = 126 |
| 風格自動檢查 | `style_test.gd` 會把 `Scenes.LIST` 每個場景在未合併網格的狀態下建出來，逐節點檢查 A1、A2、A3、A6、A7、A8、A10、A11，並靜態掃描場景檔與 shader。規則表在 BLUEPRINT 第 8 節 | PASS：288 項。改完當下抓到地下城 6 項 FAIL（體積霧 0.03、火盆霧能量 0.6），修正後歸零 |
| 地下城 | 霧 0.03 → 0.01（先 A/B 確認是主因）；出生點移到大廳中央；地板改錯縫大小石板；加正門鐵柵、蠟燭、吊鏈、石棺、水窪、牆苔、碎石；前排火盆移到玩家兩側；銅金屬度 0.75 → 0.35；水色調亮；蝙蝠只在大廳內飛 | 前後對照：`iteration3_dungeon_before.png` → `iteration3_dungeon_day.png`／`_night.png`，看過 |
| 雪原 | 新增霜枯草圖集 `grass_tuft_frost`，草依雜訊成叢；積雪針葉樹改成層層同向，每層一圈雪；裂谷加積雪岩架，谷底抬到 5.5 公尺深，放結冰溪流、雪堆、石頭；雪堆改成錯位的低矮雪丘 | `iteration3_snow_day.png`、`iteration3_snow_chasm.png`，看過 |
| 點光源陰影 | 開陰影的路燈、營火、火盆改用雙拋物面陰影（2 面，立方體是 6 面） | 實際繪製 draw call 見下表。看得到的差異：路燈正下方原本被燈罩底板擋出的暗圈消失，地上多一圈暖光（`iteration3_village_night.png`），請 Harvey 確認 |
| 一致性總表 | `tools/contact_sheet.gd` 把 4 場景 × 4 時段排成一張，並印出亮度數字 | `iteration3_contact_sheet.png`，看過 |
| 文件 | BLUEPRINT 新增第 8 節場景守則、第 9 節角色守則 | 文件一致性自查 |

最終 draw call（Apple M4、1600×900、無 HUD，存圖後實際繪製讀值，晨／日／昏／夜）：

| 場景 | 第三輪前 | 第三輪後 |
| --- | --- | --- |
| 村莊 | 397／375／916／873 | 298／276／500／463 |
| 森林 | 399／381／676／664 | 327／306／418／408 |
| 雪原 | 298／284／431／416 | 225／211／279／259 |
| 地下城 | 日 584、夜 687（加細節前） | 540／515／517／530 |

「第三輪前」是雙拋物面之前在同一台機器拍的。地下城細節加完、陰影還是立方體時，四個時段是 883／866／846／861。這些都是 draw call，**不是 FPS**，手機實機仍 NOT RUN。

## 1. 本輪接手與使用者決定

- 接手時沒有 commit；主程式仍引用已刪除的 `VillageWorld`／`Layout`，無法啟動。已接上現有 `Scenes → SceneDef → GameWorld`，保留前一輪已寫的四場景與原始參考圖。
- GitHub repo 名稱確定為 `elemental-hd2d-godot`，遠端為 `https://github.com/wuharry/elemental-hd2d-godot.git`。
- 第二輪曾使用銀髮書騎士與 34 色色盤。第四輪依 Harvey 的新參考更換主角，現用黑短髮法師，後續細修仍限制色數。
- 玩法「草案」「待定」維持原狀，本輪沒有決定護盾、副手、配方、傷害或多人規則。

## 2. 操作與畫面

| 操作 | 觸控 | 鍵盤 |
| --- | --- | --- |
| 移動 | 左搖桿 | WASD |
| 加入元素 | 輕點水／火／雷／冰 | 1、2、3、4 |
| 融合最後兩格（原有草案） | 融合鍵 | F |
| 施放 | 右搖桿推外圈放開；拉回內圈放開則取消 | 空白鍵 |
| 切換時段 | 右上角晨／日／昏／夜 | F1–F4；T 下一個 |
| 切換村莊季節 | 右上角春／夏／秋／冬 | F9–F12；G 下一個 |
| 切換晴雨天氣 | 右上角晴／雨 | R |
| 切換展示場景 | 尚無觸控選單 | F5 村莊、F6 森林、F7 雪原、F8 地下城 |

也可用 `godot --path . -- --scene=forest` 直接開指定場景。這些是場景與操作原型，不是已完成關卡。

各輪場景驗收圖保留在 [screenshots/](screenshots/)。`iteration2_` 與 `iteration3_` 的場景截圖記錄當時版本。執行截圖工具會將新圖與日誌寫到 `test_output/`。

## 3. 第二、三輪進度與驗證

| 區塊 | 實際完成範圍 | 驗證 |
| --- | --- | --- |
| 專案組裝 | 修復舊類別引用、場景載入與 F5–F8 切換；清掉舊場景法術、重設出生點與鏡頭 | PASS：`style_test.gd` 組裝段 40 項（第三輪擴充為 288 項，見第 0 節） |
| 世界素材 | 重產原有材質，補齊雪、冰、石板、磚及法線圖，共 34 張 | PASS：生成、匯入與四場景截圖 |
| 角色造型 | 原創銀髮書騎士；56×48 圖格、可見高 44px、32px/m；34 色固定色盤 | PASS：Harvey 確認方向；圖集與色盤檢查 |
| 角色動畫 | 正／背／側各 2 格待機與 4 格走路，左側鏡像；瞄準優先、停步保留方向、撞牆不踏步、施法不重置步伐 | PASS：29 項動畫／色票回歸；整體遊玩手感 NOT RUN（待 Harvey 實玩） |
| 四場景 | 村莊、森林河谷、雪原吊橋、地下城大廳均可開啟 | PASS：實際開視窗截圖看過；不是關卡玩法驗收 |
| 四時段 | 基底與各場景覆寫集中在 `TimeOfDay.PRESETS`；切回村莊不殘留地下城光影 | PASS：時段／切場回歸；四時段與夜間施法截圖實際看過 |
| 樹冠遮擋 | 鏡頭至角色間的樹葉做像素格鏤空，保留深度與完整陰影 | PASS：`--pos=-13,3.1` 開／關對照看過；逐棵樹巡查 NOT RUN |
| 靜態網格 | 64m 中心對齊分區，保留原始材質座標／法線／切線／風動中心；碰撞與動態子樹保持原狀 | PASS：15 項幾何資料回歸與批次前後看圖；800 draw call 目標：第三輪改雙拋物面陰影後，四場景四時段全部 PASS（最高 540） |
| 零能量燈 | 完全熄滅的路燈不提交陰影；過場亮起立即恢復 | PASS：日間與黃昏過場回歸 |
| 元素佇列與融合 | 保留既有規則 | PASS：19 項 |
| HUD | 雙搖桿、四元素鍵、融合鍵；補同時移動與反向瞄準、釋放／resize 輸入清理 | PASS：17 項 |
| 截圖工具 | 檢查 Godot 退出碼、錯誤日誌、新圖、缺圖、逾時與不合法檔名；互斥執行避免覆蓋驗收 | PASS：6 項 shell 回歸；實際產圖 |
| 法術 | 仍是帶光元素彈預覽，沒有傷害或環境反應 | PASS：原有操作路徑；正式戰鬥未做 |

第二輪結束時合計 126 PASS。第三輪結束後合計 **374 PASS、0 FAIL**（19 邏輯 + 17 HUD + 29 角色 + 288 場景風格 + 15 網格 + 6 截圖腳本）。

效能測量環境：Apple M4、1600×900、Metal／Forward+、無 HUD。第二輪：村莊最初約 4,276 draw calls，合併網格後日間 374、夜間 895；`--no-batching` 日間 3,293，合併約少 89%。第三輪把點光源陰影改成雙拋物面，夜間降到 463，四場景四時段都在 800 以下（第 0 節表格）。陰影沒有關掉，只換了模式。粒子、視角、HUD 都會改變呼叫數。

可比較的實玩 FPS 與手機實機 **NOT RUN**：macOS 視窗被遮住時可能停止繪圖，但 process loop 仍跑；因此截圖日誌的 `steady process cadence` 不代表 GPU FPS，也不能據此宣稱幀率提升。正式驗收應前景實玩並量測 frame time。

## 4. 尚未完成與限制

- **手機降級方案／Android 實機：NOT RUN**。仍是 Forward+，還沒有 Mobile renderer 的光影降級、實機 30fps 驗證。
- **完整遊玩流暢度：NOT RUN**。角色動畫與觸控邏輯有自動測試；鏡頭、風、粒子及操作感仍需 Harvey 實玩。
- 樹冠鏤空不是全場物件透視；樹幹仍是實體，房屋遮擋尚未做，所有樹位逐棵巡查未做。
- 地下城、雪原只看過開場位置與裂谷一個視角；整張地圖逐區巡查 NOT RUN。地下城的蝙蝠在近景是小黑方塊，還沒做翅膀細節。
- 風格自動檢查管得到規則與數值範圍，管不到「好不好看」：構圖（S10）、細節密度（S11）仍要看圖。
- 半透明水已使用局部快取反射；不反射角色紙片，沒有逐幀平面鏡射，手機實機成本尚未驗證。
- 三個快捷槽仍只有外觀；長按護盾、副手輕點仍是提示，配方對應法術未定。
- 敵人、傷害、環境狀態、友傷、救助／復活、多人未開始。
- Threads 影片連結仍無法取得內容；本輪依 Harvey 提供與 repo 內的圖像參考，沒有宣稱看過影片。

## 5. 下一步

1. Harvey 實玩 B 版法師，確認一般鏡頭下的剪影、四方向移動與光點可讀性。細修沿用既有 21 色。
2. 做 Mobile renderer 降級，並在手機上量 frame time。draw call 已經壓到 800 以下，但這不代表手機跑得動；不得靠關掉有光燈具或陰影來達標。
3. Android 實機與四時段截圖驗收；沒有裝置就寫 NOT RUN。
4. 玩法草案由 Harvey 拍板後，才接敵人假人、傷害與環境互動；不要自己決定待定規則。

## 6. 驗收指令

```bash
cd /Users/harvey/repo/elemental-hd2d-godot
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/hud_input_test.gd
godot --headless --path . --script res://tests/player_animation_test.gd
godot --headless --path . --script res://tests/character_layers_test.gd
godot --headless --path . --script res://tests/element_orbit_test.gd
godot --headless --path . --script res://tests/style_test.gd
godot --headless --path . --script res://tests/mesh_batch_test.gd
godot --headless --path . --script res://tests/water_reflection_test.gd
godot --headless --path . --script res://tests/season_weather_lighting_test.gd
zsh tests/capture_test.sh
tools/capture.sh
tools/capture.sh --nohud --weather=rain --shots=day,dusk,night --tag=rain_v2
tools/capture.sh --nohud --season=spring --shots=day,dusk --tag=spring_v2
tools/capture.sh --nohud --season=autumn --shots=day,dusk --tag=autumn_v2
tools/capture.sh --nohud --season=winter --shots=day,night --tag=winter_v2
for s in village forest snow dungeon; do tools/capture.sh --scene=$s --nohud --tag=$s; done
godot --headless --path . --script res://tools/contact_sheet.gd   # 4 場景 × 4 時段總表，打開 test_output/contact_sheet.png 看
tools/capture.sh --nohud --shots=day,dusk --tag=clean
tools/capture.sh --nohud --pos=-7,4 --shots=day --tag=pond
tools/capture.sh --nohud --pos=-7,10.8 --tag=water_final_pond
tools/capture.sh --scene=forest --nohud --pos=1.5,3 --tag=water_final_forest
tools/capture.sh --scene=dungeon --nohud --pos=-4,6 --tag=water_final_dungeon
tools/capture.sh --scene=forest --nohud --shots=day --tag=forest
tools/capture.sh --scene=snow --nohud --shots=day --tag=snow
tools/capture.sh --scene=dungeon --nohud --shots=day --tag=dungeon
tools/capture.sh --nohud --pos=-13,3.1 --shots=day --tag=occlusion_on
tools/capture.sh --nohud --pos=-13,3.1 --shots=day --tag=occlusion_off --no-reveal
```

產圖後必須打開 PNG 看。`--no-batching` 可比較未合併的幾何；`--time=night` 可單獨量夜間。`warmup` 是前 150 個 process frame，`steady process cadence` 另量後續 120 個 process frame，**都不是 GPU FPS benchmark**；`rendered draw calls` 則在主動繪製並讀回 PNG 後記錄。`--headless` 不能跑畫面驗收。截圖腳本同時間只能跑一個，失敗不會把舊圖當新成果。

## 7. 修改位置

| 想改什麼 | 修改位置 |
| --- | --- |
| 場景資料與擺放 | `src/world/scenes/*_scene.gd` |
| 新場景登錄、共用路徑規則 | `scenes.gd`、`scene_def.gd`；守則見 BLUEPRINT 第 8 節 |
| 房屋、樹、道具、橋 | `house_builder.gd`、`tree_builder.gd`、`prop_builder.gd`、`set_pieces.gd` |
| 所有場景的四時段／四季／雨天光影 | `time_of_day.gd` 的 `PRESETS`（含 `scene_overrides`、`season_overrides`、`weather_overrides`） |
| 半透明水、反射與河床 | `water.gdshader`、`water_surface.gd`、`water_reflection.gd`、`river_bed.gd`；池底在 `PropBuilder.pond()` |
| 貼圖與角色（含 3D 法線／材質圖） | `tools/gen_textures.gd`、`tools/gen_character.gd`；重跑後匯入 |
| 角色動畫／瞄準／3D 輪廓光 | `src/player/player.gd`、`shaders/pixel_character.gdshader` |
| 手持武器外觀與握點 | `src/player/held_weapon.gd`、`weapon_visual.gd`、`assets/weapons/amber_staff.tres` |
| 元素小靈與元素圖示 | `src/player/element_orbit.gd`、`shaders/element_wisp.gdshader`、`tools/gen_element_icons.gd` |
| 法術粒子、光束、命中與鏡頭震動 | `src/world/spell_fx.gd`（配方）、`shaders/fx_particle.gdshader`（形狀）、`spell_runtime.gd`（何時發）、`camera_rig.gd` 的 `shake()` |
| 鏡頭／樹冠鏤空 | `camera_rig.gd`、`shaders/foliage_reveal.gdshaderinc` |
| 網格合併 | `mesh_batcher.gd`、`mats.gd`、`batched_triplanar.gdshader`、`foliage_block.gdshader` |
| 操作版面 | `src/ui/hud.gd` 的 `_layout()` |
| 融合規則 | `src/combat/`（先確認 Harvey 已定規則） |

## 8. 保留的踩坑紀錄

- 體積霧與很多暖色點光源會一起過曝。暖燈 `light_volumetric_fog_energy` 約 0.4–0.5；調色先看黃昏，不要拿全局曝光補單一光源。
- 角色在算繪層 2，跟隨角色的武器光排除層 2，另用補光照角色，避免洗白。
- 窗戶發光太高會糊掉窗格，現有值最高 2.8。亮度優先從既有 PRESETS 與 glow 調整。
- `Input.parse_input_event` 用視窗像素座標；測試先以 `root.get_final_transform()` 轉換。`unproject_position` 已是畫布座標，不要再乘縮放。
- `.uid`／`.import`／`.godot/` 由引擎管理。非遊戲圖資料夾保留 `.gdignore`。
- 只有 `--editor --import --quit` 成功不代表動態載入的場景能編譯；本輪在森林首次執行時抓到 `set_pieces.gd` 的型別推導錯誤。四場景測試與實際截圖都要跑。
- 合併網格若只變換頂點，會破壞 local triplanar 與風動相位。使用 CUSTOM 欄位保留來源資料；斜屋頂法線的高次方混合必須正規化，不能用過大的 epsilon 把屋頂壓黑。
- 能量為零的燈在此 renderer 仍會消耗陰影繪製，完全熄滅時隱藏並在亮起時恢復；不影響獨立營火光。
- macOS 視窗被遮住時 `frame_post_draw` 可能不再發出；本輪重現過等待卡住。存 PNG 時在主執行緒主動 `force_sync()`／`force_draw(false)`，再讀回影像；外層仍有逾時與新圖檢查。
- 第三輪：暗場景先查霧再調燈；高金屬度在黑天空下變黑；錯層 45° 的雪片只露四角；裂谷太深被霧吃成灰；點光源陰影用雙拋物面。細節見 BLUEPRINT 第 8 節。
- GDScript 在 `for side in [-1, 1]` 這種無型別迴圈裡用 `:=` 推導會解析失敗，整個場景載不進來（雪原第三輪踩過）。迴圈變數寫 `for side: int in ...`，或結果寫明型別。`--editor --import` 不一定會先抓到，要跑 `style_test.gd`。
