<!--
CurseForge Project ID: 1787488
CurseForge title: BayzUI Quest - Forever Quest Tracker, Map Pins & PvP Hub
CurseForge slug: bayzui-quest
CurseForge categories: Quests & Leveling, PvP, Map & Minimap
CurseForge summary (EN): All-in-one Forever quest tracker, map pins, auto accept/turn-in, Tier 0.5/1 & Undermine tracker, PvP Hub & XP summary.
CurseForge summary (KO): 퀘스트 추적기·지도 핀·자동 수락/완료(호위 보호), Forever Tier 0.5/1·언더마인 일일·PvP 허브·레벨업 성장 요약.
-->
# BayzUI - Quest

**English** · [한국어](#한국어)

All quest features in one addon for WoW Forever: a scrollable quest tracker that guides you to the nearest place to go, auto accept and turn-in, a mark on the best-selling reward, party progress messages, quest objective and turn-in spots on the World Map and minimap, and a yellow "!" over quest givers with a quest you can take now.

![Quest tracker, map marks and XP window](https://raw.githubusercontent.com/BayzUI/BayzUI-Quest/main/docs/images/ui_en.png)

![Settings window](https://raw.githubusercontent.com/BayzUI/BayzUI-Quest/main/docs/images/settings_en.png)

*In-game screenshots with the addon set to English. The game client is Korean, so game text such as zone, item and spell names stays Korean. Character and player names and chat text are blurred.*

## Features

### Quest tracker
- Replaces the default objective tracker (can be switched back in the settings).
- Quests grouped by zone, with difficulty-coloured `[Lv]` (dungeons read `[16D]`, elite quests `[21+]`) and `(Complete)` / `(Failed)` at once.
- Objectives change colour as you progress: white → orange → yellow → green.
- Newly accepted quests are marked "NEW" until you mouse over them.
- Quests with a usable item get an item button you can click directly.
- Drag to move, Ctrl + mouse wheel to scale (50–150%), drag the bottom corner to resize, mouse wheel to scroll.
- A lock button on the header locks position and size (locked: see-through background, moves only with Ctrl + drag). The background and frame can also be turned off for a text-only list.
- The frame, background and lock button appear after you keep the mouse on the header for 1 second, and stay while the mouse is on the list.
- Left-click a quest: quest log and a guide to the nearest place to go (chat line with coordinates and a waypoint; the turn-in spot once the objectives are done) · Ctrl + left-click: quest log only · Shift + left-click: chat link · Alt + left-click: share · right-click: fold objectives · Alt + right-click: hide.

### Quest automation (off by default)
- Auto accept quests, including shared and escort quest confirmations. Hold **Shift** while talking to skip.
- Auto turn in finished quests. You still choose rewards yourself; quests that cost gold are never turned in.
- Options to skip repeatable and grey quests, and quests that take items.
- A gold mark on the reward that sells for most.

### Party progress messages
- Tells your party (or instance group) when you accept a quest, make progress, finish the objectives and turn it in. Never sent in a raid.

### Quest sharing and party status
- Alt + left-click a quest in the tracker to share it with your party.
- Optional: share a quest automatically when you accept it while in a group (off by default).
- In a party, each quest line shows how many members also have it (for example `[2/4]`); hover to see who has it.

### Map and minimap marks (needs BayzUI - Map Finder)
- **Objective dots, one colour per quest**: where the creatures to kill and the things to collect or use are. Nearby dots are joined by thin lines of the same colour, so a hunting ground reads as one area, and the quest name in the tooltip uses the same colour.
- **Hollow gold ring**: the game's own quest area, for quests without objective dots.
- **`?` badge**: where to turn in quests whose objectives are done, a yellow `?` in a small dark badge with a gold rim (grey `?` for quests in progress, optional).
- Only objectives with a known location are shown; guessed spots are not.
- Nearby dots also show on the minimap. Hover for the quest and objective; click for a waypoint (click again to remove).

### Quests you can take (needs BayzUI - Map Finder)
- **`!` badge** on the World Map over NPCs with a quest you can take now. Hover for the NPC and its quests, click to set a waypoint (click again to remove). Quests given only inside the NPC's talk options get a talk bubble icon.
- Only quests that match your side, class, race, profession and level, with the earlier quests in the chain done. Holiday, event, donation, battleground and low-level quests are left out. Quest levels follow the WoW Forever server.
- NPC and minimap tooltips list the quests that NPC gives (quests a few levels away in grey, "from Lv.N") and your finished quests to hand in there.
- Can be turned off in the settings ("Show quest givers with quests you can take").

### World Map quest list
- Expand all / Collapse all and Check all / Clear all buttons next to the World Map quest list.

## Working with other BayzUI addons
- The quest features of **BayzUI - Frame Mover** and **BayzUI - Map Finder** moved to this addon. While it is enabled, their quest features turn off and this addon takes over.
- Their quest settings are carried over once, on the first start.
- The map and minimap marks, the quest lists on NPC tooltips and the tracker's guide use the location data of **BayzUI - Map Finder**; the tracker, automation and party messages work on their own.

## Gamepad
- With the gamepad UI on, BayzUI windows work with a gamepad: D-pad to move, A (✕) to press, X (□) for right-click, LB/RB to scroll, B (○) to close. A key guide in your pad's button style shows under the window.
- With no game window open, press **View (Back) / Create** to move to the BayzUI frames on screen. Press it again or B to go back.
- To use another button: Key Bindings > AddOns > BayzUI > "Gamepad: move to / leave the BayzUI frames" (with BayzUI-MapFinder installed).

## Record sharing
- Shared by all BayzUI addons and **on by default**: quest NPCs, rare monster sightings, item drops and gathering spots you have seen yourself are shared with other BayzUI users.
- `/bzshare on` / `off`, `/bzshare channel on` / `off`, `/bzshare status`

## Commands
- `/bzq` or `/퀘스트` — open the settings
- `/bzq reset` — reset the tracker position and size
- `/bzq help` — list the commands

Languages: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

## 한국어

WoW Forever용 퀘스트 기능을 한곳에 모은 애드온입니다. 가장 가까운 수행 위치로 길을 안내하는 스크롤형 퀘스트 추적기, 자동 수락·완료, 판매가가 가장 높은 보상 표시, 파티 진행 알림, 월드맵과 미니맵의 퀘스트 목표·보고 위치 표시, 지금 받을 수 있는 퀘스트를 주는 NPC의 노란 "!" 표시를 제공합니다.

![퀘스트 추적기, 지도 표시, 경험치 창](https://raw.githubusercontent.com/BayzUI/BayzUI-Quest/main/docs/images/ui_ko.png)

![설정창](https://raw.githubusercontent.com/BayzUI/BayzUI-Quest/main/docs/images/settings_ko.png)

*실제 게임 화면입니다(WoW Forever, 한국어 클라이언트). 캐릭터 · 다른 플레이어 이름과 채팅 내용은 가렸습니다.*

## 기능

### 퀘스트 추적기
- 기본 퀘스트 추적창 대신 사용합니다(설정에서 기본 추적창으로 되돌릴 수 있음).
- 퀘스트를 지역별로 묶고 `[레벨]`을 난이도 색으로(던전은 `[16D]`, 정예는 `[21+]`처럼), `(완료)`·`(실패)`를 바로 표시합니다.
- 목표 진행에 따라 색이 바뀝니다: 흰색 → 주황 → 노랑 → 초록.
- 새로 받은 퀘스트 앞에 "NEW"가 붙고, 마우스를 올리면 사라집니다.
- 사용 아이템이 있는 퀘스트는 아이템 버튼을 눌러 바로 씁니다.
- 끌어서 이동, Ctrl + 마우스 휠로 크기(50~150%), 아래 모서리를 끌어 가로·세로 크기 조절, 마우스 휠로 스크롤.
- 머리줄의 자물쇠 버튼으로 위치·크기를 잠급니다(잠기면 배경이 투명해지고 Ctrl + 끌기로만 이동). 배경·테두리를 꺼서 글자만 보이게 할 수도 있습니다.
- 테두리·배경과 자물쇠 버튼은 머리줄에 마우스를 1초 올려 두면 나오고, 마우스가 목록 안에 있는 동안 유지됩니다.
- 퀘스트 좌클릭: 퀘스트 로그와 함께 가장 가까운 수행 위치로 길 안내(채팅창에 좌표를 알리고 웨이포인트를 찍음, 목표를 다 채우면 보고 위치) · Ctrl + 좌클릭: 퀘스트 로그만 · Shift + 좌클릭: 채팅 링크 · Alt + 좌클릭: 공유 · 우클릭: 목표 접기 · Alt + 우클릭: 숨기기.

### 퀘스트 자동화 (처음에는 꺼짐)
- 퀘스트 자동 수락(공유·호위 퀘스트 확인 포함). 대화할 때 **Shift**를 누르고 있으면 건너뜁니다.
- 완료한 퀘스트 자동 완료. 보상은 직접 고르고, 골드를 내는 퀘스트는 완료하지 않습니다.
- 반복·회색 퀘스트, 아이템을 내는 퀘스트를 제외하는 옵션.
- 판매가가 가장 높은 보상에 금화 표시.

### 파티 진행 알림
- 파티(인스턴스 그룹)에 퀘스트 수락·목표 진행·목표 달성·완료를 알립니다. 공격대에서는 보내지 않습니다.

### 퀘스트 공유와 파티원 보유 표시
- 추적기에서 퀘스트를 Alt + 좌클릭하면 파티에 공유합니다.
- 옵션: 파티 중에 퀘스트를 수락하면 자동으로 공유합니다(처음에는 꺼짐).
- 파티 중에는 퀘스트 줄마다 같은 퀘스트를 가진 파티원 수를 보여 줍니다(예: `[2/4]`). 마우스를 올리면 누가 가졌는지 나옵니다.

### 지도·미니맵 표시 (BayzUI - Map Finder 필요)
- **퀘스트마다 다른 색의 목표 위치 점**: 처치할 몬스터와 모으거나 사용할 대상의 자리. 가까운 점은 같은 색 선으로 이어 사냥터 범위를 보여 주고, 툴팁의 퀘스트 이름도 같은 색으로 나옵니다.
- **속이 빈 금색 고리**: 목표 위치 점이 없는 퀘스트의 퀘스트 지역(게임이 알려 주는 위치).
- **`?` 표시**: 목표를 다 채운 퀘스트의 보고 위치. 금색 테두리의 작은 어두운 원 안에 노란 `?`(옵션을 켜면 진행 중인 퀘스트는 회색 `?`).
- 위치가 확실한 목표만 표시하고, 짐작한 위치는 표시하지 않습니다.
- 가까운 점은 미니맵에도 표시합니다. 마우스를 올리면 퀘스트와 목표, 클릭하면 웨이포인트(한 번 더 누르면 해제).

### 받을 수 있는 퀘스트 (BayzUI - Map Finder 필요)
- **`!` 표시**: 지금 받을 수 있는 퀘스트가 있는 NPC를 세계지도에 표시합니다. 마우스를 올리면 NPC와 퀘스트 목록, 클릭하면 웨이포인트(한 번 더 누르면 해제). 말풍선 대화 안에서만 주는 퀘스트는 말풍선 아이콘이 붙습니다.
- 진영·직업·종족·전문 기술·레벨이 맞고 앞 단계 퀘스트를 마친 퀘스트만 나옵니다. 명절·이벤트·기부·전장 퀘스트와 너무 낮은 레벨의 퀘스트는 빠집니다. 퀘스트 레벨은 WoW Forever 서버 기준입니다.
- NPC와 미니맵 툴팁에 그 NPC에게서 받을 수 있는 퀘스트(몇 레벨 뒤에 받을 퀘스트는 회색으로 "Lv.N부터")와 그 NPC에게 보고할 퀘스트가 나옵니다.
- 설정창에서 끌 수 있습니다("받을 수 있는 퀘스트 주는 NPC 표시 (!)").

### 세계지도 퀘스트 목록
- 세계지도 퀘스트 목록 옆에 모두 펼치기/접기, 모두 체크/해제 버튼.

## 다른 BayzUI 애드온과 함께 쓰기
- **BayzUI - Frame Mover**와 **BayzUI - Map Finder**의 퀘스트 기능이 이 애드온으로 옮겨 왔습니다. 이 애드온이 켜져 있으면 두 애드온의 퀘스트 기능은 꺼지고 이 애드온이 맡습니다.
- 처음 실행할 때 두 애드온의 퀘스트 설정을 한 번 가져옵니다.
- 지도·미니맵 표시, NPC 툴팁의 퀘스트 목록, 추적기의 길 안내는 **BayzUI - Map Finder**의 위치 정보를 씁니다. 추적기·자동화·파티 알림은 이 애드온만으로 동작합니다.

## 게임패드
- 게임패드 UI를 켜면 BayzUI 창을 패드로 다룰 수 있습니다. 방향키로 이동, A(✕)로 누르기, X(□)로 오른쪽 클릭, LB/RB로 스크롤, B(○)로 닫기입니다. 창 아래에 연결된 패드 모양으로 키 안내가 나옵니다.
- 블리자드 창이 열려 있지 않을 때 **보기(Back) / Create 버튼**을 누르면 화면의 BayzUI 프레임으로 이동합니다. 다시 누르거나 B를 누르면 돌아갑니다.
- 다른 버튼을 쓰려면: 설정 > 단축키 > 애드온 > BayzUI > "게임패드: BayzUI 창으로 이동/돌아가기" (BayzUI-MapFinder 설치 시)

## 기록 공유
- 모든 BayzUI 애드온이 함께 쓰며 **기본으로 켜져 있습니다**. 직접 확인한 퀘스트 NPC, 희귀 몬스터 목격, 아이템 드롭, 채집 위치를 다른 BayzUI 사용자와 나눕니다.
- `/bzshare on` / `off` (또는 `/공유`), `/bzshare channel on` / `off`, `/bzshare status`

## 명령어
- `/bzq` 또는 `/퀘스트` — 설정창 열기
- `/bzq reset` (`/퀘스트 초기화`) — 추적기 위치·크기 초기화
- `/bzq help` (`/퀘스트 도움말`) — 명령어 안내

지원 언어: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

**Support:** If you find this addon useful, you can support its development. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

**후원:** 애드온이 도움이 되셨다면 개발 후원으로 응원해 주세요. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

---

## Part of the BayzUI Suite (19 Modular Addons)

All **BayzUI** addons share a unified look, combat-safe architecture, gamepad navigation, and optional cross-addon integrations:

| Addon | Focus | Slash |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | Categorized bags & empty bag groups, alt bank viewer, AH price history, gold ledger & quick junk bar for WoW Forever. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | Find BiS & instant gear upgrades for DPS/Tank/Heal with drop sources, crafting, quests, wishlist & 3-color bag arrows. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | Compact party & raid grid for one-click class buffs and instant poison/disease/curse/magic dispels, combat-safe. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | Shared offline database for the BayzUI suite: items, Forever drops, raids, dungeons, quests, recipes & NPC spots. | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | Smart one-button druid shapeshift automatically choosing aquatic, travel, cat, bear or indoor form with zero taint. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D dungeon & raid routes with live in-dungeon position tracking, shortest-path nav, loot & LFG search. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lightweight Lua error, taint & blocked-action catcher with clean stack traces and one-click copy for WoW Forever. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | One-key fishing with automatic lure & rod swap, catch journal, session stats and guild-shared fish pool map markers. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | Clean dedicated flight master map displaying taxi points, travel times and flight costs without world map icon clutter. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | Customize fonts and scaling independently for game UI, chat frames, floating combat numbers and nameplates (CJK ready). | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | Drag, Ctrl+Wheel resize and permanently save positions for default WoW UI frames with combat-safe layout restoration. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | Auto-sorted LFG dungeon chat board, easy recruitment poster, watch/ignore player notes & 100% silent addon layer swap. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | Offline world map database for NPCs, mobs, quests, hunter pets, herb/ore heatmaps, road routing & 3D waypoint arrow. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | Browse learned & unlearned profession recipes in one tabbed window, track alt crafters and inspect reagent usage tooltips. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) **(this addon)** | All-in-one Forever quest tracker, map pins, auto accept/turn-in, Tier 0.5/1 & Undermine tracker, PvP Hub & XP summary. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | Modern unified tooltips with live auction prices, 7-day trends, gear score, unit inspect, guild info & alt bag counts. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | Real-time 9-language chat translator (EN/KO/ZH/JA/RU/DE/FR/ES) with WoW terms, gamer slang dictionary & spam filter. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | Sleek player, target, focus, pet, party & raid unit frames with threat glow, castbars, heal prediction & raid readiness. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | Auto-grouped utility action bar for potions, food, hearthstone, class buffs, professions & cooldowns with clean styling. | `/bzub, /bzbar` |

## BayzUI 통합 애드온 시리즈 (19종)

모든 **BayzUI** 애드온은 통일된 디자인·전투 안전 구조·게임패드 조작 및 상호 연동을 지원합니다:

| 애드온 | 주요 기능 | 명령어 |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | 분류별 통합 가방·가방 종류별 빈 칸 분류, 부캐 가방·은행, 경매장 시세 그래프·장바구니, 골드 원장, 잡템 빠른 삭제. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | 직업·레벨별 BiS 및 즉시 업그레이드 장비 탐색, 던전·제작·퀘스트 출처 안내, 위시리스트, 가방 3색 업그레이드 화살표. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | 파티·공격대 직업 버프와 독·질병·저주·마법 디버프 해제를 클릭 한 번으로 시전하는 전투 안전 보조 그리드. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | BayzUI 애드온들이 함께 쓰는 오프라인 게임 자료 (아이템, Forever 드롭, 던전·레이드, 제조법, 퀘스트, NPC 위치). | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | 단축키 하나로 물속·야외·실내·전투 상황에 맞는 드루이드 변신을 자동 선택하는 전투 안전 원버튼 변신 애드온. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D 던전·레이드 공략 경로, 던전 내 실시간 위치 추정·최단 경로 내비게이션, 드롭 필터, LFG 바로가기. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lua 오류·애드온 차단·경고를 깔끔한 창에 모아 원클릭으로 복사할 수 있는 경량 오류 수집기. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | 원버튼 낚시, 자동 미끼·낚싯대 착용, 세션 통계, 어종 도감, 세계지도 낚시 포인트·물고기 떼 공유. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | 비행 조련사 대화 시 다른 애드온 아이콘 없이 목적지·요금·예상 비행 시간만 깔끔하게 보여주는 전용 비행 지도. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | 게임 UI·채팅창·전투 숫자·이름표의 글꼴과 크기를 각각 자유롭게 바꾸는 다국어(한글/CJK 완벽 대응) 글꼴 변경기. | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | 기본 게임 UI 창을 드래그로 자유롭게 이동·저장하고 Ctrl+마우스 휠로 크기를 조절하는 전투 안전 창 이동기. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | 채팅 파티 모집 글 던전별 자동 정리, 모집 글 작성기, 관심·차단 플레이어 메모, 채팅 도배 없는 100% 무음 위상 이동. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | 오프라인 월드맵 몬스터·NPC·퀘스트·사냥꾼 야수 검색, 서식지 히트맵, 도로 경로 안내, 시체 웨이포인트 화살표. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | 전문 기술 창 옆에 배우지 않은 전문 기술 탭을 추가해 전체 제조법·획득처·재료 용도·부캐 보유 기술을 한눈에 확인. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) **(현재 애드온)** | 퀘스트 추적기·지도 핀·자동 수락/완료(호위 보호), Forever Tier 0.5/1·언더마인 일일·PvP 허브·레벨업 성장 요약. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | 캐릭터·NPC·아이템·주문·퀘스트 통합 스타일 툴팁, 경매장 시세·7일 추세, 장비 점수·살펴보기, 부캐 보유 수량. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | 9개 언어(한·영·중·일·러·독·불·스) 실시간 채팅 번역, 와우 용어·게임 은어 사전 내장, 스팸 필터 지원. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | 내 캐릭터·대상·대상의 대상·주시·소환수·파티·공격대 통합 유닛프레임, 시전바, 위협 강조, 공격대 준비 점검 창. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | 물약·음식·귀환석·전문기술·직업 보조 스킬을 자동 분류해 보여주는 깔끔한 전투 안전 유틸리티 단축바. | `/bzub, /bzbar` |
