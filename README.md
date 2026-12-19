# elemental-hd2d-godot

手機橫向、斜俯視的元素組招動作冒險。Godot 4.7、GDScript、Forward+。

```bash
godot --path .          # 玩家模式，從標題選單開始，WASD 移動、E 互動
godot --path . -- --dev # Debug 版開啟天象鈕及開發快捷鍵，本次進度不存檔
godot --path . -- --dev --scene=forest --season=autumn --weather=rain
godot --path . -- --dev --physical --scene=forest --pos=23.3,-3.1
godot --path . -- --dev --scene=cavern_entry --pos=9.5,-8.65
godot --path . -- --dev --scene=dungeon --pos=16,9.35
```

標題選單可點按，也可用 ↑ ↓ 選擇、Enter 確認、Esc 返回上一頁。「操作指南」可查觸控和鍵盤操作。「遊戲設定」用左右鍵或 ＋／− 調整主音量，點音量可切換靜音，也可關閉命中時的鏡頭震動。偏好存在 `user://title.cfg`。

首次選「開始冒險」，點森林石台上的**法師**或**影武者**預覽動作，再按下方木牌確認。鍵盤用 ←、→ 選擇，Enter 確認，Esc 取消選取。確認前可返回標題。**每份存檔只能選一次**。選「繼續冒險」會沿用職業及原有進度，從村莊出發。舊版未選職業的存檔仍可選一次，原本的造型、法術知識和已開通的捷徑都會保留。

從村莊開始，走到出口點互動鍵或按 E 換區。法師可以在森林研讀秘術書、操作元素祭壇。沿主路往西過橋，接近營火北側的古石環會看見結界。穿越後才到**魔法工坊**，在古樹下的工作台前再按 E 設定法術。手動佇列空白且沒有選快捷時，按空白鍵或輕點右搖桿可用法杖重擊。光影、雨雪和《降雨》照常生效。自然日夜、隨機天氣和自動換季仍在規劃中。

[兩條回程捷徑](docs/design/world_routes.md)都能從深處開通。在寒崖前庭沿紫晶旁的引水槽找到水閘，或從地下城南廊往東找垂下的銅鏈。按 E 或點互動鍵啟動機關，等水流改道或鐵柵升起，再按一次出發。古梯通往螢光瀑谷，吊籠直達鐘塔廣場。所有職業都能往返，玩家存檔記住已開的路。

從出生點往左上走，噴泉北側有間掛金色短袍招牌的「月梭服飾店」。門前按 E 或點「服飾店」，即可換髮型、頭飾和衣物。左右轉身、試走看背影，按「套用」保存，按「取消」或 Esc 保留原造型。舊檔影武者想試月牙兜帽和夜行輕甲，可選「原始造型」。

森林東口的潮汐軟泥會互相示警。金色問號代表起疑，紅色驚嘆號代表確認。放霧後繞開最後被看見的位置，觀察牠們搜索、返回。熔岩礦坑北橋則可遇到會呼叫後備的哨兵。詳見[五階視距和群體行為](docs/design/enemy_awareness.md)。

用上方帶 `--dev --physical` 的指令試玩[影武者](docs/design/physical_class.md)，不影響正式存檔。面向軟泥連按空白鍵三次，接 3 重擊。靠近有標記的殘血普通怪，等普攻鍵轉紅後再按一次空白鍵處決。預設 1 突進斬、2 迴旋斬、4 或 Shift 翻滾。

在森林把開場位置換成 `--pos=25.9,-3.1`，按 C 潛行，趁巡邏怪轉身前，在普通怪背後等普攻鍵換成青色背刺圖示，重新按空白鍵刺殺。

影武者從噴泉西側的石井下到城鎮地下水道，越過石橋往北走。銅齒輪下的暗門只向影武者打開。按 E 進入**刺客庭院**，到紅毯盡頭找黑市商人買斷道具，Tab 查看戰術手冊。[職業據點與回程](docs/design/world_routes.md#隱藏的職業據點)

左上設定和黑市都能開啟[戰術配置](docs/design/physical_class.md#八格戰術配置)。普攻與潛行固定，八格可自由混搭。預設 Q 發條鼠、F 煙幕瓶、Z 手裡劍、X 輪換鏢。用 Tab 或換鏢鍵切換已購鏢種，也可把單種鏢放在獨立一格。各有攜帶上限，回村補滿。「套用」會把配置存到這個角色。

DEV 按 V 可查看視野、警戒與最後目擊點。用 T 或 F1–F4 切時段、G 或 F9–F12 切季節、R 切晴雨。F5–F8 分別前往村莊、森林、雪原和地下城。Release 忽略開發參數。截圖用 `tools/capture.sh`，要拍天象鈕再加 `--dev`。

首次下載後先用 Godot 4.7.2 開啟 `project.godot`，或執行 `godot --headless --path . --editor --import --quit` 匯入素材。角色與世界貼圖由 `tools/gen_character.gd`、`tools/gen_textures.gd` 產生，修改造型時重跑產生器。

法師用 1–4 加元素、F 融合、空白鍵施放。身邊每顆光點代表一個待發元素。連按兩次同一個圖示會出現兩顆同色光點；水與火按融合後變成一顆蒸氣光點。[遊戲內操作動畫](docs/screenshots/iteration4_mage_orbit.webp)

- 規則與架構：[docs/BLUEPRINT.md](docs/BLUEPRINT.md)
- 進度與下一步：[docs/HANDOFF.md](docs/HANDOFF.md)
- 玩法規則：[docs/design/rules.md](docs/design/rules.md)
- [開發順序與玩法草案](docs/design/adventure_roadmap.md)涵蓋世界時鐘、紙娃娃、警戒、物理職業與立體地圖。
- 目前畫面：[docs/screenshots/](docs/screenshots/)
