# elemental-hd2d-godot

手機橫向、斜俯視的元素組招動作冒險。Godot 4.7、GDScript、Forward+。

```bash
godot --path .          # 玩家模式，首次選職業，WASD 移動、E 互動
godot --path . -- --dev # Debug 版開啟天象鈕及開發快捷鍵，本次進度不存檔
godot --path . -- --dev --scene=forest --season=autumn --weather=rain
godot --path . -- --dev --physical --scene=forest --pos=23.3,-3.1
godot --path . -- --dev --scene=cavern_entry --pos=9.5,-8.65
godot --path . -- --dev --scene=dungeon --pos=16,9.35
```

第一次進入玩家模式時，點選森林石台上的**法師**或**影行者**預覽動作，再按下方木牌確認。鍵盤用 ←、→ 選擇，Enter 確認，Esc 取消選取。**每份存檔只能選一次**。舊版玩家更新後也能選一次，原本的造型、法術知識和已開通的捷徑都會保留。

從村莊開始，走到出口點互動鍵或按 E 換區。法師可以在森林使用魔術師工坊、研讀秘術書與操作元素祭壇。手動佇列空白且沒有選快捷時，按空白鍵或輕點右搖桿可用法杖重擊。光影、雨雪和《降雨》照常生效。自然日夜、隨機天氣和自動換季仍在規劃中。

[兩條回程捷徑](docs/design/world_routes.md)都能從深處開通。在寒崖前庭沿紫晶旁的引水槽找到水閘，或從地下城南廊往東找垂下的銅鏈。按 E 或點互動鍵啟動機關，等水流改道或鐵柵升起，再按一次出發。古梯通往螢光瀑谷，吊籠直達鐘塔廣場。所有職業都能往返，玩家存檔記住已開的路。

從出生點往左上走，噴泉北側有間掛金色短袍招牌的「月梭服飾店」。門前按 E 或點「服飾店」，即可換髮型、頭飾和衣物。左右轉身、試走看背影，按「套用」保存，按「取消」或 Esc 保留原造型。

森林東口的潮汐軟泥會互相示警。金色問號代表起疑，紅色驚嘆號代表確認。放霧後繞開最後被看見的位置，觀察牠們搜索、返回。熔岩礦坑北橋則可遇到會呼叫後備的哨兵。詳見[五階視距和群體行為](docs/design/enemy_awareness.md)。

用上方帶 `--dev --physical` 的指令試玩[影行者](docs/design/physical_class.md)，不影響正式存檔。面向軟泥連按空白鍵三次，接 3 重擊。靠近有標記的殘血普通怪，等普攻鍵轉紅後再按一次空白鍵處決。1 突進斬、2 迴旋斬、4 或 Shift 閃避。

在森林把開場位置換成 `--pos=25.9,-3.1`，按 C 潛行，趁巡邏怪轉身前，在普通怪背後等普攻鍵換成青色背刺圖示，重新按空白鍵刺殺。

影行者在森林工坊原址進入**刺客庭**（試玩用 `--pos=10,-1.5`），按 E 找黑市商人，Tab 查看戰術手冊。Q 投發條鼠，F 在腳下放煙。買斷後 Z 用手裡劍，X 用戰術飛鏢，戰鬥中按 Tab 或點腰帶箭頭換鏢。每種各兩次，回村補滿。[潛行與道具操作](docs/design/physical_class.md#潛行與道具)

DEV 按 V 可查看視野、警戒與最後目擊點。用 T 或 F1–F4 切時段、G 或 F9–F12 切季節、R 切晴雨。F5–F8 分別前往村莊、森林、雪原和地下城。Release 忽略開發參數。截圖用 `tools/capture.sh`，要拍天象鈕再加 `--dev`。

首次下載後先用 Godot 4.7.2 開啟 `project.godot`，或執行 `godot --headless --path . --editor --import --quit` 匯入素材。角色與世界貼圖由 `tools/gen_character.gd`、`tools/gen_textures.gd` 產生，修改造型時重跑產生器。

法師用 1–4 加元素、F 融合、空白鍵施放。身邊每顆光點代表一個待發元素。連按兩次同一個圖示會出現兩顆同色光點；水與火按融合後變成一顆蒸氣光點。[遊戲內操作動畫](docs/screenshots/iteration4_mage_orbit.webp)

- 規則與架構：[docs/BLUEPRINT.md](docs/BLUEPRINT.md)
- 進度與下一步：[docs/HANDOFF.md](docs/HANDOFF.md)
- 玩法規則：[docs/design/rules.md](docs/design/rules.md)
- [開發順序與玩法草案](docs/design/adventure_roadmap.md)涵蓋世界時鐘、紙娃娃、警戒、物理職業與立體地圖。
- 目前畫面：[docs/screenshots/](docs/screenshots/)
