# 遊戲音效

## 爐火旅店

`inn_stove.ogg` 使用 OpenAI Sound 生成的柴火與鑄鐵爐聲，經 FFmpeg 濾波、壓縮動態、錯開速度混合及等功率交叉淡化，輸出為約 31 秒的 44.1 kHz 立體聲循環。旅店大廳與三間客房共用，跟著爐火明滅及距離調整音量。地牢與熔岩礦坑的共用窄軌入口也混入少量爆裂聲。

## 法師組招與戰鬥

`mage/` 的 27 段短音效沿用下列 [CC0](https://creativecommons.org/publicdomain/zero/1.0/) 素材，以 FFmpeg 剪裁、濾波、變速，分層調整起音和尾韻，輸出 44.1 kHz 單聲道 Ogg。組招保留短促的材質聲，融合疊合金屬扣響與上行音，施法和碰撞各自剪輯。以下是素材來源與使用的片段。

| 作者與作品 | 片段 |
| --- | --- |
| artisticdude 的 [RPG Sound Pack](https://opengameart.org/content/rpg-sound-pack) | inventory 的 bubble、bubble2、bubble3、chainmail1、metal-ringing、beads |
| Kenney 的 [Impact Sounds](https://kenney.nl/assets/impact-sounds) | impactGlass_light_002、impactGlass_heavy_002、impactSoft_heavy_001、impactWood_heavy_001、impactMining_000 |
| Kenney 的 [Sci-fi Sounds](https://kenney.nl/assets/sci-fi-sounds) | explosionCrunch_001、003、lowFrequency_explosion_001、thrusterFire_002、004、forceField_001 |
| Brian MacIntosh（BMacZero）的 [Electricity Sound Effects](https://opengameart.org/content/electricity-sound-effects-0) | 特斯拉線圈錄音 spark、continuousspark |
| ezwa 的 [6 Short water splashes](https://opengameart.org/content/6-short-water-splashes) | water_splash-01、03 |
| bart 的 [Ice spells](https://opengameart.org/content/ice-spells) | ice、coldsnap |
| qubodup 的 [Earth Element Magic Spell](https://opengameart.org/content/earth-element-magic-spell) 和 [Swish](https://opengameart.org/content/swish-bamboo-stick-weapon-swhoshes) | Earth Element Magic Spell、swosh-01、04、08、11 |
| Independent.nu 的 [5 break, crunch impacts](https://opengameart.org/content/5-break-crunch-impacts) | impactcrunch01、02、04 |
| JaggedStone 的 [Magic Spell SFX](https://opengameart.org/content/magic-spell-sfx) 和 Ogrebane 的 [Teleport Spell](https://opengameart.org/content/teleport-spell) | magical_1、3、4、6、teleport |

前三組原檔取自 [Open Game SFX Index](https://github.com/Mcamento8/open-game-sfx-index/tree/main/audio/)，其他取自各作品頁。

## 村莊、森林與螢光瀑谷的四季環境音

以下錄音均可依 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 使用。以 FFmpeg 選段、濾波、混音，首尾等功率交叉淡化後輸出為 44.1 kHz 立體聲 Ogg。沿用下方染坊的溪水和山風，搭配五個獨立循環。不同季節與天氣下的音量由遊戲控制。

| 檔案 | 作者與來源 | 剪輯與用途 |
| --- | --- | --- |
| `canopy_birds.ogg` | Thimras 的 [Park ambiences](https://opengameart.org/content/park-ambiences) 與 isaiah658 的 [Ambient bird sounds](https://opengameart.org/content/ambient-bird-sounds) | 取公園樹叢的群鳥，插入一小段近處鳥叫，43 秒 |
| `leaf_rustle.ogg` | Sandy-Ogilvie 的 [Wind Over Holehead Hill](https://freesound.org/people/Sandy-Ogilvie/sounds/847257/) 與 Augmentality（Brandon Morris）的 [Random Sounds Samples](https://opengameart.org/content/random-sounds-samples) | 削弱山風吹過草地的低頻，疊入不同速度與間隔的 `moving leaves stereo.ogg`，45 秒 |
| `summer_crickets.ogg` | syncopika 的 [Cricket sounds](https://opengameart.org/content/cricket-sounds) | 後院蟋蟀錄音，去除低頻底噪，34 秒 |
| `forest_rain.ogg` | Ylmir 的 [Rain (loopable)](https://opengameart.org/content/rain-loopable) | 混合第 3、4 軌雨幕與近處雨滴，32 秒 |
| `falls_roar.ogg` | Thimras 的 [Park ambiences](https://opengameart.org/content/park-ambiences) 與 kentspublicdomain 的 [River, stream, creek, sound of waves, moving water](https://freesound.org/people/kentspublicdomain/sounds/325182/) | 取小河跌水低頻與放慢的水浪，35 秒 |

## 染坊環線環境音

下列六段音源均採 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。Freesound 取用各作品的高品質 Ogg 版本，OpenGameArt 取用作者提供的 Ogg。遊戲使用剪輯、濾波、音量平衡及首尾等功率交叉淡化後的立體聲循環檔。

| 檔案 | 作者與原始錄音 | 用途 |
| --- | --- | --- |
| `quay_water.ogg` | SecureSubset 的 [Water Flowing and Running](https://freesound.org/people/SecureSubset/sounds/792675/) | 染渠和遠處谷底的溪水，37 秒 |
| `quay_wheel.ogg` | hoshisato 的 [Rhythmic Wooden Waterwheel Turning in Stream](https://freesound.org/people/hoshisato/sounds/885975/) 與 tombinambur 的 [Wooden Gear inside of old Watermill](https://freesound.org/people/tombinambur/sounds/347628/) | 放慢輪槳拍水與木齒輪，兩軌混合，41 秒 |
| `gorge_wind.ogg` | Sandy-Ogilvie 的 [Wind Over Holehead Hill](https://freesound.org/people/Sandy-Ogilvie/sounds/847257/) | 吊橋和岩岸間的陣風，54 秒 |
| `hollow_air.ogg` | JaggedStone 的 [Loopable Dungeon Ambience](https://opengameart.org/content/loopable-dungeon-ambience) | 根窟深處的低風和遠處滴水回聲，71 秒 |
| `hollow_drips.ogg` | mentos987 的 [cave dripping water](https://freesound.org/people/mentos987/sounds/818888/) | 放慢洞頂水滴，靠近石橋水池時突出，32 秒 |

## 警戒提示音

起疑使用 `impactMetal_light_002.ogg`，確認使用 `impactBell_heavy_002.ogg`。兩段均摘自 Kenney 的 [Impact Sounds](https://kenney.nl/assets/impact-sounds)，採用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。原檔取自 [Open Game SFX Index](https://github.com/Mcamento8/open-game-sfx-index/tree/main/audio/impact-sounds)，未修改。

## 物理戰鬥

- 揮動 `swing.wav`、處決 `sword-unsheathe2.wav` 取自 artisticdude 的 [RPG Sound Pack](https://lpc.opengameart.org/content/rpg-sound-pack)。
- 普攻 `impactPunch_medium_000.ogg`、重擊 `impactPunch_heavy_000.ogg`、石甲 `impactPlate_medium_001.ogg` 取自 Kenney 的 [Impact Sounds](https://kenney.nl/assets/impact-sounds)。

以上五段均採 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。原檔取自 [Open Game SFX Index](https://github.com/Mcamento8/open-game-sfx-index/tree/main/audio/)，遊戲內調整音量與音高。

## 潛行與道具

- 奔跑與潛行共用 `footstep01.ogg`、`footstep04.ogg`。發條鼠用 `metalClick.ogg`，煙幕散開用 `cloth2.ogg`。四段均出自 Kenney 的 [RPG Audio](https://kenney.nl/assets/rpg-audio)。
- 煙幕瓶落地的 `impactGlass_medium_000.ogg` 出自 Kenney 的 [Impact Sounds](https://kenney.nl/assets/impact-sounds)。

五段均採 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。原檔取自 [Open Game SFX Index](https://github.com/Mcamento8/open-game-sfx-index/tree/main/audio/)，遊戲內調整音量與音高。
