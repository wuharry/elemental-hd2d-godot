# 主畫面素材

遊戲名稱尚未決定。主選單讓紫帽法師面向風車村、瀑谷與星環，左側林蔭只放選單。首選項依角色存檔顯示「開始冒險」、「繼續冒險」或「不存檔試玩」。

| 素材 | 生成輸入 | 更換時檢查 |
| --- | --- | --- |
| [遠眺瀑谷](../../assets/ui/title/overlook.png) | 內建 ImageGen 以簡化版為底，依[第一版山谷原圖](overlook_original.png)恢復配色和夕照 | 1672 × 941。檢查星環、杖尖與水面光點對位，保留法師腳下的石台 |
| [選取緞帶](../../assets/ui/title/ribbon.png) | ImageGen 純文字提示，透明 | 2172 × 724。依新圖調整 `_highlight.region_rect`，確認兩側星飾沒有壓到文字 |

[取景與光點](../../src/ui/title_backdrop.gd) 使用 nearest 取樣。背景直接顯示插畫原色，保留天空從深藍、粉紫到橘金的色階，以及河水上的金色倒影。[主選單](../../src/ui/title_menu.gd) 另繪文字與緞帶。重換插畫時檢查左側林蔭是否足夠暗，避免干擾選單文字。

更新素材後執行 `godot --headless --path . --import`，再跑 `godot --path . --fixed-fps 60 --script res://tests/title_menu_test.gd -- --screens`。測試使用獨立存檔，在主選單、純背景和設定頁取樣，比對畫面與插畫對應位置的顏色，容許動態光點與座標取整誤差。截圖存放在 `test_output/`。另以 4:3、16:9、20:9 檢查構圖。

## 遠眺瀑谷

這次內建 ImageGen 編輯使用兩張圖。第一張為 `9ee6069` 版本的 `assets/ui/title/overlook.png`，決定像素大小、輪廓與細節量。第二張為[第一版原圖](overlook_original.png)，提供配色、光影及氣氛。

```text
Use case: style-transfer. Opaque full-bleed 16:9 landscape fantasy pixel-art game title background, no interface or lettering.
Image 1 is the EDIT TARGET, the current reduced-detail pixel art. Image 2 is the ORIGINAL for color, light, object identity and atmosphere only. Restore the original's beautiful, varied colors and light to Image 1. Keep the exact framing, silhouettes, simplified shapes, chunky pixel size, and sparse detail density of Image 1. This is a controlled recolor of the existing low-detail scene. Match Image 2's nuanced palette with deliberate areas of flat pixel colors. Preserve the bold crisp stair-stepped edges. Use the look of a hand-pixelled 480x270 scene enlarged with nearest neighbor. Keep 2–3 distinct shades per object. Do not copy the fine texture, tiny lines, busy leaves, intricate bricks, tiny confetti, or many small details from Image 2.
Deep navy and midnight-blue tree forms and very dark quiet empty left third under the branch for the later UI. Rich sapphire sky transitioning in broad stepped bands through violet and pink to luminous apricot and gold along the horizon. A few clean clusters of rosy sunset clouds. Luminous golden star within the broken violet stone ring with warm illuminated inner edge at precisely 65.5% x 23% of frame. Mauve distant mountains and cool lilac mist around deep blue-green forested hills. Warm yellow windows, red-tiled roofs, identical four-bladed windmill, arched stone bridge, pale blue falls spilling into the original deep blue turquoise river with peach and golden reflections. Flowered mossy stone ledge with a few glowing cyan flowers, deep green leaves on right, amber highlights on the original ruin. Keep the exact small rear-facing chibi mage where she stands in Image 1 with same size and pose. Give her the plum-purple folded hat, bright crimson ribbons, gold trim, dark hair, golden staff with glowing amber crystal of Image 2. Keep feet and entire staff in frame. Keep every landmark in its original place and scale.
The final should immediately read as the full-color original Image 2 rendered with the clean, restrained, low-detail pixel clusters and simple shapes of Image 1. No limited-color cast, no gradients smoothed by airbrush, no noise, dithering, blurring, outline of a panel, new objects, lettering, text, logos or watermark.
```

### 簡化版的製作紀錄

以下是早期簡化五色版的提示詞，搭配第一版背景使用。

```text
Edit the provided fantasy game's actual TITLE BACKGROUND image. Retain the beautiful existing layout, framing, sunset light, nostalgic emotion, and the identity and exact relative sizes and locations of every key landmark. Full-bleed 16:9 wide landscape, no lettering or menu. Do a very deliberate REDUCTIVE REDRAW as hand-clustered, jewel-like, bold 16-bit PIXEL ART, using a strict FIVE-INK sunset color palette. Exactly 5 flat colors for the entire piece including outlines, all objects and sky: midnight ink navy #10132E for the deepest shadows and outlines, rich twilight indigo #414183, light dusty periwinkle #8A8BDC for distant mountains and mist, luminous sunset coral #FF8969 for sunset clouds, sash and rim light, pale buttercream gold #FFE7A4 for starlight, glowing windows, fireflies and highlights. No other colors, not even pure white or black. Large contiguous flat color shapes with hard stair-stepped pixel edges. Think a beautifully art-directed hand-authored 480x270 pixel sprite landscape enlarged with nearest pixels. No gradients, airbrush, anti-aliasing, texture noise or dithering. Preserve the contrast and carefully spaced sparkling highlights.
Target about 30 percent LESS intricate detail than the supplied image, so the shapes read more easily, not too minimal. Simplify and group the fussy small details: canopies into larger masses, stone blocks into a few planes, clouds into clean horizontal ribbons, water reflections into a few grouped strokes, fewer flowers, sparser stars and flecks, fewer window mullions and bricks. Still show all the story beats. Keep the far left 34% a deep navy forest shadow with subtle indigo tree silhouettes, calm and very dark, for the UI to be placed later. The same framing branch extends high overhead, same windmill with four blades and cozy lit gabled houses at center left, layered valley waterfalls, arched bridge and sparkling winding river. Keep the huge segmented floating stone ring with its central brilliant four-point star at upper right of center against the luminous peach sunset bands, the silhouetted distant ruins, and the little rear-facing chibi sorceress standing on her flowered stone overlook at bottom right with folded indigo pointed hat, coral ribbon, diamond trim and glimmering crystal-tipped staff, her feet and hat and entire figure fully in frame and not moved. Keep a few hanging leaves and the ruined stone pillar on the far right. Preserve the magical warm-versus-cool mood of the source. NO text, no logo, no typography, no interface, no frame, no color swatches, no labels.
```

## 選取緞帶

```text
Single isolated TRIM for a fantasy pixel art game title menu, on genuine TRANSPARENT alpha. One extremely wide low horizontal selection ribbon. Wide canvas. Exactly one single EMPTY dark midnight teal velvet sash across the center, width to height 5.3:1, long symmetrical silhouette tapering to elegant split fork-pointed tails, two fine antique gold pixel embroidery lines at top and bottom borders, striking bright luminous little golden four-point compass star with turquoise jewel center at EACH END, a few small diamond-shaped gold stitches trailing inward from each star. The entire middle 65 percent is clear plain deep petrol blue teal fabric for white option text that will be added later by the game. Keep center dark and restful. Very refined and minimal, exactly mirrored ends. Handmade 16-bit pixel art inventory asset for an exquisite fantasy JRPG, bold hard stepped edges and neat square pixel clusters (as if designed on a grid 196x36 pixels), crisp clean few colors, deep indigo shadow edge. NO letters, no text, no numbers, no icon in the middle, no other objects, no background, no rectangle behind it, no panels, no logo or crest on top, no photographic texture. Single level horizontal front view, entirely within frame.
```
