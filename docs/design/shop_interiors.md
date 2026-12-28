# 店屋的工作區與室內光線

沿用村莊的體素建築與既有元素命中系統。玩家站在入口就能看出這間店在做什麼、可以往哪裡施法，以及物件為什麼會動。

## 畫面參考

以下連結回到原作者的文章與遊戲實拍。遊戲裡的建築、物件與紋樣全由本專案的零件組裝。

| 參考畫面 | 觀察與取捨 | 遊戲裡看哪裡 |
| --- | --- | --- |
| 《曠野之息》[哈特諾村店鋪實拍](https://gamehayarukotoyattekara.hatenadiary.jp/entry/2017/08/22/223456)與[衣舖展示](https://www.terra-game-diary.biz/entry/20170305/1488716024) | 布料能把樣衣從梁柱和雜物中分出來。工具放在伸手能拿的地方。 | 裁剪桌旁的紙樣、量尺和紡輪，對面的白緞屏風襯出施法後的衣領與裙襬。 |
| 《曠野之息》[染色屋的操作過程](https://www.techtudo.com.br/noticias/2017/03/como-customizar-roupas-de-link-em-zelda-breath-wild.ghtml)與[哈特諾染坊材料](https://i-njoy.net/zdbw_11.html) | 原料、染液與成品互相對應，讓人可以循著工作步驟看懂空間。 | 染料分色收納，水車帶動同軸齒輪，管路出水，布從染液中捲起。 |
| 《黑暗靈魂》[公爵書庫](https://gamespirit.org/en/walkthrough/dark-souls-part-9/)與[美術設計訪談](https://www.barnardtranslations.com/post/dark-souls-design-works) | 高差、材質和機構交代建築用途。避免把每個區域都換成同一種石造室內。 | 塔內的厚石壁、配重與鐘面連成一組，星圖桌在另一側。門外看得見更低的屋頂。 |
| 《黑暗靈魂 III》[傳火祭祀場](https://www.3djuegos.com/juegos/dark-souls-iii/guias-y-trucos/dark-souls-iii-que-hacer-al-santuario-enlace-fuego) | 低位的暖光順著台階和拱龕排列，暗部仍保留石材層次。 | 星象室鐘面下的燭光帶與石拱，把最亮的位置留給星環與側邊火盆。 |
| 《歧路旅人 II》[酒館](https://kamigame.jp/octopathtraveler2/page/250950878633146292.html)與[官方角色篇實拍](https://www.square-enix-games.com/news/octopath-traveler-ii-partitio-osvald) | 高處吊燈和後方酒架可把吧檯從木牆中分離。桌面布料讓餐具在小畫面上仍能辨認。 | 旅店爐邊落座區、兩張供餐的桌子、瓶架與服務走道。 |
| 《歧路旅人 II》[藥師船艙](https://mega64.net/index.php/lp/24-ot2/318-19-castti-chapter-1-lost-memories)、[冬城宅邸](https://ameblo.jp/yutorinau/entry-12799662781.html)與[團隊談 HD-2D 光影](https://www.unrealengine.com/developer-interviews/octopath-traveler-ii-builds-a-bigger-bolder-world-in-its-stunning-hd-2d-style?lang=en) | 用分層牆面和天光讓中景工作檯突出。固定相機下，近處屋簷和遠處窗光交代室內外距離。 | 中央藥鍋兩旁有研缽和蒸餾器。烘焙坊磚窯前的磨痕接到備料桌，日光透過格柵投到花磚上。 |

## 進門後檢查

| 房間 | 擺放理由 | 施法後要看得見的變化 |
| --- | --- | --- |
| [石窯烘焙坊](../../src/world/scenes/bakery_scene.gd) | 麵粉袋與乾貨靠備料桌，爐旁留柴和水甕。另一邊才是成品櫃與客桌。 | 火讓麵包出爐並從煙帽排煙，水冷卻石窯。 |
| [坩堝藥劑屋](../../src/world/scenes/apothecary_scene.gd) | 草束在通風的高處晾乾。配藥時先研磨，中央煎煮，另一側冷凝裝瓶。 | 冰晶從鍋口長出，水讓花瓣展開，火讓藥液翻滾，雷恢復紫色。 |
| [月梭裁縫坊](../../src/world/scenes/tailor_scene.gd) | 裁剪與展示分面，右側留出試衣距離。 | 紡輪、織梭和打緯桿連動，樣衣隨織紋改變。玩家外觀只在銅鏡確認後改變。 |
| [水車染布坊](../../src/world/scenes/dyeworks_scene.gd) | 濕布靠近沖洗渠，顏料和乾布卷放在較高的乾區。踏板間留縫排水。 | 染缸、濺起的水珠與出缸布面同色，搖柄跟著布卷轉動。 |
| [爐火旅店](../../src/world/scenes/tavern_scene.gd) | 行李放長椅和木箱，酒桶收梯下。吧檯後可以進出，東側餐桌往南移，讓出上下梯轉身空間。 | 澆熄壁爐後爐光與煙流一起消失，桌燈繼續亮。 |
| [鐘塔星象室](../../src/world/scenes/clocktower_scene.gd) | 望遠鏡對準北牆東側高窗，針對鏡軸留出窗格。星圖和吊墜共用星座圖案。 | 雷讓環帶加速，水讓它反轉，冰讓它停下，火讓它恢復緩轉。世界時間照常推進。 |

## 旅店樓上的三間客房

沿大廳右側的木梯走上二樓。門楣與踏毯重複一至三枚菱形金扣，進屋後由同色窗簾、床罩和織毯接續。從南面踏墊按 E 或點「回到迴廊」可回到原門。往回走到金色門旁就是樓梯。

| 由西到東 | 住客擺設 |
| --- | --- |
| 一枚金扣 · [旅人單間](../../src/world/scenes/inn_west_scene.gd) | 借北窗的光寫信，衣物和水盆在西牆，行李收在床尾，換靴有長凳。 |
| 兩枚金扣 · [山行雙床房](../../src/world/scenes/inn_middle_scene.gd) | 床、燈和行李分兩套。兩床之間留出通往暖爐的空間，路線圖、掛杖和披風靠近出發動線。 |
| 三枚金扣 · [商旅套房](../../src/world/scenes/inn_east_scene.gd) | 西側半罩床和箱櫃留給私人用品。北窗下記帳，東邊兩張椅子隔著茶桌相對。 |

[鑄鐵爐和盥洗架](../../src/world/guest_fixtures.gd)沿用店內施法。水熄火、火重燃，煙流、暖光和爆裂聲同步變化。盥洗盆可用冰凝出晶簇與冰掛，火或水恢復水紋。住店期間各房與大廳分別記住爐火和盆面狀態，走回迴廊再進房仍看得見剛才結的冰。離開旅店即清除這份暫存。過門會卸載投射物、地面法術和暫時照明，手動佇列跟著玩家走。

## 驗收

- [客房測試](../../tests/inn_lodging_test.gd) 從村莊門外走上階梯，檢查放手停步、三扇門、暖爐、冰盆、室內禁雨、出房高度及樓下的互動範圍。

- [路線掃描](../../tests/river_route_test.gd) 使用角色碰撞形狀從門內找出工作區站位。切換場景後另用[五店測試](../../tests/shop_rooms_test.gd)與[旅店測試](../../tests/tavern_test.gd)檢查法術命中與家具碰撞。
- [牆面與街巷](../../src/world/shop_architecture.gd)和[地面材質](../../src/world/shop_floor.gd)共用同一套體素零件。天窗遮擋使用實際屋頂投影。照明調整集中在 [TimeOfDay](../../src/world/time_of_day.gd)。
- 藍圖的固定鏡頭拍晨、日、昏、夜四張。檢查門墊、玩家剪影與主要工作檯是否仍能辨識。屋外是室內剖面的景深背景，沿用原來的過門方式。
