# 星潮小法師 · 3D 試衣間與森林動作展示

## 在實際森林試玩黑短髮巫師

雙擊 [wizard_windows.cmd](wizard_windows.cmd) 以黑短髮巫師進入森林，或用 [shadow_windows.cmd](shadow_windows.cmd) 試玩影武者。這兩個入口使用原本的主場景、敵人、地圖和戰鬥。一般啟動仍是像素版，試玩不讀寫進度。

小法師只有一種畫風：三渲二動漫版（臉、頭髮和著色在 [tools/anime_mage](../anime_mage/)）。原本的臉和側臉版已在 2026-12-28 移除，同一天重做了臉的輪廓，表情沒有動。看[臉型調整前後](../../test_output/compare_face_shape.png)、[和更早的臉對照](../../test_output/compare_faces.png)、[人物和場景的比例](../../test_output/compare_scale.png)與[所有造型](../../test_output/compare_looks.png)。`test_output/` 裡更早的圖片和影片都是舊臉、舊身高。

連按兩次 J 看臉，按一次方向鍵轉到斜側面。按 H 可在同一角度比較服裝，當前臉型和表情不會重設。巫師有紫菱法袍、楓林旅裝和雲汐禮裙，影武者有月牙夜行和赤翎。

| 按鍵 | 動作 |
| --- | --- |
| J | 循環切換遊戲鏡頭、全身和臉部。近拍從正面開始，移動或施法會切回全身，接回原本的瞄準方向 |
| ←、→ | 臉部近拍每次轉 45°，連按兩次轉到正側面。遊戲瞄準方向不變 |
| B | 換臉型：標準（開場）、圓潤、俐落。身形和脖子不變 |
| H | 循環試穿目前職業的造型。重新開啟試玩時回到第一套 |
| P | 切換 3D 與原本的像素外觀，主角和軟泥一起換。正在進行的翻滾和投擲會沿原軌跡完成 |
| WASD、Ctrl | 按住 Ctrl 配合 WASD 慢走，放開 Ctrl 加速跑。兩個 3D 職業都能使用 |
| 2、空白鍵 | 巫師選火、施放 |
| C、空白鍵、Shift 或 4 | 影武者切換潛行、普攻、向移動方向肩滾 |
| Q、F | 影武者按住托起發條鼠或煙幕瓶，放開投出。可拖曳畫面上的道具鍵指定落點 |
| Z、X、Tab | 購買後可用手裡劍、飛鏢。Tab 輪替已買的鏢種 |
| K | 預覽翻滾。移動時按 K 可邊走邊滾，沒有額外位移和無敵時間 |

潮汐軟泥（史萊姆）在這兩個入口也是三渲二 3D，和人物用同一套明暗與描線。看[像素與 3D 對照](../../test_output/compare_slime.png)、[表情與狀態](../../test_output/compare_slime_states.png)和 [16 秒動態](../../test_output/slime_motion.mp4)。往森林東邊走就會遇到兩隻：起疑時踮高張望，追人時皺眉跳過來，咬之前先往後縮，挨打會擠成 > <。用冰凍住牠，腳邊會長出一圈冰晶；水加土裹泥，再用火就石化；打倒後癱成一灘水。其他怪物目前仍是像素紙片。

連按兩次 J 後靜待幾秒，看巫師先挪開視線，再微微偏頭。連按兩次 ← 或兩次 →看正側面，用 B 比較臉型。退回全身鏡頭後施法，眉眼先壓低，出手時嘴唇分開，下巴跟著後移。影武者待機時的笑意更淡。

下方的 `--tag=wizard_light` 指令會拍 25 張，前四排各為晨、日、昏、夜，最後一排同步轉動人和鏡頭。它檢查順光和側光時兩頰亮度一致、背光時遠側臉頰有影子且左右會換邊、夜間脖子不比臉亮。黃昏的太陽在側後方，遠側臉頰本來就較暗。這些檢查使用實窗，圖檔只留在本機。

按一次 J 後，慢走再放開方向鍵，看鞋跟接地、前掌推進，停下時另一隻腳先收回。急轉時帽帶和髮尾會比頭晚一點停。影武者按 Q 拿出發條鼠，眼神會短暫落到掌心，手先向前送、手指再鬆開。試著改用 F 或 Z 比較扣住瓶頸與扶住手裡劍外緣的姿勢。肩滾時刀刃收在前臂外側，起身可聽見一次較沉的落腳聲。巫師的 K 是原地動作展示，收杖方式與短刀不同。

按一次 J 看全身，在林間、橋上或營火旁停下約兩秒。巫師會先換重心、環顧，再依位置和天氣做動作。有時左手會托起一顆琥珀星，視線跟著星光回到掌心。連續看完兩輪普通待機後，下一輪一定會出現星光。移動、瞄準、施法或翻滾可隨時打斷。臉部近拍暫停這串動作，方便比較髮尾回彈和側臉。

```powershell
godot --path . --script res://tools/tide_mage/wizard_game.gd -- --dev --scene=forest
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_test.gd -- --dev --scene=forest
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_steps_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_ground_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_glove_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_trail_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_hair_motion_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_polish_test.gd
godot --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_contacts_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/player_motion_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/weapon_motion_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/field_gadgets_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/anime_mage/slime_test.gd -- --dev --scene=forest
godot --headless --path . --fixed-fps 60 --script res://tools/anime_mage/slime_neutral_test.gd -- --dev --scene=forest
godot --path . --resolution 1000x563 --fixed-fps 60 --script res://tools/anime_mage/slime_sheet.gd
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/wizard_capture.gd -- --dev --scene=forest --season=summer --time=day
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/wizard_capture.gd -- --dev --scene=forest --season=summer --time=day --tag=wizard_light
godot --path . --resolution 1600x900 --fixed-fps 30 --write-movie test_output/wiz_final.avi --script res://tools/tide_mage/wizard_capture.gd -- --dev --scene=forest --season=summer --time=day --tag=wizard_film
```

### 改軟泥的外觀

都在 [tools/anime_mage](../anime_mage/)。外形在 `slime_shape.gd`，改完要重跑一次才會更新 `slime_body.res`。顏色、五官、泥和石化在 `anime_slime.gdshader`，壓扁與擺動在 `slime_jelly.gdshaderinc`（身體和描線共用），表情和彈性在 `anime_slime.gd`，冰晶在 `slime_ice.gd`。`slime_layer.gd` 只讀怪物的狀態，不改玩法，`slime_neutral_test.gd` 會比對開關 3D 前後怪物的行動和數值是否相同。改完用 `slime_sheet.gd` 出圖看。

```powershell
godot --headless --path . --script res://tools/anime_mage/slime_shape.gd
```

## 獨立試衣間

在這台電腦雙擊 [play_windows.cmd](play_windows.cmd)。進入夏日森林後會直接看到試衣間。按「見習套裝」可回到穿訓練服的基礎造型，按「月潮套裝」可換回海霧長髮、月潮紗衣、流羽輕靴和星軌長杖。巡星禮服、馬尾、軍帽和緋紅圍巾仍可逐項選取。各套共用身體與活動關節，身高和森林裡的巫師相同。

其他電腦可設定 GODOT_BIN 指向 Godot 4.7.2，或在本專案根目錄執行以下指令。

```powershell
godot --path . --script res://tools/tide_mage/play.gd
```

## 臉型和身材比例

按 `B` 換墨藍短髮，再按 `F` 近拍，按 `9` 或點「臉型」左右箭頭切換標準（預設）、圓潤、俐落。按住滑鼠右鍵轉到側面，最容易看出下巴的差別。收起試衣間也能按 `9`。臉型只保留到這次試玩結束。

三種臉型共用鼻樑、額頭和後腦，臉寬相同，只差腮的寬度、下巴長短和眼睛開合。森林和試衣間用同一套標準：

| 項目 | 數值 |
| --- | --- |
| 身高 | 1.45 公尺（不含帽子），戴巫師帽 1.65 公尺，和像素主角一樣高 |
| 身形 | 約 5.8 頭身，腿長占 53% |
| 臉 | 眼線在頭高的 38–39%，眼線到下巴 0.59–0.61 個臉寬，嘴在眼線到下巴的 63–65%，兩眼相隔 0.70–0.73 個眼寬 |
| 場景對照 | 橋欄 0.85 公尺在腰臀之間，房門 1.5 公尺比人高，路燈 2.2 公尺 |

改臉的輪廓時只動 [anime_face.gd](../anime_mage/anime_face.gd) 開頭的表格，五官另外放在 `MOUTH`、`MIDLINE` 和 `FORMS` 的 `eye`：

- `WIDTH` 是正面的寬度，決定臉頰和下巴的弧度。`JAW` 和 `REAR` 是下顎線與後頸，看側面。
- `FRONT` 和 `POWER` 管斜側。轉到 50 度以上，最前面要是鼻尖。臉頰比鼻尖還前面，就是 `FRONT` 太大。臉面太窄或太圓，轉 40 度就看不到另一隻眼睛。
- 下巴太短，嘴會貼著頦尖，正面看是倒三角。`proportions.gd` 會檢查嘴的位置，範圍來自 [FACE_GUIDE.md](FACE_GUIDE.md) 的六份量測。
- 頭髮照 `SCALP` 往外疊，不看臉的寬度，改臉型不會動到髮型。

大小由 [hero.gd](hero.gd) 的 `SIZE` 決定，兩個入口共用，法杖和道具跟著縮放。改完跑 `proportions.gd`、`wizard_steps_test.gd`、`wizard_ground_test.gd` 和 `room_ground_test.gd`。

## 兩位人物的臉型與服裝轉台

調整臉型時先看[臉型基準與量法](FACE_GUIDE.md)。用 `face_range.gd` 檢查五官間距與下顎截面。`--snap --eyes` 會補拍斜側、另一側、半閉眼和閉眼，搭配正側面檢查眼線與下巴弧度。

雙擊 [atelier_windows.cmd](atelier_windows.cmd)。按 `1` 看坎蒂絲，按 `2` 看夜蘭。按 `F` 循環切換半身、臉部、全身，按住滑鼠左鍵或右鍵拖曳可環視，滾輪調整距離，按 `R` 回到原來的角度和縮放，`Esc` 離開。轉台上會眨眼，四肢維持定姿。要看走路、施法和翻滾請開小法師試衣間。

轉台的臉在 [features.gd](features.gd) 和 [portrait.gdshader](portrait.gdshader)，小法師改版後不再共用。兩位人物各自有膚色、眼神、嘴角和鼻唇至頦底的曲線設定，髮流細節由 [portrait_hair.gdshader](portrait_hair.gdshader) 控制，髮型與服裝則獨立在 [study_hair.gd](study_hair.gd)、[sun_costume.gd](sun_costume.gd) 和 [moon_costume.gd](moon_costume.gd)。造型依 Harvey 上傳的兩張截圖建模，服裝和背面另參考[坎蒂絲全身資料](https://www.hoyolab.com/article/10365181)及[夜蘭多角度圖](https://ol.3dmgame.com/gl/182697.html)。這些參考圖沒有打包進遊戲。

## 試穿和移動

| 按鍵 | 效果 |
| --- | --- |
| C | 開啟或關閉試衣間，按兩側箭頭逐項切換。穿戴選擇只存在本次試玩 |
| B | 一鍵換成臉型對照用的墨藍羽切短髮、自然表情、月潮紗衣、流羽輕靴和星軌長杖。點「月潮套裝」可換回霜銀長髮 |
| F 或點「臉部」 | 靜止時進出近拍。右鍵拖曳轉向、滾輪拉近或拉遠。鏡頭跟著頭部，暫時收起法杖。移動、翻滾、施法會離開近拍 |
| 1 ／ 2 ／ 3 | 髮型、髮色、表情。預設自然，正面平視、嘴巴閉合 |
| 4 ／ 5 ／ 6 ／ 7 ／ 8 | 軍帽、套裝、圍巾、靴子和法杖。關閉試衣間後數字鍵依然可用 |
| 9 | 臉型：標準、圓潤、俐落。換裝時保留目前選擇 |
| WASD 或方向鍵 | 相對於鏡頭走動，離開試衣間 |
| 空白鍵、滑鼠左鍵 | 朝前或點選地面施法。試衣間開啟時左鍵只用於選裝 |
| Shift | 朝移動方向翻滾，站定時朝前翻滾 |
| Tab、輕按右鍵 | 關閉試衣間後在近景與遊戲鏡頭之間切換 |
| 右鍵拖曳、滾輪 | 環視造型。關閉試衣間後可縮放 |
| T ／ R | 切換晨、日、昏、夜，或回到起點 |
| Esc | 依序退出近拍、收起試衣間、離開試作 |

## 結構與限制

- [hero.gd](hero.gd) 以頭、軀幹、四肢與握點組成分節關節。待機補償肩線斜度，雙手與雙腳用兩節肢體反解落點。翻滾時先收杖，離地高度照每套服裝量好的 `ROLL_LIFT` 表走，換身形或衣服後用 [room_ground_test.gd](room_ground_test.gd) 檢查。馬尾、羽飾、圍巾和衣尾用動作參數帶動，沒有布料模擬。翻滾收身最緊時，裙襬和披片仍會重疊。
- 臉在 [anime_face.gd](../anime_mage/anime_face.gd)：額頭、雙頰、下顎的截面、五官位置、三種表情、眨眼與施法時的眼神。短髮在 [anime_hair.gd](../anime_mage/anime_hair.gd)，試衣間三種髮型在 [anime_styles.gd](../anime_mage/anime_styles.gd)，軍帽、羽飾、飄帶和耳墜在 [coiffure.gd](coiffure.gd)。色票在 [anime_dress.gd](../anime_mage/anime_dress.gd)，兩階上色和描線在 [anime_toon.gdshader](../anime_mage/anime_toon.gdshader) 與 [anime_outline.gdshader](../anime_mage/anime_outline.gdshader)。
- [mantle.gd](mantle.gd) 製作月潮紗衣的高領、短裙、開衩袖與繡金披片。[apprentice.gd](apprentice.gd) 和 [outfit.gd](outfit.gd) 分別製作見習服和巡星服。袖子、胸口和裙襬隨服裝成套更換。圍巾獨立開關，長短靴與對應的長褲在 [boots.gd](boots.gd) 成組切換。為避免兩層服裝重疊，隱藏被取代的部件。
- [astrolabe.gd](astrolabe.gd) 的木芯短杖與星軌長杖共用掌心握點，星彈由當前杖頭射出。法術只有演出和音效，沒有傷害。展示用翻滾為 0.64 秒，最遠 2.5 公尺，受地形碰撞限制，沒有無敵判定。
- 試作直接載入遊戲的森林、鏡頭、日照、環境聲與碰撞地形。沒有啟動正式主選單、怪物、戰鬥、商店或存讀檔。全套造型和操作介面僅供原型比較。

## 重現驗收

轉台截圖預設七張，加上 `--eyes` 後每人共十一張。再加 `--turns` 補拍左右各 45°、75°、90°、103°，每人共十九張。檔名以 `--prefix` 指定。錄影以 1600×900 輸出，並排時各取中間 800×900，跳過開頭 0.4 秒。獨立執行鍵盤操作測試，避免其他視窗搶走焦點。

```powershell
godot --headless --path . --script res://tools/tide_mage/face_range.gd
godot --path . --resolution 1000x900 --script res://tools/tide_mage/atelier.gd -- --test
godot --path . --resolution 850x1000 --fixed-fps 60 --script res://tools/tide_mage/atelier.gd -- --snap --eyes --turns --prefix=portraitN71
godot --path . --resolution 850x1000 --fixed-fps 60 --script res://tools/tide_mage/atelier.gd -- --snap --eyes --turns --two --prefix=portraitN72
godot --path . --resolution 1600x900 --fixed-fps 60 --write-movie test_output/turn_full_1.avi --script res://tools/tide_mage/atelier.gd -- --film
godot --path . --resolution 1600x900 --fixed-fps 60 --write-movie test_output/turn_full_2.avi --script res://tools/tide_mage/atelier.gd -- --film --two
```

試衣間與森林動作可分開驗收。

```powershell
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/play.gd -- --test
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/play.gd -- --test
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/study.gd
godot --path . --resolution 1600x900 --fixed-fps 60 --write-movie test_output/astral_silk_take.avi --script res://tools/tide_mage/silk_reel.gd
godot --path . --resolution 1600x900 --fixed-fps 60 --write-movie test_output/astral_ink_take.avi --script res://tools/tide_mage/silk_reel.gd -- --bob
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/capture.gd
godot --headless --path . --script res://tools/tide_mage/proportions.gd
godot --headless --path . --script res://tools/tide_mage/room_ground_test.gd
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/world_scale.gd
godot --path . --resolution 1600x900 --fixed-fps 60 --write-movie test_output/astral_take.avi --script res://tools/tide_mage/reel.gd
```

`study.gd` 拍攝 `test_output/astral_silk_*.png`，加 `-- --faces` 可單拍臉部，`-- --bob` 可只看短髮。`bob_front` 和 `bob_left` 拍同一套裝的日光正面及左轉 37°，`bob_glance` 另加頭部傾角和視線。`silk_reel.gd` 的開場為 6.2 秒臉部跟拍，後段為全身與森林動作。`reel.gd` 另保留換裝展示。`study.gd` 也會拍三種臉型的正面和側面（檔名含 `shape_`）。

視窗版操作測試會拍攝試衣間與混搭畫面，造型截圖為 `test_output/astral_*.png`。錄影使用試玩版同一套模型、服裝選項、場景和音源，以時間軸安排造型、動作和鏡位。開頭預留 1 秒暖機，成片取其後 27 秒。近景翻滾半速，木橋上為試玩原速，夜間施法延長至 1.4 倍。
