# 星潮小法師 · 3D 試衣間與森林動作展示

## 在實際森林試玩黑短髮巫師

雙擊 [wizard_windows.cmd](wizard_windows.cmd) 以黑短髮巫師進入森林，或用 [shadow_windows.cmd](shadow_windows.cmd) 試玩影武者。這兩個入口使用原本的主場景、敵人、地圖和戰鬥。一般啟動仍是像素版，試玩不讀寫進度。

連按兩次 J 看臉，按一次方向鍵轉到斜側面。按 H 可在同一角度比較服裝，當前臉型和表情不會重設。巫師有紫菱法袍、楓林旅裝和雲汐禮裙，影武者有月牙夜行和赤翎。可對照[斜側修正前後](../../test_output/wizard_oblique_comparison.png)與[五套造型](../../test_output/wizard_five_faces.png)。

| 按鍵 | 動作 |
| --- | --- |
| J | 循環切換遊戲鏡頭、全身和臉部。近拍從正面開始，移動或施法會切回全身，接回原本的瞄準方向 |
| ←、→ | 臉部近拍每次轉 45°，連按兩次轉到正側面。遊戲瞄準方向不變 |
| B | 依序切換圓頦（開場）、斜收、柔弧及各自的脖子 |
| H | 循環試穿目前職業的造型。重新開啟試玩時回到第一套 |
| P | 切換 3D 與原本的像素角色 |
| WASD、2、空白鍵 | 走路、選火、施放 |
| C、空白鍵、Shift 或 4 | 影武者切換潛行、普攻、向移動方向肩滾 |
| K | 預覽翻滾。移動時按 K 可邊走邊滾，沒有額外位移和無敵時間 |

連按兩次 J 後靜待幾秒，看巫師先挪開視線，再微微偏頭。退回全身鏡頭後施法，嘴角會收回、眉眼壓低，出手時才張口。影武者待機時的笑意更淡。可看[同角度前後對照](../../test_output/visage_final_compare.png)、[日夜與動作分解](../../test_output/visage_final.png)和[12 秒無聲示範](../../test_output/visage_motion.mp4)。影片用腳本控制轉頭角度與施法姿勢，正常操作時的臉部大小見[森林探索畫面](../../test_output/shot_day_visage_daylight.png)。

按一次 J 看全身，在林間、橋上或營火旁停下約兩秒。巫師會先換重心、環顧，再依位置和天氣做動作。有時左手會托起一顆琥珀星，視線跟著星光回到掌心。連續看完兩輪普通待機後，下一輪一定會出現星光。移動、瞄準、施法或翻滾可隨時打斷。臉部近拍暫停這串動作，方便比較髮尾回彈和側臉。

可看[模型對照](../../test_output/wizard_reference.png)、[森林近拍](../../test_output/wizard_portrait.png)和[實機短片](../../test_output/black_wizard.mp4)。近拍圖切換臉型時會固定姿勢。短片先暫停敵人近拍，拉到全身後恢復遭遇和戰鬥。

```powershell
godot --path . --script res://tools/tide_mage/wizard_game.gd -- --dev --scene=forest
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_test.gd -- --dev --scene=forest
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_steps_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_ground_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_glove_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_hair_motion_test.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_polish_test.gd
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/wizard_capture.gd -- --dev --scene=forest --season=summer --time=day
godot --path . --resolution 1600x900 --fixed-fps 30 --write-movie test_output/wiz_final.avi --script res://tools/tide_mage/wizard_capture.gd -- --dev --scene=forest --season=summer --time=day --tag=wizard_film
```
