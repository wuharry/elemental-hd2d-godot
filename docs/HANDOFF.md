# 交接：目前進度與下一步

規則看 [BLUEPRINT.md](BLUEPRINT.md)。這份記錄實際完成與驗證狀態；靜態截圖不能代替操作手感或手機實機測試。

## 3D 試玩的史萊姆：三渲二潮汐軟泥（2026-12-29）

Harvey：「怪物的風格也是，目前只要有史萊姆」。森林試玩的兩個入口裡，潮汐軟泥換成和小法師同一套畫法的 3D 模型。岩衛、魔眼仍是像素紙片，一般啟動的正式遊戲也仍是像素版，`src/` 沒有改。

[像素與 3D 對照](../test_output/compare_slime.png)、[十種表情與狀態](../test_output/compare_slime_states.png)、[實際遊戲距離](../test_output/slime_play.png)、[16 秒動態](../test_output/slime_motion.mp4)。造型以專案自己的像素軟泥為底：青綠身體、青色浪花冠、藏青波浪裙邊。寬 0.96 公尺，和紙片同寬，浪尖到人物腰帶。

玩家看到的：

- 平常慢慢起伏、眨眼，身體裡有氣泡往上浮。起疑時踮高張望，追人時皺眉。
- 跳著追過來，落地壓扁、騰空拉長，浪花慢半拍甩動。轉身有過程，不再一瞬間換面。
- 咬之前往後縮、壓低，撲出來時張口露出兩顆小尖牙。這是新的出手預告，時機和傷害沒有變。
- 挨打時閃亮、擠成 > <，往受力方向凹下去，濺出水珠。
- 冰凍時整隻停住、結霜，腳邊長出冰晶。遊戲原本的冰柱不透明，會把軟泥整隻蓋住，在 3D 外觀下收起來。
- 裹泥從頭頂往下淌，石化從腳底往上變成灰石和裂紋，混亂時眼睛轉圈。
- 打倒後癱成一灘水再收掉。掉下裂谷時照原本的翻落。

聲音沒有改。`P` 會把主角和軟泥一起切回像素外觀。

| 檢查 | 結果 |
| --- | --- |
| 軟泥 `slime_test.gd` | PASS　50 項，在實際森林裡跑。只換軟泥、`P` 切回後逐項還原、大小與貼地、跳躍高度和遊戲一致、冰凍／泥／石化／麻痺／混亂／睡著、挨打與持續扣血、出手、打倒、墜落、換區、打倒瞬間換區 |
| 玩法不變 `slime_neutral_test.gd` | PASS　同一段遭遇開、關 3D 各跑一次，怪物的位置、血量、狀態和出手冷卻完全相同 |
| 3D 角色 | PASS　原有 14 項全部重跑 |
| 正式遊戲 | PASS　43 項無視窗測試、3 項實窗測試全部重跑 |
| 真的施法和揮刀 | PASS　用遊戲的施法路徑打冰、火、雷、水＋土、火（石化）、奧術＋火，影武者連砍六刀，逐張看過 |
| 光線 | PASS　森林日、昏、夜，霜徑白天，沉水墓穴，逐張看過 |
| 效能 | PASS　1600×900 森林，兩隻軟泥，像素與 3D 交替量。GPU 3.24 → 3.25 毫秒，腳本每幀 0.13 毫秒 |
| 真人操作、手機 | NOT RUN |

改外觀的步驟在[試玩說明](../tools/tide_mage/README.md)的「改軟泥的外觀」。下一隻怪要不要跟進由 Harvey 決定。

## 合併遠端並提交全部成果（2026-12-29）

Harvey 說「都commit push」。本機累積的步行過圖、旅店與店屋、怪物素材工具、3D 試作與三渲二小法師分成七筆提交，遠端先一步推上去的主角外框和路面踩痕也合了進來。`docs/.obsidian/` 是 Obsidian 的介面設定，和遊戲無關，最後也一起放進版控。

- **地面遮罩**　兩邊都用了 B 通道。踩踏只發生在路面以內，那裡裸土必為 1，所以兩者共用 G：下半段是裸土，上半段是踩踏。B 留給鄰區路肩，A 留給路口編號。
- **過圖接縫**　踩痕和路緣缺角在路口改用兩區共同的座標，過門前後花紋一致。鄰區的路面也套同一份踩痕，兩側顏色才接得起來。
- **捷徑過場**　保留新的遮幕，也保留「乘坐時不描主角外框」。3D 試玩隱藏像素主角時，外框會一起隱藏。

| 檢查 | 結果 |
| --- | --- |
| 正式遊戲 | PASS　43 支無視窗測試、3 支實窗測試。`adventure_route` 656、`shortcut_route` 2656、`style` 1953、`season_weather_lighting` 210、`river_seasons` 267、`job_menu` 159、`character_layers` 2721，含遠端新增的 `occluded_outline`。第一輪有兩支因為電腦同時在忙別的工作，超過我設的時限被中止，單獨重跑通過 |
| 3D 角色 | PASS　14 項，清單同下一節 |
| 路口畫面 | PASS　從正上方拍村莊→市集、森林→瀑谷、雪原→霜徑、市集→廣場，走過去前後各一張，看不到接線 |
| 真人操作、手機 | NOT RUN |

## 3D 小法師：三渲二新臉、臉型重做、身高對齊場景（2026-12-28，獨立試作，等 Harvey 看圖）

Harvey 先要求 3D 人物「三渲二」，往《原神》《鳴潮》那種動漫質感走，接著要求「把之前不對的臉都移除變成你修正的」和「變成合理的比例」。角色仍是專案自己的小法師，沒有取用任何遊戲的模型、貼圖或人物造型。

[森林試玩](../tools/tide_mage/wizard_windows.cmd)、[影武者](../tools/tide_mage/shadow_windows.cmd)和[試衣間](../tools/tide_mage/play_windows.cmd)現在只有一種臉。試衣間原本切換舊臉、舊身形、舊尺寸的 `V`、`P`、`O` 鍵已拿掉。森林的 `P` 仍是切換 3D 與像素主角。

**臉型重做**　Harvey 看完新臉說「表情對了臉型怪怪的」。眼睛、眉毛、嘴和三種表情都沒動，只重做輪廓，標準、圓潤、俐落三種一起換，舊輪廓沒有保留。原本怪在四個地方：下巴離嘴太近，正面像倒三角；最寬處在額頭，臉頰是平的；臉面太窄，轉 40 度就看不到另一隻眼睛；頭壓得太低，下巴埋在領口。

**比例怎麼定的**　場景是正式遊戲共用的，所以場景不動、改人物。以橋欄 0.85 公尺、房門 1.5 公尺、路燈 2.2 公尺為準，身高由 1.87 公尺（森林）和 2.08 公尺（試衣間）統一成 1.45 公尺。戴巫師帽是 1.65 公尺，和像素主角一樣高。

玩家看到的：

- 站在橋上，欄杆到腰臀之間，以前只到大腿。站在門邊，門比人高，以前人比門高。
- 遊戲鏡頭下人物變小約兩成三，法杖、短刀、道具一起縮小，走路步幅也跟著縮短。
- 臉：大眼睛，虹膜上深下亮、帶兩點高光。鼻子只剩一點陰影，嘴小。
- 臉型：臉頰有弧度，往下收成小而圓的下巴。轉到斜側還看得到另一隻眼睛，再轉過去最前面是鼻尖。側面下巴往後收，下面露出一截脖子，馬尾的後頸接得上髮際。`B`（森林）或 `9`（試衣間）換三種臉型：標準（開場）、圓潤、俐落。
- 頭髮是大片髮束加一圈鋸齒狀反光。從正側面看得到整隻眼睛和下顎。長髮頭頂原本像觸角的兩根翹髮改成一撮往同一邊彎的呆毛。
- 上色只有亮、暗兩階，外圍有深色細線。身形頭略大，軀幹和四肢收細。
- 翻滾時身體貼著地面，圍巾貼在背上，脖子不再從後腦露出來。以前試衣間的圍巾尾和長髮會插進地面約 10 公分。
- 聲音沒有改。正式遊戲的像素主角沒有改。

看本機 [臉型調整前後](../test_output/compare_face_shape.png)、[三種臉型](../test_output/compare_face_forms.png)、[和更早的臉對照](../test_output/compare_faces.png)、[人物和場景的比例](../test_output/compare_scale.png)、[現在的所有造型](../test_output/compare_looks.png)。

| 檢查 | 結果 |
| --- | --- |
| 中間版 | FAIL　縮小後手腕彎過頭、道具和手指穿插、靴底影子對不準、翻滾陷進地面、脖子從後腦露出。都已修正並重測 |
| 臉型中間版 | FAIL　第一版只拉長下巴，變成更尖的倒三角。第二版臉頰太飽，轉到 55–70 度時比鼻尖還前面，馬尾後頸有一塊皮膚凸出來。都已修正並重拍 |
| `proportions.gd` | PASS　試衣間 1.45 公尺、森林 1.46 公尺，5.8 和 5.9 頭身，腿長 52–53%。舊門檻照舊輪廓訂，新臉有 4 項超出，所以把臉長和眼線的範圍改成新標準，另加嘴的位置：三種臉型在眼線到下巴的 62.9–64.6%，和 FACE_GUIDE 六份量測的範圍相同，舊輪廓是 67–70%。另換過 81 組臉型、髮型、表情、髮色，換裝不會動到臉 |
| `wizard_test`、`wizard_steps_test`、`wizard_hair_motion_test`、`wizard_polish_test`、`wizard_glove_test`、`wizard_trail_test`、`wizard_contacts_test`（實窗） | PASS　走路步幅 0.81 公尺、跑步 2.40 公尺，腳步滑動 0 mm。布料與表情 76 項，持物 312 項，刀跡 86 項，靴底影子 16 項 |
| `wizard_ground_test`、`room_ground_test`（新增） | PASS　森林五套各 101 格，−9.9～32.9 mm，刀尖 −4.7 mm。試衣間 18 種搭配各 51 格，身體 −8～31 mm，圍巾尾和馬尾最多壓進地面 34 mm |
| 試衣間 `play.gd -- --test` | PASS　無視窗與實窗。鍵盤、近拍、九個欄位、預設套裝、翻滾和施法 |
| `wizard_capture.gd` 預設、`wizard_light`、`wizard_faces`、`wizard_film` | PASS　四種模式都走完，看過晨、日、昏、夜各五個角度和轉光五張。順光、側光時臉乾淨，黃昏和背光時遠側臉頰有一塊影子，左右會換邊 |
| 雙人轉台 | PASS　坎蒂絲、夜蘭各七個鏡位，和修改前逐像素相同（臉型重做前比的，之後沒有動到轉台引用的檔案）。`face_range.gd` 和 `atelier.gd -- --test` 通過 |
| 臉型重做後的回歸 | PASS　上列檢查全部重跑。四個試玩入口實際開啟，沒有錯誤或警告。看過三種臉型、兩個角色、三種髮型、五套造型、六種表情、四個時段，以及由下往上的角度。頭髮離臉最近 11.7 mm，沒有插進臉 |
| `reel.gd`、`silk_reel.gd` | PASS　`--draft` 走完全程。沒有重新輸出成片 |
| 效能 | PASS　1600×900 遊戲鏡頭 GPU 2.35 ms，沒有角色時 2.28 ms。臉型重做後再量，有角色 2.5–3.3 ms、沒有角色 2.5–3.0 ms，讀數會飄，差距在誤差內。繪圖 1333 次，畫面三角形 241 萬 |
| `weapon_motion_test`、`field_gadgets_test` | PASS　37 項、34 項。前者的發條鼠接地改成把節點縮放算進去 |
| 正式遊戲全部測試 | PASS　`tests/` 44 支加 `hud_input_test -- --dev` 都通過。`element_altar_fx_test`（76 項）和 `element_glow_test`（12 項）用實窗，`route_ambience_test`（116 項）不加 `--fixed-fps 60`，其餘無視窗 |
| 真人操作、手機 | NOT RUN |

**移除的檔案**　`tools/tide_profile/` 整個資料夾，`tools/tide_mage/` 的 `wizard_hair.gd`、`wizard_hair.gdshader`、`fringe_shadow.gd`、`face_shapes.gd`、`face_styles.gd`，以及 `tools/anime_mage/` 裡做新舊對照用的程式。刪除前的完整備份在本機 `test_output/backup_3d_mage_20261228.zip`，這個資料夾不進版控，清理 `test_output/` 時要留意。

**已知問題**

- 一般遊玩距離臉很小，看得出帽子、髮色和衣服的色塊，臉的差別要拉近才清楚。
- 人物本身約 170 萬個三角形（含陰影和描邊重複計算），手機沒有測。要放進正式遊戲前得先減面。
- 模型是程式產生的，手指和布料細節比商業作品簡單。想再往上，需要由建模軟體做的模型，接法另議。
- 雙人轉台仍用舊的臉部程式（`features.gd`、`portrait.gdshader`），裡面留有小法師舊臉用的分支。轉台還在用，所以沒有動。

**下一步**　Harvey 看圖決定要不要繼續沿用這個畫風。正式遊戲先前決定維持 HD-2D，要不要換成 3D 主角由 Harvey 決定。

檔案：`tools/anime_mage/` 是臉、頭髮、色票和著色器，`tools/tide_mage/hero.gd` 是身體、動作與身高（`SIZE`），`wizard.gd` 是森林五套造型。按鍵與驗收指令見[說明](../tools/tide_mage/README.md)。

```
godot --path . --screen 0 --script res://tools/tide_mage/wizard_game.gd -- --dev --scene=forest
godot --path . --screen 0 --script res://tools/tide_mage/play.gd
godot --headless --path . --script res://tools/tide_mage/proportions.gd
godot --headless --path . --script res://tools/tide_mage/room_ground_test.gd
```

## 看得到主角與路面踩痕 · 2026-12-28

參考 [Return7-T/hd2d-world-builder](https://github.com/Return7-T/hd2d-world-builder)（MIT）的做法，挑出本專案缺的兩項重寫。沒有安裝它的 skill，也沒有複製場景流程。

- **被擋住時的輪廓**　屬於既有的樹冠鏤空系統，補上房屋、屋頂、岩壁和樹幹。主角走到大屋後面不再消失：遮擋物上會出現淡藍白的像素輪廓，內部用棋盤像素透出角色原色，看得出面向和正在做的動作。身上九個取樣點有五個以上被擋才顯示，矮草和細柱不觸發。兩個職業、換裝與翻滾都跟著同一張圖集。做在 `shaders/character_occluded.gdshader`，接在身體材質的 `next_pass`。
- **路面踩痕**　路中央較亮、路緣較暗，邊緣成片缺角並露出當地的土、雪或草。踩踏程度存在地表遮罩 G 通道的上半段（`SceneDef.wear_at()`，下半段是裸土；2026-12-29 合併時由 B 通道移過來，B、A 留給步行路口的接縫），`ground.gdshader` 的 `wear_amount` 設 0 就回到原樣。雪地與石板路看得出差別，森林土路的差別很淡。

量測方式：每半公尺站一次，從遊戲鏡頭對身體九點打射線，只算實體方塊與三角柱，樹葉不算。整個人被擋住的可走位置比例：

| 村莊 | 森林 | 雪原 | 市集 | 染坊碼頭 | 寒崖前庭 | 職業據點 | 地下城 | 其他 13 張 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 13.2% | 0.4% | 15.1% | 16.2% | 15.4% | 13.9% | 12.4–13.9% | 7.6% | 0.4–12.4% |

| 項目 | 驗收 |
| --- | --- |
| 輪廓算繪 | **PASS**　`tests/occluded_outline_test.gd` 開視窗比對像素：牆後與貼牆會畫，空地、細柱、矮草、牆在身後都是 0 像素。拿掉過半門檻時，細柱案例會失敗。 |
| 回歸 | **PASS**　第 6 節全部測試指令共 44 支，0 失敗。之後只把輪廓的最近距離由 0.35 改為 0.15 公尺，重跑了輪廓、風格與角色光照三支。 |
| 畫面 | **PASS**　Apple M4／Metal Forward+／1600×900。看過村莊日夜、市集黃昏、雪原日夜、霜林古道黃昏、地下城、森林日雨夜，以及影武者。`tools/capture.sh --scene=village --shots=day,night --pos=1.6,-7.7 --tag=outline_check` 已拍，日夜兩張都看過。 |
| 戰鬥情況 | **PASS**　七種護盾、冰凍都不誤觸。岩衛貼在主角正前方 0.9 公尺時會透過牠畫出主角，軟泥與霜眼不會。 |
| 走動 | 逐格移動（每格 0.1 公尺，不是真人操作）：燈柱旁 0 次出現；走過屋後時每段遮擋進出各一次，沒有來回閃；村莊攤位旁有一格與兩格的短閃各一次，未修。 |
| 捷徑過場 | **PASS**　推送前審查發現：乘升降機沉進地板時，輪廓會浮在石板或屋簷上。改為搭乘的整趟過圖期間關閉（`main._cross()`），抵達後恢復。五條捷徑往返實際算繪：修正前三座升降機和根窖階梯都看得到；修正後乘坐全程不畫，只在抵達站定那一格恢復，看圖沒有殘留。`tests/shortcut_route_test.gd` 加了檢查。 |
| 3D 巫師試作 | **PASS**　`tools/tide_mage/` 七支測試通過，站空地與樹幹後都沒有疊出像素主角。3D 模型本身沒有輪廓。HANDOFF 提到的兩支 `play.gd` 不在版本庫，**NOT RUN**。 |
| 效能 | 村莊白天同一局新舊交替量，每幀中位數：舊 14.71、新地表 14.91、再加輪廓 14.89 毫秒，差距在量測起伏內。繪製次數 561、568、570。 |
| 未驗收 | **NOT RUN**　真人操作的手感、手機與 Mobile renderer。 |

沒有採用：地表隨機換取樣（會把石板切斷，現況重複感也輕）、它的燈光預設（違反 A7）、水面（本專案已有依深度變色與鏡面倒影）。怪物和木樁被擋住時沒有輪廓，Harvey 2026-12-28 決定先不加。

## 森林 3D 試玩，紫菱法袍剪裁與動作（2026-12-27）

開[森林試玩](../tools/tide_mage/wizard_windows.cmd)，預設紫菱法袍連按兩次 J 看近景。雙層肩披會跟著左右袖山抬起，施法和揮手時仍看得到弧形金邊。縮短酒紅領結，讓琥珀胸針、三顆門襟釦和腰釦分開。喇叭袖折入紅色內襯，前短後長的裙褶繡上菱形與四芒星。跑步時裙頭留在腰封內，前襬隨抬膝展開。只有這套法袍的織物啟用柔光。臉、正式像素主角及聲音未改。

| 項目 | 狀態 | 紀錄 |
| --- | --- | --- |
| 同鏡位前後對照 | PASS | Godot 4.7.2 Forward+ 本機驗收副本，修改前後各 15 張，相機位置與胸部變換紀錄逐組一致。近拍隱藏 HUD 和飄浮粒子。實看[剪裁](../test_output/wizard_robe_v1/tailoring.png)、[全身](../test_output/wizard_robe_v1/silhouette.png)、[施法和跑姿](../test_output/wizard_robe_v1/motion.png)、[跑步和翻滾](../test_output/wizard_robe_v1/stride.png)、[側面、蓄力與夜間](../test_output/wizard_robe_v1/light.png)。 |
| 肩披與腰釦 | PASS | wizard_polish_test 新增雙肩弧度、領口固定、繡線跟隨、翻滾復位及兩個跑姿下的腰釦淨空檢查。新測試初跑型別推斷失敗，明訂 Transform3D 後重跑 76 項全過。另取 64 個跑步相位檢查腰釦下尖附近，布面和金線頂點最大前伸量分別為 0.1253 以下和 0.1222 以下，均低於 0.138 的檢查界線。 |
| 角色回歸 | PASS | 上述測試及 wizard_test、wizard_hair_motion_test、wizard_steps_test、wizard_ground_test、wizard_contacts_test、wizard_glove_test、wizard_trail_test、face_range、player_animation_test、character_layers_test、wardrobe_test、element_orbit_test 共 13 支通過。五套各 101 個翻滾接地取樣。驗收副本與本機 tools/tide_mage 的 67 份程式和著色器雜湊一致。 |
| 森林實景 | PASS | tools/capture.sh 搭配 wizard_game.gd 實看[白天](../test_output/wizard_robe_v1/day.png)及[夜間](../test_output/wizard_robe_v1/night.png)。一般遊玩距離可辨認袍襬的金色菱紋，夜間細褶較不明顯。 |
| 驗收範圍 | NOT RUN | 未逐幀檢查所有姿勢、風向與布片交疊。翻滾接地測試只量對地距離。未測真人連續操作、手機及音效。 |

## 森林 3D 試玩，平視眼型、頰部表情與立領（2026-12-27）

開[森林試玩](../tools/tide_mage/wizard_windows.cmd)，連按兩次 J 看近景，B 切換三張臉。待機時上眼線中央走平，睫尾只留一筆，深紅虹膜上方被眼皮蓋住，下方亮環改成小片反光。微笑時臉頰和下瞼跟著嘴角上抬，蓄力時眉頭收緊。圓頦下顎收窄，側頸向內收再接回立領。紫菱法袍的領口升高，修掉試拍中內襯描邊穿出頸部的細線。一般遊玩距離主要看得見帽子、短髮、法袍和杖光，眼神差異以近拍最清楚。正式像素主角和聲音未改。

| 項目 | 狀態 | 紀錄 |
| --- | --- | --- |
| 前後對照 | PASS | Godot 4.7.2 Forward+，同一份本機驗收副本，修改前後各拍 30 張。核對 0°、45°、90° 的相機和頭部變換一致。實看[三視角](../test_output/wizard_portrait_v3/portraits.png)、[眼部](../test_output/wizard_portrait_v3/eyes.png)、[表情](../test_output/wizard_portrait_v3/expressions.png)和[三張臉](../test_output/wizard_portrait_v3/variants.png)。近拍隱藏 HUD 和飄浮粒子。 |
| 眼線量測 | PASS | 正面待機同一裁切，內外兩側平均高差 2.17 → 0.67 px。眼線至頦底設為 100 時，上眼線中央隆起 4.45 → 1.82。詳見[量法與限制](../tools/tide_mage/FACE_GUIDE.md)。 |
| 角色回歸 | PASS | wizard_test、wizard_polish_test、wizard_hair_motion_test、wizard_steps_test、wizard_ground_test、wizard_contacts_test、wizard_glove_test、wizard_trail_test、face_range 共九項。五套翻滾各 101 點。腳底陰影測試採 headless，只驗位置與淡出。 |
| 像素角色回歸 | PASS | player_animation_test 93、character_layers_test 2721、wardrobe_test 56、element_orbit_test 21。驗收副本與本機 tools/tide_mage 的 67 份程式和著色器雜湊一致。 |
| 森林實景及光照 | PASS | tools/capture.sh 搭配 wizard_game.gd，實看[白天](../test_output/wizard_portrait_v3/day.png)、[夜間](../test_output/wizard_portrait_v3/night.png)及[四時段與轉光共 25 張](../test_output/wizard_portrait_v3/lighting/check.png)。側光換邊和夜間臉頸亮度通過。 |
| 範圍 | NOT RUN | 手機實機、音效試聽、完整遊玩流程與外部模型相似度未驗證。本輪只用專案自己的模型和著色器，未讀寫原神或公開 PMX 原檔。 |

## 森林 3D 試玩，眼線、臉部輪廓和前頸（2026-12-27）

從 [森林試玩](../tools/tide_mage/wizard_windows.cmd) 連按兩次 J，B 切換三張臉。正面待機時眼頭和眼尾同高，外睫毛較短，酒紅虹膜占比提高。蓄力用眉頭和上瞼內側收緊，揮手時笑眼與抬眼分開驅動，驚訝時嘴唇微張。轉到側面能看到下巴與前頸間的弧線，領口上方的露頸縮短。普通遊玩距離主要看得見髮型與服裝，細小表情要近拍才清楚。這輪只改森林 3D 試作與相關工具，未修改正式像素主角或音效。

| 項目 | 狀態 | 紀錄 |
| --- | --- | --- |
| 正面、斜側面和側面 | PASS | Godot 4.7.2 Forward+ 本機副本，同角度、同姿勢、同光線，實看[三視角](../test_output/wizard_portrait_v2/portraits.png)、[眼睛](../test_output/wizard_portrait_v2/eyes.png)、[表情](../test_output/wizard_portrait_v2/expressions.png)及[三張臉](../test_output/wizard_portrait_v2/variants.png)。比對近拍關閉飄浮粒子。詳見[量法](../tools/tide_mage/FACE_GUIDE.md)。 |
| 角色與接地 | PASS | wizard_test、wizard_polish_test、wizard_hair_motion_test、wizard_steps_test、wizard_ground_test、wizard_contacts_test、wizard_glove_test、wizard_trail_test、face_range 共九項。赤翎翻滾 26% 處初測離地 47 mm，修正接地曲線後最大 41 mm。五套各 101 點，沿用原門檻。 |
| 像素角色回歸 | PASS | player_animation_test 93、character_layers_test 2721、wardrobe_test 56、element_orbit_test 21。 |
| 森林實景與光照 | PASS | tools/capture.sh 透過 wizard_game.gd 取得並實看[白天](../test_output/wizard_portrait_v2/day.png)、[夜間](../test_output/wizard_portrait_v2/night.png)。[四時段和左右光](../test_output/wizard_portrait_v2/lighting/check.png)重跑 25 張，側光與夜間頸部判定通過，退出無報錯。 |
| 早期光照檢查退出 | FAIL | 固定時間步進的一次檢查退出時出現資源仍在使用的訊息。另一次開啟詳細輸出時出現 Vulkan 外部圖層載入錯誤。保留兩次紀錄，正常時間步進重跑未重現，原因未驗證。 |
| 範圍限制 | NOT RUN | 未測手機、聲音及完整遊戲流程，未做官方相似度判定。未接觸 D 槽或公開 PMX 原始檔。 |

## 森林 3D 試玩，臉部與表情校正（2026-12-27）

從 [wizard_windows.cmd](../tools/tide_mage/wizard_windows.cmd) 進森林，連按兩次 J 看正面，B 輪換圓頦、斜收和柔弧。三張臉共用瞳距、眼孔及鼻唇的量法，眼形和下顎各自保留。平常眨眼以上瞼下落為主，在鎮上揮手時下瞼抬起、嘴角展開。蓄力時收眉，送杖時張嘴，跑後吐氣收成小圓口。一般遊玩距離以輪廓為主，表情差異在近拍較清楚。正式像素角色與聲音未改。

| 項目 | 狀態 | 紀錄 |
| --- | --- | --- |
| 公開模型量測 | PASS | [六份公開 PMX](../tools/tide_mage/FACE_GUIDE.md) 共整理 176 項，68 項六份皆可量。缺項在[本機表格](../test_output/wizard_face_calibration/measurements.csv)標為未驗證。遊戲不載入參考模型。 |
| 角色回歸 | PASS | Godot 4.7.2 的獨立本機副本執行 wizard_test、wizard_polish_test（59）、wizard_hair_motion_test、face_range、wizard_steps_test、wizard_ground_test（五套各 101 點）、wizard_contacts_test（9）、wizard_glove_test（312）。已比對修改程式與驗收副本相同。 |
| 畫面 | PASS | 已看[修改前後](../test_output/wizard_face_calibration/before_after.png)、[12 格近拍](../test_output/wizard_face_calibration/preview.png)及 tools/capture.sh 透過 3D 入口擷取的森林[白天](../test_output/wizard_face_calibration/shot_day_portrait_local.png)和[夜間](../test_output/wizard_face_calibration/shot_night_portrait_local.png)。[10 秒無聲近拍](../test_output/wizard_face_calibration/expression.mp4)固定上半身展示表情，30 fps、300 幀，已抽看 12 幀。 |
| 客戶端與其他限制 | NOT RUN | D 槽僅唯讀檢查。標準資源未找到可比對的兩人網格或表情，未繞過保護。客戶端與 PMX 的差異、骨骼混合、實機手機效能及聲音未驗證。短片不代表即時幀率。 |

## 步行路口連接與驗收（2026-12-27）

沿村莊東街朝紅旗和花槽走，會在門前看到市集民居，過線後仍能回望村莊。過橋會走完另一半橋板。森林土路逐步混入石板和秋草，寒崖的水槽移到晶窟路邊，開閘後瀑布往右分流。地牢和礦坑共用門拱與窄軌。路口混入兩側的日照、溪水、風或洞響，跨線時不加遮幕、不暫停物理。店屋、客房、傳送門、井梯及機關維持原互動。

- [路口畫面](../src/world/route_vista.gd)把最近一區的建築、植被、水面與燈接到同一台相機前，交換區域時保留步速、橫向位置、視線和搖桿。兩側各約 11 m 混合地表、植被及日照。轉直角或半圈時按住原方向可續走，轉鏡途中門牆只在擋住角色時局部透出。
- [背景準備](../src/world/world_preparation.gd)也先建新區的法術粒子池和機關批次，跨線立即卸下原區碰撞與戰鬥，隔幀回收佈景。兩區只有一側執行玩法。原區敵人、飛行中的法術和部分粒子可在跨線時消失。若從門檻附近才開始載入，仍可能等候鄰區組裝。詳細走法見[路網](design/world_routes.md)。

| 驗收 | 狀態 | 紀錄 |
| --- | --- | --- |
| 路線及連續操控 | PASS | Godot 無畫面實走 21 條雙向路，42 個方向全覆蓋。adventure_route 656、route_continuity 63、river_seasons 267、shortcut_route 2646 項通過。另驗 river_route 無失敗。含偏心過線、轉彎、同指放開／取消／改向與鍵盤續走。 |
| 玩法與光影回歸 | PASS | style 1925、water_reflection 199、mesh_batch 23、season_weather_lighting 207、world_cycle_integration 35、combat_runtime 103、inn_lodging 112、shop_rooms 107、hud_input 68、run_tests 19。route_ambience 116 項通過，包含兩端混音量與跨尾續播。 |
| 畫面 | PASS | 逐張看過 42 個步行方向白天圖。另用 tools/capture.sh 拍村口、橋頭、林道、雪門、晶窟與礦坑的晨日昏夜共 24 張。執行 tools/contact_sheet.gd，與原有村莊時段圖及冒險參考比對。總表其他位置沿用既有拍攝。圖在 test_output/seam_light.png、scenery_preview_12、24、36、42。 |
| 前景錄影 | PASS | 本機 test_output/seamless_checked.mp4。04:32:46.622–04:33:27.014 UTC 中取五段遊戲輸出 605 幀，1,455 筆 Windows 對照皆在前景且沒有可見視窗矩形重疊。無黑幀，已檢視過線前後。錄影用模擬觸控和固定 30 fps，不能用來推算即時效能。 |
| 真實時間抽測 | PASS | 只代表三段取樣有效。本機 Windows 1600 × 900，市集 44.7 ms、橋面 45.9 ms、森林 54.0 ms 為跨線幀間隔，仍可能短頓。後兩段採 04:56 UTC 重測，共 451 幀、507 筆 Windows 取樣全程聚焦且無視窗矩形相交。詳見 test_output/road_audit.md。 |
| 排除樣本 | FAIL | 04:12 原始錄影兩次失焦。04:27 兩次試測失焦或與 Windows 記錄衝突。04:34:16.428 起前景 PID 69328 與遊戲相交 1456 × 900，橋面與森林該次測速無效。未判定切焦原因。各次起訖及證據見 test_output/road_audit.md。 |
| 未驗證 | NOT RUN | 未以實體手機或低階 GPU 量測，未逐條錄製全時段、全季節、全速折返或邊施法邊穿越。未人工逐段聽音或檢查所有桌面取樣間隙。 |

## 旅店二樓與步行過圖（2026-12-26）

村莊東街找紅底月牙牌，進爐火旅店沿右邊木梯上樓。十二級踏板下有連續坡面，能在半途停住、轉身下樓。上層走廊高 2.585 m，與吧檯共用平面座標。只有踩在樓上門毯時才會出現客房互動，二樓施放的霧也落在上層。按 E 或點互動鍵進出，回程站在同一扇門前。三房的床、書桌、地圖、茶具和盥洗架配置見[店屋擺設](design/shop_interiors.md)。

三間客房都能排元素、融合、放法術。水熄爐火時煙、光、柴火聲一起收掉，火能重燃。盥洗盆遇冰結晶，火或水融冰。靜態家具仍擋路，室內禁《降雨》。同一次進店期間，大廳和各房記住爐火、冰盆。走回村莊清空，未新增存檔欄位。

[路網](design/world_routes.md)共 31 區。道路換區時鏡頭往前帶、沿路向收放，店門以角色為中心開合。左桿同指或持續按鍵能跟著彎道往內走，改向或放手就解除。預載仍只有一個鄰區，路口八公尺內停步也會準備。村莊和市集能隔門看見對街的果攤與窗棚，地牢到熔岩礦坑有同款窄軌、銅輪和熱礦石。接近門口時鳥鳴、風聲、溪水或洞響漸變，換區沿用播放器。

| 進度 | 驗收 |
| --- | --- |
| 旅店和店屋 | **PASS**　[inn_lodging](../tests/inn_lodging_test.gd) 預設與 `--dev --no-batching` 各 112、tavern 25、shop_rooms 107。實走東街、大廳、樓梯、三房、重訪套房、原路下樓回街。 |
| 操作與轉場 | **PASS**　[route_continuity](../tests/route_continuity_test.gd) 43、hud_input 68、player_motion 65、player_animation 93、wardrobe 56。測直路、直角、雙北門、轉向、途中放手／取消和 W 鍵回程。首輪放手時漏了觸點起始時間，已補回並重跑。 |
| 路網與碰撞 | **PASS**　river_route 掃描 31 區共 0 失敗，adventure_route 614、shortcut_route 2642、river_seasons 267、world_cycle_integration 35。 |
| 法術與戰鬥 | **PASS**　run_tests 19、combat_input 78、combat_runtime 103、physical_runtime 61。 |
| 畫面與聲音 | **PASS**　style 1923、mesh_batch 23、water_reflection 199、season_weather_lighting 207、season_ambience 37、[route_ambience](../tests/route_ambience_test.gd) 116，含 21 組步行分界和對面落點的雙向晴天音量。 |
| 桌面實拍 | **PASS**　Godot 4.7.2 Forward+，1600×900。用 `tools/capture.sh` 拍大廳、三房、村莊、市集、森林、地牢、礦坑四時段，另拍各路口日／昏。已看 PNG、門牌 HUD、31 區四時段總表及過場連續畫格，試聽爐火、水、冰、戶外與洞口。工作目錄 `test_output/` 留有 `inn_tour.mp4`、`route_walk.mp4`、`lodging_preview.png`、`connections_preview.png`。影片用腳本送入遊戲操作，三條道路示範間另作淡接。 |
| 未驗項目 | **NOT RUN**　手機實機觸控、裝置載入時間、長時間發熱與匯出包。錄影固定 30 FPS，不能推算實機幀率。 |

## 森林 3D 角色的髮束質感與臉部光影（2026-12-27）

只調整 `tools/tide_mage/` 的森林原創 3D 角色及驗收工具。短髮每個截面以頂點 RG 記錄朝髮根的切線，保留 BA 控制擺動。髮根合成大塊暗面，轉身時鬢角、瀏海和後髮各自接光。臉頰的明暗分界順著顴骨轉向鼻側。額前接觸影和方向光投影分開處理，眼神光保留，月色下的頸部接續頦下暗面。HD2D、場景光源、物理和音效未改動。

| 項目 | 驗收 |
| --- | --- |
| 受光與近拍 | **PASS**　Godot 4.7.2 Forward+，用 [wizard_capture.gd](../tools/tide_mage/wizard_capture.gd) 的 `--tag=wizard_light` 拍[1600×900](../test_output/luster_final.png)及[1920×1080](../test_output/luster_fhd.png)各 25 張。已看[正面、斜側和後髮](../test_output/luster_final_proof.png)及[日昏夜對照](../test_output/luster_final_times.png)。首輪量測混用畫布與輸出像素，換算後重跑兩種解析度均通過。 |
| 明暗變化 | **PASS**　1600×900 固定正面相對側光 +80° 轉至 −80° 時，畫面左／右頰取樣平均亮度從 198.9／225.6 換到 226.3／197.0，鬢髮從 42.2／40.3 換到 61.9／25.9。夜間頸部 140.0，兩頰 142.6／146.7。數值是 PNG 亮度，範圍 0 至 255。 |
| 探索與動作 | **PASS**　以 3D 入口執行 `tools/capture.sh --scene=forest --pos=21.1,-1.8 --nohud --shots=morning,day,dusk,night`，影武者另加 `--physical`。已看[兩職業四時段](../test_output/luster_forest.png)和[轉頭連續抽幀](../test_output/luster_turn_check.jpg)，[約 15 秒的無聲影片](../test_output/luster_turn.mp4)完整解碼。探索距離以髮色和輪廓為主，連按兩次 J 看近拍。 |
| 角色與光照回歸 | **PASS**　新增髮束切線量化與寬度檢查。森林整合、臉型、髮束動態、衣料表情 59、步法、五套造型各 101 點翻滾接地通過。純邏輯 19、季節光照 207、自然光 24、風格 1,923、像素角色動畫 93、分層 2,721、換裝 56、元素環繞 21 全數通過。 |
| 森林整景效能 | **FAIL**　晨／日／昏／夜繪製呼叫巫師 1,635／1,630／1,945／1,934，影武者 1,539／1,535／1,841／1,833，仍高於 800 的目標。這是整景計數，無法由此推算角色材質的 GPU 成本。 |
| 限制與未測 | **NOT RUN**　手機實機、Mobile 算繪、長時間操作及聲音試聽。瀏海依髮緣深度近似投影，髮流以靜態束線為準，劇烈擺動時高光與髮尖可能有微小偏差。影片以腳本固定 30 FPS，無法代表遊戲幀率。 |

## 森林 3D 角色的短髮、臉型和視線（2026-12-27）

沿用專案的[臉型量法](../tools/tide_mage/FACE_GUIDE.md)和原創 3D 模型。圓頦的臉頰到下巴過渡更寬，眉間多一層短瀏海，耳後與後頸的碎髮收進主束。前額陰影取自建模時的髮緣高度和深度，隨瀏海擺動近似偏移。眼尾和眉尖收細，酒紅虹膜下緣留一小段暖反光。抬手時視線先落到握點，頸部稍後跟上，兩眼在出手前看回前方。HD2D、操作、命中判定及聲音未改。

| 項目 | 驗收 |
| --- | --- |
| 固定鏡位 | **PASS**　看過[正面與後腦](../test_output/headstudy_final_compare.png)、[左右側面](../test_output/headstudy_final_sides.png)和[日夜 20 張近拍](../test_output/headstudy_final.png)。紫菱、赤翎、月牙夜行都能看清眉眼，側面可見收短的鬢角。 |
| 眼神與動作 | **PASS**　已看[八種眼神](../test_output/gaze_study.png)和[轉頭、取物、施法抽幀](../test_output/portrait_gaze_check.jpg)，並解碼[15 秒無聲影片](../test_output/portrait_gaze.mp4)。用腳本控制近拍，取物段把手臂與視線放慢至四分之一速，方便看先後順序。正常操作施法會離開近拍。 |
| 回歸 | **PASS**　Godot 4.7.2 森林整合、臉型比例、髮束動態、步法、五套各 101 點翻滾接地、衣料與表情 59 項通過。新增待機視線停留、抬手高低、快速放手、施法轉頭補償和髮緣投影重設檢查。純邏輯 19、季節光照 207、風格 1,923 亦通過。 |
| 遊戲距離 | **PASS**　用 3D 入口跑 `tools/capture.sh --scene=forest --pos=21.1,-1.8 --nohud --shots=day,night`，影武者另加 `--physical`。已檢視[日夜實拍](../test_output/headstudy_explore.png)。探索視角主要看到髮型與頭部朝向，連按兩次 J 可檢視眼瞼和瞳孔。 |
| 既有效能目標 | **FAIL**　森林整景繪製呼叫巫師日夜 1,639／1,938、影武者 1,545／1,834，仍超出 800 目標。 |
| 未驗收 | **NOT RUN**　手機實機、長時間鍵鼠操作與聲音試聽。 |

## 森林 3D 角色的鼻唇側影與張口動作（2026-12-27）

只動 `tools/tide_mage/` 的 3D 試作與文件。保留眼型、髮型與正面五官配置。圓頦的鼻尖稍微提高並轉圓，減淡鼻底橫影。人中接上唇的折角較小，下唇到下巴沿短弧收回。出手和換氣時，上唇微抬、下巴往下後方退，轉到側面也看得到嘴型。三種臉型各自取唇縫深度，口內色彩用著色器投影，沒有獨立口腔模型。HD2D、戰鬥判定與音效未動。

| 項目 | 驗收 |
| --- | --- |
| 近拍 | **PASS**　看過[同角度調整前後](../test_output/profile_end_compare.png)、[日夜與左右轉頭](../test_output/profile_proof.png)及[三種臉型施法](../test_output/profile_b_end.png)。另以 49° 到 98° 的[張口分解](../test_output/profile_cast_sweep.png)檢查口腔與外框相接處。極近拍仍可見少量像素鋸齒。 |
| 動作 | **PASS**　Godot 固定 30 FPS，已看[腳本近拍的連續抽幀](../test_output/profile_arc_check.jpg)並解碼[12 秒無聲影片](../test_output/profile_arc.mp4)。轉頭後接施法姿勢，再換到夜間兜帽。正常操作時施法會離開臉部近拍。 |
| 回歸 | **PASS**　Godot 4.7.2 森林整合新增鼻尖高度與上下弧度、面部與描邊開合、切換臉型時的唇縫位置檢查。衣料與表情 49 項、臉型比例、髮尾動態、五套各 101 點翻滾接地、步法及風格測試 1,923 項通過。量法見[臉型基準](../tools/tide_mage/FACE_GUIDE.md)。 |
| 遊戲距離 | **PASS**　3D 入口執行 `tools/capture.sh --scene=forest --pos=21.1,-1.8 --nohud --shots=day,night`，影武者加 `--physical`，已檢視[兩職業森林日夜](../test_output/profile_explore.png)。探索鏡頭只能分辨頭部轉向，連按兩次 J，再按兩次同方向鍵可看正側面。 |
| 既有效能目標 | **FAIL**　森林整景繪製呼叫巫師日夜 1,633／1,933、影武者 1,546／1,831，仍超出 800 目標。這是整個場景的繪製次數。 |
| 未驗收 | **NOT RUN**　手機實機、長時間鍵鼠操作與音效試聽。 |

## 森林 3D 角色的眼神、表情與遊戲鏡頭（2026-12-27）

只調整 `tools/tide_mage/` 森林 3D 模型。保留黑短髮和紅瞳，修圓下顎末端，整理瀏海，減淡額頭斜影、鼻樑亮線和下唇暗帶。眼瞼會蓋住上方虹膜，側面仍看得到窄窄的紅瞳。巫師待機時眼睛先看向一側，接著頭稍微跟上，嘴角帶一點笑。影武者的表情較收斂。蓄力時收起笑意，出手時張口。高角度探索鏡頭下，面向玩家會稍微抬頭，轉身和動作時減弱。HD2D 與音效未修改。

| 項目 | 驗收 |
| --- | --- |
| 臉部與動作 | **PASS**　已看[同角度調整前後](../test_output/visage_final_compare.png)、[日夜、眨眼、施法與換裝](../test_output/visage_final.png)、[鏡頭距離與其他臉型](../test_output/visage_final_views.png)。[12 秒無聲示範](../test_output/visage_motion.mp4)以 Godot 腳本控制模型姿勢與鏡頭，已檢視[連續抽幀](../test_output/visage_motion_check.jpg)並完整解碼。畫面含同期的眼窩及斜側投影修正。 |
| 森林日夜 | **PASS**　用 3D 入口包裝執行 `tools/capture.sh --scene=forest --pos=21.1,-1.8 --nohud --shots=day,night`，影武者加 `--physical`。已看巫師[白天](../test_output/shot_day_visage_daylight.png)及[夜間](../test_output/shot_night_visage_daylight.png)、影武者[白天](../test_output/shot_day_visage_shadow.png)及[夜間](../test_output/shot_night_visage_shadow.png)。探索時看得出臉的朝向，細微嘴型要連按兩次 J 近看。 |
| 自動檢查 | **PASS**　Godot 4.7.2 森林整合、衣料與表情 49 項、髮尾動態、三種基礎臉型比例、五套造型各 101 點翻滾接地、步法與斜坡。風格測試 1,923 項通過。 |
| 森林整景繪製呼叫 | **FAIL**　巫師日夜 1,639／1,941，影武者 1,535／1,829，仍高於 800 目標。數字涵蓋整個場景，不能用來推算幀率。 |
| 待驗收 | **NOT RUN**　真人長時間操作、手機實機效能與聲音試聽。 |

## 森林 3D 角色的動作、握持與接地細節（2026-12-26）

本輪程式只在 `tools/tide_mage/`。從[巫師](../tools/tide_mage/wizard_windows.cmd)或[影武者](../tools/tide_mage/shadow_windows.cmd)進入，按 J 看全身。兩個職業沿用原有傷害、命中、閃避時間、投擲判定與消耗。切回 P 時還原原有斬擊圖層，隱藏鞋底陰影，清掉持物與鏡頭下沉。下節保留調整前的紀錄。

慢走時鞋跟先著地，腳掌承重後用前掌蹬離。急停時讓支撐腳留在地上，轉身先移視線，普攻由腰帶動肩膀，第二刀反向。肩滾把全長短刀收向前臂外側，起身再屈膝。巫師往前送杖時岩石才變大。影武者拿出道具先瞄一眼掌心，托鼠、扣瓶頸、扶手裡劍外緣和捏鏢各有手勢。放手前手腕帶著物件向前走，刀光跟隨刀刃實際掃過的範圍。

臉部眨眼的間隔有變化，跑停後呼吸逐漸平復。髮束、帽冠、衣襬和飾帶回穩的時間各不同。袖口和帽簷底部較暗，皮革有寬而淡的反光，金屬亮線較集中。實錄可聽到鳥鳴之間的腳步、發條鼠的金屬聲、揮刀破風及肩滾後一次較低的落腳聲。木橋和雨天用原腳步聲調整音高與音量。操作和測試指令見[試玩說明](../tools/tide_mage/README.md)。

| 進度 | 驗收 |
| --- | --- |
| 走跑與整合 | **PASS**　Godot 4.7.2 的 wizard_steps、wizard_test 森林整合。30、60、120 Hz 急停時前 0.11 秒的支撐腳前掌最大位移各顯示 0.00 mm。旅店的連續坡面測得前掌與鞋跟最大誤差 0.01 mm。測過往前投瓶時先跟掌、再離手、只扣一次，以及按 P 還原。 |
| 肩滾與持物 | **PASS**　wizard_ground 平地五套衣裝各 101 個姿勢，身體與衣物最低點介於地面下 5.0 mm 與地面上 45.8 mm，兩把短刀最低均離地 5.8 mm。不含描邊、著色器髮尾及收起的法杖。wizard_glove 312 項，六件物品握緊時拇指及食指採樣點離表面均在 1.5 mm 內。wizard_trail 86 項。 |
| 細部動態 | **PASS**　wizard_hair_motion、wizard_polish 42 項及 wizard_contacts 無畫面 9 項、Vulkan 實窗 12 項。鞋底在平地與架高 9 cm 的模擬橋板有陰影，低 40 cm 的表面無殘影。髮衣採分區彈簧及肩、頸、腿的近似避讓，護腕用圓柱檢查。 |
| 回歸 | **PASS**　player_motion 65、player_animation 93、weapon_motion 37、field_gadgets 34、physical_runtime 61、combat_input 78、style 1923。 |
| 畫面與聲音 | **PASS**　以 wizard_game.gd 啟動 tools/capture.sh，實看[兩職業森林日夜](../test_output/polished_scenes.png)、[動作時序對照](../test_output/polished_compare.png)、[握持](../test_output/polished_item.png)與[肩滾](../test_output/polished_roll.png)。[有聲實錄](../test_output/polished_motion.mp4)為固定 60 FPS、約 14 秒的腳本操作，僅錄影時移除敵人及隱藏 HUD。[半速對照](../test_output/polished_side_by_side.mp4)左舊右新，無聲。 |
| 森林繪製成本 | **FAIL**　1600×900、無 HUD、同座標，影武者白天 1545 次、夜間 1831 次，巫師白天 1640 次、夜間 1938 次，超出專案原有 800 次目標。未更動共用地圖與渲染設定。 |
| 真人與裝置 | **NOT RUN**　長時間真人鍵鼠操作、手機實機與持續幀率。固定幀率錄影不代表即時效能。 |

## 森林 3D 模式的步伐、肩滾與持物（2026-12-26）

從 [3D 影武者](../tools/tide_mage/shadow_windows.cmd) 或 [3D 巫師](../tools/tide_mage/wizard_windows.cmd) 進入，按 J 看全身。這輪只在森林試玩模型啟用新動作。一般開局與按 P 切回像素角色時，保留原本的起停、武器圖層、腳步聲和投擲。切換前已經出手的道具與翻滾會走完原軌跡。操作與測試指令見[試玩說明](../tools/tide_mage/README.md)。

按 Ctrl 配合 WASD 慢走，放開 Ctrl 加速。轉向時先轉頭再換腳，停下時重心回收。冰面放手會滑行，貼牆時不會原地踏步。巫師提杖、送杖後杖頭才回穩。影武者按 Shift 收刀、蹬地、斜過肩、屈膝再站起。K 是兩職業共用的動作預覽，沒有額外閃避。實戰翻滾維持 2.5 m、0.30 秒、前 0.15 秒閃避及 1.1 秒冷卻。

按住 Q 可以看到左手托著金色發條鼠、右手仍有短刀。發條鼠、煙幕瓶、手裡劍和三色鏢各有立體網格，放開後同一件模型從手上移到場中。發條鼠落地彈一次後停穩，煙幕瓶翻轉後在落點散開。實錄聽得到鳥鳴間的左右腳步、鼠落地的金屬聲、出刀的破風聲和煙幕爆開聲。腳步跟著鞋底承重，敵人警戒仍依移動距離計算。

| 進度 | 驗收 |
| --- | --- |
| 走跑、轉身、碰撞 | **PASS**　Godot 4.7.2 的 player_motion 65 項與 wizard_steps 通過。30、60、120 Hz 的直線肩滾都停在 2.5000 m。0.95 m/s 前進、後退、側移慢走時，取樣期間沒有雙腳同時離地超過 1.2 cm。旅店實際樓梯碰撞體上測試上下坡及四向站姿，鞋跟與前掌貼合連續坡面。木板踏階是外觀，沒有逐階鎖定。 |
| 握點、投擲與翻滾 | **PASS**　weapon_motion 37 項、field_gadgets 34 項、wizard_test 森林整合通過。wizard_ground 以 0.9 倍模型在平地量五套衣裝，每套 101 個姿勢，最低頂點介於地面下 5.6 mm 和上方 39.0 mm。未計入描邊、著色器髮尾和收起的武器。 |
| 回歸 | **PASS**　physical_combat 81、physical_runtime 61、stealth_runtime 155、player_animation 93、mage_audio 66、inn_lodging 112、style 1923。另驗過 character_layers 2721、wardrobe 56、combat_input 78。 |
| 實窗、動作與聲音 | **PASS**　以 wizard_game.gd 啟動 tools/capture.sh，檢視[森林兩職業日夜](../test_output/kinetic_scenes.png)。另檢視[持物近拍](../test_output/kinetic_item.png)、[肩滾分解](../test_output/kinetic_roll.png)及[約 14 秒有聲實錄](../test_output/kinetic_motion.mp4)。影片由開發模式腳本輸入，為便於看動作，隱藏 HUD 並移除這次錄影的敵人。 |
| 森林繪製成本 | **FAIL**　1600×900 無 HUD，影武者日夜各 1541、1828 次繪製呼叫，巫師各 1635、1935 次，仍超出早期 800 次目標。這些數字不能換算成實際幀率。 |
| 真人與裝置 | **NOT RUN**　長時間鍵鼠及觸控操作、手機實機、GPU 持續幀率。 |

## 六間店屋的擺設、工序與日照（2026-12-26）

沿用既有城鎮建築和元素互動。進門先看原料放在哪裡，再沿工具找到可施法的工作檯。參照《曠野之息》的職人陳列、《黑暗靈魂》的石造空間和《歧路旅人 II》的室內層次，來源及房間逐項說明見[實機參考與擺設對照](design/shop_interiors.md)。所有物件以專案原有的體素規格組裝。

烘焙坊把乾料和柴火分開，窯頂有排煙口。藥劑屋把研磨桌、藥鍋和冷凝裝瓶分區。裁縫坊用紡輪和打緯桿帶出樣衣變化。染布坊沿水渠安裝同軸水輪、泵管與沖洗架，濕區鋪排水踏板。旅店的酒桶收在樓梯下，吧檯後留 1.05 m 走道。鐘塔望遠鏡朝北面高窗，窗櫺避開鏡軸。遊戲鏡頭和既有施法規則保持不變。當時屋外巷子、鄰屋與旅店二樓仍是剖面布景。二樓已在後續更新開放。

| 進度 | 驗收 |
| --- | --- |
| 顯示與操作 | **PASS**　Godot 4.7.2 執行 style 1785、mesh_batch 23、run_tests 19、adventure_route 614、hud_input 68、water_reflection 190、season_weather_lighting 207。shop_rooms 預設與關閉合批各 107、tavern 25、wardrobe 56。 |
| 工作區動線 | **PASS**　[river_route](../tests/river_route_test.gd) 掃描 28 區，含 17 個店內站位，0 失敗。第一輪有三個點沒有留出角色半徑，改到裁剪桌、蒸餾檯及星圖桌的操作面後重跑。最後一段也要通過角色碰撞測試。 |
| 實窗 | **PASS**　以 `tools/capture.sh` 重拍六店四時段 24 張，重建並檢視全區總表，其餘地圖沿用既有截圖。看過[同鏡位前後對照](../test_output/rooms_before_after.png)、[四時段](../test_output/rooms_cycle.png)、[施法連拍](../test_output/rooms_spell_reel.png)與[壁爐明滅](../test_output/rooms_hearth.png)。白天天窗投影穿過工作區，夜間窗光落在地面。旅店水扇需靠近爐前，從門內出生點施放超出射程。 |
| 遊戲錄音 | **PASS**　沿用原有聲音，重錄試聽六間。染坊水車和水流聲在施法間隙持續，冰有脆響，爐火重燃有低沉爆音。route_ambience 以藍圖的即時指令通過 77 項。用固定幀加速跑音檔跨尾測試會失敗。 |
| 桌面繪製 | **PASS**　1600×900、無 HUD、六間店四時段靜置每幀 84–413 次繪製呼叫。 |
| 既有戶外成本 | **FAIL**　村莊超過早期每幀 800 次的紀錄仍待處理，這輪未調整戶外。 |
| 手機、GPU 幀時間與真人手感 | **NOT RUN**　觸控以桌面事件測試。 |

## 五間店屋開放施法（2026-12-26）

六間店都能在紅金菱紋踏墊按 E 或點互動鍵進出，從室內南門回到原門外。村莊北街由西往東是烘焙坊、裁縫坊、藥劑屋。染布坊在風染水巷水車東岸，星象室走鐘塔東側門，正面吊籠仍通往地下城。該階段共 28 區，每個職業各能到 27 區。後續加入客房，見[目前路網](design/world_routes.md)。

| 朝店內物件施法 | 火 | 水 | 冰 | 雷 |
| --- | --- | --- | --- | --- |
| 石窯烘焙坊的磚窯 | 爐膛亮起，麵包冒熱氣 | 熄火，還原麵糰 | — | — |
| 月梭裁縫坊的織機 | 火紋紅裙 | 還原紫色月紋 | 雪花與毛領 | 閃電紋與金肩飾 |
| 坩堝藥劑屋的藥鍋 | 沸騰 | 開粉花 | 結出晶簇 | 還原紫藥水 |
| 水車染布坊的染缸 | 染成紅色火紋 | 洗回白底菱紋 | 靛藍雪花 | 金色閃電 |
| 鐘塔星象室的星象儀 | 還原金色慢轉 | 藍色逆轉 | 結冰停轉 | 紫光加速 |

旅店與五間新店共用 [shop_room.gd](../src/world/shop_room.gd)。進門保留元素，可融合光照亮角落，靜態家具擋彈且不會碎，室內《降雨》受阻不扣冷卻。五組 [ShopStation](../src/world/shop_station.gd) 按法術主元素回應，主元素不支援時依配方取第一個支援的元素。每次命中最多切換一次。離店重進還原布景，不影響背包或世界時間。織機連動展示台樣衣，玩家換裝仍要在店內右側銅鏡前確認。

| 進度 | 驗收 |
| --- | --- |
| 五店往返與施法 | **PASS**　Godot 4.7.2 執行 [shop_rooms_test](../tests/shop_rooms_test.gd)，預設與 `-- --dev --no-batching` 各 107 項。含鍵盤與模擬觸控往返、18 種工作台反應、冬季、禁雨、餘光與家具碰撞。旅店 25、試衣 56、職業選單 159、戰鬥 103、HUD 輸入 68。 |
| 場景與路網 | **PASS**　river_route 掃描 28 區共 0 失敗。style 1779、water_reflection 190、adventure_route 614、shortcut_route 2450、route_ambience 77、river_seasons 267、world_cycle_integration 35、mesh_batch 23。 |
| 桌面畫面與聲音 | **PASS**　以 `tools/capture.sh` 重拍六間店和村莊、水巷、廣場四時段共 36 張，逐區檢視並重建全區總覽。另檢視進店提示、銅鏡、施法與外觀變化。五段遊戲錄音已試聽，可辨冰晶脆響、雷擊爆音和染坊水車、渠水聲。本機 `test_output/shops_highlights.png`、`shops_changes.png`、`shops_entrances.png`、`shops_four.png`、`shop_*.wav`。 |
| 新室內繪製成本 | **PASS**　五間新店無 HUD 靜置每幀 63–370 次繪製呼叫。 |
| 室外既有目標 | **FAIL**　村莊黃昏、夜間分別為 1070、1059 次，超過早期 800 次目標。水巷戶外晾布的白菱紋偶爾隨風擺被布面遮住，室內展示布已避開此問題。 |
| 手機實機、GPU 幀時間與真人手感 | **NOT RUN**　桌面模擬觸控僅涵蓋按鍵事件。 |

## 爐火旅店與三處冒險地景（2026-12-26）

這輪先開放村莊東街一間店屋。露天酒桌對面的綠屋門口有紅金菱紋踏墊，靠近按 E 或點「爐火旅店」。從南面同款踏墊可回到原門外。上層客房只作布景，原有試衣入口、職業、戰鬥 HUD 與多人玩法沒有擴充。鏡距維持 30 m，室內限制跟隨範圍。共 23 區，詳見[路網](design/world_routes.md)與[室內規則](design/rules.md)。

- **旅店**　斜窗光落在木地板上，壁爐火光映到柴堆和長桌。朝西北壁爐噴水會冒白煙，暖光消失，桌燭與門燈仍亮。用火點回來，或將火＋奧術主動融合成光，射向牆角，可看見約 6 秒的餘光。桌子會攔下土彈。進屋保留佇列，室內禁放《降雨》，出門可接著施放。爐火跟場景重建，不寫入存檔。
- **森林河谷**　從回村傳送門後方沿土徑北行，水面有隨波閃動的光斑，沿岸的木柵、蒲草與花叢一路接到瀑布。**雪原**　從營火往東看，積雪橋塔、繩欄和冰簷標出跨谷路線。**地下城**　沿中央石橋過水渠，可看見閘口落水、飛沫、斷柱和三座能踩過的銅輪。十座高火盆共用壁爐的水火反應。

| 進度 | 驗收 |
| --- | --- |
| 旅店與火盆 | **PASS**　Godot 4.7.2 的 [tavern_test](../tests/tavern_test.gd) 預設與 `-- --dev --no-batching` 各 25 項。含 E 進屋、模擬觸控出屋、靜態桌椅、禁雨不扣冷卻、餘光回收及混招同一次命中只觸發一次。 |
| 場景與通路 | **PASS**　style 1544、mesh_batch 23、water_reflection 171、adventure_route 614、shortcut_route 2130、river_route 全區 0 失敗（旅店 284 個可達樣本）、river_seasons 267、world_cycle_integration 35、season_weather_lighting 207。森林新徑另驗四季碰撞與雙向通行。 |
| 施法與操作 | **PASS**　combat_runtime 103、combat_input 78、hud_input 68、spell_fx 243、fusion_fx 106、encounter 63、mage_audio 66、route_ambience 76、season_ambience 37。 |
| 桌面實窗 | **PASS**　用 `tools/capture.sh` 重拍村莊、森林、雪原、地下城與旅店晨日昏夜，並看過 [四時段](../test_output/inn_four.png)、[四景](../test_output/inn_highlights.png)、[門口與通路](../test_output/inn_routes.png) 和 [23 區總表](../test_output/contact_sheet.png)。總表其餘區域沿用既有截圖或補缺。森林、雪原、地下城近景依序用 `--pos=-1.68,-15.72`、`--pos=0.2,1.5`、`--pos=0,5.25`。 |
| 施法聲畫 | **PASS**　實窗用法師依次施放水、火與融合光，檢視[連續畫面](../test_output/inn_spells.png)與試聽[遊戲錄音](../test_output/inn_magic.wav)。水花後是短促嘶聲，重燃時低沉爆響，融合光有上揚的清脆鳴音。沿用既有音效。所有驗收媒體只留本機。 |
| 繪製成本 | **FAIL**　對照早期每幀 800 次繪製呼叫的目標，1600×900 無 HUD 地下城橋頭四時段約 1371–1388 次，旅店 115 次。保留火盆陰影與水面倒影。此數字無法推算手機幀率。 |
| 三處地景環境音 | **PASS**　沿用現有音檔，用實際混音器依座標取樣，已試聽[約 32 秒的分區錄音](../test_output/inn_sound_walk.wav)。0–8 秒森林鳥鳴與溪瀑，8–18 秒雪橋風聲漸強、離橋淡出，18 秒起地下城水流，接近閘口時疊上較低沉的落水聲。錄音略過區間路程。 |
| 待實測 | **NOT RUN**　手機裝置、GPU 幀時間與玩家手感。 |

既有文件落差仍待處理。藍圖第 3 節記載水面使用局部探針，現有 [WaterReflection](../src/world/water_reflection.gd) 使用鏡像 SubViewport。本輪沿用現有倒影流程，僅在森林調整水面日照閃光。

## 森林 3D 試作 · 2026-12-27 眼窩深度微調

黑短髮巫師的眼窩中央向前移約眼線到下巴高度的 5%，向鼻根和外眼角收平。取消接近側面時額外向鬢髮拉動眼瞼的偏移，調整虹膜位置。正面眼距、眼睛大小、鼻唇和下巴保持原樣。只改 3D 試作，正式版和音效未動。

| 項目 | 驗收 |
| --- | --- |
| 眼窩 | **PASS**　同鏡位[左轉前後](../test_output/wizard_orbit_left.png)、[正面與右轉前後](../test_output/wizard_orbit_right.png)。已檢查五套造型共 65 張，含[左右 45°](../test_output/wizard_orbit_outfits_-45.png)、[75°](../test_output/wizard_orbit_outfits_-75.png)、[90°](../test_output/wizard_orbit_outfits_-90.png)。 |
| 實機 | **PASS**　抽看[15 秒無聲轉頭、行走和夜間施法錄影](../test_output/wizard_orbit_turn.mp4)及[試作動作](../test_output/wizard_orb_play.png)。執行 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_orb` 並查看[森林日夜](../test_output/wiz_orb_daynight.png)。 |
| 自動檢查 | **PASS**　新增左右眼窩中央相對眼角的深度檢查。巫師整合、臉型量測、兩個試衣間的 `--test`、風格測試 1,923 項通過。[投影量測](../tools/tide_mage/FACE_GUIDE.md#黑短髮巫師轉頭時的中線)保留前後差異。 |
| 獨立提交驗收 | **PASS**　以 `81ee616` 加上本次森林試作檔案重新匯入，通過巫師整合、臉型、髮絲、衣料和表情、握持、步法、翻滾及風格測試 1,463 項。森林日夜與五套造型 65 張均可擷取。這份提交未包含工作區內另行開發的過圖、移動物理、投擲和場景改動。 |
| 未驗收 | **NOT RUN**　真人操作、手機、音效試聽。 |

## 森林 3D 試作 · 2026-12-27 轉頭時的臉部中線

正視時五官已接近水平，轉成斜側時，眼窩偏前和頦底後收會讓下半臉看起來朝反方向偏。按[兩份公開模型的投影比例](../tools/tide_mage/FACE_GUIDE.md#黑短髮巫師轉頭時的中線)校正眼窩、鼻根、頦底及遠側眼的透視，調整瀏海和鬢髮的遮擋。平視時兩側嘴角等高，轉移視線時仍有細微表情。連按兩次 J 進入臉部近拍時先對正鏡頭，左右鍵每次轉 45°，退出後接回遊戲瞄準。正式像素角色與音效未動。

| 項目 | 驗收 |
| --- | --- |
| 對照 | **PASS**　[正面和左右 45°](../test_output/wizard_alignment_turn.png)、[34° 至 90°](../test_output/wizard_alignment_edge.png)、[兩張原圖與前後版本](../test_output/wizard_alignment_refs.png)。同一輪工作區另有眼睛與髮型調整，對照包含合併後的外觀。 |
| 五套服裝 | **PASS**　`wizard_capture.gd -- --dev --scene=forest --season=summer --time=day --tag=wizard_faces` 新增左右 30°、45°，共 65 張。已看[正面和 30°](../test_output/wizard_aligned_0.png)、[雙側 45° 和左 55°](../test_output/wizard_aligned_-45.png)、[右 55° 和雙側 60°](../test_output/wizard_aligned_55.png)、[75°](../test_output/wizard_aligned_-75.png)和[90°](../test_output/wizard_aligned_-90.png)。 |
| 實機 | **PASS**　模擬先朝向偏右 69.9°，按 J 進入[正面和左右近拍](../test_output/wizard_alignment_j.png)，退出後仍為 69.9°，瞄準向量全程不變。檢視[轉頭、步行和夜間施法無聲影片](../test_output/wizard_alignment_turn.mp4)與[試作動作](../test_output/wizard_align_play.png)。用 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_align` 查看[正式版森林日夜](../test_output/wiz_align_daynight.png)。 |
| 自動檢查 | **PASS**　Godot 4.7.2，巫師整合、臉型量測、兩個試衣間的 `--test`、風格測試 1,923 項。修正舊斜側檢查中「55° 上頰應比鼻尖更靠前」的相反假設，另檢查 45° 的鼻頰落差與頦底投影。 |
| 未驗收 | **NOT RUN**　真人長時間操作、手機、音效試聽。公開 MMD 與遊戲客戶端的模型版本差異未驗證。 |

## 黑短髮巫師 · 2026-12-26 森林實機試穿

### 黑短髮巫師的眼睛與鼻唇側影

本輪只調整 3D 試作。保留正面五官位置、眼睛大小與下巴尖度，讓上唇往前、下唇略收，在鼻底和唇峰間留一段淺凹。接近側面時近眼的虹膜隨眼瞼收窄，仍看得到眼白。收掉斜轉時人中邊緣的雙線和穿到嘴邊的遠側髮尖，讓月牙兜帽和旅行帽墜飾避開眼尾。正式版維持像素主角，聲音沿用現有設定。

| 項目 | 驗收 |
| --- | --- |
| 輪廓與正面 | **PASS**　見[側影量測與參考來源](../tools/tide_mage/FACE_GUIDE.md#黑短髮巫師的鼻唇側影)。[正面](../test_output/wizard_profile_front.png)與本輪開始時同鏡位比較。[原圖與兩版巫師](../test_output/wizard_eyes_references.png)對齊眼線到頦底，巫師取右轉 9°、左轉 34° 近似角度。[左轉](../test_output/wizard_profile_compare.png)和[右轉](../test_output/wizard_profile_right.png)各看 60°、75°、90°。90° 下半臉平均輪廓偏差由 1.99 降至 1.02。為保留正面，鼻尖仍較兩份參考低。 |
| 換裝 | **PASS**　用 `tools/tide_mage/wizard_capture.gd` 加 `-- --dev --scene=forest --season=summer --time=day --tag=wizard_faces`，拍五套造型各九張。已查看[正面與左右 55°](../test_output/wizard_costumes_0.png)、[左 60°、右 75°、左 90°](../test_output/wizard_costumes_-60.png)和[另一側](../test_output/wizard_costumes_60.png)。 |
| 動作與森林日夜 | **PASS**　已檢視[轉頭、行走與夜間施法的 15 秒無聲影片](../test_output/wizard_face_turn.mp4)及[試作動作和翻滾](../test_output/wizard_face_s_play.png)。另跑 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_face_s` 並檢視[正式版日夜](../test_output/wiz_face_s_daynight.png)。 |
| 回歸測試 | **PASS**　Godot 4.7.2 的 `wizard_test.gd`、`face_range.gd`、`tide_mage/play.gd` 與 `tide_profile/play.gd` 的 `--test` 均通過，`style_test.gd` 1,923 項通過。 |
| 未驗收 | **NOT RUN**　真人長時間操作、全區光線、音效試聽。整體美術相似度沒有客觀評分，輪廓偏差僅供比較局部形狀。 |

### 斜側臉、折尖帽與影武者試穿

以 `81ee616` 的黑短髮、圓頦和放鬆表情為基準。舊版轉到 45° 時遠側眼睛被壓成一條線，55° 時上頰輪廓蓋過鼻尖。圓頦現在保留正面半寬和鼻唇中線，調整眼尾、上頰和下頰兩側的深度，側頸從下巴往領口收放。雙眼共用頭部中心的朝向。瀏海抬離眼線，鬢角減少擺幅，後髮仍有回彈。

雙擊[巫師](../tools/tide_mage/wizard_windows.cmd)或[影武者](../tools/tide_mage/shadow_windows.cmd)進森林。J 兩次看臉，左右鍵各轉 45°，H 換同職業的服裝。巫師的寬帽簷在翻滾時收起，紫菱短袍有紅緞結與金色菱邊，另有楓林旅裝和雲汐禮裙。影武者有月牙兜帽與赤翎兩套，琥珀短刃按各招命中時間出刀。裝備首次試穿時才建立，換衣沿用同一個頭、脖子和臉部材質。正式版入口、碰撞、傷害與存檔規則維持原樣。

| 進度 | 驗收 |
| --- | --- |
| PASS | 已檢視[斜側修正前後](../test_output/wizard_oblique_comparison.png)、[正面到 45°](../test_output/refinedsheet0.png)、[55° 到側面](../test_output/refinedsheet4.png)和[五套造型的雙側近拍](../test_output/wizard_five_faces.png)。對照上排是復原前髮後仍有斜側問題的版本，下排為本輪修正。 |
| PASS | 以 `--dev --physical --scene=forest` 確認開場穿月牙夜行、持短刃。已檢視[五套全身](../test_output/wizard_styles.png)與[斜側、背面及出手](../test_output/wizard_check_action.png)。[15 秒無聲影片](../test_output/wizard_turn.mp4)為 Godot 腳本控制鏡頭、轉向、走路與近戰的展示，隱藏敵人與 HUD，已抽幀檢查。 |
| PASS | `wizard_test.gd` 新增 45° 和 55° 輪廓、換裝保留五官與頸部、掛點重用、職業及兵器切換、普攻命中與翻滾。下巴寬度比 0.337、頦前後收比 0.445。另跑 `face_range.gd`、兩個試衣間測試與 `tests/style_test.gd`，風格測試 1923 通過、0 失敗。 |
| PASS | `wizard_capture.gd` 已看過[日夜、行走、施法和翻滾](../test_output/wizard_oblique_play.png)。`tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_oblique` 已看過[正式森林日夜](../test_output/wiz_oblique_daynight.png)。 |
| NOT RUN | 真人鍵鼠手感、所有場景與全套衣裝逐幀碰撞、音效驗收。仍是獨立試作。 |

### 依地點連續待機、短髮回彈與琥珀杖

僅套用在 [黑短髮巫師試玩](../tools/tide_mage/wizard_windows.cmd)。按一次 J 看全身，停下約 1.8 秒後，巫師會先換重心、轉頭環顧，再依當下位置或天氣做動作，最後收手。臉部近拍停用這串動作。原本的角色比例、臉型、下巴、戰鬥、碰撞、音效與正式像素角色維持原樣。

每輪開始時由 `wizard_idle.gd` 讀取場景。依序看附近的元素祭壇、營火、腳下的橋、戶外雨雪、岸邊及所在區域。村莊揮手、林間望樹梢、橋上俯身、岸邊探手、火旁暖手、祭壇閉眼、雨中接雨、寒地縮肩、洞口舉杖、熔岩礦坑搧風。這些是位置反應，沒有追蹤個別村民。保留 `wizard_idle.gd.uid`。

普通動作 5.3 秒，每輪後休息約 2.15 到 3.45 秒。特殊動作用獨立亂數，符合條件時有 26% 機會再接 3.4 秒托星和收手。完整播完兩輪普通待機後下一輪必出，播完特殊後下一輪必為普通。移動、瞄準、施法、翻滾等輸入會立即交還動作並在約 0.125 秒內淡出待機。琥珀星只有畫面，不動元素佇列或瞄準。

黑短髮增加耳側和後頸碎髮。內層和細髮尾各自回彈，描邊同步，屬於輕量彈簧效果，未做逐根碰撞。肩披、胸針、腰帶、袖口和下襬使用四芒星、金線和深紫襯色，杖首增加切面、金屬托架和琥珀紋飾。握點與杖長沿用上輪設定。

| 進度 | 驗收 |
| --- | --- |
| PASS | 已抽看 [23 秒無聲影片](../test_output/wizard_idle.mp4)與[掌心特寫](../test_output/weave_star.png)。用腳本安排鏡頭、站位和亂數，略過起始等待，隱藏 HUD 和敵人。另在森林固定 60 FPS 連站 35 秒，不指定動作，四次進入待機，特殊星光出現一次，位移為零，瞄準不變。 |
| PASS | 在森林、村莊、雪地、洞口和熔岩礦坑檢查[十種環境反應](../test_output/wizard_idle_locations.png)。已看過[短髮轉身](../test_output/wizard_weave_hair.png)、[衣裝與法杖前後](../test_output/wizard_weave_gear.png)和[日夜與戰鬥動作](../test_output/wizard_weave_play.png)。 |
| PASS | `wizard_test.gd` 通過，涵蓋髮束與描邊、回彈、地點和天氣選擇、特殊待機間隔、移動／施法／翻滾中斷、握點及換區。另以 60 FPS 取樣，揮手時左手相鄰兩幀的最大旋轉量從約 35° 降到約 10°。 |
| PASS | `face_range.gd`、兩個試衣間測試通過，`tests/style_test.gd` 1544 通過、0 失敗。執行 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_weave` 並檢視[正式森林日夜](../test_output/wiz_weave_daynight.png)。 |
| NOT RUN | 真人鍵盤手感、手機實機與音效試聽。 |

### 持杖步態、施法與肩滾

本輪只調整森林 3D 試作。從 [wizard_windows.cmd](../tools/tide_mage/wizard_windows.cmd) 啟動，按 J 切全身，移動時可按 K 看收杖、屈膝、右手撐地、肩背翻過和起身接步。K 的預覽由 0.64 秒改為 0.74 秒，沿用玩家位移，不給無敵幀。若在試作內觸發近戰翻滾，動畫跟隨原有 0.30 秒判定。未改正式像素角色、移動速度、施法判定或音效。

巫師的靴子隨實際位移交替落地，倒退和橫移也跟著移動方向換步。右手四指圍住木柄，拇指抵住食指，握點和腕骨分開。施法先轉肩再送杖，蓄力時保留預備姿勢，取消則放下。翻滾中光照範圍隨杖縮小。`wizard_steps.gd` 和其 UID 要一起保留。翻滾的高度曲線以這套帽子、肩披、袖口和靴底校準，換衣裝或身材後需要重新量。

| 進度 | 驗收 |
| --- | --- |
| PASS | 已抽查[12 秒前後對照](../test_output/wizard_motion_compare.mp4)及[本輪連拍](../test_output/wizard_motion_strip.png)。影片左邊為 `19c7788`，右邊為本輪。相同腳本指定移動、蓄力和出手時機，隱藏怪物與 HUD，末段三分之一倍速。 |
| PASS | [森林戰鬥實錄](../test_output/wizard_motion_game.mp4)透過腳本操作既有玩家與怪物，確認兩次火法、一次 K 翻滾及遊戲鏡頭。兩支影片均無聲。另看過[日夜與動作截圖](../test_output/wizard_motion_play.png)。 |
| PASS | 以每秒 60 幀比較原地翻滾，旋轉中心相鄰兩幀升降量的最大差值約由 14.5 降至 6.0 公分。地面平坦時，模型最低點距離地面約 −0.2 到 +3.1 公分，忽略描邊、動態髮尾和法杖。跑動時另有正常騰空。這是姿勢量測，沒有改動碰撞體。 |
| PASS | 森林內以固定 30、60、120 FPS 測試換向、移動瞄準和急停，累計步伐與實際路程相符。另確認 30 FPS 碰到障礙時速度歸零且收步。`wizard_test.gd` 涵蓋支撐腳、握點、蓄力取消、收杖光照、K 與近戰翻滾。`face_range.gd`、兩個試衣間測試與 `tests/style_test.gd` 都通過，風格測試 1463 通過，0 失敗。 |
| PASS | 執行 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_motion`，已查看[正式版森林日夜](../test_output/wiz_motion_daynight.png)。 |
| NOT RUN | 真人鍵盤手感、手機實機與音效試聽。 |

### 眼眶受光與短髮分束

本輪以已推送到 main 的 `05589cf` 為對照，只更新森林 3D 巫師。眼窩到鼻根的陰影、眉骨和眼瞼的亮面跟著光線變化，眨眼時上眼皮的摺線一起收起。轉身時角膜亮點輕移。眼眶深度由臉部材質呈現，保留原有眼型、視線與臉部曲面。瀏海補出細髮尖，耳前與後髮的寬束之間增加窄束和順著髮流收筆的反光。從背後能看見髮束從帽簷下連到頸後，近看仍可辨認出較寬的髮片。正常遊戲距離主要看見整體明暗與髮尾。正式像素版、玩法和音效未改。

| 進度 | 驗收 |
| --- | --- |
| PASS | 兩版臉部 47,012 個頂點逐點相同，`features.gd` 與 `05589cf` 相同。已看[原圖與前後兩版](../test_output/wizard_socket_anime.png)、[眼眶近拍](../test_output/wizard_socket_eyes.png)、[四時段受光](../test_output/wizard_socket_light.png)、[髮束](../test_output/wizard_socket_hair.png)、[後髮](../test_output/wizard_socket_back.png)。兩版使用相同鏡位，坎蒂絲與夜蘭為使用者提供的近似角度截圖。 |
| PASS | 已看[表情連拍](../test_output/wizard_socket_act.png)，並抽查[10 秒無聲 360° 轉身與緩速施法](../test_output/wizard_socket_turn.mp4)及側面與背面連續幀。影片左右分別為上一版與本輪。 |
| PASS | 已看[森林日夜、走路、施法和翻滾](../test_output/wizard_socket_play.png)。執行 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_socket` 並查看[正式版森林日夜](../test_output/wiz_socket_daynight.png)。 |
| PASS | `wizard_test.gd`、`face_range.gd`、試衣間與側臉版 `--test` 均通過。`tests/style_test.gd` 1463 通過，0 失敗。 |
| NOT RUN | 此輪未做真人鍵盤試玩、手機實測或音效試聽。 |

### 眉眼放鬆、轉頭時的視線與短髮擺動

這次的「上一版」是下方「眼神、短髮層次與施法表情」的本機版本。森林 3D 試穿保留圓頦與中性嘴角。待機時上眼瞼多蓋住一點虹膜，深紅眼底的橘色亮環改成小塊暖色反光，眼尾收成較細的兩筆。斜看時減少遠眼被臉頰壓扁的程度，轉到側面時讓它沿輪廓退到鼻樑後。眼睛依然畫在臉部材質上，依動作和時間移動，沒有追蹤場上的敵人。

待機側看時眼睛先動，眉梢和眼瞼稍後跟上。蓄力時定睛，出手略睜大，收杖放鬆。髮根固定，鬢髮順著臉頰向下收尖，髮尾隨轉身與腳步擺動。`wizard_locks.gdshaderinc` 由髮色與輪廓共用，需一併保留。遠看以短髮輪廓和眉眼明暗為主，按兩次 J 進入近拍，左右鍵可看轉頭變化。試衣間其他人物保留原本眉眼。正式版與聲音未改。

| 進度 | 驗收 |
| --- | --- |
| PASS | 同場比對上一版與新版，臉部 47,012 個頂點完全相同。已看[坎蒂絲、夜蘭原圖與兩版巫師](../test_output/wizard_detail_anime.png)、[眉眼前後對照](../test_output/wizard_detail_eyes.png)、[表情變化](../test_output/wizard_detail_expression.png)、[35° 到 49°](../test_output/wizard_detail_angles.png)及左右轉頭近拍。原圖是使用者提供的截圖，取景角度近似。 |
| PASS | 抽看[10 秒同步轉頭與放慢的施法動作](../test_output/wizard_detail_turn.mp4)（無聲，30 fps）及[正側面和夜景](../test_output/wizard_detail_pose.png)。已看[森林日夜、走路、施法與翻滾](../test_output/wizard_detail_play.png)。執行 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_detail`，檢視[正式版日夜畫面](../test_output/wiz_detail_daynight.png)。 |
| PASS | `wizard_test.gd` 增加側看與抬眉先後、跑動取消側看、施法後放鬆、轉身跨過 ±π、髮色與輪廓同步等檢查。森林整合、`face_range.gd`、試衣間與側臉版 `--test` 全通過。`tests/style_test.gd` 1463 通過，0 失敗。 |
| NOT RUN | 本輪未做真人鍵盤試玩、手機實測或音效試聽。 |

### 眼神、短髮層次與施法表情

「上一版」是下方圓頦第二輪的本機版本。臉型、下巴和五官基準位置沿用上一版。黑短髮巫師的深紅虹膜上方壓暗，下方留琥珀色反光。前髮、耳前和後髮補長短錯落的髮束，亮面跟著髮流，帽簷下收暗。眼下留暖色，背光面略帶冷色。正側面看得見鬢角的細束繞過眼尾。一般遊戲距離以短髮輪廓和眉眼明暗最明顯，虹膜與唇線細節要在近拍看。

待機嘴角保持平直，合眼快、睜眼慢，睜眼後偶爾往側邊看。蓄力時收眉並穩住視線，出手短暫張口，收杖後放鬆。翻滾時閉眼。視線依待機時間與動作變化，沒有追蹤附近的敵人。嘴型由臉部材質呈現，轉到正側面時淡出。試衣間其他角色保留原本表情，正式像素版與聲音未改。

| 進度 | 驗收 |
| --- | --- |
| PASS | 逐點比對新舊兩版臉部網格，47,012 個頂點相同。已看[坎蒂絲、夜蘭原圖與新舊版](../test_output/wizard_gaze_anime.png)，原圖與實機視角近似。另看[頭髮正側面與夜間](../test_output/wizard_look_hair.png)、[表情連拍](../test_output/wizard_look_act.png)並抽看[10 秒無聲同步對照](../test_output/wizard_look_turn.mp4)。短片以相同頭部姿勢重播轉頭與放慢的施法動作。 |
| PASS | 看過[森林日夜、走路、施法與翻滾](../test_output/wizard_look_play.png)。另執行 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_look` 並查看[正式版日夜](../test_output/wiz_look_daynight.png)。 |
| PASS | `wizard_test.gd` 新增眨眼、視線、蓄力、出手、翻滾與表情恢復檢查。森林整合、`face_range.gd`、試衣間和側臉版 `--test`、`tests/style_test.gd`（1463 通過，0 失敗）均通過。 |
| NOT RUN | 本輪未做真人鍵盤試玩、手機實測或音效試聽。 |

### 圓頦第二輪 · 下唇與鼻翼的側面轉折

本輪的「上一版」是下面收頰 5.9% 後的本機版本。黑短髮巫師在鼻翼高度再收 3.0%，嘴線處只收 0.1%。下唇中央下緣略往前，嘴角仍貼合臉頰。鼻翼往外稍微上揚，再緩緩融入頰面。正面降低鼻孔和唇峰的線條對比，轉到 35° 時鼻翼上不再有一條紅色描邊，轉到正側仍看得見鼻尖。耳垂隨圓頦造型略往上藏，避免收頰後從鬢髮間露出一小角。正式像素版未改。

沿用前一輪鼻尖至頦底等高的量法，y = .136 的臉寬由比 2B 寬 25.8% 變為寬 22.0%。另一個指標是下顎寬除以眼線處臉寬，巫師約 62%，已靠近[動漫試作估算範圍](../tools/tide_mage/FACE_GUIDE.md) 61–68% 的下緣。這是試作的造型參考，原圖有頭髮遮擋與透視。建議保留這版頰寬和簡潔的正面鼻唇，用 2B 校對轉頭時的曲面。2B 下唇仍較厚，鼻翼外緣更分明。

| 進度 | 驗收 |
| --- | --- |
| PASS | 逐點比對上一版，y ≤ .075 的 21,896 個頂點最大位移為 0。近頦寬仍為眼線處臉寬的 33.7%，側面後退比例仍為 44.5%。 |
| PASS | 已看[原圖和新舊版上色對照](../test_output/wizard_balance_anime.png)、[森林近拍](../test_output/wizard_balance_forest.png)、[2B 和兩版灰模](../test_output/wizard_balance_comparison.png)及[鼻唇側面放大](../test_output/wizard_balance_lip.png)。上色參考圖角度近似，灰模使用相同正交鏡頭與光源。已抽看[8 秒無聲同步轉頭](../test_output/wizard_balance_turn.mp4)。 |
| PASS | 已看[巫師日夜、走路、施法與翻滾](../test_output/wizard_balance_play.png)。另執行 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_balance`，已看[正式版日夜圖](../test_output/wiz_balance_daynight.png)。 |
| PASS | `wizard_test.gd` 驗證收頰、下唇曲線、兩側鼻翼外緣、下巴、換臉描邊與森林操作。`face_range.gd`、試衣間和側臉版 `--test`、`tests/style_test.gd`（1463 通過，0 失敗）均通過。 |
| NOT RUN | 未做真人鍵盤試玩、手機實測或聲音試聽。 |

### 圓頦微調 · 收頰、唇峰與鼻翼

只改 3D 試作的圓頦臉型。以 `b68b3f3` 為基準，鼻翼高度的頰寬收了 5.9%，到嘴角只收 1.2%。上唇兩側略微隆起，唇縫中央稍向下，嘴角保持放鬆。鼻翼和鼻小柱之間留淺凹，轉頭時遠側的鼻孔陰影淡出。鼻唇區重新分配頂點，整張臉仍是 47,012 個頂點。頸部、其他臉型和正式版像素角色未改。

將本機 2B 參考與巫師的鼻尖到頦底高度對齊，取 y = .136 的三角面水平截線，量左右最寬處。巫師在這一圈由比參考寬約 34% 降至約 26%，仍保留動漫造型的寬頰和小下巴。2B 的下唇更飽滿，鼻翼外緣也更清楚。參考模型未放入專案。

| 進度 | 驗收 |
| --- | --- |
| PASS | 和 `b68b3f3` 逐點比對，y ≤ .075 的 21,896 個頂點最大位移為 0。近頦寬仍佔眼線寬 33.7%，側面頦前點後退量仍為鼻尖到頦底高度的 44.5%。 |
| PASS | 已看[2B 與兩版灰模](../test_output/wizard_cheek_comparison.png)和[森林新舊近拍](../test_output/wizard_cheek_forest.png)的正面、35°、90°，另抽看[8 秒同步轉頭](../test_output/wizard_cheek_turn.mp4)。短片固定姿勢、無音軌。 |
| PASS | 已看[巫師日夜、走路、施法和翻滾](../test_output/wizard_cheek_play.png)。另跑 `tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_face` 並看過[正式版日夜](../test_output/wiz_face_daynight.png)。 |
| PASS | `wizard_test.gd` 新增頰寬、左右唇峰和鼻翼檢查，並縮小頦寬和側面後退量的允許誤差。`face_range.gd`、試衣間和側臉版的 `--test`、`tests/style_test.gd`（1463 通過，0 失敗）均通過。 |
| NOT RUN | 本輪未做真人鍵盤試玩、手機實測與音效試聽。 |

### 圓頦再修 · 正面收尖、側面保留厚度

黑短髮巫師開場用的「圓頦」已更新。沿下頰往中央收，頦尖只留小圓角。側面保留下唇下方的淺凹和下巴前緣，前頸由領口微微前傾，再轉向頦底。調整頸側陰影與領口內緣，讓抬杖時的轉折也看得清楚。斜收、柔弧的臉型和正式像素角色維持原樣。2B 模型與原圖只用於本機比對。

相對於 `b622f4a`，取最接近指定高度的完整網格環，以眼線處臉寬為 100。近頦端（y = .061）由 43.2 收到 33.7，下顎（y = .106）由 72.0 收到 64.6。原先只量 z > .106 的前半臉，會漏掉眼線兩側最寬處，以上新舊數字均按整圈重測。側面另以鼻尖到頦底的高度為 100，頦前點比鼻尖後退 44.5。巫師的頰面仍比 2B 寬，唇峰和鼻翼較簡化。

| 進度 | 驗收 |
| --- | --- |
| PASS | [原圖與兩版巫師](../test_output/wizard_anime_comparison.png)按眼線至頦底等高比較，原圖角度為近似。另看[2B 與兩版灰模](../test_output/wizard_jaw_comparison.png)，正面、55°、90° 使用同一組光線與正交鏡頭。 |
| PASS | [森林近拍](../test_output/wizard_jaw_portrait.png)、[日夜、走路、施法與翻滾](../test_output/wizard_jaw_play.png)與[8 秒同步轉頭](../test_output/wizard_jaw_turn.mp4)已看圖和抽幀。短片固定服裝和姿勢，只比較臉與頸部，無音軌。 |
| PASS | `wizard_test.gd` 新增前頸位置、弧度與整圈下顎比例檢查。`face_range.gd`、試衣間和側臉版的 `--test`、`tests/style_test.gd`（1463 通過）均通過。`tools/capture.sh --scene=forest --nohud --shots=day,night --tag=wizard_jaw` 已看[正式版日夜](../test_output/wiz_jaw_daynight.png)。 |
| NOT RUN | 這輪沒有真人鍵盤試玩、手機實測或重新試聽音效。聲音和操作未改。 |

### 初版試穿與接縫修正（b622f4a）

[試玩入口](../tools/tide_mage/wizard_windows.cmd) 以開發模式開啟原本的主場景和森林，只替換玩家外觀。正常開遊戲仍是像素主角。3D 模型固定黑短髮、深紅眼、紫色折尖帽、酒紅緞帶、金邊短袍、交叉鞋帶和琥珀杖。走路時帽尖和衣襬晃動，抬杖時金邊肩披會讓出手臂空間，原本的杖光跟著晶石。影片聽得到森林鳥鳴、選元素的提示音和火焰爆響，沿用原來的音效。

這次讀了 Harvey 提供的 2B RE-1861 模型，對齊鼻尖到頦底的高度，比較正中側切面和下顎橫截面。只取比例作參考，遊戲不需壓縮檔。黑短髮巫師預設用「圓頦」，保留小法師的眉眼，嘴角下方加寬，唇峰往兩頰淡出，喉前接到頦底。以鼻尖到頦底的高度為 100，距頦底約四分之一高度處的下巴相對鼻尖後退約 44，參考約 45。巫師兩頰仍較寬，鼻翼和唇形也較簡化。

J 切換鏡位，近拍按左右鍵各轉 45 度。B 切換斜收、柔弧和圓頦，P 切回像素。K 只播翻滾姿勢，沒有額外位移或無敵時間。其他操作與重拍方式見 [README](../tools/tide_mage/README.md)。

| 進度 | 驗收 |
| --- | --- |
| PASS | [灰模同角度對照](../test_output/wizard_reference.png)、[森林正面、斜側、側面](../test_output/wizard_portrait.png)、[三種側臉](../test_output/wizard_sides.png)、[走路與施法](../test_output/wizard_field.png)、[12 秒影片](../test_output/black_wizard.mp4) 已看圖、抽幀和試聽。近拍時暫停敵人，切到全身後恢復戰鬥，有兩次實際施法。 |
| PASS | `wizard_test.gd` 量測網格、檢查鏡位、換臉和頸部、還原紙片、移動、翻滾預覽、火法、杖光與森林往返村莊。試玩入口實窗啟動 125 幀。 |
| PASS | `face_range.gd`、原試衣間與獨立側臉版的 `--test`、`tests/style_test.gd`（1463 通過）。`tools/capture.sh --scene=forest --nohud --shots=day --tag=black_wizard` 已看正式像素版日景。 |
| PASS | [圓頦接縫修正前後](../test_output/wizard_neck_fix.png)與[三種臉型的抬頭、走路、蓄力、出手](../test_output/wizard_poses.png)已看圖。前頸沿下巴底部轉彎，側頸往耳後抬升，原有的水平凹痕已消失。施法扭肩和暫停換臉時，頸部跟著下顎轉。與參考相比，側面頸線仍較直。 |
| NOT RUN | 真人鍵盤手感、手機實機、全區域遮擋與各種受擊狀態。固定試穿造型尚未連動正式紙娃娃換裝與其他職業。 |

## 先前進度

最後更新　2026-12-28　3D 小法師只留三渲二新臉（`tools/anime_mage/`），身高統一成 1.45 公尺，見本頁第一節。原版臉、側臉版（`tools/tide_profile/`）和 `face_shapes.gd`、`face_styles.gd`、`wizard_hair.*`、`fringe_shadow.gd` 已移除，下面更早的紀錄提到它們時只作歷史參考，指令已不能執行。2026-12-25　新增怪物美術外包工具並修正岩衛原型；另外做了主角與四種怪物的全 3D 試作（`tools/lab_3d/`），Harvey 看過對照圖後決定維持 HD-2D，試作不再往下做，正式遊戲沒有改。下一步是 Harvey 拿提示詞請 Gemini 或 GPT 畫怪物，畫好再轉回圖集。以上都還沒提交。2026-12-24　`feat/soft-spell-fx` 併入 main，玩家著火改用和怪物相同的柔邊火焰。法術特效現況：火、雷、土、奧術、生命與八種融合元素（蒸汽、霧、木、電漿、水晶、金屬、光、魔晶）是寫實柔邊；冰只有起手與冰錐是柔邊；水整套與冰的命中依 Harvey 的選擇留在像素版；毒、熔岩、超導、磁力判定為保留，仍是像素版。簡報列的招式到此全部做完；八種融合元素 Harvey 看過對照圖與動態預覽後決定全部保留。四種怪物已全部改成像素紙片，舊的 3D 怪物檔案已刪除。森林魔物第二稿已完成，兩版均保留待 Harvey 看稿。12 種主動融合特效已接入正式遊戲。上一輪獨立試作保留在 `tools/vfx_lab/`。日夜、季節與天氣進度見下節。

## 星潮小法師 · 側臉版（2026-12-26，已於 2026-12-28 移除）

Harvey 要求優化 3D 臉型的側面，當時在 `tools/tide_profile/` 另做一版：從正側面看得到整隻眼睛、臉頰和下顎線，馬尾露出耳朵。兩天後整個人物改成三渲二，側臉的要求由新版接手，這一版依 Harvey 指示刪除。舊圖留在本機 [短髮](../test_output/tide_profile_bob.png)、[馬尾](../test_output/tide_profile_pony.png)、[長髮](../test_output/tide_profile_long.png)，程式在第一節寫的備份檔裡。

## 森林試衣間 · 小法師可切換兩種 N7 臉型（2026-12-26，獨立試作）

僅限 `tools/tide_mage/`。森林試玩版預設「柔弧」（夜蘭），可按 `9` 或在「臉型」欄切換「原版」「斜收」（坎蒂絲）「柔弧」。按 `B` 換墨藍短髮，`F` 近拍，右鍵拖曳轉頭。每個試玩角色在進場時準備三張臉，選擇保留到這次試玩結束。換裝、換身形和移動都不重置。轉台和小法師共用同一套曲面生成，嘴線依臉型定位。小法師保有自己的眼睛、膚色、眨眼和表情。頸部從三套衣服拆出，改接胸口並隨臉型切換。短髮鬢角和耳墜往後收，馬尾和長髮仍會遮住部分側臉。正式遊戲與聲音未改。

看本機 [三欄對照](../test_output/astral_face_shapes.png)、[雙側角度](../test_output/astral_face_shapes_angles.png)、[實際試衣間](../test_output/astral_silk_zoom.png)、[左斜收、右柔弧的 12 秒森林影片](../test_output/astral_mage_faces.mp4)。影片無聲，近拍轉頭後拉遠，依時間軸走路、施法、翻滾。操作與重拍方式見[說明](../tools/tide_mage/README.md)。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| 初拍與擴充測試 | FAIL | 耳前短髮遮眼且壓到下顎，改走向後移開耳墜。組圖檔名前綴型別推斷失敗，已明定字串再跑。 |
| `play.gd -- --test` | PASS | 無視窗及實窗檢查通過。實窗驗證鍵盤、箭頭、套裝、近拍、換身形、移動、施法、碰撞、翻滾與臉型保留。 |
| `face_range.gd`、`face_styles.gd`、`face_shapes.gd` | PASS | 看過 81 組造型、左右轉頭與影片抽幀。斜收下巴較尖，柔弧的顎底較平。重拍兩位轉台人物後，正面與側臉輪廓維持原有外觀。 |
| `tools/capture.sh --scene=forest --nohud --shots=day --tag=trial_shapes` | PASS | 已看 `shot_day_trial_shapes.png`，正式森林橋旁仍為像素小法師。 |
| 真人操作、手機、完整遊戲回歸、聲音重聽 | NOT RUN | 本次不涉及正式版玩法。 |

## 雙人轉台 · 對齊側面參考後修顎底和前頸（2026-12-26，獨立試作）

P11 → N7。使用本機已有的側面近拍與多視圖，依鼻尖到頦底的高度等比對齊。坎蒂絲從下唇往後斜收，縮短頦尖圓弧。夜蘭延長顎底並把喉前轉折往後移。兩人維持頭部高度，抬高金領和頸環，頸側描邊變細。坎蒂絲可見顎底上斜約 20° → 22°，參考約 23°。金箍擋住原圖的喉部，試作仍多露一段前頸。夜蘭頦底至喉前約 16° → 9°，兩張小圖參考約 9–10°。角度取自截圖，只能估讀。正面眼距與顎寬不變。沒有改正式遊戲和小法師的造型或聲音。

看本機 [原圖／P11／N7](../test_output/astral_jaw_reference.png)、[完整側臉](../test_output/astral_jaw_profiles.png)、[正面](../test_output/astral_jaw_front.png)、[12 秒無聲轉台](../test_output/astral_jaw_orbit.mp4)。來源、量法和重拍指令見[臉型基準](../tools/tide_mage/FACE_GUIDE.md)。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| 中間版 | FAIL | 夜蘭延長顎底後斜側過寬，頸部陰影突入下顎。已收窄顎底內側並補頸部截面。坎蒂絲的舊側面檢查要求頦前凸，與近拍的斜收輪廓衝突，依參考重訂專屬範圍。 |
| `face_range.gd` | PASS | 保留正面和 30° 斜側限制，補顎底斜度檢查。未套頭部姿勢的模型分別為 19.9°、10.6°。 |
| `atelier.gd` 截圖、操作與錄影 | PASS | 看過兩人各 19 張與 1600×900、60 fps 影片抽幀。轉側時能辨識下顎與喉部的轉折，夜蘭偏長的斜瀏海依舊遮住另一眼。 |
| `play.gd -- --test`、`face_styles.gd` | PASS | 移動、碰撞、施法、翻滾、鏡頭與試衣間自動檢查通過。看過小法師 27 種組合。之後只細修夜蘭頸側。 |
| `tools/capture.sh --scene=forest --nohud --shots=day --tag=jaw_n7` | PASS | 已看 `shot_day_jaw_n7.png`，木橋旁仍是像素小法師。 |
| 真人操作、手機實機、完整遊戲回歸與聲音重聽 | NOT RUN | 轉台僅驗收畫面。 |

## 雙人轉台 · 側臉、下巴與頸部（2026-12-26，獨立試作）

J9 → P11，只改 `tools/tide_mage/` 的坎蒂絲與夜蘭轉台，未套用到正式版或小法師。兩人鼻尖到嘴唇的落差減小，下唇下方保留淺凹，下巴前移後轉圓，顎底向上收至頸部。脖子略延長、收窄，領口上方再放寬。鬢髮和坎蒂絲的金箍往耳側讓開，從 Harvey 截圖的方向能看見近眼及完整下巴。夜蘭反向仍有斜瀏海遮眼。轉台無聲。

本機 `test_output/` 的 `astral_side_comparison.png`、`astral_side_chin.png`、`astral_side_front.png` 左邊是 J9，右邊是 P11。動態見 `astral_side_orbit.mp4`。以眼線到下巴為 100，唇縫至下巴前緣的後退量，坎蒂絲由 15.5 降至 5.2，夜蘭由 9.5 降至 4.9。這是模型量測值，詳見[臉型基準](../tools/tide_mage/FACE_GUIDE.md)。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| 舊側面與中間版 P10 | FAIL | J9 深度範圍保留了後縮的下巴。重訂兩人側面範圍後，逐環檢查又抓到 P10 頦底反折，P11 已修正最底一段曲面。 |
| `face_range.gd` | PASS | 保留正面與 30° 斜側寬度檢查。兩人正面眼距、顎寬不變，唇頦溝、頦前弧與顎底均通過檢查。 |
| `atelier.gd -- --snap --eyes --turns`、`--test`、`--film` | PASS | 每人 19 張，已看兩側轉頭與閉眼，另抽看 12 秒 1600×900、60 fps 的雙人影片。頦底、頸部和衣領有清楚間距。 |
| `play.gd -- --test`、`face_styles.gd` | PASS | 移動、碰撞、點選施法、翻滾、鏡頭與試衣間操作通過。看過小法師 27 種造型與表情。 |
| `tools/capture.sh --scene=forest --nohud --shots=day --tag=side_portraits` | PASS | 已看 `shot_day_side_portraits.png`，日間木橋旁仍為像素小法師。 |
| 真人操作、手機實機、完整遊戲回歸、聲音重聽 | NOT RUN | 本輪未改聲音。 |

## 雙人轉台 · 坎蒂絲下顎和夜蘭上頰髮束（2026-12-26，獨立試作）

本輪從 W5 調到 J9。坎蒂絲嘴角下方的下顎兩側稍微放寬，再收向頦尖，維持側面鼻唇線。夜蘭沿用 W5 的臉，近眼外側的鬢髮順著顴骨往耳側繞，眼尾前留長短不同的兩縷，斜瀏海下緣另補分束。正式版和小法師造型未改，轉台無聲。

本機 `test_output/astral_cheek_comparison.png`、`astral_cheek_detail.png` 和 `astral_cheek_guides.png` 由左至右是原圖、W5、J9。以眼線到下巴為 100，坎蒂絲往下 80 的臉寬約 66 → 70，夜蘭往下 35 的可見臉寬約 107 → 111，兩處取整後與原圖一致。坎蒂絲更靠近頦尖的位置仍略寬，夜蘭的髮束分界比原圖明顯。測量方法見[臉型基準](../tools/tide_mage/FACE_GUIDE.md)。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| 中途造型和斜側檢查 | FAIL | 夜蘭第一稿鬢髮轉折太硬。坎蒂絲 J8 斜側近頦端寬度 73.53，超出 73.5，後續調整兩側的放寬幅度。 |
| J9 `face_range.gd` | PASS | 保留原檢查範圍。兩人斜側寬度分別為 73.26 和 65.01，眼距、鼻唇和唇頦深度通過。 |
| `atelier.gd` 拍圖、操作和影片 | PASS | 看過兩人各 11 張圖與 `astral_cheek_orbit.mp4` 的 12 秒抽幀。轉頭時保留下巴前緣，夜蘭眨眼可見眼瞼閉合，鏡位和切換操作通過。 |
| `face_styles.gd`、`play.gd -- --test`、`tools/capture.sh --scene=forest --nohud --shots=day --tag=cheek_portraits` | PASS | 27 組試衣間造型與正式森林日景已看，森林仍是像素角色。小法師行走、碰撞、瞄準、換裝、施法和翻滾操作測試通過。 |
| 真人試玩、手機、完整遊戲回歸、音效重聽 | NOT RUN | 在 Windows 驗證獨立試作及森林日景。 |

## 雙人轉台 · 臉頰與下顎寬度（2026-12-26，獨立試作）

只調整 `tools/tide_mage/` 的坎蒂絲和夜蘭。坎蒂絲兩側鬢髮繞出上頰，在嘴角附近才向內收。夜蘭近眼下方多露出一段臉頰，短髮延至下頰，轉頭時下巴靠耳側的輪廓更窄。兩人保留眼距、唇形與頦前弧度。小法師、正式版和音效維持原樣，影片無聲。

本機 `test_output/astral_width_comparison.png`、`astral_width_guides.png`、`astral_width_profiles.png` 依序為原圖對照、臉寬標線和側面對照，每張由左到右為參考、G11、W5。以眼線到下巴為 100，12 列可見臉寬的平均絕對差，坎蒂絲約 8.5 → 2.1，夜蘭約 7.8 → 1.5。坎蒂絲靠近頦端仍略窄，夜蘭上頰仍有些遮擋。數字包含頭髮遮擋及原圖估讀誤差。詳見[臉型基準](../tools/tide_mage/FACE_GUIDE.md)。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| 中途斜側檢視 | FAIL | 第一稿夜蘭眼尾露出太多，耳側較長的髮束也跟著下降。最後分開調了眼尾與下頰的髮束。 |
| `face_range.gd` | PASS | 三張臉的既有檢查通過。新增無髮網格轉 30° 的近頦端寬度檢查，坎蒂絲 71.09、夜蘭 65.01。 |
| `atelier.gd -- --snap --eyes`、`--test`、`--film` | PASS | 看過兩人各 11 張截圖與 `astral_width_orbit.mp4` 的 12 秒轉台抽幀。眼皮能完整閉合，側臉唇線和下巴前緣保留。換人、鏡位、拖曳及滾輪測試通過。 |
| `face_styles.gd`、`play.gd -- --test`、`tools/capture.sh --scene=forest --nohud --shots=day --tag=width_portraits` | PASS | 已看 27 組試衣間造型與正式版森林截圖。小法師換裝、走路、瞄準、碰撞、施法和翻滾測試通過，森林仍是像素角色。 |
| 真人操作、手機、全遊戲回歸、音效重聽 | NOT RUN | 本輪在 Windows 驗證轉台及相關試作。 |

## 雙人轉台 · 唇形、下巴與髮流（2026-12-26，獨立試作）

兩個定姿模型在 `tools/tide_mage/`。後續沿用更新後的[臉型基準](../tools/tide_mage/FACE_GUIDE.md)。坎蒂絲的上唇到唇縫先向後收，下唇微前突，消除正面橫過嘴角的暗帶。夜蘭的頦前段較直，底部短弧收平，髮頂降低並縮窄，耳側留出耳鉤位置。兩人另做沿髮束的分線和成片高光，調整眉眼、髮冠、髮箍和頸飾。兩人保留各自的側面曲線與眼神。正式遊戲未接入，聲音未改，轉台影片無聲。

本機對照見 `test_output/astral_curve_comparison.png`、`astral_curve_profiles.png`、`astral_curve_costumes.png` 及 `astral_curve_orbit.mp4`。前兩張各由左到右是參考、F9、G11。以 850×1000 側臉近拍估算，鼻尖至下巴前緣的平均水平差，坎蒂絲約 6.0 → 1.0 px，夜蘭約 3.0 → 0.7 px。只代表該視角的輪廓。夜蘭參考解析度低，眼角遮擋、金屬反光、毛領和姿勢仍有差異。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| 中途曲面與髮型檢查 | FAIL | 坎蒂絲唇至頦落差曾達 16.18，超過 16。縮髮冠時側面曾露出頭皮，夜蘭鬢髮也曾遮到耳垂。均已調整。 |
| `face_range.gd` 最終檢查 | PASS | 三張臉的共同範圍通過。坎蒂絲唇至頦落差 15.53，上下唇相對唇縫 10.36、0.48，夜蘭頦前深度差 0.81。 |
| `atelier.gd` 的 `--snap --eyes`、`--test`、`--film` | PASS | 每人各 11 張，已看正面、側面、斜側、眨眼、全身和 12 秒轉台抽幀。換人、拖曳、鏡位和滾輪正常。 |
| `face_styles.gd`、`play.gd -- --test`、`tools/capture.sh --scene=forest --nohud --shots=day --tag=curve_portraits` | PASS | 檢視 27 組試衣間造型與正式版森林截圖。小法師試玩通過移動、換裝、追蹤、碰撞、施法和翻滾，正式版仍用像素角色。 |
| 真人操作、手機、完整遊戲回歸、音效重聽 | NOT RUN | 本輪只在 Windows 驗證轉台和相關試作。 |

## 星潮小法師 · 眼型、側臉與比例範圍（2026-12-26，獨立試作）

Harvey 要保留坎蒂絲和夜蘭的臉型及共同範圍。後續做同畫風角色先讀[臉型基準與量法](../tools/tide_mage/FACE_GUIDE.md)。眼線到下巴為 100，雙眼中心距 90–97、單眼寬 37–49、嘴線 60–66。下顎和近頦端分別收至眼線處臉寬的 61–68% 和 32–39%。後兩項和側面深度是模型試調值。外部參考共 26 張，本機 `test_output/portrait_guides/index.html` 依角度列來源。坎蒂絲對照[側臉與眼睛](https://www.hoyolab.com/article/34570805)，夜蘭對照[近正面](https://www.hoyolab.com/article/32962367)和[多視圖](https://xaydungso.vn/blog5/yelan-genshin-model-vi-cb.html)。

轉台可見坎蒂絲的異色菱形瞳、較深的鼻唇落差和往後收的頦底，夜蘭眼尾較高，青綠虹膜下緣有花形亮面，頦底弧線較平。兩人各自調整髮束、金飾、布料和毛領。側面仍有差距，坎蒂絲的唇部轉折較淺，夜蘭下巴略圓，髮絲和衣褶較簡化。小法師試衣間沿用圓眼與平嘴，短髮、馬尾、長髮共用新眼線與下顎。正式版、像素 NPC 和聲音未調整。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| `face_range.gd` 初測 | FAIL | 小法師鼻尖至唇線落差 14.56，側面嘴唇偏前。 |
| `face_range.gd` 重測 | PASS | 小法師唇線略降並內收，落差 16.68。坎蒂絲 28.43、夜蘭 21.28。三張臉的寬度、對稱、頦底後收與各自深度均通過。 |
| `atelier.gd -- --snap --eyes`、`--test` 和 `--film` | PASS | 兩人各 11 張。看過開眼、半閉、閉眼、兩側輪廓和 12 秒無聲定姿轉台抽幀，切換、拖曳和縮放測試通過。看 `test_output/astral_iris_comparison.png`、`astral_iris_profiles.png`、`astral_iris_orbit.mp4`。 |
| `face_styles.gd`、`study.gd` 和 `play.gd -- --test` | PASS | 看過 27 組表情、髮色與髮型，日夜近拍、走路、出手和翻滾。視窗和無畫面測試均通過近拍追蹤、移動、碰撞、換裝與施法。 |
| `tools/capture.sh --scene=forest --nohud --shots=day --tag=iris_refine` | PASS | 已看 `shot_day_iris_refine.png`，正式森林木橋旁仍是像素主角。 |
| 真人操作、手機實機、試玩音效重聽、全遊戲回歸 | NOT RUN | 本輪只驗證 Windows 造型、動作腳本和森林截圖。 |

## 星潮小法師 · 臉部比例對照與雙人轉台（2026-12-26，獨立試作）

依 Harvey 提供的坎蒂絲、夜蘭截圖，在 `tools/tide_mage/` 以現有曲面、髮束和材質另建兩個全身定姿模型。用 [atelier_windows.cmd](../tools/tide_mage/atelier_windows.cmd) 開轉台，按 1、2 換人，F 切鏡位，滑鼠拖曳環視、滾輪縮放，R 復位。服裝與飾品參考[坎蒂絲外觀](https://www.hoyolab.com/article/10365181)、[坎蒂絲頭飾](https://www.gcosplay.com/products/genshin-impact-candace-headwear-cosplay-accessory-prop)及[夜蘭多角度圖](https://ol.3dmgame.com/gl/182697.html)。背面花紋和冠飾有推估，髮絲、毛領、指節與衣褶較簡化。兩人只在轉台顯示，沒有接入正式版或試衣間。

用眼線至下巴距離當 100，對齊近正面原圖和小法師調整前後同鏡位截圖。坎蒂絲的瞳距、眼線至口線約 93–95、63。小法師從約 103、56 改到約 95、63。原圖臉部只有約 46 像素的眼下高度，這些值是圖面估計。下顎截面 y = .106 半寬從 .139 收到 .125，保留下巴端點高度，側面鼻尖稍收、唇頦溝隨口線下移、下巴往前。短髮、馬尾與長髮共用新版臉型。保留小法師圓眼及自然閉嘴。夜蘭眼尾較高、斜瀏海遮住遠眼，未把這些特徵套用到小法師。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| 轉台 `--snap` 與 `--film` | PASS | 兩人各七張，已看近拍、半身、全身、側背和 12 秒無聲轉台抽幀。可見異色瞳和額冠、側分短髮與發亮腕飾。見 `test_output/astral_portraits_final.png`、`astral_profiles_final.png`、`astral_duo.png`、`astral_double_orbit.mp4`。 |
| 轉台 `--test` | PASS | 初版事件測試 FAIL，改由節點接收按鍵和滑鼠事件，使用不同事件物件重跑，切換、復位、拖曳及滾輪通過。 |
| `study.gd`、`face_styles.gd`、`play.gd -- --test` | PASS | 看過 27 組、軍帽、晝夜和動作圖。無畫面版通過，多視窗並行時走路僅 .04 公尺而 FAIL，單獨重跑 .60 公尺，近拍追蹤、碰撞、施法、換裝和翻滾均通過。 |
| `silk_reel.gd -- --bob` | PASS | 強制在第 437 幀中止曾報資源未釋放。重新完整錄到 1692 幀正常退出。已抽看 `astral_polished_face.mp4`、`astral_polished_forest.mp4`，抽聽 8.4 到 17 秒有鳥鳴、腳步、出手音效。 |
| `tools/capture.sh --scene=forest --nohud --shots=day --tag=studio_calibration` | PASS | 已看正式版森林橋邊主角，仍是像素造型。 |
| 真人操作、手機實機、全套遊戲測試 | NOT RUN | 僅在 Windows 跑試作相關測試與森林截圖。 |

## 星潮小法師 · 保留圓眼，恢復墨藍短髮修正版下巴並增加臉部深度（2026-12-25，獨立試作）

Harvey 指定沿用目前的臉與先前修過的下巴，只套用試衣間所有 3D 造型。保留自然表情的圓眼、眉形、閉口與頭身比例。`tools/tide_mage/features.gd` 恢復下巴至下顎的截面，讓兩頰向下收窄，並調整眼窩、眉弓、頰面、鼻樑、鼻尖和上下唇的實際深度。`portrait.gdshader` 依光向和曲面控制鼻側與臉頰明暗，透過試衣間傳入的 `cut` 切換瀏海遮影。這輪沒有變更正式主角、NPC 或場景。

| 驗收 | 結果 | 實際觀察 |
| --- | --- | --- |
| `study.gd` 視窗近拍與日夜動作 | PASS | 已看正面、斜側、側面、軍帽、夜景、走路、出手與翻滾。正面下巴收窄，斜側看得見鼻樑到唇下的起伏。調整前後見 `test_output/astral_depth_compare.png`，上排為 22:23 的版本。 |
| `face_styles.gd` 換裝檢查 | PASS | 核對材質參數並看過 `astral_styles_0.png` 至 `astral_styles_2.png` 的 27 格。短髮、馬尾、長髮各配霜銀、栗紅、墨藍和自然、專注、開懷三種表情，共用同一組下顎曲線。 |
| `play.gd -- --test` 無畫面與視窗版 | PASS | 自動測試通過近拍追蹤、換裝與身形保留、走動碰撞、施法、翻滾。看過 B 再按 F 的短髮近拍。 |
| `silk_reel.gd -- --bob` 錄影 | PASS | 抽看 `astral_depth_face.mp4` 的 6.15 秒轉頭與 `astral_depth_forest.mp4` 的 27 秒森林演示。抽聽後者 8.4 至 17 秒，能聽到鳥鳴、腳步與施法聲。 |
| `tools/capture.sh --scene=forest --nohud --shots=day --tag=portrait_depth` | PASS | 已看 `shot_day_portrait_depth.png`，正式森林木橋上的主角仍是像素造型。 |
| 真人操作、手機實機 | NOT RUN | 本輪在 Windows 以 Godot 4.7.2 視窗和腳本驗收。 |

## 星潮小法師 · 聚焦臉部：柔美鵝蛋瓜子臉、Bezier 五官與去髮管內描邊（2026-12-25，獨立試作）

Harvey 指出上一版「差太多了吧」並聚焦在「臉的部份」（不動服裝肩甲結構）。本輪針對臉型曲面、五官筆刷與額前髮管內描邊做了結構重製，只動 `tools/tide_mage/` 與這份記錄；未碰觸 `mantle.gd`／`outfit.gd`／`apprentice.gd` 服裝造型與正式遊戲檔案。保留 `coiffure.gd` 既有的 `_bob()` 髮殼並壓薄髮束／加寬後側消除破洞，同時保留 `B` 鍵墨藍短髮快捷鍵。

主要修正：
- **`features.gd` 柔美鵝蛋瓜子臉＋Superellipse 平順正面臉盤**：把過高的下顎折角（`y = 0.114`）降到嘴巴下方（`y = 0.084`），在尖錐與圓寬間取平衡（`y = 0.030` 柔和收尖、`y = 0.084` 半寬 `0.128`）；正面雙眼區改採 Superellipse 平順臉盤（`pow(a, .58)` 混合），讓 3/4 視角遠眼保持端正不繞圓柱變形；正面法線球面柔化權重提至 `0.62`。
- **`portrait.gdshader` 解析 Bezier 書法五官**：新增二次 Bezier 漸變筆刷 `bezier_stroke()`，淘汰拼接直線。眼型改為水平柔和下眼瞼（自然 `slope = .018`、寬高比約 `1:0.54`）＋一體成形單一微揚貓眼飛翼（移除三叉刺）＋暖紅棕眼尾三角眼影＋淡粉內眼頭；瞳仁縮為精緻 `(.21, .27)` 配清晰亮青金內瞳環與賽璐珞上瞼罩影；眉毛上提至 `y ≈ 0.276` 露出開闊上眼皮與柔和弧線；鼻子改為柔和賽璐珞直角三角側影（移除孤立深棕黑痣）；嘴巴上提至 `y = 0.112` 改為平順微抿淡珊瑚玫瑰細唇線（移除 `◡` 字上翹弧與嘴角黑點）。
- **`contour.gdshader`、`mesh.gd`、`enamel.gdshader`、`coiffure.gd` 消除額前與貼臉髮管蟲條內描邊**：`contour.gdshader` 新增 `depth_bias` 並將頭髮設為 `depth_bias = 8.5`、`weight = 0.48`，頭髮 Fresnel 邊緣壓暗減半、壓薄瀏海與鮑伯髮片、微調海霧長髮側鬢外移修正左頰穿模。
- **`hero.gd`、`play.gd`、`study.gd`、`silk_reel.gd`**：`fitted` 頭部改為 100% 等比圓顱 `Vector3(.548, .548, .548)`，近拍錨點對齊新眼線 `y = .210`（`study.gd` 距離 `1.46`）。

| 項目 | 狀態 | 結果 |
| --- | --- | --- |
| 無頭與實窗操作測試 | PASS | Godot 4.7.2 無視窗與 1600×900 Vulkan 視窗各跑一次 `play.gd -- --test`，皆 exit `0`（走路、橋欄阻擋、滑鼠瞄準、近拍追蹤 `z = -1.52`、68% 縮放、P/O 切換 `0.406 -> 0.542`、八槽換裝與翻滾全 `PASS`）。 |
| 多角度臉部與藍圖對照截圖 | PASS | 跑完 `study.gd`（1600×900）與 `proportions.gd`（720×900），皆 exit `0`。已實際逐張檢視 `astral_silk_bob_front.png`、`bob_night`、`silver_bob`、`bob_cap`、`front`、`quarter`、`profile`、`focused`、`laugh`、`moon`、`zoom`、`body_new.png`：頭髮內部蟲條描邊完全消失，呈現一體絲滑的賽璐珞髮面；鵝蛋瓜子下顎線柔美俐落、左頰髮尖穿模已消除；自然表情溫婉沉穩（水平柔和下眼瞼、開闊上眼皮、高柔眉、單一飛翼、小瞳仁寶石瞳、柔和三角側鼻影、平順微抿唇）；正側面小鼻尖與平順嘴部自然。 |
| 錄影重製、真人操作與手機 | NOT RUN | 未重跑 `silk_reel.gd` 錄影／音效與真人試玩／手機測試；服裝肩甲本輪依要求未動；外觀仍待 Harvey 最終確認。 |

## 星潮小法師 · 臉型並排比對與墨藍短髮修正（2026-12-25，獨立試作）

Harvey 指出上一版和兩張參考圖相差太多。先保留上次錄影及修改前的試作檔，再以同一日光、同一鏡位和同一姿勢，拍攝修正前後的正面與左轉 37°。三欄圖以眼睛到下巴的距離近似對齊，左欄是 Harvey 提供的參考，中欄是上一版，右欄是修正版。原圖有遮髮和透視差，無法據此確認精確的三維比例。下方歷史記錄的「1:1」不代表外觀已獲認可。

維持預設霜銀長髮。開啟 `tools/tide_mage/play_windows.cmd` 後按 B 可直接穿上對照用的墨藍短髮和月潮套裝，按 F 近拍並右拖轉向。點「月潮套裝」可還原霜銀長髮。正式遊戲與場景未修改。

| 項目 | 狀態 | 結果 |
| --- | --- | --- |
| 臉型與短髮 | PASS | 重做眼帶、臉頰到下顎的曲線，抬高鼻尖與鼻影，調整眼尾、虹膜、眉峰及唇線，預設閉口平視。短髮另做髮頂、斜瀏海、貼頰鬢髮和星形髮夾。已看 `study.gd` 日夜、斜面、側面、表情、軍帽和銀髮，三欄圖在本機 `test_output/astral_ink_comparison.png`。 |
| 原場景和可操作試作 | PASS | 已跑 `tools/capture.sh --scene=forest --nohud --shots=day --tag=curve_reference` 並看過像素主角。最終版 `play.gd -- --test` 有視窗通過，無視窗測試亦通過。B 在追蹤近拍中切換，回復預設、縮放、滑鼠瞄準、橋欄碰撞、八格換裝與翻滾都已檢查。 |
| 錄影與聲音 | PASS | `silk_reel.gd -- --bob` 以 60 fps 錄影。已檢視轉頭、眨眼、全身行走、施法、近景半速翻滾、木橋原速和夜間出手，抽聽鳥鳴、腳步、施法清響與落地聲。輸出 `test_output/astral_ink_face.mp4` 和 `test_output/astral_ink_forest.mp4`。 |
| 真人試玩與手機 | NOT RUN | 本輪使用固定時間軸與模擬輸入。部分角度瀏海會遮到外眼角，斜側面仍可看見遠眼。外觀待 Harvey 看圖。 |

## 星潮小法師 · 1:1 對標夜蘭／坎蒂絲輪廓重塑（2026-12-25，獨立試作，已由上節接續）

Harvey 看完前版後指出「感覺還是差了點什麼」，重貼夜蘭與坎蒂絲並要求「更加貼近他們的輪廓／以他們為藍圖造出一樣的來比對」。這輪仍只動 `tools/tide_mage/` 與這份記錄；正式版主角、場景、攝影機、專案設定與其他既有未提交變更皆未碰觸。

主要重塑：
- **`features.gd` 倒五角折角 V 臉與 3/4 緊緻削頰**：將先前偏寬的碗底圓臉收窄（眼線處 `half_x = 0.195`、嘴角高度 `y = 0.114` 設下顎折角、下巴尖落於 `y = 0.026` 並將尖端微潤為 `half_x = 0.028` 避免三角刺）；正面加入 `-.0115 * sin²(angle) * smoothstep(.235, .055, y)` 緊緻內收削切，徹底消除 3/4 視角遠側鼓腮；鼻尖強化為小巧挺拔微翹尖鼻（`y = 0.140`），雙耳貼合新窄顱寬（`x = 0.198`）。
- **`portrait.gdshader` 修長微睨鳳眼／杏眼與沉穩眉眼**：眼睛寬高比壓至 `1:0.42`（`center = (.088, .216)`, `scale = (.052, .034)`），上眼瞼改平直折弧（`pow(..., .42)`）壓過正圓寶石虹膜上緣約 `30%`（虹膜橫向佔 `55.5%` 留出內外銳利眼白三角）；加深濃黑紫上睫毛與修長眼尾飛翼、補內眼角微尖下勾；自然表情柔化眉頭傾角（`slope = .078`、微弧平穩劍眉），與專注／開懷明顯區分；賽璐珞明暗交界收利（`smoothstep(-.13, -.065, d)`）。
- **`hero.gd`、`mantle.gd`、`apprentice.gd`、`outfit.gd` 升級 7.0 頭身修長輪廓**：`head_size = Vector3(.500, .516, .506)`、`torso_size = Vector3(.835, .985, .875)`、`thigh_length = .492`、`shin_length = .542`、`reach = 1.085`、四肢同步收細；頸部半徑收至 `0.049–0.051`。
- **`coiffure.gd` 貼頭順滑髮殼、內收鮑伯鬢角與分色描邊**：海霧長髮與短髮／馬尾皆收順膨脹髮殼、壓薄為刀鋒片狀感；羽切短髮重塑為夜蘭／坎蒂絲式貼臉內彎鮑伯並讓出左側藍晶耳墜；軍帽微收貼合新頭圍。**依髮色動態切換描邊色**（霜銀 `#514b70`／栗紅 `#4b2421`／墨藍 `#12112a`），消除墨藍短髮原本的亮紫割裂線條。
- **`play.gd` & `study.gd`**：近拍距離拉近至 `1.62`（`study.gd` 為 `1.36`），並於 `study.gd` 新增 1:1 藍圖對照特寫 `bob_front` 與 `bob_yelan`（羽切短髮＋墨藍髮色＋藍晶耳墜＋月潮紗衣）。

| 項目 | 狀態 | 結果 |
| --- | --- | --- |
| 無頭與實窗操作測試 | PASS | Godot 4.7.2 無視窗與 1600×900 Vulkan 視窗各跑一次 `play.gd -- --test`，皆 exit `0`（走路、橋欄阻擋、滑鼠瞄準、臉部追蹤近拍 `z = -1.53`、68% 縮放、P/O 切換 `0.406 -> 0.542`、八槽換裝與翻滾全 `PASS`）。 |
| 1:1 藍圖對照與全角度截圖 | PASS | 跑完 `study.gd`（1600×900）與 `proportions.gd`（720×900），皆 exit `0`。已實際逐張檢視 `astral_silk_bob_front.png`、`bob_yelan`、`front`、`quarter`、`profile`、`focused`、`laugh`、`moon`、`body_new.png`、`silk_navy.png`：倒五角折角 V 臉與微潤下巴尖貼近夜蘭／坎蒂絲、3/4 遠側緊緻無鼓腮、修長微睨鳳眼＋正圓半掩寶石虹膜＋銳利眼白三角與沉穩自然眉形神韻到位、墨藍鮑伯切換深靛描邊後絲滑不割裂、正側面鼻尖小巧挺拔、全身達約 7.0 頭身修長比例且三髮型／軍帽／三套裝皆無穿模。 |
| 錄影重製、真人操作與手機 | NOT RUN | 未重跑 `silk_reel.gd` 錄影／音效與真人試玩／手機測試；外觀待 Harvey 最終確認。 |

## 星潮小法師 · 對標《原神》臉部細節與頭身比例修正（2026-12-25，獨立試作，已由上節接續）

Harvey 反映上一版臉部調整不對，並提供 14 張《原神》實機參考（熒、刻晴、迪盧克拆髮三線比例圖、坎蒂絲三角度特寫、夜蘭全身與近拍特寫）。這輪只動 `tools/tide_mage/` 與這份記錄；正式版主角、場景、攝影機、專案設定與既有未提交變更皆未碰觸。

主要修正：
- **`hero.gd` 頭身比例**：移除先前 `Vector3(.549, .648, .602)` 的水平壓扁／垂直拉長，改為均勻圓潤微修長的 `Vector3(.574, .592, .578)`，並微調 `torso_size = Vector3(.885, 1.01, .92)` 與 `head.position.y = .368 * torso_size.y`，整體呈約 6.5 頭身少女法師比例。
- **`features.gd` 臉型曲面與法線**：移除 45° 顴骨稜塊、眼窩凹坑、兩眼間西式高鼻樑與外凸厚唇。改為高顱頂圓弧收束至俐落 V 字下顎折角與短巧尖下巴（`y = 0.032`）、眼帶平滑微收、山根微收後接小巧微翹尖鼻頭（`y = 0.142`）、嘴部平滑內收；正面頂點法線混入 `0.45` 球面法線，消除側面輪廓線折痕。
- **`portrait.gdshader` 五官與純 SDF 賽璐珞光影**：修正原本 `f.x = abs(p.x)` 後虹膜同時內推造成的鬥雞眼；重做微揚杏眼（寬高比約 `1:0.52`）、書法感濃密上睫毛塊與俐落眼尾飛翼、清晰雙眼皮摺線、極簡下眼尾睫毛；五層星潮寶石瞳（深靛外環、上暗罩影、下青綠透亮月牙與金青細芒、居中縱橢圓瞳仁＋外圍亮環、一致方向主副高光）。改用極簡菱形鼻影／高光對、纖細短唇線與唇下小影點，移除紅鼻斑、額頭波浪斑、下唇白橫條與臉緣黑框。光影改用純頭部平滑軸向賽璐珞二分（無 `dot(NORMAL, LIGHT)` 法線噪點）並附暖珊瑚 SSS 交界與逆光邊緣亮線；眉色隨髮色同步切換。調整日光曝光避免臉部過曝發白，讓鼻影、腮紅與唇線清晰可讀。
- **`coiffure.gd` 瀏海壓眉與鬢髮包覆**：三款髮型前額瀏海髮梢下延至 `y ≈ 0.236–0.278` 自然輕掠眉緣（完全避開雙眼視線），兩側鬢髮收貼新 V 字下顎；耳墜與額前陰影同步對齊。
- **`mantle.gd`、`apprentice.gd`、`outfit.gd`、`enamel.gdshader` 頸部統一**：收細見習／巡星兩套過粗的頸部半徑至 `0.054–0.056`，統一三套服裝裸膚色調與臉部一致並柔化下巴下方投影與邊緣暗色。
- **`play.gd`、`study.gd`、`silk_reel.gd`**：近拍鏡頭追蹤點由 `y = 0.223` 對齊新眼線 `y = 0.218`。

| 項目 | 狀態 | 結果 |
| --- | --- | --- |
| 無頭與實窗操作測試 | PASS | Godot 4.7.2 無視窗與 1600×900 Vulkan 視窗各跑一次 `play.gd -- --test`，皆 exit `0`（走路、橋欄阻擋、滑鼠瞄準、臉部追蹤近拍、68% 縮放、P/O 切換、八槽換裝與翻滾全 `PASS`）。 |
| 多角度臉部與全身截圖 | PASS | 跑完 `study.gd`（1600×900）與 `proportions.gd`（720×900），皆 exit `0`。已實際逐張檢視 `astral_silk_zoom.png`、`front`、`quarter`、`side`、`profile`、`other`、`focused`、`laugh`、`moon`、`straight`、`walk`、`base`、`navy`、`body_wardrobe.png`、`body_fitting.png`、`body_new.png`、`body_game.png`：正面雙眼置中無鬥雞眼、睫毛飛翼與寶石虹膜層次分明、暖蜜桃肌上鼻影／唇線／腮紅自然清晰；3/4 遠側臉頰柔順；正側面呈平順額頭→微翹小鼻尖→內收嘴部與短巧下巴；夜間光影乾淨清透；三髮型、軍帽與三套裝皆無穿模，頸部纖細且與臉色無縫。 |
| 錄影重製、真人操作與手機 | NOT RUN | 未重跑 `silk_reel.gd` 錄影與音效，尚未經真人遊玩或手機驗證；外觀仍待 Harvey 最終拍板。 |

## 星潮小法師 · 動漫臉型與追蹤近拍（2026-12-25，獨立試作，已由上節接續）

Harvey 希望臉有自然的人臉比例，保留動漫風格、較圓的眼睛、平視和閉口的放鬆表情。這輪只動 `tools/tide_mage/` 和這份記錄。正式版主角、森林、攝影機與玩法未接入試作。下節的身高數字與畫面是上輪記錄。

執行 `tools/tide_mage/play_windows.cmd`，試衣間預設海霧長髮、月潮紗衣、流羽輕靴與星軌長杖。按 F 或點「臉部」追蹤頭部，右鍵拖曳可看側臉，滾輪拉近。特寫會收起法杖。按 F、開始移動、施法或翻滾可回到一般鏡頭。P 比較身形，O 切換顯示尺寸。前一輪的短髮、馬尾、禮服、軍帽與緋紅圍巾可分別選取。

| 項目 | 狀態 | 結果 |
| --- | --- | --- |
| 森林基準 | PASS | 跑過 `tools/capture.sh`，已看 `test_output/shot_day_anime_baseline.png`，原本的像素法師仍站在木橋旁。 |
| 臉部與外觀 | PASS | `features.gd` 重塑眼窩、額頭、鼻樑、嘴唇、雙頰與下顎。單眼寬度約為眼線處臉寬的 23%。`portrait.gdshader` 控制眨眼、視線、表情與臉側明暗。已用 `study.gd` 檢視正面、左右斜面、近側面、俯角、表情、全身、走路、出手、翻滾與夜景。局部光影採簡化處理，樹葉的細碎投影不會逐片落在臉上。 |
| 追蹤、換裝與移動 | PASS | `play.gd -- --test` 在無視窗和 1600×900 視窗各通過一次。按鈕進入近拍、右拖旋轉、切換 68% 尺寸、F 返回、翻滾退出、P 與 O、八格換裝、橋欄碰撞和滑鼠瞄準均已驗證。 |
| 連續畫面與聲音 | PASS | 檢視 `silk_reel.gd` 錄影抽幀並抽聽行走到翻滾段。先轉頭和眨眼，再走路、展開青色法陣、翻滾和夜間出手。聽得到鳥聲、腳步、蓄力清響與落地聲。近鏡翻滾半速，橋上原速。成片和近拍在本機 `test_output/astral_silk.mp4`、`test_output/astral_portrait.mp4`。 |
| 真人操作、手機與布料碰撞 | NOT RUN | 使用模擬輸入。頭髮、裙襬與披片採關節動畫，翻滾最緊時會疊合，未做逐束或逐片碰撞。外觀仍待 Harvey 確認。 |

## 星潮小法師 · 身形與場景尺寸對照（2026-12-25，獨立試作）

以 Harvey 貼圖的金槍角色為身形參考。帽頂至下巴約佔畫面人物高度四分之一，收窄頭肩，縮短軀幹，提高腰帶和靴口，調整大腿、小腿長度和鞋楦。換裝試作預設新版身形與原尺寸。按 P 比較新舊身形，按英文字母 O 在原尺寸與 68% 間切換，兩項互相獨立。保留原有動作、碰撞和移速。正式遊戲、村莊、森林和正式攝影機均未修改。

| 項目 | 狀態 | 結果 |
| --- | --- | --- |
| 身形 | PASS | `tools/capture.sh --scene=forest --nohud --shots=day --tag=shape_baseline` 已看圖，另以 `proportions.gd` 看過新舊造型、走路、施法、翻滾。新身形的肩甲收窄、腰線提高，靴筒更長。對照在本機 `test_output/shape_final.png`。 |
| 世界尺寸 | PASS | `world_scale.gd` 同站位、同鏡位拍木橋與村屋。原尺寸腳底到帽頂約 2.01 公尺，村屋門高 1.5 公尺。縮到 68% 後帽頂 1.37、羽飾 1.46 公尺。30 公尺遠景人物偏小，另拍 23 公尺鏡頭供比較。兩種尺寸都只供試看，尚未定案。 |
| 操作回歸 | PASS | 視窗、無視窗兩次 `play.gd -- --test` 皆通過。P、O 切換保留位置及裝備，走路、翻滾、橋欄阻擋、瞄準、試衣間切換皆通過。 |
| 真人手感、手機、縮放後的戰鬥判定與聲音重驗 | NOT RUN | 這輪只看尺寸與動作，音效未改動。 |

## 星潮小法師第二版 · 共用素體與試衣間（2026-12-25，獨立試作）

Harvey 希望以《Lost Saga》截圖的人物比例與穿搭方式做原型，並指定自然放鬆、眼睛圓一些、嘴巴不笑。這版將待機頭部從肩線傾斜中回正，左右眼同高，閉嘴線置中。短髮與側馬尾都可搭配星徽軍帽。服裝改成見習服和巡星禮服，補上側腰法典、肩章、雙排釦、靴扣與手套握點。共用骨架、臉和動作，換裝時切換相應部位的造型。髮束、衣尾和圍巾沿動作擺動，尚無布料物理。

雙擊 [play_windows.cmd](../tools/tide_mage/play_windows.cmd) 會在森林開啟 [試衣間](../tools/tide_mage/README.md)。C 開關，數字 1–8 換髮型、髮色、表情、軍帽、衣服、圍巾、靴子和杖。靴子與相配的長褲成組切換。兩套裝備使用相同的施法、走路和翻滾。穿戴只留在這次試玩。試作不讀寫存檔，沒有接入正式角色、戰鬥或商店。第一版的試作程式備份在本機 `test_output/tide_mage_v1.zip`。

| 項目 | 狀態 | 驗收結果 |
| --- | --- | --- |
| 森林與造型 | PASS | `tools/capture.sh --scene=forest --nohud --shots=day --tag=astral_baseline` 已看圖。獨立試作另看過 31 張造型與動作圖、兩張試衣間圖。正面與左右各 39° 的臉部、三種表情見 `test_output/astral_faces_final.png`。原本遊戲距離能看見帽羽、圍巾和杖頭，臉部細節要拉近才清楚。 |
| 鍵盤、滑鼠和碰撞 | PASS | Godot 4.7.2 無視窗與 Vulkan 視窗均通過 `play.gd -- --test`。模擬八個選項逐一切換，滑鼠切換套裝、點選單不施法、關閉後翻滾仍穿原套裝。沿木橋滾動 2.5 公尺，朝側邊翻滾受欄杆阻擋。 |
| 有聲演示 | PASS | `test_output/astral_forest.mp4`，27 秒，1600×900、60 fps。抽幀檢查並試聽，能看見換裝、持杖前行、星盤射擊、近景半速與木橋原速翻滾、夜間施法。可聽到鳥鳴、換裝布料聲、腳步、施法清響與落地聲。 |
| 實際遊玩與裝備組合 | NOT RUN | 影片由 Godot 時間軸驅動，未由真人試玩或在手機測試，沒有逐一檢查所有造型組合的穿插。錄影幀率不代表遊玩效能。 |

## 星潮小法師第一版 · 3D 主角與 HD-2D 森林（2026-12-25，已由第二版接續）

Harvey 想在現有森林裡看一名全新動漫小法師的走路、施法和翻滾。這次保留大眼、短身和俯視辨識度，另外設計銀藍雙馬尾、星形髮飾、藍白金邊外套與懸浮晶石星月杖。角色由曲面和分節關節組成，沒有沿用 B 版造型或舊的 `tools/lab_3d/` 模型。試作放在 [tools/tide_mage](../tools/tide_mage/README.md)，獨立載入夏日森林。正式主角、戰鬥、場景、專案設定與存檔都沒有因這次試作變動。

雙擊 [play_windows.cmd](../tools/tide_mage/play_windows.cmd) 試玩。WASD 走動，空白鍵或左鍵施法，Shift 翻滾，Tab 切近景與原遊戲距離，右鍵拖曳環視，滾輪縮放，T 切時段。星彈只有演出，沒有傷害。翻滾 0.64 秒、最遠 2.5 公尺，只用於這次試看動作，沒有設定無敵判定。暫未決定採用此造型。

| 項目 | 狀態 | 驗收結果 |
| --- | --- | --- |
| 森林對照 | PASS | `tools/capture.sh --scene=forest --nohud --shots=day --tag=tide_baseline` 後與試作並排看圖。原遊戲距離能看清髮色、杖頭與身體朝向，耳墜與衣襬的金線要拉近看。 |
| 造型與動作 | PASS | `capture.gd` 共 22 張已檢視，含正背面、晝夜和 12 格翻滾。走路時髮束和紅緞帶擺動，施法會舉杖、踏步、展開星盤，翻滾先收杖再屈膝翻身起立。 |
| 有聲演示 | PASS | `test_output/tide_forest.mp4` 為 1600×900、60 fps、21 秒的 Godot 排程錄影。抽幀檢視並試聽，可聽到森林鳥聲、腳步、施法清響、星彈爆開和翻滾落地聲。近景翻滾半速、橋上原速，夜間施法延長至 1.4 倍。 |
| 試玩輸入與地形碰撞 | PASS | `play.gd -- --test` 在無視窗與 Vulkan 視窗都通過。模擬按鍵走 0.60 公尺，沿橋翻滾 2.5 公尺，橫滾受欄杆阻擋。左鍵瞄準、施法結束和鏡頭切換均通過。 |
| 真人操作、手機、正式戰鬥與效能測試 | NOT RUN | 錄影用時間軸控制，60 fps 是錄影設定。尚未驗證真人手感、全套戰鬥或手機效能。 |

## `feat/soft-spell-fx` 併入 main（2026-12-24）

把 `origin/feat/soft-spell-fx`（`054506f`，七個提交）併進本機 `main`（`b4194bc`）。分支帶來：鳴雷高地與稜晶庫的地圖循環與倒下代價、四種怪物改成像素紙片、七種基礎元素與八種融合元素的柔邊特效。本機帶來：戰鬥狀態像素圖示與玩家身上的濕、冰特效。

玩家看到的結果：

- **怪物**　軟泥、岩衛與冰、火兩種哨衛都是像素紙片，和主角同一種畫法，會跟著場景受光、落影。
- **著火**　玩家、怪物與木樁著火時是同一套柔邊火焰，照亮腳邊地面。玩家的火從身後和輪廓兩側竄出，臉和法杖沒有被蓋住。原本玩家披風兩側的兩片像素火、怪物胸前的方塊火都拿掉了。
- **冰凍、潮濕**　玩家下半身的冰晶與腳下水窪、滴水照本機版保留；怪物與木樁用分支自己的冰晶與水窪。
- **HUD**　頭頂血條、金框、狀態圖示與左上角的狀態圖示都沒變。打倒怪物仍然只跳金幣圖示，不出文字。

衝突的取捨：

- `player.gd`　倒下流程取分支（`DOWNED_SECONDS`、`revived`）。倒下時會出現「力竭倒下」四個字，這是分支倒下代價的一部分。
- `elemental_enemy.gd`、`training_target.gd`　取分支。方塊火與餘燼移除，燃燒交給 `SpellFx.burn_body`。
- `spell_runtime.gd`　賞金取分支的每趟一次（`kit.earn(enemy.bounty)`），提示取本機的金幣圖示訊號 `coins_earned`，不發「金幣 +N」文字。魔晶節點的顏色與亮度取分支，轉速取本機的隨充能漸快。
- `spell_runtime.gd` 另改：玩家著火改呼叫 `burn_body`（火源往鏡頭反方向退 0.3 公尺、包覆高度 0.9 公尺），移除 `_player_flames` 兩片火面；`spell_fx.gd` 的 `status()` 不再補像素火。
- 推送前審查修掉一項：魔晶節點的環繞光點角度原本用「遊戲時間 × 轉速」算，每次充能轉速一變，光點就整段跳到別處，玩越久跳越大。改成逐幀累加相位，充能後只是轉得更快。同一項新檢查在舊算式下會失敗、修正後通過。
- 2026-12-24 補上審查後的五項修正。
  - 玩家著火時轉鏡頭，火焰會被甩向一側。飄移原本用「含鏡頭後退量的火源位置」前後差來算；改成只看角色自己的位移。新檢查在舊程式量到 2.40 m/s 的假速度，修正後是 0。
  - 水把石甲化成泥時，原本冒的是滅火用的白汽（`armor_melted` 被子字串 `melted` 比中）。改成逐項比對反應名稱，化泥改掉九塊深泥色碎塊，往外鬆脫後往下掉。
  - `altar_flame.gdshader` 的 `flame_size` 已經沒人設定，拿掉。祭壇火焰畫面不變。
  - 玩家著火的測試原本只驗旗標，現在會數柔邊層的火舌。
  - `ELEMENT_HUD.md` 寫影武者戰鬥鍵不顯示名稱，和實作及 Harvey 的決定相反，已改成保留名稱。
- `combat_runtime_test.gd`　分支的兩行還在呼叫已改名的 `_update_player_wet_fx`，會讓整支測試停在錯誤上直到逾時；改呼叫 `_update_status_fx`。玩家著火的三項檢查改看 `_player_burning`。

| 驗收 | 結果 |
| --- | --- |
| 12 月 24 日補修複驗 | PASS　戰鬥執行 103、法術特效 243、實窗祭壇 76。重拍森林黃昏，火祭壇正常發光。檢視岩衛化泥的兩張近拍，泥塊從胸前落到腳邊，沒有滅火白煙。 |
| `tests/` 全部 37 支，照 BLUEPRINT 的指令，含 `-- --dev` 變體共 40 條 | PASS　macOS，Godot 4.7.2，全部 exit 0、0 failed。戰鬥 runtime 102（審查修正後重跑；另重跑融合特效、美術規則、賭注三支）、戰鬥輸入 78、潛行 155、法術粒子 239、融合特效 106、怪物紙片 78、敵人血條 16、HUD 68＋53、美術規則 1463、冒險路線 614。 |
| 上一節記的戰鬥輸入 1 敗、潛行 5 敗 | PASS　原因是當時沒加 `--fixed-fps 60`。照 BLUEPRINT 的指令跑就全過，不是程式問題。 |
| 看圖：怪物 | PASS　`capture_enemy_models.gd` 的戰鬥鏡頭與白天近景，1600×900。四種怪物都是像素紙片，輪廓清楚。 |
| 看圖：著火、冰凍 | PASS　森林黃昏近拍玩家、軟泥、岩衛（暫用腳本，未入庫）。玩家與岩衛是同一種柔邊火；玩家的臉看得到。 |
| 看圖：法術 | PASS　`capture_base_spells.gd` 森林黃昏，火、雷、蒸汽、水晶各一格。只看了火與水晶兩張，其餘兩張有產出沒看。 |
| 看圖：一般鏡頭與敵人 HUD | PASS　`tools/capture.sh` 森林白天、`capture_enemy_hud.gd` 擁擠場面。血條、金框、狀態圖示沒有互相蓋住。 |
| 軟泥著火 | NOT RUN　近拍時軟泥沒有點著（它屬水），沒看到軟泥身上的火。 |
| 其他地圖、夜晚、Mobile 算繪器、手機實機、實際操作手感 | NOT RUN |
## 法術特效第三批：八種融合元素（2026-12-24）

照[簡報第 5 節](design/spell_vfx_brief.md)的判定，把蒸汽、霧、木、電漿、水晶、金屬、光、魔晶換成寫實柔邊。毒、熔岩、超導、磁力的判定是保留，沒有動。傷害、範圍、冷卻與判定時機沒有動。樹、晶柱、鐵柱、魔晶的本體仍是像素方塊，只改了登場的方式。**Harvey 2026-12-24 看過前後對照圖與動態預覽，決定八招全部保留柔邊版。** 前後對照在 `test_output/spell_batch3_before_after_1.jpg`、`_2.jpg`，會動的預覽在 `test_output/spell_batch3.webp`（本機，不入 Git）。

玩家現在看到：

- **蒸汽**　杖尖噴出一道細長的白熱氣柱，後面翻出一團團受光的白雲，往上飄散變淡，沿途甩出燙水珠。原本後段的網點方格沒有了。命中是一團往外炸開的白色氣爆；溫差雙連彈打中濕的目標、火融掉結冰的水窪、水或冰澆熄熔岩噴口時冒出來的也是它。
- **霧**　腳下鋪開一層藍灰色的霧底，上面是慢慢打轉、互相重疊的霧團，邊緣比中心稀，不再是排成格子的雲片。霧底的大小就是 2.4 公尺的遮蔽範圍。持續 6 秒；被光束驅散時半秒內散光。
- **木**　地面翻土裂開，樹從土裡頂上來，衝過頭一點再落回定位。兩股發光的藤蔓繞著樹幹往上捲，到頂時樹冠白閃、葉片散落。纏住敵人時，一條貼地蜿蜒的藤蔓從樹根爬到對方腳邊繞一圈，纏著的期間一直在，每半秒亮一下。原本那條綠色直線沒有了。
- **電漿**　白色的芯外面，一股橘色火流和一股紫色電弧纏成雙螺旋，沿線不斷跳出短電弧、滴下熔滴。命中是一團粉白的電漿球炸開，火舌與電弧外竄，熔滴落地彈跳，地上留下帶粉紅餘溫的焦痕。0.44 秒後由杖尖往命中點收掉。
- **水晶**　地面先裂開發亮，晶柱 0.15 秒從地下刺出，衝過頭一點。到位那一格白閃，碎晶四濺，貼地一圈寒氣。腳邊同時竄出兩圈小晶簇，一秒左右縮回去。
- **金屬**　落點的地上先有一圈光往內收，鐵柱從三公尺高砸下來，0.12 秒著地。著地那一格白閃，塵圈貼地炸開，橘色火花和碎石彈跳，地面留下龜裂。**落地的聲音和鏡頭震動改成著地才出**（原本是施放當下），震動由 0.5 加到 0.7。
- **光**　一道白亮的芯，兩側是金色的稜鏡分光，沿線有星芒和光塵。命中是白閃，加上停留半秒的星芒與金色光點。0.36 秒後整條光一起收細、熄滅。水晶把光束折出去的反射點也是這個命中。
- **魔晶**　光點和三道旋臂從外面捲向中心，地上的光圈跟著往內縮，0.2 秒後白閃，晶體才現形並沉到定位，符文碎片往外散。之後晶芯慢慢自轉，光一明一暗；儲了能轉得更快、更亮，周圍多出光點。
- 這八種的出杖閃光與施法圈也換成同一套柔邊畫法。

每種元素一份配方，放在 `src/world/soft_spells/`，共用的部分在 `fusion.gd`。**舊的像素畫法都還在。** 從 `SpellFx.soft_elements` 拿掉某個元素，它的特效、構造物登場的方式、落地聲音的時機、魔晶的自轉就整套回到原本的樣子。接手前先看[簡報的「第三批實際怎麼做」](design/spell_vfx_brief.md#第三批實際怎麼做)。

| 檢查 | 結果 |
| --- | --- |
| `tests/fusion_fx_test.gd` | PASS 106 項。改成柔邊版的檢查：四種構造物各自的登場位置、白閃落在本體到位的那一格、不走柔邊時由地下升起、光束兩端對齊實際射線、蒸汽不穿牆、霧底等於判定半徑且霧團不出界、驅散後半秒散光、藤蔓貼地且續纏四秒始終是同一組三條、擠在一起的兩個目標各有藤蔓、十二個目標最多佔 36 條光帶、魔晶呼吸光的顆數、容量上限、四秒後全部回收 |
| `tests/spell_fx_test.gd` | PASS 239 項。柔邊層接管六種基礎元素與八種融合元素；柔邊命中的十三種元素都不噴放射直線火花 |
| 上面兩支與 `combat_runtime_test` 各重複執行 | PASS　32 次、24 次、12 次，全部 exit 0。柔邊層的亂數沒有固定種子，所以多跑幾次找踩在邊上的門檻；找到一個（霧的補片數），已改 |
| 其餘 `tests/` 全部，含 `-- --dev`、`--physical` 變體，與 `tests/capture_test.sh`、`tools/vfx_lab/check_study.gd` | PASS　Godot 測試連同上面兩支共 43 次執行，全部 exit 0；`capture_test.sh` 6 項全過 |
| 火與雷有沒有被改到 | PASS　固定亂數逐幀比對，粒子資料和第一批完全相同 |
| 看圖：八招近拍 | PASS　森林白天、黃昏、夜晚，洞窟、鳴雷高地、雪地、熔岩礦坑、村莊（Forward+）；Mobile 算繪器看森林黃昏與雪地，OpenGL 看森林黃昏；每秒 30、60、120 格各一輪 |
| 看圖：正式遊戲鏡頭 | PASS　森林黃昏，八招都認得出來 |
| 看圖：切回像素版 | PASS　木、水晶、金屬、魔晶、電漿、光（森林黃昏）與蒸汽、霧（雪地）回到原本的畫面，構造物照原本的方式由地下升起 |
| `tools/capture.sh --scene=forest` | PASS　四時段已看圖，場景與 HUD 沒有變化 |
| 效能，RTX 4080 Laptop、1920×1080、森林黃昏 | PASS　見下段 |
| 錄影（`--write-movie`） | PASS（錄製與抽格檢視）　八招各錄 1.85 秒，組成 `test_output/spell_batch3.webp`（每秒 30 格，本機，不入 Git），抽 32 格看過。Harvey 收到這段預覽與對照圖後決定八招全部保留 |
| 手機實機、實際操作的手感 | NOT RUN　只在桌機跑過 Mobile 算繪器，不代表手機的速度 |

效能量測時有別的程式佔著 GPU，沒有特效就要 6.7–6.9 ms（Mobile 算繪器 5.4–5.7 ms），每次量還會飄 ±0.3 ms，所以單一招式的 GPU 增加量測不出來。腳本時間是特效層每格更新一次的中位數／p95。這次改成每格只更新一次再量，和前兩批的數字不能直接比。

| 情境 | 桌機特效腳本 | 改前的像素版 | Mobile 算繪器特效腳本 | 柔邊粒子峰值 |
| --- | --- | --- | --- | --- |
| 沒有特效 | 0.11／0.17 ms | — | 0.10／0.14 ms | 0 |
| 蒸汽連噴 | 0.80／1.08 | 0.19／0.27 | 0.46／0.59 | 184 |
| 一團霧 | 0.23／0.32 | 0.13／0.22 | 0.22／0.31 | 32 |
| 木，每 0.8 秒種一棵，纏住四個目標 | 1.05／1.43 | 0.14／0.21 | 0.87／1.12 | 125 |
| 電漿，每 0.4 秒一發 | 1.06／1.47 | 0.20／0.29 | 0.79／1.08 | 173 |
| 水晶，每 0.8 秒一根 | 0.42／0.62 | 0.14／0.19 | 0.31／0.41 | 43 |
| 金屬，每 0.8 秒一根 | 0.43／0.57 | 0.14／0.19 | 0.31／0.46 | 64 |
| 光，每 0.4 秒一發 | 0.68／0.95 | 0.19／0.27 | 0.52／0.69 | 138 |
| 魔晶，每 0.8 秒一顆 | 0.32／0.55 | 0.14／0.22 | 0.27／0.43 | 63 |
| 八種同時照上面的頻率放 | 2.37／2.83 | 0.39／0.55 | 2.15／2.63 | 318（滿） |

八種同時放的 GPU 比沒有特效多 0.2–0.4 ms（Mobile 算繪器 0.6–0.9 ms）。照實際冷卻只放一次時，粒子峰值是蒸汽 122、電漿 85、光 76、木 61、金屬 60、魔晶 42、水晶 36、霧 34，容量是 320。

**已知問題**

- 霧比原本的像素雲片白，輪廓也比較散。Harvey 看過後保留。
- 正午雪地上，霧只是一層淡淡的藍灰，白色的蒸汽也淡，光束是一條金色細線。原本的像素版在雪地一樣看不清楚。
- 白色的蒸汽在洞窟、熔岩礦坑這種暗場景裡比周圍亮很多，看得清楚但搶眼。
- 八種同時連放時 320 顆的粒子池會滿，滿了之後新的非必要粒子不畫（彈頭與命中白閃有保留名額）。單人照冷卻施放不會遇到；粒子用掉六成時霧減半、魔晶的呼吸光與身上的狀態火先停。
- 多種元素全開的腳本時間在手機上可能偏高。手機實機沒測過。
- OpenGL 後備算繪器上，金屬落地的塵圈比桌機淡。
- 金屬落地的聲音延後 0.12 秒、震動加強，以及魔晶的自轉，是這一批新增的行為，不只是換畫法。

## 水改回像素版，冰的命中改回像素版（2026-12-24）

Harvey 看過第二批的前後對照後決定：水要原本的樣子；冰的命中與命中後也要原本的樣子；冰的施放與投射物留現在的。傷害、範圍、冷卻、判定時機與聲音沒有動。

玩家現在看到：

- **水**　和第二批之前完全一樣：杖尖噴出一扇藍白像素水花，命中是一團白藍水花加往外彈的水滴與白線，地上有幾圈漣漪。高壓水束、活水療束是一道亮藍細光束；降雨是腳下一圈藍色水環。
- **濕身**　標的腳下一灘有漣漪的水窪，身上有藍色水珠往下滴、落地濺起；怪物腳下是水窪；玩家是水窪加水珠。
- **冰的施放與冰錐（沒改）**　透明的冰錐旋轉著飛出去，後面拖一道冷霧，沿途掉碎冰。冰雹是一大塊帶刺的冰。冰束是一道寒流，沿線地面竄出小冰晶。
- **冰的命中**　和第二批之前一樣：一團白色霜爆，白線與碎冰往外彈，地上一圈擴散的光圈，留下一片淡藍的寒氣雲。雷霜領域是像素的藍白池面。
- **凍住**　標的身上包著三塊半透明的三角冰晶，旁邊飄冰屑；怪物是一塊。**玩家自己被凍住時身上沒有冰**，原本就是這樣。
- **結冰的水窪**　回到原本的像素冰面。
- 泥漿噴射是土的招式，維持柔邊。火、雷、土、奧術、生命都沒有動。

做法：`SpellFx.soft_elements` 拿掉水，新增 `soft_cast_only`（目前只有冰），列在裡面的元素命中、脈衝與領域走像素粒子。用不到的柔邊程式已刪，要拿回來見[簡報](design/spell_vfx_brief.md#水與冰命中改回像素)。

| 檢查 | 結果 |
| --- | --- |
| `tests/spell_fx_test.gd` | PASS 155 項。新增：水整套不進柔邊層、冰的命中與領域走像素而起手與冰錐走柔邊、柔邊命中的五種元素不噴直線火花。拿掉：濕身水珠的疏密、碎冰落地 |
| `tests/combat_runtime_test.gd` | PASS 96 項。冰殼的四項換成：濕標的有水窪與水珠、凍住的標的與敵人包著冰晶、重置後收起、玩家濕身的水窪 |
| `tests/style_test.gd`、`tests/fusion_fx_test.gd` | PASS 1463 項、83 項 |
| 其餘 `tests/` 全部，與 `tests/capture_test.sh` | PASS　Godot 測試連同上面三列共 43 次執行，全部 exit 0；`capture_test.sh` 6 項全過 |
| 看圖：水、雙水、水＋冰、冰、雙冰、冰雹、凍住、濕身、降雨、敵方冰錐、高壓水束、活水療束、極寒光束、雷霜領域 | PASS　森林黃昏近拍，Forward+。水與改之前的截圖逐格對照一致；冰是現在的冰錐加原本的命中 |
| `tools/capture.sh --scene=forest` | PASS　四時段已看圖，場景與 HUD 沒有變化 |
| Mobile、OpenGL 算繪器與其他場景的看圖 | NOT RUN　像素路徑是第二批之前就在用的程式，這次沒有重拍 |
| 效能 | NOT RUN　同上，沒有重量 |
| 手機實機、實際操作的手感 | NOT RUN |

**已知問題**

- **原本的水與冰命中帶著放射白線和地面擴散圈**，就是 Harvey 先前說廉價、要求拿掉的那一種。這次照原樣回來了，因為他選的是原本的樣子。要不要只拿掉線，等他決定。
- 冰錐是柔邊、命中是像素，同一招裡有兩種畫風。這是 Harvey 選的組合。
- 蒸汽、霧、木、電漿、水晶、金屬、光、魔晶仍是像素風。（同日已換成柔邊，見上一節。）

## 法術特效第二批：水、冰、土、奧術、生命（2026-12-24）

**同日更正：水整套與冰的命中、冰凍、結冰水窪已改回像素版，見上一節。** 下面是當時的紀錄，標了「已改回」的不再適用。

Harvey 看過火與雷後同意往下做。七種基礎元素與它們的組招當時都換成了寫實柔邊。傷害、範圍、冷卻、判定時機與聲音沒有動，世界、角色、敵人與 UI 仍是像素風。

玩家當時看到：

- **水（已改回）**　杖尖甩出一整道有弧度的水柱，看得到後面的景物被折射，末端往下墜、砸地濺起水花。命中時水膜撞開，腳下掀起一圈皇冠狀水花，地上留一灘濕痕。
- **冰（命中已改回）**　透明的冰錐旋轉著飛出去，後面拖一道冷霧。命中時冰晶瞬間竄出再碎開，碎冰落地滑一段停住，地面結霜。
- **土**　石塊本體沒改，後面換成揚起的塵土。命中時碎石往上崩開、落地彈一下，地面裂開。
- **奧術**　兩股紫紅能量帶互相纏繞。命中先往內捲成漩渦再彈開，符文碎片飄散。
- **生命**　三道弧形的風帶著光點與葉片飄向目標，不是一條直線。目標腳下的藤蔓光環就是 1.35 公尺的治療範圍。
- **組招**　泥漿噴射、冰雹巨石、高壓水束（已改回）、冰光束、湧泉天雷沿用同一套元件。同元素放兩顆，畫面份量多約三成五。
- **潮濕與冰凍（已改回）**　標的、怪物與玩家用同一種畫法。濕身會滴水、腳下留濕痕；凍住時冰晶從腳邊竄起卡住身體，解凍時碎落。
- **地雷**　埋下時掉落彈一下並揚起塵土。待機時寶石一明一暗，火地雷冒細煙、雷地雷漏電、治療地雷飄光點。
- **結冰的水窪（已改回）**　大太陽下不再是一塊過曝的白板，看得到淡藍冰面上的紋路。
- 火、雷、土、奧術、生命的放射直線火花、等寬細線光束、擴散圓圈都已經沒有了。水與冰的命中現在仍有。

每種元素的樣子寫在 `src/world/soft_spells/`，容量與繪製在 `src/world/soft_fx.gd`，液體的圖集由 `tools/gen_soft_water.gd` 產生（現在只有泥漿在用）。做融合元素之前先看[簡報的「第二批實際怎麼做」](design/spell_vfx_brief.md#第二批實際怎麼做)。

| 檢查 | 結果 |
| --- | --- |
| `tests/spell_fx_test.gd` | PASS 170 項。新增：只接管七種基礎元素、範圍技的貼地痕跡不超出判定半徑、生命光環等於治療範圍、碎石與碎冰會落地停住、濕身水珠在 30 與 20 格時疏密不變、碎塊有上限且手機減半、命中不再噴直線火花 |
| `tests/combat_runtime_test.gd` | PASS 93 項。新增：標的、敵人、玩家凍住時長出冰殼，解凍或目標消失後不殘留 |
| 其餘 `tests/` 全部，含 `-- --dev`、`--physical` 變體，與 `tests/capture_test.sh`、`tools/vfx_lab/check_study.gd` | PASS　Godot 測試連同上兩列共 43 次執行，全部 exit 0；`capture_test.sh` 6 項全過 |
| 火與雷有沒有被改到 | PASS　固定亂數逐幀比對，粒子資料和第一批完全相同；三種算繪器也重新看過圖 |
| 看圖：五種元素、雙倍、組招、地雷、濕身、冰凍 | PASS　近拍與正式鏡頭；森林黃昏與夜晚、洞窟、鳴雷高地、雪地、熔岩、村莊；Forward+、Mobile、OpenGL 三種算繪器；每秒 30、60、120 格 |
| `tools/capture.sh --scene=forest` | PASS　四時段已看圖，場景與 HUD 沒有變化 |
| 效能，RTX 4080 Laptop、1920×1080、森林黃昏 | PASS　見下段。只有增加量可信 |
| 手機實機、實際操作的手感 | NOT RUN　只在桌機跑過 Mobile 算繪器，不代表手機的速度 |

效能量測時有別的程式佔了約七成 GPU，沒有特效就要 5.8 ms（第一批量到 2.7 ms），所以只記和「沒有特效」的差距。

| 情境 | 桌機 GPU 增加 | 桌機特效腳本（中位／p95） | Mobile 算繪器 GPU 增加 | Mobile 特效腳本 |
| --- | --- | --- | --- | --- |
| 連放水、冰、土、奧術、生命其中一種 | 0.1 ms 以內 | 0.47–0.77／0.57–1.05 ms | 測不出差別 | 0.35–0.66／0.46–0.80 ms |
| 八個目標濕身或結凍 | 測不出差別 | 0.26–0.29／0.31–0.34 ms | 測不出差別 | 0.20–0.24／0.27–0.33 ms |
| 七種元素同時連放，加八個目標濕身 | 0.7 ms | 2.36／3.38 ms | 0.5 ms | 1.89／2.78 ms |

**已知問題**

- 蒸汽、霧、木、電漿、水晶、金屬、光、魔晶仍是像素風，和基礎元素同時出現時對不起來。（同日已換成柔邊，見第三批。）
- `SpellFx.impact()` 的通用命中與火花池現在是水與冰的命中在用，不能刪。
- 多種元素全開的腳本時間在手機上可能偏高。單人玩不會遇到，但手機實機沒測過。
- OpenGL 後備算繪器照不到太陽光，塵土與泥漿用固定亮度補，看得清楚但比桌機暗。

## 法術特效第一批：火與雷改成寫實柔邊（2026-12-24）

照[法術特效重做簡報](design/spell_vfx_brief.md)做完第 0 步，只換了火與雷。Harvey 當天看過並確認融合感，其餘基礎元素見上一節。傷害、範圍、冷卻、判定時機與聲音沒有動，世界、角色、敵人與 UI 仍是像素風。[BLUEPRINT 第 2 節](BLUEPRINT.md)加了法術例外條文。

玩家現在看到：

- **火**　杖尖噴出連續翻滾的火舌，根部白黃，往外轉橘紅，末端捲成會受光的煙。命中時火球捲起再化成黑煙，地面留下發紅龜裂的焦痕。對著牆放，火會停在牆前。
- **雷**　一束帶紫色光暈的白亮主幹加細分岔，0.25 秒內重擊四次，每次換形狀、忽明忽暗，地面和角色跟著閃。命中後殘電在目標表面與地上爬。
- **火＋火、雷＋雷**　比單顆粗約三成五，看得出強弱。
- **烈焰射線、灼癒光束**　兩股火流纏繞前進，外面裹著火舌，不是一條直線。
- **火與雷的地雷**　引爆時貼地的火舌或電弧竄到判定半徑為止，不畫圈。
- **燃燒的地面、目標身上著火**　火苗從地面與身體輪廓燒起來，強燃燒更高更密並冒黑煙。這兩項簡報沒有列，因為原本的像素火片和新的火擺在一起對不起來，所以一起換。
- **敵人的火球**　餘燼魔眼的火球也換成柔邊，拖著火舌飛過來。
- 火與雷的放射直線火花、等寬細線光束、擴散圓圈都拿掉了。

程式在 `src/world/soft_fx.gd`，貼圖由 `tools/gen_soft_fx.gd` 用顯示卡模擬流體產生。手機走同一套畫法，粒子減半，不做折射與接觸淡出。清空 `SpellFx.soft_elements` 可退回像素版比較，但身上的燃燒、潮濕、冰凍與冰錐本體沒有像素版可退。

| 檢查 | 結果 |
| --- | --- |
| `tests/spell_fx_test.gd` | PASS 104 項。三種算繪器各驗：只接管火與雷、第一幀就有火鋒、貼牆不穿牆、八個目標著火加連放不超量也不加節點、四秒後清空。另驗手機粒子較少、30 與 20 格時彈頭仍畫得出來且火苗疏密不變、粒子用完時彈頭不會隱形 |
| 其餘 `tests/` 全部，含 `-- --dev`、`--physical` 變體，與 `tests/capture_test.sh`、`tools/vfx_lab/check_study.gd` | PASS　連同上一列共 43 次執行，全部 exit 0，八支並行約 80 秒 |
| 看圖：火雷招式與組招、燃燒地面、身上著火、敵人火球 | PASS　近拍與正式鏡頭；森林白天、黃昏、夜晚；Forward+、Mobile、OpenGL 三種算繪器；每秒 30、60、120 格。另在洞窟、鳴雷高地、雪地、熔岩、村莊看過 |
| `tools/capture.sh --scene=forest` | PASS　四時段已看圖，場景與 HUD 沒有變化 |
| 效能，RTX 4080 Laptop、1920×1080、森林黃昏 | PASS　見下表 |
| 手機實機、實際操作的手感 | NOT RUN　只在桌機跑過 Mobile 算繪器，不代表手機的速度 |

每格花費的毫秒數。GPU 是中位數，腳本是中位數／p95。「全開」是同時噴火、放雷、燃燒地面與兩種地雷引爆。

| 情境 | 桌機 GPU | 桌機特效腳本 | Mobile 算繪器 GPU | Mobile 特效腳本 |
| --- | --- | --- | --- | --- |
| 沒有特效 | 2.72 | 0.03／0.04 | 2.47 | 0.03／0.05 |
| 連續噴火 | 2.99 | 0.70／0.80 | 2.55 | 0.39／0.44 |
| 連續放雷 | 2.76 | 0.25／0.81 | 2.49 | 0.19／0.59 |
| 全開，再加八個目標著火 | 3.09 | 0.97／1.51 | 2.63 | 0.72／1.13 |
| 對照：改前的像素版全開 | 2.75 | 0.26／0.41 | 2.49 | 0.26／0.40 |

最重的情況比改前多 0.34 ms 的 GPU 與約 0.7 ms 的腳本時間。

**已知問題**

- 正午雪地是最難看清楚的底色。電弧、雷球與火舌都看得出形狀，但火舌靠近杖尖的一小段和雪一樣白。

**先前記錄的測試失敗，已查明**

- `stealth_runtime_test` 的 5 項失敗是漏了 `--fixed-fps 60`。不加旗標重跑，失敗的正是那 5 項；照 [BLUEPRINT 第 6 節](BLUEPRINT.md)的指令跑，154 項全過。
- `spell_fx_test` 的 2 項失敗是柔邊層做到一半，多了一個節點與粒子容量，測試已跟著更新。

## 全 3D 試作：主角與四種怪物（2026-12-25，決定不採用）

**結論**　Harvey 看過對照圖後決定維持 HD-2D。主角與怪物繼續用像素紙片，BLUEPRINT 不用改。試作檔案留在 `tools/lab_3d/` 當紀錄，正式遊戲沒有用到，不再往下做；下面的 NOT RUN 項目也不用補。

Harvey 想看主角與怪物都改成 3D 的樣子，方向是柔和、不帶像素感、像薩爾達或現代 3D 遊戲，而且不沿用 12-20 那批稜角模型。這一節是試作：正式遊戲的程式、素材與 BLUEPRINT 都沒有改。

檔案都在 `tools/lab_3d/`：

- `mesh_kit.gd`　程式建模：旋轉體、圓角方塊、切面水晶、彎曲。
- `soft_toon.gdshader`、`soft_ink.gdshader`　柔邊卡通明暗與深色描邊。
- `soft_models.gd`　五隻模型。`soft_rig.gd`　關節動作。
- `lab_driver.gd`　把模型掛進執行中的遊戲：隱藏像素紙片，每幀讀遊戲狀態來驅動動作，不碰玩法、碰撞與判定。
- `play.gd`　試玩。`capture_soft.gd`　拍對照圖，輸出 `test_output/lab3d_*.png`。

```
godot --path . --screen 0 --script res://tools/lab_3d/play.gd -- --dev --scene=forest
godot --path . --screen 0 --resolution 1600x900 --fixed-fps 60 --script res://tools/lab_3d/capture_soft.gd
```

試玩版裡玩家看到的：

- 主角是圓潤的 3D 小法師：紫色尖帽往畫面左邊折、黑色短髮、深紅眼睛、紫袍金邊，右手握著杖頭發亮的法杖。走路時身體上下彈、腳前後擺、帽尖慢半拍晃；施法時法杖往前點。轉向是平順地轉過去，不再是幾個固定方向切換。
- 潮汐軟泥是有光澤的藍綠果凍，跳起來拉長、落地壓扁，出手時往前撲並張嘴。
- 苔石岩衛由圓角石塊組成，走路擺手抬腳，出拳時右拳往前砸；破甲後兩邊肩甲消失。
- 兩隻魔眼浮在空中緩緩搖晃，蓄能時翼片張開、瞳孔變亮並照亮腳下的地面。
- 明暗交界是一段柔邊，亮側有一圈輪廓光，外圍一道深色描邊。角色投下立體的影子。
- 場景、法術特效、HUD 與聲音都和正式版相同，仍是像素貼圖。

| 檢查 | 結果 |
| --- | --- |
| `capture_soft.gd` 1600×900 | PASS　八張都有輸出並看過：一般鏡頭戰鬥、白天並排、夜晚、夜晚出手、朝鏡頭走、背對鏡頭走、動作連拍、與像素版上下對照 |
| `play.gd` 啟動 | PASS　從森林開始跑 420 幀後自動結束，沒有錯誤訊息 |
| 實際操作試玩 | NOT RUN　沒有人拿鍵盤玩過。翻滾、倒地、泥濘／石化／潮濕換色、怪物被擊倒後墜落只寫了程式，沒有看過畫面 |
| 玩家身上的著火、濕、冰特效與水面倒影 | NOT RUN　沒有確認換成 3D 後位置對不對、倒影裡有沒有模型 |
| 幀率 | NOT RUN |
| 回歸測試 | NOT RUN　這一節沒有改正式遊戲的任何檔案 |

**已知問題**

- 角色是平滑的 3D，場景仍是像素貼圖的方塊，兩者並排有落差。真的要走全 3D，場景、特效與 HUD 都得跟著重做。
- 模型是程式拼的幾何體，沒有貼圖也沒有骨架蒙皮，精細度到不了專業建模的水準。臉、手與布料只是示意。
- 只換了主角與四種怪物。村民、祭壇小靈、其他職業的武器與服飾店換裝都沒有 3D 版；試玩版不管選哪個職業，手上都是法杖。
- 像素紙片只是不畫、不投影，圖集動畫仍在背後播放。
- 主角模型放大 1.1 倍，高度才和像素版接近。

## 怪物美術外包工具（2026-12-25）

Harvey 決定怪物美術交給 Gemini 或 GPT 畫，現有程式畫的圖集當原型。外包工具本身沒有動到遊戲畫面；同一天另外修了岩衛原型，重產了 `assets/creatures/stone_golem*.png`，見本節最後。

- `tools/creature_art_kit.gd -- --export` 把原型圖集攤成 1024×1024 的洋紅底範本，放在 [docs/reference/creatures/kit/](reference/creatures/kit/)：軟泥 1 張、岩衛帶甲與卸甲各 1 張、兩種魔眼各 1 張，另有主角風格參考圖 `style_mage.png`。
- [prompts.md](reference/creatures/kit/prompts.md) 有流程、共用提示詞與五段怪物提示詞。
- `-- --import=<範本名> --file=<圖>` 把外部畫好的圖照格子縮回原生像素、去背、合併相近色，並依剪影推算法線與材質圖。預設寫到 `test_output/creature_import/`，加 `--apply` 才寫進 `assets/creatures/`。

| 檢查 | 結果 |
| --- | --- |
| 輸出範本 | PASS　五張範本與風格參考圖已輸出，看過軟泥、霜晶、餘燼三張 |
| 轉回圖集 | PASS　把五張範本放大到 1536 並模糊後轉回，透明形狀與原型完全相同（0 像素不同），顏色偏差超過門檻的佔 1–5% |
| 實際拿 Gemini／GPT 的圖轉回 | NOT RUN　還沒有外部畫的圖。外部模型能不能守住格子與逐格一致，沒有驗證 |
| 匯入圖在遊戲內的法線、發光與輪廓光 | NOT RUN　自動推算的材質圖沒有進遊戲看過 |

**已知問題**

- 匯入圖整隻用同一組粗糙度與金屬度，發光靠「又亮又鮮豔」判斷，沒有原型逐色設定的精細。
- `--apply` 之後再跑 `gen_creatures.gd` 會把圖蓋回原型。
- 岩衛原型已於同日修正（見下）。提示詞裡原本要外部模型「加大頭部、加厚側面」的那句已經拿掉，改成照範本的比例畫。

**岩衛原型修正（2026-12-25）**　頭從 16×13 加大到 20×15 並上移兩格，眼縫與雙眼跟著放大，角往外張。側面的身體由 14 格加厚到 18 格。走路抬腳由 3 格加到 4 格，正面與背面的上半身會往踩地那隻腳偏一格，手臂擺幅加倍。五張範本已重新輸出。

| 檢查 | 結果 |
| --- | --- |
| `creature_model_test`、`enemy_plates_test`、`encounter_test` | PASS 78、16、63 項 |
| `tools/capture_enemy_models.gd` 1600×900 | PASS 已看白天並排與岩衛出拳兩張。岩衛的頭和主角的頭大小相近，眼睛白天夜晚都看得清楚 |
| 其他回歸、走路動態、實際試玩 | NOT RUN　走路只看了圖集，沒有在遊戲裡看動起來的樣子 |

## 四種怪物改成像素紙片（2026-12-23）

Harvey 問怪物要走 Magicka 式 3D 還是歧路旅人式像素紙片，看過潮汐軟泥的試作後定案全部改紙片。現在四種怪物和主角是同一種像素顆粒，規則寫進 [BLUEPRINT 第 9 節](BLUEPRINT.md)。

- **潮汐軟泥**　藏青裙邊、藍綠身體、三叉水冠。靜止時微微起伏，移動時壓扁、拉長、騰空再落地並濺出水珠，撲出時張嘴。
- **覆甲岩衛**　灰石身體、青苔頭頂、淡金雙角、橘色眼縫與胸口金飾。走路時左右腳輪流抬起並擺臂，出手時舉拳再揮下。石甲被破後雙肩的青苔肩甲消失，露出深色關節。
- **霜晶魔眼**　深藍外殼、淺藍護瞳環，兩側各三片冰晶。**餘燼魔眼**　暗紫爐殼、橘色護瞳環，厚翼上有三道爐火縫。兩者懸空盤旋，蓄能時翼片逐格張開、瞳孔變亮。
- **共通**　背面不畫眼睛，側面只看得到一側。潮濕時變濕亮，泥濘轉土褐色，石化轉灰色。

`tools/gen_creatures.gd` 產生 `assets/creatures/` 的 12 張圖（每種顏色、法線、材質各一張）。`src/world/creature_sprite.gd` 依怪物朝向與鏡頭選列，`pixel_character.gdshader` 加了 `coat_color` 與 `coat_amount`（預設 0，主角畫面不變）。碰撞、傷害、AI、出招時間、血條與聲音沒有改。四張 `_m.png.import` 的 `fix_alpha_border` 手動改成 false，和主角的材質圖一致。造型沿用原本四種怪物，沒有採用下方的森林魔物概念稿。

| 檢查 | 結果 |
| --- | --- |
| `tests/creature_model_test.gd` | PASS 78 項。四種怪物的圖集尺寸、硬邊透明、腳底基準線、四個朝向、跳躍、走路六格、破甲換列、蓄能張翼變亮、冰凍中斷、潮濕、泥濘與石化 |
| 角色與戰鬥回歸 | PASS。`player_animation` 93、`character_layers` 2721、`enemy_plates` 16、`encounter` 63、`enemy_awareness` 96、`combat_runtime` 89、`physical_runtime` 61、`physical_combat` 81、`hud_input` 68、`fusion_fx` 83、`stakes` 31、`run_tests` 19 |
| `tests/stealth_runtime_test.gd` | FAIL 149 過、5 不過（回村補滿、過圖前的舊放開、兩隻軟泥調查誘餌、引開後繞過巡邏怪、熔岩谷底投放）。2026-12-24 查明是漏了 `--fixed-fps 60`，加上後 PASS 154 項 |
| `tests/spell_fx_test.gd` | FAIL 46 過、2 不過（子節點數 17 實際 18、19 種元素全放的容量）。2026-12-24 查明是當時柔邊特效層做到一半，和紙片怪物無關，現在 PASS |
| `tools/capture_enemy_models.gd` 1600×900 | PASS 已看森林原生遭遇、近景日夜、岩衛破甲揮拳與魔眼蓄能，圖在 `test_output/creatures_*_1600.png` |
| `tools/capture_enemy_hud.gd` 1600×900 | PASS 已看九隻同場，血條、金箭頭與怪物高度對得上，圖在 `test_output/enemy_*_1600.png` |
| 刪除舊 3D 怪物檔案（2026-12-24，Harvey 確認） | PASS　刪掉 `creature_model.gd`、`creature_part.gd`、`creature_surface.gdshader` 與 `Mats.creature_surface()`。刪後重跑 `creature_model` 78、`encounter` 63、`combat_runtime` 103、`enemy_plates` 16 |
| 實際試玩、泥濘／潮濕／石化的畫面、掉落裂谷、其他六張地圖 | NOT RUN　狀態換色只有測試確認參數，沒有拍圖。只在森林拍過 |

**已知問題**

- 紙片掉進裂谷時只會直直落下，不像 3D 版會翻滾。
- 夜間在暖色路燈下軟泥偏綠偏暗。軟泥腳下的潮濕水窪仍是柔邊，和紙片的硬邊不一致。
- 岩衛的頭偏小、側面偏瘦、走路不明顯：2026-12-25 已修，見上方「岩衛原型修正」。
- 下方「四種元素怪物的 3D 外觀」一節描述的是被取代的版本。

## 森林魔物第二稿（2026-12-23）

參考《克魯賽德戰記》的森林戰鬥畫面，以大色塊和側身姿態強調攻擊方向。史萊姆身形壓扁、頭戴橡實帽，哥布林前傾低舉斧頭，樹精採樹樁身體和年輪巨拳。琥珀種子保留。[兩稿對照](reference/characters/forest_monsters/v2/compare.png)與[主角比例圖](reference/characters/forest_monsters/v2/lineup.png)供比對。

| 檢查 | 結果 |
| --- | --- |
| [第二稿透明圖與生成紀錄](reference/characters/forest_monsters/v2/prompts.md) | PASS　三張透明 PNG 已檢查，兩張排版圖已看過。沿用第一稿暫定的相對高度 |
| 正式圖集、動畫、Godot 實景 | NOT RUN　尚在看稿，未更動遊戲。目前史萊姆的外緣偏柔，正式轉製時需統一像素格與描邊 |

## 森林魔物造型提案（2026-12-23）

沿用 B 版法師的彩色描邊與大色塊。森林史萊姆的嫩芽、哥布林戰士的彎斧與長耳、森林巨型樹精的斷枝和巨臂讓玩家從輪廓區分威脅。琥珀種子分別出現在體內、腰帶和胸口。[並排比例圖](reference/characters/forest_monsters/lineup.png) 的 0.65、1.25、2.5 倍為造型草案。尚未定案，現有怪物維持原狀。

| 檢查 | 結果 |
| --- | --- |
| [三張透明概念原圖與生成提示詞](reference/characters/forest_monsters/prompts.md) | PASS　內建 ImageGen 生成，已檢查透明背景與全身輪廓，並和 B 版主角並排檢視 |
| 遊戲圖集、動作、戰鬥碰撞與 Godot 實景 | NOT RUN　這輪只做概念圖，未修改遊戲畫面與程式 |

## 融合技能特效（2026-12-23）

從角色身邊兩條元素色軌跡合流開始，出杖、命中、持續區域與構造物都有對應演出。蒸汽依遮擋射線噴散，霧沿地面繞行。毒池有浮沫，熔岩有流動岩殼，超導在冰裂紋上放電。磁力以紅藍光流區分吸引與排斥，沿實際半徑移動，沿用粒子池。電漿在穿透軸外交織火光和電弧，光束在反射點聚成星芒。木、金屬、水晶和魔晶在 `src/world/fusion_structure.gd` 只移動可見部件，原本的碰撞、儲能和移動仍由 `SpellRuntime` 控制。配方、傷害、冷卻、射程和音效未改。

| 驗收 | 結果 |
| --- | --- |
| `tests/fusion_fx_test.gd`、`spell_fx_test.gd`、`element_orbit_test.gd` | PASS 83、48、21 項。包含保留前面槽位、兩色合流、遮擋、光軸端點、磁極方向、構造物及粒子池飽和後回收 |
| `tests/run_tests.gd`、`combat_rules_test.gd`、`combat_runtime_test.gd`、`combat_input_test.gd`、`mage_audio_test.gd`、`stealth_runtime_test.gd` | PASS 19、148、89、39、66、154 項 |
| `tests/world_cycle_integration_test.gd`、`style_test.gd` | PASS 35、1456 項 |
| `tests/element_altar_fx_test.gd`、`element_glow_test.gd` | 無畫面模式 NOT RUN，改用 Forward+ 實際渲染後 PASS 76、12 項 |
| `tools/vfx_lab/check_study.gd` | 初跑 FAIL 1 項。正式電漿已採用試作的交織方式，4.6 公尺測例兩邊的峰值同為 11 段。改驗兩邊都不能超過 11，重跑 PASS 27 項。雷擊和奧術的比較保留 |
| `tools/capture.sh --scene=forest --pos=8.9,-3.2 --shots=dusk --tag=fusion_check --nohud` | PASS 已看森林黃昏原鏡頭 |
| `tools/capture_fusions.gd` | PASS 森林黃昏 Forward+ 與桌機白天 Forward Mobile 均施放 12/12 招並看圖。已修正霧片直線、熱浪把透明熔岩蓋出地面缺口及魔晶待機過亮。同一黃昏鏡位電漿線段峰值 27 → 19，僅是特效計數 |
| `FUSION_INTERACTIONS=1` | PASS 9 次實際施放。水晶轉向命中兩次，木靶 100 → 88 → 76。魔晶儲能 0 → 12 → 0，木靶 100 → 76。磁力先吸附金屬，再加雷排斥回原位 |
| `test_output/Fusion-60fps.mp4`、`test_output/Fusion-Compare.mp4` | PASS 兩支均完整解碼與抽幀檢視，各 32.4 秒。原速 1600×900、60 fps，含 Godot 實錄聲音，已抽聽電漿段的短促合成音與命中聲。21.6 秒起依序示範反射、儲能與推拉。對照 1920×804、30 fps，原版在左，新版在右，放慢至 2/3 速度，無聲 |
| 手機實機、GPU 效能比較、大量敵人同屏 | NOT RUN。桌機 Mobile 算繪畫面與粒子池壓力測試不代表手機效能 |

重錄用 `godot --path . --fixed-fps 60 --write-movie test_output/fusion.avi --script res://tools/capture_fusions.gd -- --dev --scene=forest --time=dusk --nohud`。連招需另取檔名並設 `FUSION_INTERACTIONS=1`。省略 `--write-movie` 可拍關鍵幀，`FUSION_TAKE` 指定目錄後綴，`FUSION_ALL=1` 會每兩幀輸出一張。錄影使用較近的特寫鏡頭，正式遊戲相機未改。

## 元素組招特效試作（2026-12-23，正式融合更新前的紀錄）

雷擊要看得出分岔，融合電漿則要看得出穿透方向。只在 `tools/vfx_lab/capture_study.gd` 啟動的森林靶場中替換顯示層。先拍原版，再拍試作，兩次都由主角佇列和真正的命中流程出手。施法時序、碰撞、配方、聲音與正常進入遊戲的畫面均維持原設定。

參考 [00GameDevs 特效庫 d52b8c1](https://github.com/00vchannel/00GameDevs-VFX-Library/tree/d52b8c17dced5ee41eaff437aa92368555f821f4) 的 08、05、103、16。下載資料夾 `00GameDevs-VFX-d52b8c1` 有原始 ZIP、授權、102 項本機圖鑑、影片、Blender 原檔與匯出腳本。遊戲沒有引入 Three.js。試作用既有光束池與局部閃光，減少白色爆點遮住木靶的時間。碎冰改由 Blender 5.1 製作九片三角柱的動作，24 fps 共 16 格，匯出位置與旋轉，Godot 以一個 MultiMesh 和原有冰晶材質重播，最多三組。

| 驗收 | 結果 |
| --- | --- |
| `godot --headless --path . --script res://tools/vfx_lab/check_study.gd` | PASS 27 項。固定距離光束起終點、線段峰值、回收、冰片旋轉、連續命中上限與原版奧術 |
| `tests/spell_fx_test.gd`、`tests/combat_runtime_test.gd` | PASS 48、89 項 |
| `tools/capture.sh --scene=forest --pos=8.9,-3.2 --shots=dusk --tag=study_base --nohud` | PASS 已看原始鏡頭與靶場光照 |
| `godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tools/vfx_lab/capture_study.gd -- --dev --scene=forest --time=dusk --nohud` | PASS 已看同鏡位對照。首次電漿重疊達 46 段，縮短殘影後從原版 27 段降到 19，雷擊從 70 降到 36。碎冰空中與地面粒子峰值從 68 降到 39，另有 9 片立體冰晶。三招首次扣血幀分別為 0、0、25，前後相同。僅代表這組鏡頭，未量 GPU 耗時 |
| Blender 重匯與影片 | PASS 初版冰片旋轉匯出錯誤，修正四元數合成後重拍，重新開啟原檔匯出的資料一致。設定 `VFX_STUDY_FRAMES=1` 可取完整 384 張圖。16 秒無聲對照影片已抽查 |
| 手機 GPU、觸控實戰與音效試聽 | NOT RUN |

後續優先試融合電漿。雷擊的命中閃光偏弱，適合在一般遊玩鏡頭和密集敵群再調整。碎冰另有批次成本，需量測後才決定是否採用。

## 本機狀態圖示與上游 HUD 合併（2026-12-24，提交 `b4194bc`）

拉取 `d706243` 時，本機未提交的「戰鬥狀態與操作提示視覺化」與上游的戰鬥 HUD、敵人血條在 `hud.gd`、`main.gd`、本檔衝突。原始修改仍保留在 `stash@{0}`（`wip before pull 2026-12-24`）。

玩家看到的結果：左上角護盾與狀態改用像素圖示，不再是文字籤。怪物與木樁頭頂沿用上游的金框、金箭頭與避讓版位，鎖定目標上方的狀態從文字改成最多兩個圖示。佇列滿時，畫面下方的元素腰帶會左右晃動。影武者的技能名稱、道具名稱與鍵帽照上游保留（本機原本想拿掉名稱；Harvey 2026-12-24 決定保留）。

- `hud.gd` 取捨：版位、鎖定、鍵帽、腰帶式佇列取上游；狀態呈現取本機 `StatusMarks`。本機的 `_head_anchor`、`_control_overlap`、`_draw_awareness` 由上游 `enemy_plate_layout` 取代，沒有併入。
- `combat_input_test.gd` 移除 4 項只測 `_head_anchor` 的檢查，避讓改由 `enemy_plates_test.gd` 涵蓋。
- `main.gd` 保留上游 `_fade`，`_rest_at_sanctuary` 採本機的預設參數。

| 驗收 | 結果 |
| --- | --- |
| 合併後相關測試 | PASS　基礎 19、HUD 68、敵人血條 16、戰鬥 runtime 94、法術粒子 48、美術規則 1334。 |
| 戰鬥輸入 | FAIL　77 過 1 敗：「冷卻到期可從新欄位選取」。乾淨的 `d706243` 在同一台 Mac 也是這 1 項失敗（38 過 1 敗），不是合併造成。 |
| 潛行 | FAIL　150 過 5 敗：不接收過圖前的舊放開、引開後繞過巡邏怪、東口兩隻軟泥調查誘餌、森林傳送門按 E 回村才補滿、熔岩谷底不接受投放也不扣量。乾淨的 `d706243` 同樣這 5 項失敗（149 過 5 敗）。 |
| 畫面 | PASS　macOS 視窗 1600×900。已看 `tools/capture.sh` 森林日間，以及 `capture_enemy_hud.gd` 的擁擠與處決兩張：金框、血條、警戒符號與狀態圖示沒有互相遮擋。 |
| 其餘測試與手機 | NOT RUN　路線、水面、四季、標題選單等其餘測試本輪沒跑。未測 Android／iOS 實機。 |

## 日夜、四季和自然天氣（2026-12-20）

Harvey 選 C 方案。從夏季晴天正午出發，48 分鐘一天，每 3 天換季，一年 9 小時 36 分。村莊、市集、廣場、瀑谷、森林、水巷、風峽共用季節。最後 24 分鐘逐漸出現下季前兆，夏末有零星橙葉，秋末路邊結霜，冬末有春花，春末花瓣漸少。換區才一起套用地形與雨雪判定，交戰中不重建場景。暫停、失焦、載入和離線不推進時鐘。

村口晨霧裡有幾扇暖窗，日間屋簷的影子沿石板移動，黃昏路燈漸亮，夜裡可見藍色屋瓦與橙色燈光。夏夜蟲聲漸強，清晨能聽到鳥叫和水聲，冬雪伴有風聲。每 4–8 分鐘依季節抽下一段天氣。降雨前天光先暗，雨停後保留一小段地面水光。寒地降雪不淋濕，室內乾燥。《降雨》在室外覆蓋天氣 30 秒，重施刷新，結束接回當時自然天氣。已有降水時不另計熟練。

`WorldClock` 管遊玩時間、季節、天氣種子、下次變天與法術倒數，隨角色寫入第 4 版存檔的可選欄位。舊檔第一次從夏日正午開始。光影由 `TimeOfDay.PRESETS` 混合，環境聲沿用相同日照進度。DEV 指定時段、季節、天氣或手動切換會接管自然循環，重開回到自動模式。靜態拍攝仍用 `tools/capture.sh`。自然循環重播用 `godot --path . --script res://tools/capture_cycle.gd`。詳見[設計與試玩值](design/adventure_roadmap.md)。

| 項目 | 狀態 | 證據 |
| --- | --- | --- |
| 世界時鐘、法術及存檔 | PASS | `world_clock_test` 35、`world_cycle_integration_test` 35、`title_menu_test` 32。含四季循環、雨中施法、冬夜讀檔剩 21 秒、過橋轉雪及交戰中保留敵人與佇列。 |
| 日照、季節及聲音 | PASS | `natural_light_test` 24、`season_ambience_test` 37、`route_ambience_test` 70。一般與 DEV 光影各 207，跨區四季 267／299。 |
| 桌面回歸 | PASS | Godot 4.7.2 完成匯入，`tests/` 共 36 支 GDScript 測試及另 3 組 DEV 驗收通過，含實窗祭壇 FX 76、glow 12。截圖腳本自測 6。 |
| 實窗畫面及錄音 | PASS | Windows Forward+。已查看 `tools/capture.sh` 的秋雨村莊、雪夜森林與同局快轉八張取樣，彙整於 `test_output/cycle_comparison.png`。抽聽 `test_output/cycle_mix.wav`，40.71 秒，峰值 −24.81 dBFS，無削波或 100 ms 全靜音區段。 |
| 完整年度與手機 | NOT RUN | 以推進遊戲時鐘驗證跨年，尚未連續實玩 9 小時 36 分。未驗證 Android 實機畫面、手感與耗電。 |

## 四種元素怪物的 3D 外觀（2026-12-20）

> 2026-12-23 已被像素紙片取代，見最上方。文中的 `CreatureModel`、`creature_part.gd` 已於 2026-12-24 刪除，以下只保留當時的紀錄。

主角仍沿用 B 版像素法師。潮汐軟泥跳動時水冠和底緣會擺動，覆甲岩衛踏步時左右擺臂，失去石甲會露出深色肩關節。霜晶魔眼有一對冰晶扇翼，餘燼魔眼帶著有爐火縫隙的厚翼。蓄力時雙翼張開、瞳孔周圍漸亮，冰凍中斷後收翼。血條和金箭頭留出跳躍與展翼高度。碰撞、傷害、出招時間、關卡配置和聲音沿用原設定。

`CreatureModel` 控制關節，`creature_part.gd` 依關節合併原始方塊與三角柱。同種怪共用網格，透過 `Mats.creature_surface()` 取得同一份材質，靠每個實例的參數分開呈現潮濕、泥濘、石化與蓄力。近拍與九隻同場由截圖腳本暫時排位，實際森林遭遇看 `test_output/shot_day_creatures.png` 和 `shot_night_creatures.png`。

| 驗收 | 結果 |
| --- | --- |
| `tests/creature_model_test.gd` | PASS 38 項。共用模型、個別狀態、關節、破甲與中斷蓄力 |
| 法術、近戰、遭遇、血條、戰鬥風險、潛行實戰 | PASS 89、61、63、16、31、154 項。潛行移除執行幀數上限後跑完 |
| `tests/style_test.gd` | PASS 1456 項 |
| `tools/capture.sh --scene=forest --pos=22.2,-1.8 --shots=day,night --tag=creatures` | PASS 已看森林原生遭遇日夜圖 |
| `godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/capture_enemy_models.gd` | PASS 已看近景日夜、破甲出拳與蓄力姿勢，圖在 `test_output/creatures_*_1600.png` |
| `tools/capture_enemy_hud.gd` 1440×810 | PASS 已看九隻怪物同場，轉向、鎖定與處決目標檢查通過 |
| 手機實機效能與密集遭遇的觸控手感 | NOT RUN |

## 敵人血條與鎖定提示（2026-12-20）

玩家能從頭頂金箭頭和腳邊的像素環認出同一個目標。金框內顯示生命、石甲與狀態。其他受傷、警戒或帶狀態的怪只顯示短血條。處決和背刺目標優先，轉向瞄準時跟隨瞄準方向。金環貼在地面，前排怪物會自然遮住後排的環。這輪只改顯示，沒有改命中、怪物造型、遭遇數量與聲音。

血條、警戒和處決圖示共用避讓區。先往頭頂上方找空位，完全擠在一起時往鎖定框兩側排列。找不到鄰近空位才收起次要血條。水窪等環境提示遇到血條或角色臉部會暫時讓位。

| 驗收 | 結果 |
| --- | --- |
| `tests/enemy_plates_test.gd` | PASS 16 項。初測十隻重疊時兩項 FAIL，補上兩側排列後重跑通過，包含警戒、轉向、處決、背刺和隱藏 HUD |
| 以 `fde04b5` 為起點，單獨驗收血條與鎖定提示 | PASS 血條單獨 10 項。加入鎖定後重跑血條與鎖定 16 項、近戰實戰 61 項、HUD 玩家操作 68 項，沿用原版怪物 |
| `tools/capture.sh --scene=forest --pos=22.2,-1.8 --shots=day,night --tag=enemy_focus` | PASS 森林原生遭遇，已看日夜圖 |
| `godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/capture_enemy_hud.gd` | PASS 一般遭遇後用腳本排九隻怪，已看近身、轉向和夜間處決截圖，輸出在 `test_output/` |
| 手機效能與多指實戰 | NOT RUN |

## 戰鬥 HUD（2026-12-20）

左上紅條即時顯示生命，褐金色區段短暫顯示這一擊扣掉的量。生命剩四分之一時寶石閃動。石甲值、護盾秒數與狀態分行顯示。法師排入元素後，下方中央依輸入順序顯示四格，能融合的兩格間會亮起鎖鏈。快捷配方顯示在手動佇列上方，施放時右搖桿顯示主元素，空手時顯示法杖。影武者看普攻鍵的三枚星釘確認連段，技能冷卻有金色刻度與秒數。桌面顯示鍵帽，手機保留原本按鍵位置與觸控範圍。這輪沒有調整戰鬥數值、輸入規則或音效。

用 `godot --headless --path . --script res://tools/gen_ui_atlas.gd -- --hud-only` 重建 HUD 圖集後執行 `godot --headless --path . --import`。用 `godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/capture_combat_ui.gd` 重拍戰鬥狀態。截圖只存於 `test_output/`。

| 驗收 | 結果 |
| --- | --- |
| 規則、法師輸入、HUD 玩家／DEV、職業選單、近戰規則與實戰、潛行 | PASS，獨立工作區依序 19、39、68／53、158、81、61、154 項，合計 633 項 |
| 森林日夜與戰鬥狀態 | PASS，`tools/capture.sh` 日夜兩張已看圖。1600×900、1152×648 視窗各八張，檢查扣血回落、快捷保留、融合收格、連段冷卻與滿格祭壇提示 |
| 手機多指手感、實機效能 | NOT RUN，觸控版截圖在電腦隱藏鍵帽模擬 |

## 走到邊界換區（2026-12-20）

村莊東口穿過木拱繼續走就到彩棚市集，南橋中央不再有攔路橫木。過橋後角色站在對岸的石板路上。一般道路沒有互動圖示，停下或橫走都不會換區。西口魔法門保留互動提示，啟動時紫色漩渦變亮，抵達森林土祭壇前。村井、職業據點、符文門、石碑和機關仍用 E 或觸控互動。[路線與操作](design/world_routes.md)及[實際分界與落點](harness/ADVENTURE_PROGRESSION.md)已更新。

- 朝出口走近到 16 m 內時，預先組裝一個鄰區。地形索引縮小取樣範圍，背景執行緒處理遮罩、花草與合批頂點。主執行緒分幀建立節點與上傳網格。換區前核對目標、季節和捷徑進度。折返只重用上一區同季節的路面與植被資料。
- 一般出口淡出 0.14 秒、淡入 0.18 秒。魔法門另有 0.24 秒蓄光，機關沿用升降演出。載入未完成時會延長等待。過場暫停戰鬥，環境音播放器持續運作。
- 執行 `godot --path . --script res://tools/benchmark_travel.gd -- --dev` 測量實時換區。不要加 `--fixed-fps`。前兩趟直接站在魔法門前，後四趟實走道路與橋。`arrival` 是觸發到切換世界，`control` 是觸發到恢復操作，`peak` 是最長畫格間隔。可用 `TRAVEL_MAX_MS` 設定單幀失敗門檻。

| 狀態 | 驗收 |
| --- | --- |
| PASS | Godot 4.7.2 匯入。主線和支線實走 614 項、四季往返 267 項、機關捷徑 2066 項、22 區可達性掃描 0 失敗。 |
| PASS | 美術規則 1457 項、網格合批 23 項、水面倒影 168 項、季節天氣光影 207 項、環境音混音 70 項。 |
| PASS | `tools/capture.sh` 重拍並查看村莊東口四時段與南橋、地下城北門、寒崖裂隙、森林北口、風峽共 9 張。另實走南橋與西口魔法門，查看過場前後角色、倒影、門光與圖示。南橋實走錄音 `test_output/cross_bridge.wav` 共 5.26 秒，量測到靠近橋面音量上升，進廣場後漸弱。 |
| PASS | 同一個無視窗村莊到森林測例，最長畫格間隔由 6253.7 ms 降至 54.0 ms，切換世界耗時由 6495.2 ms 降至 1575.8 ms。這組數據只涵蓋 CPU 路徑。 |
| PASS | Vulkan Forward+、RTX 4080 Laptop 單次測量（`test_output/travel_verified.log`）。村莊往返市集、廣場共四趟，跨線至換區 192–231 ms，恢復操作 327–356 ms，過場最長畫格 73 ms。直接站到魔法門前啟動，村莊往森林 1.64 秒、回村 0.75 秒切換世界，最長畫格 170 ms。 |
| PASS | 基礎 19 項、HUD 68 項、選角 158 項、戰鬥輸入 39 項、潛行 154 項。 |
| FAIL | 本輪未留下失敗的功能測試。首次造訪仍有較長畫格，尤其是直接在魔法門前啟動的情況。 |
| NOT RUN | 手機實機、低階 GPU、所有路線的逐幀效能、南橋錄音的人工聽感。 |

## 標題選單（2026-12-20）

**遊戲尚未命名。** 左側樹蔭直接顯示選單，已移除暫用字標。沿用 Harvey 提供的構圖，B 版法師從右側石台望向風車村莊、瀑谷與星環。依[第一版原圖](reference/overlook_original.png)恢復藍紫天空、粉橘夕照、河面金色倒影與法師的深紫帽和紅緞帶。樹葉、屋瓦、石塊和水波仍用簡化版的大塊像素。已移除七色濾鏡與局部改色，選角及遊戲世界的配色維持原樣。樹葉聲淡入，移動選項有冰晶聲，翻頁是短雙音，開始冒險才播放融合聲。[素材、生成提示詞與驗收指令](reference/title_menu.md)。

- 玩家模式先讀取角色，選好職業或確認續玩後才建立村莊。選角的返回木牌不存檔。Esc 先取消選取，再按一次可返回。讀不到存檔會明示「不存檔試玩」，原檔保留。開發、截圖及腳本測試仍直達世界。
- 「操作指南」可查鍵盤和觸控。主音量、靜音與鏡頭震動開關寫入獨立的 `user://title.cfg`。桌面另有離開遊戲。

| 狀態 | 驗收 |
| --- | --- |
| PASS | Godot 4.7.2 匯入、`title_menu_test.gd` 無視窗 29 項及有視窗 40 項。獨立測試檔覆蓋新角色、續玩、舊版選角、損毀保護、偏好重讀、鍵盤、滑鼠和模擬觸控。修正靜止游標在換頁時搶走選取，已通過重測。 |
| PASS | 原色版 1600×900、1440×648、1024×768 各 40 項。主選單、純背景和設定頁皆通過插畫原色取樣比對。已查看三種比例的主選單，星環、杖尖和法師雙腳都在畫面內。已跑 `tools/capture.sh --scene=village --shots=day --tag=title_fullcolor` 並查看村莊實景。 |
| PASS | `run_tests.gd` 19 項、`job_menu_test.gd` 158 項、`hud_input_test.gd` 68 項。過圖工程更新期間曾遇水面 ready 訊號錯誤，更新後重跑無錯誤。 |
| PASS | 已看 1600×900 主選單、指南、設定、選角、續玩及壞檔提示，另看 1440×648 和 1024×768 取景。已聽 Godot 主輸出錄音 `test_output/title_mix.wav`。已跑 `tools/capture.sh --shots=day --tag=title_regression` 並查看村莊圖。 |
| FAIL | 本輪重測沒有未解的選單失敗項。 |
| NOT RUN | Android／iOS 實機手感、瀏海安全區與匯出包。寬螢幕及平板比例是桌面視窗模擬。 |
## 戰鬥狀態與操作提示視覺化（2026-12-18）

依 [遊戲品質底線](harness/GAME_QUALITY.md) 與 [HUD 操作](harness/ELEMENT_HUD.md)，遊玩時以八成資訊能靠畫面看懂為目標。這輪調整戰鬥、環境反應、影武者黑市與配裝。目的地、重要選擇、操作教學、無法施法的原因和存檔警告保留文字。未變更傷害、持續時間、射程、快捷冷卻或道具價格。

- 角色濕身會滴水，披風旁有火舌，冰晶從腳邊包住下半身。滅火有白煙，破冰和碎甲有不同碎片。木樁、怪物和玩家停用狀態名稱及逐擊播報。左上圖示與頭頂圖示共用 [StatusMarks](../src/ui/status_marks.gd)，涵蓋 16 種狀態及霧中隱蔽。頭頂最多兩個，優先顯示控制效果，盡量避開主角臉部及操作按鍵。
- 影武者實戰主要看圖示、鍵位、冷卻和餘量。金幣短時間合計顯示。黑市的弦月、漩渦、毒泡和血滴與實戰一致。配裝清單保留名稱供查閱。
- 室內降雨失敗會說明原因，回到戶外後立即收起。成功施法看角色、場地與快捷倒數。佇列滿時配方牌晃動。回村看補滿後的數量，楔火休息有綠色生命光圈。

| 驗收 | 結果 |
| --- | --- |
| 狀態與按鍵 | PASS　法術命中 94 項、戰鬥輸入 82 項、潛行道具 155 項。先重現開盾與木樁命中彈字、跨區殘留室內提示和融合鍵擋住狀態，再逐項修正與複驗。 |
| 相關回歸 | PASS　macOS Godot 4.7.2 共 19 組無視窗與 2 組 Metal 視窗測試，含 DEV 組合，共 4,633 項。涵蓋角色操作、警戒、據點、捷徑、法術與音效、場景規則、祭壇動畫和發光。 |
| 畫面與錄音 | PASS　實看森林日夜、黃昏，兩種職業狀態、背刺與處決、黑市買斷前後及配裝。部分複合狀態由測試腳本設置。Forward+ 1600 × 900 和 Forward Mobile 1180 × 820 均在 Mac 視窗驗證。實際觸控事件從噴火到起霧，七次成功施法無文字播報。聽過兩段噴火、水聲及冰裂聲。影片在本機 `test_output/visual_status/status.mp4`。 |
| 真機與玩家理解 | NOT RUN　Android、iOS 真機遮擋及新玩家遮字辨識率尚未測量。八成為設計目標。 |

## 鳴雷高地、稜光晶窟與戰鬥調整（2026-12-18）

Harvey 要求把另一份主殿提案裡合用的部分併進已提交的二十區。主殿、四座拱心石碑與五條捷徑都沒動。那份提案的主殿和熔岩殿與現有內容重疊，沒有併入。[路線](design/world_routes.md)更新為二十二區。

- **鳴雷高地（`storm_terrace`）**：從銅羽風峽西北岩柱間的金旗石階往北爬上去。秋金色草坡上有三座轉動的風輪，北緣斷崖能遠眺鐘塔，東端雷神遺跡有發光的黃晶和一組守衛。支線，原路折返。
- **稜光晶窟（`prism_vault`）**：寒崖前庭水閘西側的紫晶裂隙可以側身進去，洞裡是紫藍晶簇、營火和一池水，東口的花門通到垂燈根窟南壁。從雪山不用穿地下城就能繞回城鎮水道。
- 兩區沒有拱心石碑，也沒有機關捷徑。新區沒有專屬環境音，沿用預設。
- **戰鬥調整（草案，見[規則](design/rules.md)第 6 節）。原本一起試的 0.35 秒收招與 12-18 定案的「手搓同招立刻放出」衝突，沒有併入**：同元素疊到第 3、4 顆傷害遞減；倒地 2 秒後回到該區入口，敵人重置，金幣不扣；同一趟每隻怪只給一次金幣；只有鎖定目標顯示名字與完整血條，其他敵人是小血條，不再互相重疊。數值待 Harvey 試玩後定。

| 檢查 | 結果 |
| --- | --- |
| `style_test`、`river_route_test`、`water_reflection_test`、`mesh_batch_test` | PASS，1456、0 failures、168、21 項，二十二區全過 |
| `adventure_route_test`、`shortcut_route_test` | PASS，537、2066 項，含高地往返與「寒崖 ↔ 晶窟 ↔ 根窟」環路 |
| `stakes_test`（新）、`combat_rules_test`、`combat_runtime_test`、`combat_input_test`、`mage_audio_test` | PASS，31、148、89、39、66 項 |
| `route_ambience_test`、`season_weather_lighting_test`、`river_seasons_test` | PASS，70、207、267 項。`route_ambience_test` 不能加 `--fixed-fps 60`，加了「跨尾續播」會失敗 |
| 其餘回歸 | PASS。`job_menu` 158、`stealth_runtime` 154、`enemy_awareness` 96、`physical_combat` 81、`hud_input` 68、`encounter` 62、`physical_runtime` 61、`wardrobe` 54、`spell_fx` 48、`element_orbit` 21、`run_tests` 19 |
| Windows Godot 4.7.2 截圖 | PASS。兩張新區晨／晝／昏／夜各一張，加上風峽石階、根窟南門、寒崖裂隙、晶龕、雷神遺跡五張白天近照，逐張看過。森林血條截圖在戰鬥批次原版看過，併入後未重拍 |
| 戰鬥手感、新區遭遇難度、手機實機 | NOT RUN |

## 法師快捷冷卻、射程與基礎法術（2026-12-18）

快捷放出才開始倒數，普通 3 秒、含融合 5 秒、具名 10 秒。倒數跟著法術身分跨格、跨圖保留，重新開遊戲時清空。快捷圖示變暗，中央顯示秒數，金色像素環往回填。手搓同一招仍能立刻放出。

森林訓練場可以連著試噴火、手搓再噴火、水柱滅火淋濕、冰塊碎裂留雲、蓄力石彈碎冰。右搖桿外圈會顯示扇面、命中點、作用圈或五枚地雷的落點。按住外圈或空白鍵可蓄力石彈和冰雹。各型態的 0／5／8／12 公尺上限見[法師射程分級](design/rules.md#法師射程分級2026-12-18)。

- S1–S7 及既有組招共用命中、凍結、燃燒與治療規則。乾燥目標受冰傷只緩速，解凍同步清濕。D07 每擊半條，D10 每秒最多半條。雷擊延續濕身增傷和雙圈連鎖，麻痺後短暫緩速。
- 純生命射線命中活體補 5 點，0.5 秒後再補 5 點，額外兩秒每秒回 1 點。受傷只中斷額外回復。敵人設定可用 `undead` 指定不死族。現有地圖未新增不死族。
- 可調試玩值包括石塊 1 秒滿蓄力、物傷最多加一份，以及大型岩衛與首領預設兩次有效火命中才點燃。怪物可用 `ignition_threshold` 覆寫門檻。噴射與射線仍沿用單次出手。持續引導、工坊土牆改裝、新三／四元招式與手搓耗魔保留原規劃。

| 驗收 | 結果 |
| --- | --- |
| 法術規則與操作 | PASS　[規則](../tests/combat_rules_test.gd) 148、[實際命中](../tests/combat_runtime_test.gd) 89、[鍵盤與觸控](../tests/combat_input_test.gd) 39。涵蓋取消、失敗不扣冷卻、換格、射程邊界、連射薄牆、冰盾與蓄力物傷、生命治療和受擊中斷。 |
| 全專案 | PASS　Godot 4.7.2 在 macOS 跑 28 支測試，含 5 組額外 DEV 設定共 33 次。32 次合計 9,130 項通過，河岸可達性掃描另報 0 failures。環境音續播用實時時鐘，祭壇特效及發光用實際 Metal 視窗。 |
| 畫面與聲音 | PASS　森林日夜截圖與 1600 × 900 Forward+、1180 × 820 Forward Mobile 視窗操作。看過瞄準、倒數、地霧、冰雲和綠色生命射線。試聽錄影中的鳥鳴、兩次噴火、冰裂與石塊撞擊。本機影片 `test_output/mage_rules/mage.mp4` 與截圖未納入 Git。 |
| 手機實機與平衡 | NOT RUN　尚未在 Android／iOS 驗證拇指遮擋、幀率或進行長時間戰鬥平衡試玩。 |

## 招式表與職業裝備草案整合（2026-12-18）

| 項目 | 結果 |
| --- | --- |
| 招式表與裝備 | PASS　合併 `8094da2` 的 125 筆招式，確認 51 個 `(codex)` 署名，Godot 驗證 M01–M10 均可排入四格佇列。職業裝備草案新增的連結均可定位。 |
| 既有連結 | FAIL　影武者「開鎖與探索」仍連到舊的「兩條捷徑」標題。二十區路網已改列五條捷徑。本次未調整開鎖範圍。 |
| 新效果與裝備試玩 | NOT RUN　本次只整合設計文件。 |

## 星環楔石主殿與二十區循環路網（2026-12-17）

依 Harvey 核准的[二十區循環世界規劃](design/world_routes.md)，在保留既有十六區所有出入口、四季碰撞與雙職業據點的前提下，新增城鎮之外的獨立遠征中樞「**星環楔石主殿**（`astral_nexus`）」與三張跨區閉環戰區（**霜鐘斷崖棧道** `frost_belfry`、**沉水古墓水脈** `sunken_crypt`、**黑曜灰燼熔爐** `ash_foundry`），結合《惡魔靈魂》主殿拱心石碑傳送與《黑暗靈魂 1／3》立體地標預告及深處單向解鎖捷徑：

- **城鎮外的超然主殿與四座拱心石碑（`astral_nexus`、`WorldRoutes.ARCHSTONES`）**：
  - 從森林七元素祭壇東北側的疊澀星門古道步入雲崖上的 `astral_nexus`（與日常生活的 `village`／`market` 分離，法師與影武者共用）。西崖雲海下可俯瞰微縮青瓦鐘塔與遠方雪峰；中央下沉星盤水渠環繞「楔火盆」（`rest_hearth` 回滿生命並補滿影武者戰術腰帶）；北弧石台環立四座元素拱心石碑（`arch_forest` 翠青水霧、`arch_belfry` 霜藍鐘峰、`arch_crypt` 幽紫根墓、`arch_foundry` 緋紅熔爐）。
  - 採純《惡魔靈魂》主殿中轉制：未於遠征戰區共鳴界碑前，主殿碑石僅能檢視碑文方位線索（`inspect_arch_*`）；徒步抵達該戰區點亮界碑（`attune_arch_*`）後即刻亮起符文光並寫入 `MageProfile` 存檔，開放「主殿 ⇄ 該戰區界碑」雙向傳送。
- **三張跨區閉環新場景與三條《黑魂 1》單向機關捷徑（合計五條跨區捷徑）**：
  - **`frost_belfry`（霜鐘斷崖棧道）＋`gorge_winch` 崖籠捷徑**：串聯 `frost_pass` 北崖與 `snow` 北嶺形成高山雙路環線；西崖岩柱頂可見銅羽風峽同款旋轉藍帆風輪，啟動絞盤降下吊籠即可垂直落入 `wind_gorge` 東岸北台，把高山雪線與染坊風峽線垂直扣合。
  - **`sunken_crypt`（沉水古墓水脈）＋`crypt_grate` 墓閘捷徑**：從 `dungeon` 西翼石棺墓室深入雙渠沉水石棺迴廊，西壁長出垂燈根窟同款六瓣暖金垂花與城鎮方形銅排水管；從內側扳開水閘古梯即可橫向破壁登回 `root_hollow` 與城鎮水道。
  - **`ash_foundry`（黑曜灰燼熔爐）＋`abyss_lift` 星籠捷徑**：接通 `lava_mine` 東岸預留的黑曜紅符文大門，穿越方格鐵格柵熔鐵渠、互動鐵礦車與懸吊熔鐵坩堝，於東端銀藍天光井下啟動「上古星環升降籠」，1 步垂直穿雲升回 `astral_nexus` 東壁原本深鎖的鐵籠井口（徒步 7 站濃縮為 1 站終局大回環）。
- **環境音跨門連續過渡（`src/world/route_ambience.gd`）**：森林北星門往主殿漸入高崖風聲與星盤水聲；霜鐘西崖迎風最強並與風峽銜接；沉水古墓延續洞窟空氣聲、滴水與水脈並跨墓閘與垂燈根窟平滑交接。

| 檢查 | 結果 |
| --- | --- |
| `shortcut_route_test`、`adventure_route_test`、`river_route_test` | PASS，分別 **1,874**、**453** 項與 **0 failures**。涵蓋五條捷徑 32 種開關圖論對稱與最短步數、兩職業實際走近解鎖與乘籠／爬梯高度變化、拱心石碑共鳴點亮與主殿雙向傳送、存讀檔相容，以及全 20 區＋10 個捷徑開關端點的半公尺玩家碰撞掃描 |
| `style_test`、`water_reflection_test`、`mesh_batch_test` | PASS，分別 **1,334**、**154**、**21** 項（20 區全過 A1–A11／S1–S9，主殿 `-0.25m` 星盤水渠、霜鐘 `0.022m` 融雪水窪與古墓 `-0.32m` 沉水墓渠鏡面反射正常） |
| `river_seasons_test`、`season_weather_lighting_test`、`route_ambience_test` | PASS，分別 **267**、**207**、**70** 項（森林與風峽新增入口／捷徑後四季靜態碰撞完全一致，20 區全時段符合 S5 霧與窗光上限） |
| 戰鬥、潛行、感知、職業、紙娃娃與音效回歸 | PASS。`job_menu_test` 158、`stealth_runtime_test` 154、`combat_rules_test` 120、`enemy_awareness_test` 96、`physical_combat_test` 81、`hud_input_test` 68、`combat_runtime_test` 66、`mage_audio_test` 66、`encounter_test` 62、`physical_runtime_test` 61、`wardrobe_test` 54、`combat_input_test` 28、`run_tests` 19 |
| Windows Godot 4.7.2 實窗截圖（Vulkan Forward+） | PASS。實窗拍攝四張新場景晨／晝／昏／夜、主殿楔火 HUD 與森林北口星門共 24 張畫面並逐張檢視；初拍發現主殿四碑偏遠、灰燼熔爐白灰偏亮像雪及森林界碑壓路心，拉近主殿四碑弧線、改用煙灰火山玄武岩並將坩堝拉入中景、將森林界碑退至路側後重拍確認構圖與色溫層次到位。截圖留於本機忽略的 `test_output/`，概念圖收錄於 `docs/reference/adventure/ref4–ref7` |
| Android／iOS 實機觸控、喇叭／耳機與長時間幀時間 | NOT RUN |

## 法師組招、施法與命中回饋（2026-12-17）

在森林木樁前選水、冰，能聽見氣泡和清脆的冰響。直接施放會聽見三發冰錐先後出膛，改按鎖鏈融合則先有金屬扣合聲，出手化成一片霧。重複點同種元素時四格音高逐步上升。長按開盾和放開短按分開，取消觸控不加音。命中金屬多一層敲擊，射程耗盡只保留施法聲。木樁和怪物沿受力方向短暫傾斜，再回到原位。土擊較重，冰錐較輕，打牆不再觸發原本的全力震動。

音源與剪輯見[法師音效清單](../assets/audio/CREDITS.md#法師組招與戰鬥)。`MageAudio` 分開控制組招、施法、命中，各最多四個聲道。命中聲間隔 60 ms，連鎖和多目標合併，連射依實際出膛時機播放。`SpellRecoil` 只控制模型，約 32 ms 停在受力方向後回彈。沒有變更碰撞、傷害、配方、警戒半徑、攻擊速度或全域時間。快速無視窗回歸預設靜音，音效測試和錄音工具會另行開啟。

| 檢查 | 結果 |
| --- | --- |
| `mage_audio_test` | PASS，66 項。七種選取、十二種融合、開盾、取消、拒絕、十九種音色配置、飛行／未命中、金屬、水窪、連鎖、首段致命、回彈與聲道上限 |
| `combat_rules_test`、`combat_runtime_test`、`combat_input_test`、`hud_input_test` | PASS，120、66、28、68 項 |
| `encounter_test`、`physical_runtime_test`、`spell_fx_test`、`element_orbit_test`、`run_tests` | PASS，62、61、48、21、19 項 |
| Windows Godot 4.7.2 視窗、截圖與錄音 | PASS，`tools/capture.sh --scene=forest --pos=14,-1.9 --shots=day --tag=mage_audio`，另查看實際凍結、融冰、金屬靶命中畫面。Dummy 音訊驅動錄下約 20 秒主輸出，試聽森林鳥鳴下的連射、霧、雷擊、土擊、蒸汽與治療，該次峰值 −6.8 dBFS |
| Android／iOS 握持操作、手機喇叭與耳機 | NOT RUN |

重錄可執行 `godot --headless --path . --script res://tools/record_mage_audio.gd -- --dev --scene=forest`，輸出 `test_output/mage_combat.wav`，不寫玩家存檔。音訊回歸用 `godot --headless --path . --script res://tests/mage_audio_test.gd`。

## 林間、瀑谷與村莊的聲音（2026-12-17）

春晨在村莊噴泉旁能聽見鳥鳴和水聲。從西門進森林，土祭壇與回村門沿用同一段鳥鳴。秋季林間風動葉片較清楚，夏夜轉成蟲鳴。雨勢漸強時蟲鳴和鳥聲退去，冬雪改用風聲。沿森林彎曲的河道能聽見溪流，北崖小瀑布獨立衰減。走近南口先聽見螢光瀑谷，過門後瀑底水聲最厚，下游吊橋又能聽清周圍草木。

五段新錄音循環的來源與剪輯見[音效清單](../assets/audio/CREDITS.md#村莊森林與螢光瀑谷的四季環境音)。`RouteAmbience` 讀場景季節、`TimeOfDay.current`、`rain_intensity`、`snow_intensity`，原地換季與過門保留相同聲道的播放位置。噴泉和兩座瀑布的聲音與造景共用座標，未移動畫面或碰撞。執行 `godot --headless --path . --script res://tools/record_route_ambience.gd -- --seasons` 可重錄約 44 秒的四季試聽。

| 檢查 | 結果 |
| --- | --- |
| `route_ambience_test` | PASS，70 項。包含 10 段 Ogg 實際跨尾續播、兩組新交界、河岸與上下游距離、三區春晨、秋葉、夏夜、降雨漸變及冬雪 |
| `river_seasons_test`、`adventure_route_test`、`style_test`、`run_tests` | PASS，分別 267、264、1044、19 項 |
| Windows Godot 4.7.2 視窗與試聽 | PASS，影武者過門保留鳥鳴，換季保留樹葉聲，雪後雨聲停止，瀑谷上下游音量有別。Dummy 驅動錄下遊戲主輸出，抽聽腳步、森林、雨雪與瀑谷。完整試聽 `test_output/season_ambience.wav`。另有提高 13 dB 的本機試聽副本，未調高遊戲音量 |
| 手機實機、實體喇叭與耳機 | NOT RUN |

## 水車、谷風與洞頂水滴（2026-12-17）

從市集東口先聽見溪流。靠近風染水巷的木橋，輪槳拍水和木齒輪逐漸清晰，繞到南橋又會變遠。銅羽風峽的吊橋最迎風，谷底保留一層較遠的水聲。東岸接近花門時先聽到洞內回音，過門後風聲沿石路退去，池邊水滴最清楚。從東北角轉進地下水道，離開西岸後滴聲消失。五段立體聲循環的來源與加工方式見[音效清單](../assets/audio/CREDITS.md#染坊環線環境音)。

`Main` 持有 `route_ambience.gd`，重建場景時不用重播音源。四組門共用兩側音量與落點緩衝，換季不切斷播放。一般 headless 測試與純截圖不播放長音軌。音效測試和錄音工具直接使用同一個混音器。根窟滴水與濺水仍在原座標，聲源取兩處中點。

| 檢查 | 結果 |
| --- | --- |
| `route_ambience_test` | PASS，30 項。實際跨越五個 Ogg 尾端、八個換區方向、距離衰減、快速折返、換季與離場釋放 |
| `adventure_route_test`、`river_seasons_test`、`style_test`、`run_tests` | PASS，分別 264、267、1044、19 項 |
| Windows Godot 4.7.2 實機視窗與混音試聽 | PASS，影武者跑過木橋的腳步清楚，過門後溪流連續，風峽換冬季時風聲未重置，入洞走到池邊只剩水滴和回音。以 Dummy 音訊驅動錄製主輸出，另用 `tools/record_route_ambience.gd` 錄製約 33 秒環境音獨奏，兩段皆已試聽。錄音與來源檔留在本機 `test_output/` |
| 手機實機、實體喇叭與耳機 | NOT RUN |

## 染坊環線（2026-12-17）

[路線與回程](design/world_routes.md#從染坊繞回村井)更新為十六區。法師和影武者都能從彩棚市集東口穿過風染水巷、銅羽風峽和垂燈根窟，再由地下水道爬梯回村。按 E 或點目的地過圖。反向從村井進入時，西岸找垂花門，東岸仍保留影武者的舊水閘。未變更職業、戰鬥、存檔和捷徑開通條件。

水車下有濺起的白沫，兩岸掛著帶菱紋的染布。過了藍旗門，吊橋外的五片銅邊帆在岩柱上轉動。水巷和風峽跟村莊同步四季、雨雪，燈光照亮橋頭。進洞後有落水、冷色天光和暖色垂花，橋燈的六瓣花形在根上綻開。東北角沿管道找銅齒輪下的出口。東牆上半只投影，西口前景根往南退，兩處落點均已重拍。使用專案材質與原創造景，未匯入參考遊戲的資產。未新增環境音。

| 檢查 | 結果 |
| --- | --- |
| `style_test`、`mesh_batch_test`、`water_reflection_test` | PASS，分別 1044、21、130 項，含轉輪合批後的轉軸與三個水面高度 |
| `adventure_route_test`、`shortcut_route_test`、`river_route_test` | PASS，264、228 項。十六區出口、橋心與邊界掃描 0 失敗，含兩職業換區 |
| `river_seasons_test`、`season_weather_lighting_test` | PASS，換季 267 項，天氣光照一般與 `--dev` 各 207 項，含兩區換季、碰撞和冬雨轉雪 |
| `hud_input_test`、`run_tests` | PASS，分別 68、19 項 |
| Windows Godot 4.7.2 實機視窗 | PASS，`tools/capture.sh` 重拍三區與市集、地下水道四時段，檢視交界、雨雪、兩職業提示與 `tools/contact_sheet.gd` 十六區對照。舊區部分沿用本機舊圖，刺客庭院使用 `--physical`。截圖在 `test_output/`，不入庫 |
| 手機實機、音效試聽、長時間效能 | NOT RUN |

## 職業武器與寶具效果（2026-12-16，僅設計稿）

[裝備草案](design/rules.md#職業武器與寶具效果)記錄法師可選單手劍等單手武器，每件有專屬效果。影武者正面突擊可選一件雙手武器或左右手各一件。寶具範例、法師副手與雙持特效的處理都待確認。

| 檢查 | 結果 |
| --- | --- |
| 文件 | PASS　核對跨文件連結、表格與現有的法師重擊及取消操作。 |
| 遊戲與畫面 | NOT RUN　本次只改草案，未加入裝備切換、寶具效果、新動作或存檔欄位。 |

## 影武者道具成長（2026-12-16，僅設計稿）

[道具定位草案](design/physical_class.md#道具定位草案)新增開鎖器解謎與魔法萬用鑰匙、手裡劍技能和近戰連動、魔法飛刀自動追敵、陷阱與附加狀態。[八格配法與試玩重點](design/physical_class.md#八格配法與試玩重點)列出可比較的配置。

手裡劍要成為最便宜的新手商品，到後期仍有用途。攜帶上限 **30 或 32 枚待選**，10 金幣是建議買斷價。遊戲仍為 8 枚、30 金幣，[現有六種道具](design/physical_class.md#八格戰術配置)與存檔規則都維持原樣。

| 檢查 | 結果 |
| --- | --- |
| 文件 | PASS　檢查設計稿和交接文件的連結、表格欄數、現行手裡劍價格與上限、傷害試算和 Git 空白字元。 |
| 遊戲與平衡 | NOT RUN　本次只改文件。新技能、解謎、追蹤與陷阱尚未實作，待試玩比較兩種攜帶上限。 |

## 兩個隱藏據點（2026-12-16）

[路網](design/world_routes.md#隱藏的職業據點)共十三張地圖。兩職業都能探索村落、森林、城鎮地下水道和既有主線。各自的第十二張是職業據點。另一職業在相同位置看不到入口特效和互動鍵，也不能直接過圖。

| 角色 | 玩家進入方式 | Debug 試玩 |
| --- | --- | --- |
| 法師 | 在森林往西過橋，沿林間營火往北。藤蔓石環裡升起紫色菱形結界，按 E 或點「穿越結界」進入魔法工坊。古樹下的工作台打開法典，西側結界回森林。原來的秘術書和祭壇保留在森林。 | `godot --path . -- --dev --scene=forest --pos=-26,-6.9` |
| 影武者 | 由村莊噴泉西側石井進水道，過橋往北找銅齒輪。接近時石牆分開，按 E 或點「推開暗門」進刺客庭院。紅毯盡頭的商人可買斷道具、調整配置或重看戰術手冊。西側維修梯回水道。 | `godot --path . -- --dev --physical --scene=sewer --pos=6,-5.65` |

- 進入據點先自由走動，靠近工作台或黑市商人再互動。過圖後落在入口範圍外。左上設定提供自己職業的尋路線索。
- 新影武者戴月牙兜帽、穿夜行輕甲。沿用 `shadow` 存檔 ID 和舊造型，可在月梭服飾店按「原始造型」試穿。翻滾收刃、收腿翻身，聽到短促的衣料聲。落地與中斷都會恢復持物。預設第 4 格，保留原本位移、無敵時間與冷卻。
- [八格戰術配置](design/physical_class.md#八格戰術配置)從左上設定或黑市開啟。1、2、3、4、Q、F、Z、X 與觸控共用。選欄位再選動作，套用後跟職業一起存檔。普攻和潛行固定。裝備翻滾才可用 Shift。移除輪換鏢時隱藏換鏢鍵。
- 攜帶上限為發條鼠 3、煙幕瓶 2、手裡劍 8、毒鏢 5、睡眠鏢 2、混亂鏢 3。固定鏢和輪換鏢共享同一鏢種的數量。回村補滿。其餘[道具定位](design/physical_class.md#道具定位草案)仍是草案，聲音模擬器暫緩。

| 驗收 | 結果 |
| --- | --- |
| 職業與存檔 | PASS　[職業測試](../tests/job_menu_test.gd) 158 項。兩職業走過水道、結界與暗門權限、雙向過圖、觸控操作、混搭、取消、移除翻滾、舊檔和無效配置回退。另以隔離的 macOS Release 模板驗證選角、買斷、換格後立即寫檔、DEV 隔離、重開與舊檔。 |
| 場景與戰鬥 | PASS　26 支 Godot 腳本，25 支合計 5,651 項，另有十三區通路掃描 0 failures。含風格 876、圖層 2,721、近戰 61、潛行 154、HUD 68、過圖 167、捷徑 196、水反 109、合批 15。另跑 DEV 三組 268 項與截圖腳本 6 項。 |
| 實際畫面與聲音 | PASS　Mac M4 Metal Forward+ 1600 × 900 與 Mobile 渲染器 1180 × 820 操作黑市、設定、配置、試衣與翻滾。試聽遊戲裡的翻滾聲。用 `tools/capture.sh` 看三張新圖四時段、兩個職業的入口差異和冬季結界。截圖與錄音留在本機 `test_output/`。 |
| 修正與重驗 | PASS　快速套用並關閉設定時，延後繪製背景可能讀到已清空的物件。改成隱藏後退出並把畫布直接傳給繪製函式，重做同一組正式版操作成功。另修正商人像素比例、遮住入口的樹、前景鐵鏈、地毯穿草和工坊提示對比。 |
| 實機與平衡 | NOT RUN　Android／iOS 真機、長時間多指操作及六種攜帶上限的玩家試玩。 |

## 首次選職業（2026-12-16 先前版本）

下列為當次驗收紀錄。專屬地圖、配置和道具上限以本頁最上方為準。

首次啟動玩家模式，兩人並肩站在一座森林石台上。點選法師，水火會合成蒸汽。點選影武者，角色躍起揮擊後收刀，木牌上會出現所選職業。按木牌或 Enter 確認才寫入第 4 版玩家檔。每份存檔只能選一次。第 1–3 版可補選，保留原有進度與造型。DEV、腳本和截圖不進入選角，也不寫入正式進度。

- 法師獨享工坊、秘術書與祭壇。沒準備法術時，空白鍵或輕點右搖桿重擊。命中後聽到低沉的撞擊，搖桿中央顯示剩餘冷卻秒數。排入元素後回到施法操作。
- 影武者在森林原址按 E 找[刺客庭院](design/physical_class.md#刺客庭院與黑市)的黑市商人，Tab 切換戰術手冊。買斷手裡劍與三種戰術飛鏢後，Q、F、Z、X 可用四格道具，Tab 或腰帶箭頭換鏢。每種兩次，回村補滿。潛行至合適位置時，敵人上方與普攻鍵會同時顯示青色背刺圖案。
- 在 Debug 版用 `godot --path . -- --dev --physical --scene=forest --pos=10,-1.5` 看刺客庭，改用 `--pos=25.9,-3.1` 試背刺。拿掉 `--physical` 並改用 `--pos=23.3,-3.1` 可試法師重擊。

| 檢查 | 結果 |
| --- | --- |
| 選角與職業分流 | PASS。[選角測試](../tests/job_menu_test.gd) 74 項，含鍵盤與觸控、失焦、確認失敗重試、舊檔、過圖換季、工坊與刺客庭互斥、買斷及法師不能處決。 |
| 正式啟動與存檔 | PASS。使用隔離存檔和 macOS 4.7.2 Release 模板。預覽退出不寫檔，選影武者並在森林買斷後穿插一次 Debug DEV，重開正式版保留職業、金幣、手裡劍、造型和捷徑。舊版補選法師可重開，未知職業保留原檔。 |
| 畫面及音效 | PASS。Mac M4 Metal Forward+ 1600 × 900 與 Forward Mobile 1180 × 820 操作選角，調整影武者收招姿勢以免擋臉。檢視黑市、手冊、背刺切換、法杖重擊與施法。用 `tools/capture.sh` 檢視森林工坊、刺客庭與東口各四時段。錄製並試聽腰帶的短促金屬聲、命中聲與法杖重擊。操作截圖和錄音留在本機 `test_output/jobs/`。 |
| 回歸 | PASS。26 支 Godot 腳本全過，25 支合計 3,810 項，另有通路掃描 0 failures。含風格 662、[潛行與道具](../tests/stealth_runtime_test.gd) 111、近戰 60、HUD 68、試衣 50、捷徑 172。額外跑 DEV 影武者近戰 60、潛行 111、DEV HUD 53 與截圖腳本 6 項，皆通過。 |
| 驗收缺口 | NOT RUN。Android／iOS 實機、多指握持手感、玩家對買斷價格與道具強度的試玩回饋。 |

[逃脫工具](design/physical_class.md#逃脫工具方向草案尚未實作)先記設計方向。鉤索、滑索、魔法蒸氣噴射背包尚未進遊戲。

## 第 6 階段　從山上回到鐘塔廣場（2026-12-16）

[十區路網](design/world_routes.md)保留原本十一組雙向連接。從霜林古道北側斷垣能俯瞰青瓦鐘樓，沿途的銅扣引水槽通向寒崖前庭。往北找紫晶右邊的閘輪，按 E 或點「扳開水閘」，水幕移到側槽，露出濕石階。再點「下至瀑谷」，人會沿階走到瀑布東岸。另一條路在地下城南廊東側，聽到兩聲低鐘後找垂下的銅鏈，啟動吊籠，升到廣場噴泉旁。廣場的兩聲鐘較明亮，入夜後山上也看得清鐘面。

Harvey 確認機關只能從深處各自開通，法師和物理職業都可操作。第一次啟動就寫入玩家的第 3 版存檔。DEV、截圖和腳本各自獨立。仍使用分區載入，井道與山谷下挖，平常走路在 y = 0，過場才跟隨階梯或吊籠上下移動。試玩可用 `godot --path . -- --dev --scene=cavern_entry --pos=9.5,-8.65` 或 `godot --path . -- --dev --scene=dungeon --pos=16,9.35`。

| 檢查 | 結果 |
| --- | --- |
| 捷徑與可達性 | PASS。[捷徑測試](../tests/shortcut_route_test.gd)一般及 DEV 各 172 項，含兩職業、鍵盤與觸控、反向封鎖、快速連按、乘梯時腳底高度、返程落點、換季及舊版存檔。四種進度均可抵達十區，廣場到地下城最少過圖 6 → 3（古梯）或 1（吊籠）。[半公尺掃描](../tests/river_route_test.gd)涵蓋十區和開通後四端，出口均可達、無越界。 |
| 存檔與 Release | PASS。用 macOS 4.7.2 Release 模板和隔離測試存檔，先在正式模式開水閘，再以 Debug DEV 開吊籠。回到正式模式僅古梯開通，正式啟動吊籠後重開可從廣場及瀑谷返回。 |
| 畫面與音效 | PASS。Mac M4 Metal Forward+ 用 `tools/capture.sh` 拍十區各四時段，檢視 `tools/contact_sheet.gd` 總表及各入口。調整過遮擋、鐘面夜燈、山壁分層與水閘位置。另以 1600 × 900 Forward+ 及 1180 × 820 Forward Mobile 檢視開門、升降、落地和冬季折返，錄製並試聽鐘聲、機關扣合和腳步。截圖與錄音留在本機 `test_output/routes/`，含 `shortcut_preview.png`、`contact_sheet.png`、`b_*.wav`。 |
| 回歸 | PASS。25 支 Godot 腳本全過，24 支合計 3,713 項，另有通路掃描 0 failures。包括風格 662、原路往返 155、水反 92、HUD 68、網格合批 15。另跑 DEV HUD 53、河岸換季 159 及截圖腳本 6 項，未重複計入。 |
| 驗收缺口 | NOT RUN。Android／iOS 實機、首次遊玩者辨認地標測試及多人進度同步。Mac 的 Mobile 算繪預覽只驗畫面。 |

貨運軌道、同區重疊樓層與元素側室保留為草案。

## 物理職業的潛行與道具（2026-12-16）

[第 5 階段](design/physical_class.md#潛行與道具)可用 `godot --path . -- --dev --physical --scene=forest --pos=25.9,-3.1` 試玩。趁巡邏怪還沒轉身，按 C 潛行，靠近守水窪的軟泥背後，看到青色標記再按空白鍵。紅金色仍表示重擊後的處決。攻擊與閃避會退出潛行。左上角設定可重看操作。Q 的發條鼠會引來調查，F 的煙幕瓶會讓追兵失去視線。觸控可拖曳瞄準、拉回取消。兩種各兩次，回村補滿。原本水窪的冰、雷提示會蓋住發條鼠，已讓施法提示只在法師模式顯示。

Harvey 指定普通怪直接擊倒，石甲和精英吃加倍傷害，首領免疫刺殺。目前以重擊為基準，原始傷害 34，石甲仍減傷並消耗耐久。背面 120°、距離 1.65 m、移速 45%、投放 5 m 與煙幕 4.5 秒皆為試玩值。正式啟動預設法師，選單入口仍留給後續。[立體地圖與回程捷徑](design/world_routes.md)進度見上方第 6 階段。

| 檢查 | 結果 |
| --- | --- |
| 實戰與輸入 | PASS。`stealth_runtime_test.gd` 預設和 `--dev --physical` 各 88 項。涵蓋視野與腳步、轉身、起疑與中途失效、石甲與精英、首領、實牆與裂谷、煙幕中斷魔眼蓄能、乾煙和水霧、鍵盤與觸控取消、跨區和 E 鍵返村補給。在森林南側投發條鼠後，兩隻軟泥調查聲源，玩家滿血繞過，岩衛未被通報。 |
| 畫面與聲音 | PASS。Mac M4 Metal Forward+ 跑 `tools/capture.sh`，檢視森林與村莊各四時段。另檢視 1600 × 900 及 1180 × 820（Mac Forward Mobile）的刺殺提示、發條鼠、日夜煙幕與操作說明。試聽遊戲輸出的[腳步、發條、玻璃落地與散煙聲](../assets/audio/CREDITS.md)。截圖在 `test_output/st_*.png`、`shot_*_st_*.png`，錄音留在 `test_output/stealth/`。 |
| 全部回歸 | PASS。24 支 Godot 腳本，23 支合計 3,541 項通過，另有河岸通路 0 failures。額外跑 DEV 遭遇、HUD、光影、河岸換季、物理職業及潛行入口，`bash tests/capture_test.sh` 6 項通過。 |
| Release | PASS。macOS 4.7.2 Release 獨立測試包忽略 DEV 參數，預設以法師進村。透過職業接口切換後，潛行與腳下煙幕能啟用，煙幕瓶扣一次。 |
| 手機實機與多人 | NOT RUN。未驗 Android、iOS 的觸控手感、音量及幀時間。當前為單人遊戲，只有同幀重複確認與他人先擊倒的模擬測例。 |

## 物理職業（2026-12-16）

[第 4 階段](design/physical_class.md)可從 Debug 版執行 `godot --path . -- --dev --physical --scene=forest --pos=23.3,-3.1` 試玩。面向右側軟泥，約每 0.35 秒按一次空白鍵，連打三次。前兩擊一來一回，第三擊聲音較重，普攻鍵的三枚金釘逐一點亮。按 3 重擊後，敵人頭頂出現標記，靠近等按鍵轉紅再按空白鍵處決。1 突進斬、2 迴旋斬、4 或 Shift 閃避。左上設定可重看操作。法師和物理職業共用紙娃娃、怪物感知、石甲、石化、場景互動與碰撞。

Harvey 指定普通怪重擊後殘血才開放處決。試玩值為剩餘生命 30% 以下、命中起 2.2 秒內、距離 1.85 m 內。重擊已致死就直接結算。提示亮起前的舊按壓無效，處決命中時重查同一目標。正式預設法師，後續職業選單可接 `Player.set_physical_enabled(true)`，傳入 `false` 切回。未加入職業選單、職業存檔、招架或架勢。

| 檢查 | 結果 |
| --- | --- |
| 招式與判定 | PASS。純規則 81 項，30、60、120 Hz 位移與單次判定一致。實體世界及鍵盤、觸控 60 項，預設、僅帶 `--physical`、`--dev --physical` 各跑一次。含隔牆、重擊致死、非普通怪、失效不換人、木樁、閃避近戰與飛行物、裂谷與橋、失焦、換圖、法師佇列和衣裝。 |
| 實機畫面與聲音 | PASS。Mac M4 Metal Forward+ 以 `tools/capture.sh` 取得村莊與森林各四時段，逐張檢視。另在森林以實際輸入重播，軟泥 HP 46 → 39 → 30 → 19 → 2，確認後才擊倒。試聽[遊戲輸出](../assets/audio/CREDITS.md)的揮動、輕重命中、處決及石甲金屬聲。另用 Mac 的 Forward Mobile 渲染器在 1180 × 820 視窗檢視處決、迴旋斬、石甲和操作說明。實測視窗失焦會取消當前連段。截圖在 `test_output/p_*.png`、`mobile_p_*.png` 和 `shot_*_phys_*.png`，錄音在 `test_output/physical/`，均留本機。 |
| 全部回歸 | PASS。23 支 Godot 腳本，22 支合計 3,453 項通過，另有河岸通路 0 failures。重跑 DEV 遭遇、HUD、光影和河岸換季，`bash tests/capture_test.sh` 6 項通過。 |
| Release | PASS。macOS 4.7.2 Release 模板搭配獨立驗收包與隔離存檔。帶入 `--dev --physical --capture --scene=forest --nohud` 仍從村莊法師開始且保留 HUD，再由選單接口啟用近戰並出招成功。 |
| 手機實機與平衡 | NOT RUN。Android、iOS 真機觸控手感與幀時間未驗。傷害、冷卻、處決門檻仍待試玩。 |

## 怪物感知與遭遇（2026-12-16）

[第 3 階段](design/enemy_awareness.md)已接入森林到熔岩礦坑。森林東口有兩隻潮汐軟泥，一隻守水窪，另一隻巡邏。短暫露面會聽見輕脆金屬聲，看到金色問號。持續被看見時，紅色驚嘆號與低鐘聲提示已被鎖定。此時放 F02 霧再繞開，魔眼會取消蓄能，追兵會去最後目擊點左右搜索。警報只告知事發地點，同伴要自行確認。礦坑北橋的哨兵需有可行動的指揮者才叫得到一名後備，橋頭岩衛留守。

種類和等級決定視距，試玩值依序為 5.5、7、8.5、10、11.5 m。軟泥、岩衛、魔眼起始分別為 1、2、3 階，Lv6 起每五級加一階。等級不會擴大聽力、攻擊距離或 11.5 m 的離崗範圍。修正射線撞到觀察者自己、地下城魔眼卡齒輪、寒崖軟泥正對木桶，以及 F02 單放未加潮濕。DEV 按 V 看視距、警戒、目擊點與聲源，正式遊戲沒有這個圖層。

| 檢查 | 結果 |
| --- | --- |
| 感知與遭遇 | PASS。`enemy_awareness_test.gd` 96 項，`encounter_test.gd` 玩家與 DEV 各 62 項。含六區 20 個站位、視野邊界、繞背、隔牆、聽覺、霧中搜索、巡邏繞障、通報去重、缺少指揮者、後備、換季與換區。空地魔眼射擊同一測例修正前玩家 HP 100，修正後 HP 91。 |
| 畫面與聲音 | PASS。Mac M4、Metal Forward+。逐張檢視 `tools/capture.sh` 六區四時段及修正站位的前庭與地下城。另檢視森林問號、確認、施霧搜索、北橋增援和 V 圖層，錄製並試聽遊戲輸出的[兩段提示音](../assets/audio/CREDITS.md)。本機留存 `test_output/ai_*.png`、`shot_*_encounter_*.png`、`shot_*_post_*.png` 與 `test_output/awareness/game.wav`。 |
| 全部回歸 | PASS。21 支 Godot 腳本中 20 支合計 3,312 項通過，另有河岸通路 0 failures。另跑 DEV 遭遇、HUD、季節照明與河岸換季，及 `bash tests/capture_test.sh` 6 項，均通過。重跑與 DEV 未重複計入。 |
| 尚未驗證 | NOT RUN。Android 實機音量、觸控遮擋及同時追擊時的效能。 |

**限制與下一步**　奔跑、落地和誘餌已可送出聲源事件，玩家操作留待物理職業與道具階段。局部繞障限 128 格搜尋，複雜地形可能只走到最近可達處。視距扇形顯示上限，實際可見性會被牆或霧遮斷。畫面擁擠時既有的怪物狀態條仍可能互疊，地下城暗處的魔眼主要靠橘色發光核心辨認。依[開發順序](design/adventure_roadmap.md)，下一階段為物理職業的正面戰鬥、架勢與處決。

## 共用角色骨架與月梭服飾店（2026-12-16）

出生後往左上走到噴泉北側，紫白棚上掛著金色短袍，旁邊立著紅衣模特兒。靠近才顯示「服飾店」，桌機有 E 提示。按 E 或點互動鍵，遊戲暫停，探索 HUD 收起。左邊是紅幕前的角色，右邊是取自角色原圖的衣料小樣，亮框標示所選項目。轉到背面試走，可以看到馬尾的紅結、雙辮與披肩金線。兜帽會遮住後髮，脫帽後恢復原先髮型。沒有新增音效。

[紙娃娃](design/paper_doll.md)的髮型、頭飾、衣裝、披肩、手套、靴子共 144 套搭配。預覽和角色共用 30 格姿勢，維持本體、持物與握持手三層。按「套用」才更新角色與玩家存檔，按「取消」、Esc 或換區放棄試穿。舊檔保留法術熟練、快捷和輸入設定。DEV、腳本及截圖維持存檔隔離。

| 檢查 | 結果 |
| --- | --- |
| 試衣與存檔 | PASS。從出生點實走到門前，鍵盤與觸控分別進店。逐一點過 14 個選項，測試試走、套用、取消、過圖、換季、施法與新舊存檔。`wardrobe_test.gd` 在 headless 和 Metal 真實視窗各 50 項通過。macOS Release 臨時包另以隔離存檔啟動兩次，第一次套用雙辮旅裝，第二次六個 ID 及角色圖集均吻合。 |
| 圖集與姿勢 | PASS。原有 B 版圖集重產後像素差異為零。角色分層 1,281 項、動畫 93 項通過，檢查 144 × 30 格的接縫、接地和握點。重跑產生器得到相同的部件庫與 UI 素材。 |
| 畫面與操作 | PASS。Mac M4、Metal Forward+。檢視 `tools/capture.sh` 產生的村莊和店門四時段、待發元素與夜間施法。另檢視 1600×900 和 1224×765 試衣、六套造型日夜四向試走及換裝後的施法。本機圖檔留在 `test_output/fit_*.png` 與 `test_output/shot_*_shop.png`。 |
| 全部回歸 | PASS。19 支測試腳本中，18 支合計 3,154 項通過，另有河岸通路檢查 0 failures。重跑同一腳本不重複計數。另驗 DEV HUD 53 項通過。 |
| 未執行 | NOT RUN。Android 實機觸控、繪製成本和聲音試聽。 |

**已知限制**　貼近村莊火盆時，原有元素提示有時會與角色下半身重疊。見本機 `test_output/fit_motion_day.png` 第一欄。本次保留既有環境互動，尚未調整提示位置。

**下一步**　依[開發順序](design/adventure_roadmap.md)進入[怪物感知與警戒](design/enemy_awareness.md)。染色、取得方式與職業限定外觀仍待確認。

## 玩家模式與 DEV 驗收（2026-12-16）

直接執行進玩家模式。村莊畫面左上保留設定、血條，右側保留施法與快捷鍵，右上角不再建立天象鈕或隱藏按鈕。玩家仍可走到門口互動、在祭壇配裝、學習和施放《降雨》。光影與雨雪照常運作。本次沒有改動聲音。

先前紀錄中的 G、R、T、F1–F12 和手動天象抽屜現限 Debug 版以 `godot --path . -- --dev` 開啟。DEV 不讀寫玩家存檔，關閉即捨棄該次進度。指定場景和天氣等開場參數要搭配 `--dev` 或 `--capture`。截圖腳本預設拍玩家畫面，附加 `--dev` 可拍驗收鈕。

[探索與戰鬥開發順序](design/adventure_roadmap.md)列出六階段。接下來先試作[共用角色骨架與紙娃娃](design/paper_doll.md)，再依序處理[感知和警戒](design/enemy_awareness.md)、[正面戰鬥、潛行與道具](design/physical_class.md)、[立體地圖](design/world_routes.md)。這四份為草案，本次沒有更改職業、怪物或關卡。

**後續更新（2026-12-20）**　自然日夜、天氣與四季已接通。M01《降雨》跨區保留，30 秒後接回當時的自然天氣。驗收記錄見頁首。

| 檢查 | 結果 |
| --- | --- |
| 鍵盤與觸控 | PASS。原操作路徑在新增的玩家限制檢查出現 20 項失敗。分離後 `hud_input_test.gd` 玩家 68、DEV 53、僅帶開場覆寫未啟用 DEV 68 項通過。涵蓋天象訊號、按鍵、門口、祭壇與施法。 |
| 季節與回歸 | PASS。玩家和 DEV 的 `season_weather_lighting_test.gd` 各 207 項，`river_seasons_test.gd` 分別 143、159 項。過圖 155、戰鬥輸入 26、戰鬥執行 66、純邏輯 19、截圖腳本 6 項。含不同模式重跑合計 1,177 項，0 失敗。 |
| Release 與存檔 | PASS。以 Godot 4.7.2 macOS Release 模板及臨時驗收包帶入 `--dev --capture`、跳圖、位置、夜晚、冬雨、隱藏 HUD 和停用合批等參數。仍從夏日晴天村莊開始，保留 HUD、輸入與合批。另用隔離存檔依玩家 → DEV → 玩家啟動，2.25 秒的開盾設定未被 DEV 的修改覆蓋。 |
| 實際畫面 | PASS。Mac M4、Metal Forward+，用 `tools/capture.sh` 拍攝並檢視村莊兩模式。另將視窗改為 1280×800，送出相同右上觸控事件，檢視玩家畫面與 DEV 森林秋雨黃昏展開的天象抽屜，操作區未重疊。截圖留在本機 `test_output/shot_day_mode_*.png` 與 `shot_resized_*.png`。 |
| 捷徑草案 | PASS。從十區互動資料取得十一條雙向連接，僅在測試路網中加入兩條候選捷徑，四種開關組合均可到達十區。廣場到地下城原為 6 次過圖，開古梯為 3 次，開升降機為 1 次。 |
| 未執行 | NOT RUN。Android 實機手感與效能、聲音試聽，以及尚未實作的自然循環、紙娃娃、警戒、物理職業與新捷徑遊玩驗收。 |

## 森林河谷四季（2026-12-16）

森林接上村莊與河岸環線的季節。春天河邊和祭壇前開花，林地深處保留嫩葉。夏天可見蝴蝶和夜間螢火蟲，秋天樹葉和草叢轉金橘。冬天兩座木橋、倒木、石拱和藤柱頂積雪，水面與瀑布仍流動，土路保留原本的粗糙度。東口在暖季保留霜林古道的秋葉與初雪提示。沿用 G、F9–F12 及天氣控制，未修改聲音。

往返村莊時傳送門兩側有同色花叢。瀑谷和森林的林道用青旗、側燈、螢菇接續。實拍發現樹冠、橫樑和瀑布西崖遮住視線，兩區各移一棵樹，門楣中央留空，從森林下到瀑谷改沿北口土路正中落地。仍使用分區載入。原地換季時暫時移出 `SpellRuntime`，重建場景後更新地形和碰撞參照，保留敵人血量及訓練狀態。換區仍會清理舊場景。

| 檢查 | 結果 |
| --- | --- |
| 過圖與四季 | PASS。`river_seasons_test.gd` 143 項，含五區環線、傳送門往返、冬雨轉雪、北口落點、靜態碰撞與訓練狀態。`adventure_route_test.gd` 155 項，`river_route_test.gd` 五區 41,820 個可達取樣點，所有出口可達。 |
| 場景與操作 | PASS。風格 662、季節天氣與光影 207、水反 92、觸控 HUD 50、網格合批 15、純邏輯 19。 |
| 戰鬥 | PASS。初跑 `combat_runtime_test.gd` 雖顯示 66 項通過，仍有測試場景遺失 `tree_tint_b` 的腳本錯誤。改為只關閉遠景並保留邊界預設樹色，重跑 66 項全過，無腳本錯誤。 |
| 視覺 | PASS。Windows Godot 4.7.2 Forward+，用 `tools/capture.sh` 拍攝並檢視森林四季 × 四時段 16 張、兩條路線入口、東口雪景、西岸秋暮及雪中木橋。用 `tools/contact_sheet.gd` 核對夏季與村莊同時段的色彩。對照圖在本機 `test_output/seasons_forest.png`、`seasons_qa_forest.png`、`seasons_forest_gates.png`。 |
| 實機與聲音 | NOT RUN。未驗收 Android 裝置效能、觸控手感及聲音。 |

## 河岸四季（2026-12-16）

村莊、彩棚市集、河岸鐘塔廣場、螢光瀑谷共用 `src/world/seasonal_scene.gd`。在任一區按 G 循環，或用 F9–F12 選春、夏、秋、冬。走到下一區或返回村莊都沿用同一季節與天氣，冬季的雨會變成雪。夏季保留各區原有的草色，廣場河岸的櫻樹春季開花、夏季轉綠。市集店面間新增三棵小樹，四季固定在同一位置。秋天街邊和河岸有橘紅落葉。冬天屋頂、棚布、長椅、鐘樓、橋邊和瀑谷石拱門覆雪，橋中央和土路仍看得清，河水和瀑布繼續流動。未改音效。

| 檢查 | 結果 |
| --- | --- |
| 四季同步 | PASS。新增 `river_seasons_test.gd`，94 項。從村莊經市集、廣場到瀑谷，檢查跨區季節、HUD、時段、冬雨轉雪和植被。區內切季時角色位置、元素佇列和箱形碰撞配置保持不變。 |
| 移動與換區 | PASS。重跑 `adventure_route_test.gd` 155 項，主線與河岸環線可往返。`river_route_test.gd` 取樣五區 41,821 個可達位置，所有出口可達。 |
| 畫面與操作 | PASS。場景風格 662 項、季節天氣與光照 207 項、水面反射 92 項、觸控 HUD 50 項。 |
| Forward+ 截圖 | PASS。Windows Godot 4.7.2 以 `tools/capture.sh` 拍攝三區四季、每季晨晝昏夜，共 48 張並檢視。另看瀑谷黃昏大雪、下游繩橋及廣場回村橋。調整雪景時曾因拱門材質型別推斷失敗，指定 `Material` 後重新拍攝並確認積雪。 |
| 手機及聲音 | NOT RUN。未驗收 Android 實機效能、觸控手感與聲音。 |

重拍範例見 [城鎮美術](harness/TOWN.md)。本機 `test_output/seasons_river.png` 是四區白天實拍對照，從上到下是村莊、市集、廣場、瀑谷。`test_output/seasons_qa_{market,plaza,falls}.png` 從上到下是晨晝昏夜。各圖從左到右都是春夏秋冬。

## 河岸環線與施法動態（2026-12-15）

原七區主線保留，場景清單新增 `market`、`plaza`、`falls`。村莊東行看彩棚與店招，沿市集南橋到櫻樹和噴泉環繞的鐘塔，從廣場西北橋返回村莊。廣場西口的青旗、螢菇、斷柱和鋪面延伸到瀑谷，沿木橋往北可抵森林。靠近街口或橋上橫木按 E／點互動鍵換區，過橋後站在岸上，仍使用分區載入。原本全圖共用的四面隱形邊界改由岩層、矮堤、室內牆、路障和水岸限制走位。村莊南岸延伸 5 m。

施法時杖尖朝前噴出細長光屑，腳下兩股弧光消散。奧術沿紫紅色雙股光束流動，雷光主幹旁有短暫分支，火彈拖尾和命中亮芯依次收細。水盾邊緣有亮暗流動，中心可以看清帽子與臉。沿用既有粒子池和法術判定。未修改音效。

| 檢查 | 結果 |
| --- | --- |
| 主線與河岸換區 | PASS。`adventure_route_test.gd` 155 項，含雙向過圖、落點和走回入口。最初四個橋上落點偏向欄杆，改成沿橋軸向落在岸內 1.2 m，重跑通過。 |
| 步行連通性 | PASS。`river_route_test.gd` 以玩家碰撞形狀從五區出生點每 0.5 m 搜尋，41,836 個可達位置，所有出口可達，未走出邊界。取樣沒有涵蓋所有斜向與每個季節。 |
| 場景、光影與水面 | PASS。風格 662、水反 92、季節天氣 207、網格合批 15。村莊主要反射平面跟隨面積較大的河道（−0.32 m），舊池塘水位仍為 0.08 m，與噴泉共用同一反射控制器，非各自精確鏡射。 |
| 玩法與特效 | PASS。純邏輯 19、觸控 HUD 50、法術特效 48、元素環繞 21。 |
| Forward+ 視覺 | PASS。Windows Godot 4.7.2，Bash 截圖腳本回歸 6 項。拍攝十區四時段，檢視 `test_output/contact_sheet.png` 與路口截圖。覆查前景樹冠、鐘面亮度及拱門視線。用 `tools/capture_spells.gd` 檢視七種施法／護盾畫面和影片抽幀。輸出在本機 `test_output/`。 |
| 手機及聲音 | NOT RUN。Android 真機手感、GPU 幀時間和聲音未驗收。固定時間步錄影不能代表即時效能。 |

重拍用 `bash tools/capture.sh --scene=plaza --nohud --tag=plaza`，環境變數 `GODOT_BIN` 可指定 Windows Godot 路徑。錄影用 `godot --fixed-fps 60 --write-movie test_output/town_spells.avi --path . --script res://tools/capture_spells.gd -- --scene=market --pos=-3,0 --time=night --nohud`。詳見 [城鎮美術](harness/TOWN.md) 和 [路線](harness/ADVENTURE_PROGRESSION.md)。

## 招式表補全（2026-12-14）

[招式表](design/spell_table.md) 的 Q01–Q35、F13–F17、M02–M10 補了 49 招草案，F02、F03 只補名稱。51 個名稱以 `(codex)` 結尾，供 Harvey 辨識。生命融合產物仍待定，未變更 [玩法規則](design/rules.md) 或遊戲程式。

| 驗證項目 | 結果 |
| --- | --- |
| 表格與配方 | PASS。125 列無空欄，單／雙／三／四元各 7／21／35／35 組且無重複，融合表排除四對相剋組合。51 個新名稱皆有署名，原有招式與配方保留。 |
| 融合佇列 | PASS。以 Godot 的 `ElementQueue` 和 `SpellRules.hand_reachable` 排過 M01–M10。所列出戰元素皆足夠，最多占四格。M01、M02 同配方分屬不同層級。 |
| 新招效果、平衡、畫面與音效 | NOT RUN。本輪僅補設計，尚未實作或實機驗收。 |

## 遊戲品質底線全面修正：純像素 HUD 與工坊、已定元素連鎖、七圖環境互動與無字引導（2026-12-10）

依 [遊戲品質底線](harness/GAME_QUALITY.md) 體檢結果將所有可落地缺口一次修正完畢，消除「程式畫平滑向量／圓角框混搭像素圖示（HUD 與魔術師工坊）、除錯鍵堆滿右上角、AI 冗長說明字與開發備註口吻、紙面法術表與空場景斷層」等問題，並嚴守兩條紅線——不自行決定 `草案／待定` 規則、不用 LLM 程式合成廉價音效充數：

- **純像素 HUD 與魔術師工坊圖集統一＋畫面克制（`tools/gen_ui_atlas.gd` → `assets/ui/hud_atlas.png`、`src/ui/hud.gd`、`src/ui/mage_workshop.gd`、`src/main.gd`、`src/player/player.gd`）**：
  - 擴充 `gen_ui_atlas.gd` 產生 `256×128` 最近鄰像素圖集，與 `element_icons.png` 共用 `#242336` 墨色描邊與鍛金／紫紅法典色盤：涵蓋雙中空穿扣鎖鏈、掛鎖、傳送門、法典、魔像菱晶、八齒齒輪、紅寶石、秘術星、日月星盤、水晶盾徽、流程箭頭、八角圓章框、鉚釘牌匾、古書羊皮紙九宮格卡、深紫緞帶槽、像素紅蠟封章、菱形空槽與像素滑桿游標。
  - **魔術師工坊全面像素化與文案減法**：徹底拔除 `StyleBoxFlat` 平滑圓角框與 `draw_circle`／`draw_arc` 向量圓形，改由像素九宮格羊皮紙、像素鍛金書角書扣、紅蠟封章與像素水晶滑桿構成雙頁秘典；刪去頁面內所有 AI 說明書式長句，僅留精煉招式名、配方圖示與星級。
  - 右上角 9 顆驗收鍵（時段 4＋季節 4＋晴雨 1）預設收合進單顆像素日月星盤小鈕（`env_toggle`）；右搖桿外圈瞄準投射像素點線射程預覽；長按開盾改為 24 顆像素晶粒環；清除所有開發備註口吻 Toast。
- **已定元素狀態連鎖與 27 組特色普通組招（`src/combat/combat_state.gd`、`src/combat/spell_rules.gd`、`src/world/spell_runtime.gd`）**：
  - **石甲雙條件與水弱點化泥**：土盾具固定秒數＋`48` 點不可回復護甲血量（減傷 `80%`、移速 `-50%`），遇水快速消融，歸零破甲時直接坍塌為「泥濘」（`mud`：具潮濕導電判定＋緩速）。
  - **三大硬控與分級燃燒**：泥濘遇火烤硬為 `5 秒`「石化」（陶岩殼 `60%` 減傷、免疫擊退、玩家連按掙扎最多縮短 `1.4 秒`、重土震碎造成高額破殼濺射傷、遇水軟化）；潮濕受冰凍結、自然解凍同步清潮濕防無限連凍、受重土觸發碎冰高傷、受推力滑行放大；Helldivers 2 單槽燃燒（強燃燒覆蓋普通燃燒、同級只刷新時間不疊層）；雷電麻痺設防連控冷卻。
  - **雙圈重疊無限連鎖閃電與特色組招**：改為 BFS 無限次數雙圈重疊判定（潮濕／泥濘單位的連鎖圈與觸電圈同步放大）；實作單冰 `S2` 貼地白色寒氣緩速團、秘法「射線優先（S6）」與 `D01–D21`、`T01–T06`（含 `連射冰錐`、`泥漿噴射`、`靜電水球` 同幀三段單體爆發、`溫差雙連彈` 熱衝擊、`高壓水束` 沖甲強退、`碎石射線` 削甲、`烈焰射線` 強燃燒、15 枚共通上限地雷、`窯燒泥流`、`湧泉天雷`、`元素自動炮台`）。
- **開場 60 秒無文字像素圖示引導與七圖環境物理互動（`src/ui/hud.gd`、`src/world/scene_def.gd`、`src/world/scenes/*_scene.gd`、`src/world/spell_runtime.gd`）**：
  - **零文字環境浮標與西行紫晶路標**：靠近尚未互動的引路火盆（盆內帶微亮餘燼炭火）、積水窪、魔晶霜蝕或鐵礦車時，上方浮現純 `19×19` 像素元素圖示牌匾（`[🔥]`、`[❄️][⚡]`、`[🔥][🪨]`、`[磁][⚡]`），互動一次即永久收起；森林秘術書研讀後至熟練前於講台上方顯示 `[💧][❄️] ▸ [⛓️] ▸ [🌫️][💧][💧]` 無字組招流程；村莊西行主路沿線增設 3 座呼應傳送門光色的紫晶引路石堆，直覺導引出村動線。
  - **七圖環境物理全接通**：火盆點燃／澆熄冒蒸汽、水窪導電與結冰（結冰水窪額外賦予玩家冰面慣性滑行與擊退滑行 `1.85×` 放大）、可燃木箱爆成火場、熔岩裂口遇水／冰凝結成玄武岩石障，以及熔岩礦坑**可受磁力拉推／高壓衝擊沿軌猛撞敵人（`32` 點碾壓傷＋強擊退）並可導電的鐵礦車（`mine_cart`）**。
- **三種元素弱點怪物與裂谷地形殺（`src/world/elemental_enemy.gd`）**：
  - 純方塊／三角柱體素 Q 版剪影（嚴守 A1–A8），配置於 `forest` 東段與 `frost_pass` 至 `lava_mine` 全線（避開安全村莊、出生點與各過圖門檻）：① **潮汐軟泥**（天生潮濕群聚水窪，怕雷雙圈連鎖與冰凍碎冰）；② **覆甲岩衛**（開場披石甲，怕水沖化泥→火烤石化→重土破殼或碎石射線削甲）；③ **霜晶／餘燼魔眼**（`0.92s` 亮核蓄能遠程射擊，可用屬性盾抵擋、放霧斷鎖定，或以蒸汽／高壓水束推落雪原與熔岩礦坑 `-5.5m` 裂谷觸發「地形擊落」秒殺）。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（14 組） | PASS。合計 **1,474 項、0 FAIL**：場景風格 525、村莊四季／晴雨／3D 光照 207、拆層接縫 126、戰鬥規則 120（石甲水弱點化泥、泥濘石化掙扎破殼、自然解凍清潮濕、強燃燒單槽覆蓋、射線優先與組招解析）、角色動畫 93、七站全線往返 87、水面平面鏡像反射 71、戰鬥物理 runtime 66（多段無限雙圈連鎖、靜電水球、單冰寒氣團、15 枚地雷上限、水窪結冰融化、火盆點燃、覆甲岩衛破甲石化與磁力拉動鐵礦車撞擊敵人）、HUD 觸控與西門步行 50（右上天象鈕預設收合與展開回歸）、法術粒子池 48、戰鬥輸入與像素化工坊 26、繞身動態元素 21、元素邏輯 19、網格合批 15。 |
| 實窗畫面檢視（Vulkan Forward+） | PASS（Windows／RTX 4080／1600×900）。實窗拍攝並逐張檢視**純像素化魔術師工坊古書介面**、**村莊開場無字像素圖示浮標（火盆餘燼 `[🔥]`＋水窪 `[❄️][⚡]`）**、**村莊西行紫晶引路石堆與霜蝕傳送門**、**森林七元素祭壇與秘術講台**、**熔岩礦坑鐵礦車 `[磁][⚡]` 浮標與覆甲岩衛**，連同前一輪共 14 張新圖逐張確認無遮擋、無平滑向量 UI 殘留。驗收圖僅留於忽略的 `test_output/`。 |
| 聲音與配樂 | NOT RUN。依 `GAME_QUALITY.md` 嚴禁使用 LLM 程式合成廉價音效充數；目前維持靜音，待導入風格一致的真實材質擬音（Foley）與奇幻樂器音訊資源。 |
| 手機實機觸控與幀時間 | NOT RUN。Android 實機操作手感與擴充遭遇後的行動端幀時間待實機量測。 |

## 場景融合風格生成 Prompt 規範與全線七圖規模擴建（2026-12-01）

依 Harvey 指示將五大視覺靈感（《歧路旅人 II》微縮盒庭景深、《The Last Night》即時方向色光與濕地長反射、《LONG GONE：遠逝》荒廢時間敘事密度、溫馨微縮景觀色彩層次、《Minecraft Dungeons II》×《楓之谷》獨立盒庭與交界漸層預告）正式寫入場景生成 Prompt 規範，並將全線七張場景同步擴大、逐張對照三張概念參考圖修正先前版本的視覺缺口：

- **場景生成 Prompt 規範入檔（[ADVENTURE_PROGRESSION.md](harness/ADVENTURE_PROGRESSION.md)、`AGENTS.md`、`CLAUDE.md`）**：整理共用風格鎖定骨架（Master Style Anchor）、負面提示詞與各類漸層／地牢分區 Prompt 模板，並將 `docs/reference/adventure/` 三張概念圖納入參考目錄（受 `docs/.gdignore` 排除，不打包進遊戲）。
- **底層地形／植被／粒子自適應擴展（`ground_builder.gd`、`foliage_field.gd`、`ambient_life.gd`、`game_world.gd`）**：核心區超過 `100m` 時自動提升路徑遮罩解析度至 `384px`；背景三階台地與室內遮光頂板依 `play_half` 自動外推；`FoliageField` 與塵埃／螢火蟲／雨／雪粒子發射盒隨地圖擴大等比延伸；新增 `snow_rect` 支援局部區域降雪。
- **全線七張場景面積擴大 `1.7×–2.6×` 並對齊概念圖細節**：
  1. `village`（`60×34m` → **`76×46m`**）：新增東翼工匠廣場與木骨架店屋、南側花草步道、西翼農舍與外推城門，保留中央噴泉與四季碰撞契約。
  2. `forest`（`60×38m` → **`88×50m`**）：新增南側第二座跨河木橋形成迴路、西岸覆苔雙柱遺蹟營地，並拉長東口秋色漸層古道。
  3. `frost_pass`（`60×34m` → **`92×48m`**，對照 `ref1`）：補齊藤蔓雙石柱列（`SetPieces.vine_colonnade`）、對準營火反射角的水窪長倒影、東段夾道覆雪裝飾石階（`decorative_stairs`）與前景焦外楓樹／斷柱框景。
  4. `snow`（`60×34m` → **`90×50m`**）：裂谷延伸並新增北側第二座木板古橋、西口山隘前哨與東岸覆雪鑿石門廊。
  5. `cavern_entry`（`60×28m` → **`88×44m`**，對照 `ref2`）：以 `snow_rect` 將飄雪嚴格限制在西側露天雪谷（解決先前東側洞內誤飄雪問題）；東側補上磚石浮雕神殿門面（`temple_facade`）、雙火盆前水窪長倒影與右上前景焦外垂鏈。
  6. `dungeon`（`40×24m` → **`62×36m`**）：擴建為三水渠五石橋大聖堂，新增西翼石棺墓室、東翼咬合銅齒輪迴廊與北牆神殿浮雕正門。
  7. `lava_mine`（`40×24m` → **`66×38m`**，對照 `ref3`）：修正先前整片死黑偏紅問題，改為左→右三色溫推進——西翼天窗冷銀藍光束照亮淺灰石板與三連咬合銅齒輪 → 中央 `-5.5m` 亮橘金熔岩裂谷與雙橋暖金油燈 → 東岸深色玄武岩礦車調度區與三階黑曜紅符文大門，並補齊前景木樑與垂鏈框景。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（10 組） | PASS。合計 1,211 項、0 FAIL：場景風格 525（七張擴建場景全過 A1–A11／S1–S9）、七站全線往返 87、水面平面鏡像反射 71、村莊四季／晴雨／3D 光照 207、網格合批 15、HUD 觸控與西門步行 47、元素邏輯 19、角色動畫 93、拆層接縫 126、繞身元素 21。 |
| 對照規格書與三張概念圖（實窗截圖） | PASS（Windows／RTX 4080 Vulkan Forward+／1600×900）。實窗拍攝三張新場景四時段與全線七張擴建交界口共 22 張畫面並逐張檢視；初拍抓到雪原東口冰錐壓路與村莊東翼樹木落入鋪面，修正座標後重拍確認道路暢通、前庭洞內無飄雪、礦坑三色溫層次分明。驗收圖僅留於忽略的 `test_output/`。 |
| 手機實機與幀時間重測 | NOT RUN。擴建後 Android 實機與 `tools/benchmark.gd` 全套幀時間尚未重跑。 |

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

## 冒險主線七圖串聯與三張漸層場景（2026-11-30，已併入 `main`）

Harvey 貼來 Gemini 寫的任務說明：把村外路線串成七張圖，並新增三張「前一張材質漸變到下一張」的過渡場景。**說明裡要求先讀的 `docs/harness/ADVENTURE_PROGRESSION.md` 與 `docs/reference/adventure/` 三張概念圖不在這台 Mac，也不在 GitHub 任何分支上**（它們留在 Gemini 工作的 Windows 那台），所以這輪是照 Harvey 貼在對話裡的摘要與站點表實作，沒有對照過規格書或概念圖。說明提到的 `market`／`plaza` 城鎮線與既有的 `go_` 機制同樣不在這裡。

- **路線**：`village` ↔ `forest` ↔ `frost_pass` ↔ `snow` ↔ `cavern_entry` ↔ `dungeon` ↔ `lava_mine`，`Scenes.LIST` 照這個順序。村莊與森林之間仍是原本的傳送門。
- **過圖（`main.gd` 的 `_travel_to_scene()`）**：場景的 `interactions` 裡名為 `go_<目標場景>` 的點就是邊界出口。靠近時 HUD 出現互動鈕（`hud.gd` 的 `INTERACTION_LABELS` 補了六個中文提示，圖示沿用傳送門），點一下或按 E 換到目標場景，落在對面那扇 `go_<來源>` 門往場內退 2.65 公尺的位置。
- **霜林古道遺蹟（`frost_pass`）**：露天。地面第二層改放雪，覆蓋率由西到東漸增並用低頻雜訊打散成殘雪。西口木拱掛燈與秋色闊葉林，中段破石板古道、營火、五處積水、發光青菇、斷柱與遺跡拱門，東口積雪針葉林、岩壁、半毀的山隘石門與一對火盆。
- **寒崖地底前庭（`cavern_entry`）**：露天雪地往東漸變成石地，岩壁加一片只投影子的頂板把陽光擋在洞窟外。中央是漂著方塊薄冰的融雪池，北壁有通往地下城的鐵柵門、火盆、旗幟，以及一道泛紫光的水晶裂隙（只是景觀，沒有入口）。
- **深淵熔岩礦坑（`lava_mine`）**：室內。南北向裂谷把大廳切成東西兩岸，谷底 −5.5 公尺是發光熔岩面，四盞不投影子的暖紅光由下往上打，兩側岩壁有錯落岩架。木橋與礦軌橋跨谷，橋頭是掛油燈的木支架；北壁有黑曜紅符文門（封死，沒有下一張）。第一版裂谷是東西向，33° 俯角下完全看不到谷底，才改成南北向。
- **既有場景的交界**：森林東口加木拱掛燈、轉黃灌木、疊石與一小堆殘雪；雪原西口加山隘石門，東岸加岩壁、鑿石門框與兩支火把（多一小段岔路）；地下城北牆正門兩側加銅齒輪與火把，南邊用兩截斷柱標出回前庭的出口。
- **新零件（加在 `set_pieces.gd` 檔尾）**：`timber_arch`、`pass_arch`、`rock_cliff`、`shadow_roof`、`ice_floes`、`fissure`、`mine_rail`、`mine_cart`、`timber_support`、`rune_gate`、`lava_floor`、`lava_light`。
- **光影**：三張新場景的覆寫都在 `TimeOfDay.PRESETS.scene_overrides`。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（14 組） | PASS。合計 1,421 項、0 FAIL：場景風格 501（七張場景都受檢）、路線往返 87、水面反射 71、四季晴雨 207、網格合批 15、HUD 47、元素邏輯 19、戰鬥規則 105、戰鬥 runtime 55、戰鬥輸入 26、法術粒子 48、繞身元素 21、角色動畫 93、拆層接縫 126。祭壇兩組未跑。 |
| 路線往返（新增 `tests/adventure_route_test.gd`） | PASS。載入真正的 main 場景，從村莊逐站互動走到熔岩礦坑再折返村莊。每站檢查：換到正確場景、落點不在空洞、落點至少三個方向走得動、抵達後不在互動範圍內、從落點走得回那扇門。 |
| 測試檔修改 | `water_reflection_test.gd` 把各場景的預期水面數寫死，遇到新場景會出錯並卡住不結束；已補上三張新場景的預期值。 |
| 實際畫面 | PASS（Apple M4／Metal Forward+／1600×900、無 HUD）。`tools/capture.sh` 拍並看過：三張新場景的四時段、霜林古道東口黃昏、前庭鐵柵門黃昏、礦坑裂谷、雪原東岸門框黃昏、地下城北門、森林東口。第一版礦坑熔岩過曝、霜林古道白天雪地過曝，調低後重拍。 |
| 對照規格書與三張概念圖 | NOT RUN。檔案不在這台機器上。 |
| 繪製成本 | 桌面 draw call，不是手機效能：無 HUD 白天／夜晚，霜林古道 352／403、前庭 409／447、礦坑 162。幀時間未量。 |
| 手機實機 | NOT RUN。 |

已知限制：礦坑整體仍偏暗偏紅，頂部的冷色層次不明顯；前庭的洞窟一側仍會飄雪；摘要裡提到的「斜射暮光霧束」「東側階梯」沒有做（可走地面維持 y = 0）；玩法互動（積水導電、冰面、礦車磁力、擊落）都只是預留，沒有實作。Windows 那邊的城鎮線若也改了 `main.gd`、`hud.gd`、`scenes.gd`，合併時會衝突，要以這邊的 `go_` 資料格式為準或擇一。

## 城鎮場景擴充與走路動畫修正（2026-11-30，已併入 `main`）

Harvey 給了七張城鎮參考圖（街道三角旗、城門、酒館、噴泉廣場、木骨架房屋、條紋遮陽棚店面、運河街屋），要求豐富城鎮地圖；途中補充主角走路有問題，可參考 Crusaders Quest。當時 Gemini 也在同一個 repo 工作，所以這輪在獨立工作目錄 `../elemental-hd2d-godot-town` 進行，新零件集中在新檔案，既有檔案只加少量掛鉤。

- **新零件檔（`src/world/town_pieces.gd`，`TownPieces`）**：木骨架外牆、三角旗、節慶柱、店招、條紋遮陽棚、長旗、盆栽、花槽、樹籬、常春藤、護柱、長椅、佈告欄、鋪面、法師石像、八角噴泉、掛燈柱、長桌、咖啡座、酒桶堆、露天吧台、市集攤位、手推車、城牆、城樓、城門。沒有新增貼圖：上色表面用 `snow` 貼圖染色，布料用同一張貼圖的隨風材質（擋住主角時跟樹冠一樣鏤空），鋪面與砂岩借 `roof` 的淺色磚紋染色。
- **木骨架房屋（`house_builder.gd` 加 4 行）**：房屋設定有 `plaster` 時，上層改抹灰牆並加深色木梁。村莊 11 間房屋裡 6 間改成木骨架（索引 1、3、4、5、7、9），屋頂加橘、青兩色。
- **村莊擺放（`village_scene.gd` 的 `_town_dressing()`）**：出生點西南的噴泉廣場（石像、護柱、長椅、佈告欄）；主街的節慶柱與五條三角旗、前排房屋的店招／遮陽棚／盆栽／花槽／樹籬、兩個市集攤位、手推車；東側的露天酒館（吧台、長桌、咖啡座、掛燈、立旗）；西北角傳送門後方的城門、城牆與石板引道（門是關的，不能進）。
- **不影響既有擺設**：城鎮裝飾在 `populate()` 最後才放，鋪面的不長草範圍也在那時才登記，所以既有灌木、石頭的亂數位置不變。唯一改動的既有資料是把西邊一棵樹由 (-30, -2) 移到 (-33.8, -2.2)，原位置會擋住城門。
- **走路動畫（`tools/gen_character.gd`、`character_animation.gd`、`player.gd`）**：原本六格裡有四格雙腳都離地，身體每格左右位移一像素，看起來像飄著抖動。改成每格都有一隻腳著地、左右腳輪流抬起（4–6 格遠側腳著地、7–9 格近側腳著地）；身體只上下起伏，側面固定前傾一格；帽子與法杖慢一格跟上。`walk_fps` 由 18 降到 12。`player_animation_test.gd` 的腳底檢查同步改成「每格有腳著地且左右輪流」。

| 驗證項目 | 結果 |
| --- | --- |
| 回歸測試（12 組） | PASS。合計 1,020 項、0 FAIL：場景風格 312、四季晴雨 207、水面反射 51、網格合批 15、HUD 47、戰鬥 runtime 55、戰鬥輸入 26、法術粒子 48、元素邏輯 19、角色動畫 93、拆層接縫 126、繞身元素 21。戰鬥規則與祭壇兩組未跑。 |
| 實際畫面 | PASS（Apple M4／Metal Forward+／1600×900）。`tools/capture.sh` 拍並看過：出生點日／夜、有 HUD 黃昏、冬天白天、露天酒館白天、城門日／昏、城門雨夜。第一版鋪面太暗、城牆不像砂岩、城門被樹擋住，修正後重拍。 |
| 繪製成本 | 桌面 draw call，不是手機效能：出生點無 HUD 白天 496 → 540。新增 6 盞無陰影暖光（石像、吧台、兩根掛燈柱、城門兩盞、長桌燈罩不帶光源）。幀時間未重量。 |
| 走路的實際動態 | NOT RUN。只看過重產後的 30 格圖集與逐格放大圖，沒有在遊戲裡錄下移動畫面，也還沒請 Harvey 確認這是不是他指的問題。 |
| 手機實機 | NOT RUN。 |

已知限制：酒館只做了露天座位，沒有可進入的室內場景；城門後方沒有內容；冬天只有盆栽與樹籬換成積雪版本，城牆、攤位與鋪面沒有積雪；運河沒有做。城牆在活動範圍西北，從主街只看得到下半截，要沿引道走近才看得到城樓。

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

- **聲音與配樂：NOT RUN**。依 `GAME_QUALITY.md` 禁用 LLM 程式合成廉價音效；需導入真實材質擬音（Foley：石甲崩裂、水窪結冰、火焰燃燒、連鎖電弧）與木管／弦樂奇幻音訊資源後再接入。
- **手機降級方案／Android 實機：NOT RUN**。仍是 Forward+，還沒有 Mobile renderer 的光影降級、實機 30fps 驗證。
- **完整遊玩流暢度：NOT RUN**。角色動畫、觸控、元素連鎖與七圖環境物理已有自動測試；鏡頭、操作手感與怪物數值平衡仍需 Harvey 實玩。
- **待 Harvey 拍板的 `草案／待定` 規則**（見 `docs/design/rules.md` 與 `spell_table.md`，不自行決定）：① 副手武器輕點／蓄力機制；② `F02 霧` 完整潛行警戒系統（目前已實作遮斷遠程魔眼鎖定與隱霧狀態；若要做潛行背刺／警戒條需先定規格）；③ 多人連線、隊友倒地救助／復活。
- 樹冠鏤空不是全場物件透視；樹幹與房屋仍是實體，主角被擋住時改由像素輪廓標示（2026-12-28），怪物沒有。所有樹位逐棵巡查未做。
- 地下城的蝙蝠在近景是小黑方塊，還沒做翅膀細節。
- 風格自動檢查管得到規則與數值範圍，管不到「好不好看」：構圖（S10）、細節密度（S11）仍要看圖。
- 半透明水已使用局部快取反射；不反射角色紙片，沒有逐幀平面鏡射，手機實機成本尚未驗證。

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
| 柔邊特效（火、雷、土、奧術、生命，與冰的起手、冰錐、冰束） | 哪些元素走柔邊看 `SpellFx.soft_elements` 與 `soft_cast_only`；每種元素的配方在 `src/world/soft_spells/`；容量與繪製在 `src/world/soft_fx.gd`；著色器是 `shaders/fx_soft`、`fx_ribbon`、`fx_refract`、`fx_liquid`、`fx_ice`、`fx_rock` 與共用的 `fx_light`、`fx_water`；圖集由 `tools/gen_soft_fx.gd`、`tools/gen_soft_water.gd` 產生 |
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
- 柔邊特效的混色用預乘 alpha。著色器不能寫 `PREMUL_ALPHA_FACTOR`，OpenGL 後端編譯會失敗；OpenGL 在 sRGB 空間混色，同樣的遮蔽會把後面壓得太黑，用 `fx_light.gdshaderinc` 的 `srgb_cover()` 換算。
- 每幀補一次的短命粒子要在 30 格下看圖。先加時間再判斷過期的寫法，會讓壽命短於一格的粒子整顆不見，60 格時完全看不出來。
- 會流動的半透明物不要接收場景陰影。引擎的陰影靠逐像素抖動取樣，沒有 TAA 抹平，煙上會出現 2 像素一格的網點。
- 特效調好後換地圖再看一次。純加亮的光在雪地上會消失，暗紅的煙在石板上像血跡，這些在森林的紅土上都看不出來。
- 需要 `--fixed-fps 60` 的測試漏了旗標會假性失敗，`route_ambience_test` 則相反，加了會失敗。指令以 BLUEPRINT 第 6 節為準。
