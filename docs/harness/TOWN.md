# 城鎮美術 harness：粉彩木骨架小鎮

修改城鎮、市集街、噴泉廣場或任何「城裡」的房屋與道具前，先讀這份。BLUEPRINT 的硬規則仍然優先：方塊與三角柱、32 px／公尺、貼圖不畫光影、光影數值只放 `TimeOfDay.PRESETS`。

## 參考圖

Harvey 於 2026-11-30 提供四張動畫背景作為氣氛參考，放在 `docs/reference/town/`，只給人看，不打包進遊戲，也不照抄任何一棟建築、招牌文字或構圖。

| 檔案 | 要學的 | 不要學的 |
| --- | --- | --- |
| [ref1_pastel_street](../reference/town/ref1_pastel_street.png) | 往深處收的主街、兩側粉彩灰泥牆（薰衣草紫、奶油白、鵝黃）、橘紅陡屋頂與老虎窗、鑄鐵路燈掛三角旗、纏彩帶的柱子、路緣石與草邊、街底的尖塔當地標 | 一點透視的正面街景構圖（我們是 33° 俯角） |
| [ref2_timber_corner](../reference/town/ref2_timber_corner.png) | 白灰泥配深褐木骨架（直柱、橫樑、斜撐）、上層外挑、窗台花箱、鑄鐵吊牌、轉角廣場的盆花與矮柱 | 招牌與店名 |
| [ref3_timber_shopfront](../reference/town/ref3_timber_shopfront.webp) | 一樓店面：條紋遮陽篷、大格子窗、木招牌；牆面爬藤；旁邊小屋的綠色鐵皮屋頂與綠門；地上不規則石板與堆石 | 這張是特定作品的特定店家，招牌文字與店的造型一律不用 |
| [ref4_fountain_plaza](../reference/town/ref4_fountain_plaza.png) | 圓形噴泉當中景地標、粉米雙色鋪面、一圈矮柱、藍綠屋頂的石砌公共建築、側邊大階梯、修剪過的綠籬 | 雕像造型 |

## 從參考圖抽出的共同特徵

1. **牆**：亮色灰泥為主，固有色淡而溫暖（`#e9e2f2` 薰衣草、`#f3ead6` 奶油、`#f4dc9a` 鵝黃、`#e9b7a6` 鮭粉、`#f2efe8` 白）。木骨架是深褐 `#4d3426`，只在上層。一樓常是石砌底座或店面。
2. **屋頂**：比村莊陡（屋頂高 ≈ 屋寬 0.55–0.7），橘紅 `#c8643c`、磚紅 `#a84a36`、藍綠 `#3f8a8c`、深石板 `#56627a`；屋頂上有老虎窗、山牆頂有小窗、磚造煙囪。
3. **街道**：淺色石板路，兩側一排路緣石，路緣外是一條草邊或綠籬，再往外才是房子。
4. **節慶感的小東西**：鑄鐵路燈掛三角旗、纏彩帶的柱子、條紋遮陽篷、吊牌、窗台花箱、盆花、爬藤。
5. **地標**：每個場景中景要有一個一眼認得的東西（街底尖塔、廣場噴泉）。
6. **光**：白天大面積亮色牆配藍天，陰影偏冷藍紫；人造光仍是暖色（BLUEPRINT A8）。

## 生成提示詞

要用 ImageGen 先出概念圖時，用下面的英文原文。附圖只附參考圖，不附遊戲截圖以外的作品。生成結果只當構圖與配色參考，進遊戲的仍是 Godot 程式組出來的方塊場景。

### 共用風格（每一張都接在最前面）

```text
Original fantasy European market town for an HD-2D action RPG, viewed from a high three-quarter camera (about 33 degrees down, rotated 22 degrees), tilt-shift depth of field with blurred foreground and background. Everything is built from chunky voxel blocks and triangular prisms with crisp 32-pixels-per-meter pixel textures, nearest-neighbour, no smooth curves, no spheres, no cylinders. Pastel stucco walls in lavender, cream, butter yellow, salmon and off-white; dark brown half-timber framing on the upper floors with posts, rails and diagonal braces; jettied upper storeys; steep orange, brick-red, teal and slate tile roofs with dormer windows and brick chimneys; window flower boxes with red and pink flowers; striped canvas shop awnings; wrought-iron lamp posts with hanging shop signs and strings of triangular pennant flags; ribbon-wrapped festival poles; pale cobblestone streets with a row of curb stones and a grass verge; trimmed hedges and potted flowers. Bright sunny day, saturated blue sky with white cumulus clouds, warm sunlight with cool blue-violet shadows, warm amber window and lamp light. Chibi-scale buildings: one storey is 1.6 m, doors 1.5 m. No text, no signs with letters, no UI, no characters.
```

### 市集街（`market`）

```text
Scene: a long pastel market street running left to right across the frame, a continuous row of narrow three-storey half-timbered townhouses on the far side with shops on the ground floor, each with a different striped awning colour, wooden display windows, crates of apples and flower buckets outside. A side street turns away into the distance between two houses and ends at a slender stone bell tower with a steep slate spire. Near side: a low grass verge, hedges, flower planters, wooden benches and a small canvas market stall, slightly blurred. Two wrought-iron lamp posts strung with colourful pennant flags across the street.
```

### 噴泉廣場（`plaza`）

```text
Scene: a wide circular town square paved in a pattern of beige and dusty-pink stone slabs, a tiered octagonal stone fountain with an abstract robed statue and falling water in the centre, a ring of short stone bollards around the basin. Behind it a pale sandstone civic hall with teal tile roofs, a half-timbered gable, tall windows and a broad stone staircase climbing to an upper terrace on the left. Trimmed hedges along the hall, potted trees, benches, a ribbon-wrapped festival pole and pennant strings between lamp posts.
```

### 負面提示

```text
photorealistic, painterly soft brushwork, smooth gradients, round towers, cylinders, spheres, curved arches, readable text, logos, specific existing anime locations, people, UI, isometric tile grid, low-poly flat shading, dark gloomy palette
```

## Godot 實作

- 房屋使用 `TownPieces.townhouse()` 建立設定。既有 `HouseBuilder` 讀取 `plaster` 來套用灰泥與木骨架。用 `TownPieces.awning`、`shop_sign`、`ivy` 和 `market_stall` 變化店面。老虎窗和外挑樓層仍是參考方向。
- 市集沿東西驛道展開，廣場以鐘樓、噴泉與櫻樹辨識位置。瀑谷用雙橋、青色螢菇和殘柱串起森林與廣場。路線見 [冒險場景](ADVENTURE_PROGRESSION.md)。
- `SceneDef.river_crossing()` 共用橋面、互動中心與水域。過橋後沿相同軸線落在岸上，街口則沿用主線的退入距離。路口保留前景視野。
- 村莊、市集、廣場、瀑谷和森林共用 `src/world/seasonal_scene.gd`。各區保留原有的夏季配色和路面材質。換季時樹幹和碰撞位置固定，橋面中央仍見木板，瀑谷和森林保留土路與流水。

## 驗收

1. 執行 [藍圖](../BLUEPRINT.md) 的風格、過圖、碰撞與水反測試。
2. 用 `tools/capture.sh` 拍村莊、市集、廣場及瀑谷的四時段。看清楚主角、店面、鐘面、橋岸與出口，再回看參考圖。
3. 在遊戲按 E 或觸控互動鍵，從村莊東口進市集，經廣場回村，再從廣場西口穿過瀑谷到森林。
4. 以 `godot --path . -- --dev` 啟動，在五區分別用 G 循環或 F9–F12 直切四季，過橋或由森林傳送回村確認季節延續。在雨天切到冬季，確認雨滴改為雪花。用 `bash tools/capture.sh --scene=falls --season=winter --weather=rain --nohud --shots=dusk --tag=falls_snowstorm` 檢查雪中的橋面與瀑布。
