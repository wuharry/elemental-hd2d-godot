# 怪物美術外包：範本與提示詞

原型由 `tools/gen_creatures.gd` 畫出，動作、格數、位置已經和遊戲對好。外部模型（Gemini、GPT）只負責把每一格**原地重畫得更好看**，不能動格子。

## 流程

1. 每次開一個新對話，只做一張範本。
2. 依序附上兩張圖：**圖 1** 該怪物的範本（`*_template.png`），**圖 2** [`style_mage.png`](style_mage.png)（主角，當畫風參考）。
3. 貼上「共用段落」，換行，再貼該怪物的段落。輸出設定選 **1:1 正方形**，解析度越高越好（1024 以上）。
4. 回來的圖先肉眼檢查：格數沒少、每隻都還在自己的格子裡、背景仍是洋紅。位置跑掉就重生成，不要修。
5. 轉回圖集並看預覽（`test_output/creature_import/<怪物>_preview.png`）：

   ```sh
   godot --headless --path . --script res://tools/creature_art_kit.gd -- --import=mire_slime --file=C:/path/art.png
   ```

6. 滿意後同一指令加 `--apply` 寫進 `assets/creatures/`，再跑 `godot --headless --path . --import` 與 `tests/creature_model_test.gd`，最後拍圖看實景。

範本名：`mire_slime`、`stone_golem_armored`、`stone_golem_bare`、`frost_sentinel`、`ember_sentinel`。岩衛有兩張，做第二張時把畫好的第一張當**圖 3** 一起附上，並在提示詞最後加一句 `Image 3 is the finished armored version of the same golem; match its design, palette and shading exactly.`

注意：`--apply` 之後再跑 `gen_creatures.gd` 會把圖蓋回原型。法線與材質圖由轉換工具依剪影自動推算，整隻同一組粗糙度，沒有原型逐色設定的精細。

## 共用段落

```text
Image 1 is a sprite sheet TEMPLATE from my own game. Image 2 is the game's hero and is the STYLE TARGET. Repaint image 1 as a finished, professional pixel-art sprite sheet in the exact style of image 2. This is an in-place repaint, not a new layout.

LAYOUT — MUST NOT CHANGE:
- Output one square 1:1 image with exactly the same framing as image 1.
- The sheet is a fixed grid of cells. The two alternating magenta shades show the cell boundaries. Keep every cell.
- Every sprite stays in its own cell, at the same position, the same size, the same facing direction and the same pose as in image 1. The lowest pixel row of each sprite must stay at exactly the same height. Do not re-center, scale, rotate, crop, reorder, merge, add or remove sprites.
- Keep each silhouette within about 2 art-pixels of the template silhouette. Nothing may cross into a neighbouring cell.
- Keep the background flat magenta exactly as in image 1. No ground, no cast shadows, no glow halos, no grid lines, no borders, no labels, numbers, text or watermark.
- Never use magenta, pink or purple-pink inside a sprite; those colours are removed as background.

PIXEL STYLE — MATCH IMAGE 2:
- True low-resolution pixel art enlarged with nearest-neighbour. Every art-pixel is one clean square block, all blocks the same size and on the same grid as the template. Perfectly hard edges: no anti-aliasing, no blur, no soft shading, no gradients, no dithering, no noise, no painterly texture, no sub-pixel detail.
- Chunky readable shapes in the compact chibi spirit of Korean side-scrolling pixel RPG battle sprites. Big simple forms first, tiny details last.
- Exactly 2-3 flat tones per material, placed as deliberate clusters. Light comes from the upper left; cool darker tones at lower right.
- One-art-pixel outline in a darker shade of the neighbouring material (coloured outline, not pure black). Fully closed outline around each sprite.
- Small, limited palette. The SAME palette and the SAME design in every cell: identical colours, markings, eye shape and proportions from frame to frame. Only the pose changes between cells.
- Slightly muted jewel colours that read clearly against both a bright grassy field and a dark night scene.

WHAT TO IMPROVE: the template was drawn by code and is stiff. Give the creature more charm and a stronger, more readable design: better shape language, cleaner shading clusters, more expressive face, clearer squash and stretch between frames. Keep the character recognisably the same creature and keep its colour family.
```

## 潮汐軟泥（`mire_slime`）

```text
CREATURE: "Tide Slime", a small water-element slime, a humble early enemy. A glossy teal-cyan jelly dome with a darker navy skirt hem along the bottom, a small three-pronged wave crest on top that lags behind the body like a splash, one bright highlight patch on the upper left with a single droplet glint under it. Two simple tall dark-navy eyes with a tiny light catch; no nose, no limbs. One art-pixel equals a 4x4 block at 1024x1024.

GRID: 6 columns x 6 rows = 36 cells, read left to right, top to bottom, 12 frames per view.
- Rows 1-2: FRONT view, a three-quarter face turned slightly to the right (near eye wider than far eye).
- Rows 3-4: BACK view. Absolutely no eyes or mouth on these rows.
- Rows 5-6: SIDE view facing RIGHT. Only one eye visible, near the right edge.
The 12 frames of each view: 1-4 idle breathing (gentle rise and fall); 5 crouch, squashed flat, eyes squinting; 6 launch, stretched tall with two small droplets flicked off at the base; 7 rising; 8 apex; 9 falling; 10 landing, squashed widest with four splash droplets, eyes squinting; 11 attack wind-up, leaning back, eyes squinting; 12 lunge forward with an open biting mouth.
```

## 覆甲岩衛（`stone_golem_armored`）

```text
CREATURE: "Armored Stone Guard", a heavy earth-element golem, slow and dangerous. Grey-blue stone body built from big blocky masses: a squat helmet-like head with a dark visor slit holding two glowing orange eyes, two pale-gold horns, a tuft of green moss on top of the head, broad shoulders covered by rounded MOSS-TOPPED STONE PAULDRONS, huge block fists, short thick legs with dark boots, a brown belt, a small glowing amber-gold ornament on the chest and thin orange bands on the forearms. Keep the head size and the body thickness exactly as in the template; do not enlarge or slim anything. One art-pixel equals a 3x3 block at 1024x1024.

GRID: 6 columns x 6 rows = 36 cells, read left to right, top to bottom, 12 frames per view.
- Rows 1-2: FRONT view.
- Rows 3-4: BACK view. No eyes, no visor, no chest ornament on these rows.
- Rows 5-6: SIDE view facing RIGHT.
The 12 frames of each view: 1-4 idle (slow heavy breathing); 5-10 a six-frame walk cycle, feet lifting alternately with opposite arm swing, clearly visible foot lift; 11 attack wind-up, one fist raised high; 12 the fist smashing down toward the viewer / forward.
```

## 覆甲岩衛・卸甲（`stone_golem_bare`）

```text
CREATURE: the same "Armored Stone Guard" golem AFTER ITS ARMOR HAS BEEN BROKEN. Identical to the armored design in every way (grey-blue stone, visor slit with two glowing orange eyes, two pale-gold horns, moss tuft on the head, block fists, dark boots, brown belt, amber-gold chest ornament, orange forearm bands) EXCEPT the shoulders: the moss-topped pauldrons are gone, exposing small dark round shoulder joints, so the silhouette is clearly narrower at the shoulders. One art-pixel equals a 3x3 block at 1024x1024.

GRID: 6 columns x 6 rows = 36 cells, read left to right, top to bottom, 12 frames per view.
- Rows 1-2: FRONT view.
- Rows 3-4: BACK view. No eyes, no visor, no chest ornament on these rows.
- Rows 5-6: SIDE view facing RIGHT.
The 12 frames of each view: 1-4 idle (slow heavy breathing); 5-10 a six-frame walk cycle, feet lifting alternately with opposite arm swing; 11 attack wind-up, one fist raised high; 12 the fist smashing down.
```

## 霜晶魔眼（`frost_sentinel`）

```text
CREATURE: "Frost Crystal Watcher", a floating ice-element eye sentinel that shoots from range. A round deep-navy metal shell with two small dark ear-like fins and a tiny gold stud on top, a short tail spike underneath, and one huge eye in the centre: a pale-blue guard ring around a bright cyan iris with a thin vertical dark pupil. On each side, three sharp ICE CRYSTAL SHARDS fan out like wings, each shard light blue with one brighter ridge line down its middle. It hovers; it never touches the ground. One art-pixel equals a 4x4 block at 1024x1024.

GRID: 4 columns x 6 rows = 24 cells, read left to right, top to bottom, 8 frames per view.
- Rows 1-2: FRONT view, the eye looking at the viewer.
- Rows 3-4: BACK view. No eye at all, only the dark shell with a single small orange rivet in the centre.
- Rows 5-6: SIDE view facing RIGHT, the eye seen edge-on at the right, shards trailing to the left.
The 8 frames of each view: 1-4 hovering, shards flexing slightly; 5-8 CHARGING, the shards open wider frame by frame and the iris grows brighter and whiter until frame 8 is fully open and brightest.
```

## 餘燼魔眼（`ember_sentinel`）

```text
CREATURE: "Ember Watcher", a floating fire-element eye sentinel that shoots from range. A round dark-violet furnace shell with two small dark ear-like fins and a tiny gold stud on top, a short tail spike underneath, and one huge eye in the centre: an orange guard ring around a glowing yellow-orange iris with a thin vertical dark pupil. On each side, one THICK HEAVY FURNACE-PLATE WING, dark violet-brown, with three glowing orange fire slits across it. It hovers; it never touches the ground. Use reds, oranges and dark violet-browns only; no magenta or pink. One art-pixel equals a 4x4 block at 1024x1024.

GRID: 4 columns x 6 rows = 24 cells, read left to right, top to bottom, 8 frames per view.
- Rows 1-2: FRONT view, the eye looking at the viewer.
- Rows 3-4: BACK view. No eye at all, only the dark shell with a single small orange rivet in the centre.
- Rows 5-6: SIDE view facing RIGHT, the eye seen edge-on at the right, wing trailing to the left.
The 8 frames of each view: 1-4 hovering, wings flexing slightly; 5-8 CHARGING, the wings open wider frame by frame and the iris and fire slits grow brighter until frame 8 is fully open and brightest.
```
