# 主畫面素材

遊戲名稱尚未決定。主選單讓紫帽法師面向風車村、瀑谷與星環，左側林蔭只放選單。首選項依角色存檔顯示「開始冒險」、「繼續冒險」或「不存檔試玩」。

| 素材 | 生成輸入 | 更換時檢查 |
| --- | --- | --- |
| [遠眺瀑谷](../../assets/ui/title/overlook.png) | Harvey 提供的第一版山谷圖，ImageGen 以五色重繪，目標減少約三成細節 | 1672 × 941。檢查星環、杖尖與水面光點對位，保留法師腳下的石台 |
| [選取緞帶](../../assets/ui/title/ribbon.png) | ImageGen 純文字提示，透明 | 2172 × 724。依新圖調整 `_highlight.region_rect`，確認兩側星飾沒有壓到文字 |

[取景與光點](../../src/ui/title_backdrop.gd) 使用 nearest 取樣。原始插畫有細微色差，進入遊戲後由[主選單](../../src/ui/title_menu.gd)將五色色票交給 [Godot 著色器](../../shaders/title_palette.gdshader)。背景、光點、文字與緞帶一起收色。色票為墨藍 `#10132E`、靛藍 `#414183`、藍紫 `#8A8BDC`、珊瑚橘 `#FF8969`、淡金 `#FFE7A4`。選角、村莊及戰鬥 HUD 沿用原本配色。

更新素材後執行 `godot --headless --path . --import`，再跑 `godot --path . --fixed-fps 60 --script res://tests/title_menu_test.gd -- --screens`。這會用獨立存檔檢查操作，逐像素核對主選單、純背景和設定頁的五色，將截圖保存在 `test_output/`。另以 4:3、16:9、20:9 檢查構圖。

## 遠眺瀑谷

以下提示詞搭配第一版背景使用。原有圖像的位置與尺度是構圖依據，重新生成可能有細微差異。

```text
Edit the provided fantasy game's actual TITLE BACKGROUND image. Retain the beautiful existing layout, framing, sunset light, nostalgic emotion, and the identity and exact relative sizes and locations of every key landmark. Full-bleed 16:9 wide landscape, no lettering or menu. Do a very deliberate REDUCTIVE REDRAW as hand-clustered, jewel-like, bold 16-bit PIXEL ART, using a strict FIVE-INK sunset color palette. Exactly 5 flat colors for the entire piece including outlines, all objects and sky: midnight ink navy #10132E for the deepest shadows and outlines, rich twilight indigo #414183, light dusty periwinkle #8A8BDC for distant mountains and mist, luminous sunset coral #FF8969 for sunset clouds, sash and rim light, pale buttercream gold #FFE7A4 for starlight, glowing windows, fireflies and highlights. No other colors, not even pure white or black. Large contiguous flat color shapes with hard stair-stepped pixel edges. Think a beautifully art-directed hand-authored 480x270 pixel sprite landscape enlarged with nearest pixels. No gradients, airbrush, anti-aliasing, texture noise or dithering. Preserve the contrast and carefully spaced sparkling highlights.
Target about 30 percent LESS intricate detail than the supplied image, so the shapes read more easily, not too minimal. Simplify and group the fussy small details: canopies into larger masses, stone blocks into a few planes, clouds into clean horizontal ribbons, water reflections into a few grouped strokes, fewer flowers, sparser stars and flecks, fewer window mullions and bricks. Still show all the story beats. Keep the far left 34% a deep navy forest shadow with subtle indigo tree silhouettes, calm and very dark, for the UI to be placed later. The same framing branch extends high overhead, same windmill with four blades and cozy lit gabled houses at center left, layered valley waterfalls, arched bridge and sparkling winding river. Keep the huge segmented floating stone ring with its central brilliant four-point star at upper right of center against the luminous peach sunset bands, the silhouetted distant ruins, and the little rear-facing chibi sorceress standing on her flowered stone overlook at bottom right with folded indigo pointed hat, coral ribbon, diamond trim and glimmering crystal-tipped staff, her feet and hat and entire figure fully in frame and not moved. Keep a few hanging leaves and the ruined stone pillar on the far right. Preserve the magical warm-versus-cool mood of the source. NO text, no logo, no typography, no interface, no frame, no color swatches, no labels.
```

## 選取緞帶

```text
Single isolated TRIM for a fantasy pixel art game title menu, on genuine TRANSPARENT alpha. One extremely wide low horizontal selection ribbon. Wide canvas. Exactly one single EMPTY dark midnight teal velvet sash across the center, width to height 5.3:1, long symmetrical silhouette tapering to elegant split fork-pointed tails, two fine antique gold pixel embroidery lines at top and bottom borders, striking bright luminous little golden four-point compass star with turquoise jewel center at EACH END, a few small diamond-shaped gold stitches trailing inward from each star. The entire middle 65 percent is clear plain deep petrol blue teal fabric for white option text that will be added later by the game. Keep center dark and restful. Very refined and minimal, exactly mirrored ends. Handmade 16-bit pixel art inventory asset for an exquisite fantasy JRPG, bold hard stepped edges and neat square pixel clusters (as if designed on a grid 196x36 pixels), crisp clean few colors, deep indigo shadow edge. NO letters, no text, no numbers, no icon in the middle, no other objects, no background, no rectangle behind it, no panels, no logo or crest on top, no photographic texture. Single level horizontal front view, entirely within frame.
```
