# 星潮小法師 · 3D 試衣間與森林動作展示

## 在實際森林試玩黑短髮巫師

雙擊 [wizard_windows.cmd](wizard_windows.cmd) 直接進入森林。這個入口使用原本的主場景、敵人、地圖和戰鬥，獨立套用紫色折尖帽、短袍與琥珀杖。一般啟動仍是像素版，試玩不讀寫進度。

| 按鍵 | 動作 |
| --- | --- |
| J | 循環切換遊戲鏡頭、全身和臉部。近拍時移動或施法會切回全身 |
| ←、→ | 臉部近拍每次轉 45°，連按兩次轉到正側面。遊戲瞄準方向不變 |
| B | 依序切換圓頦（開場）、斜收、柔弧及各自的脖子 |
| P | 切換 3D 巫師與遊戲原本的像素角色 |
| WASD、2、空白鍵 | 走路、選火、施放 |
| K | 預覽翻滾。移動時按 K 可邊走邊滾，沒有額外位移和無敵時間 |

按一次 J 看全身，在林間、橋上或營火旁停下約兩秒。巫師會先換重心、環顧，再依位置和天氣做動作。有時左手會托起一顆琥珀星，視線跟著星光回到掌心。連續看完兩輪普通待機後，下一輪一定會出現星光。移動、瞄準、施法或翻滾可隨時打斷。臉部近拍暫停這串動作，方便比較髮尾回彈和側臉。

可看[模型對照](../../test_output/wizard_reference.png)、[森林近拍](../../test_output/wizard_portrait.png)和[實機短片](../../test_output/black_wizard.mp4)。近拍圖切換臉型時會固定姿勢。短片先暫停敵人近拍，拉到全身後恢復遭遇和戰鬥。

```powershell
godot --path . --script res://tools/tide_mage/wizard_game.gd -- --dev --scene=forest
godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_test.gd -- --dev --scene=forest
godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/wizard_capture.gd -- --dev --scene=forest --season=summer --time=day
godot --path . --resolution 1600x900 --fixed-fps 30 --write-movie test_output/wiz_final.avi --script res://tools/tide_mage/wizard_capture.gd -- --dev --scene=forest --season=summer --time=day --tag=wizard_film
```
