local _, ns = ...

ns.ProgressData = {
    weeklyNPC = 227853,
    weekly = {
        [96075] = { "급구: 검은바위 법률 문서", "In Demand: Blackrock Legal Records", {
            { 272017, "검은바위 첨탑 상층 · 사령관 드라키사스", "Upper Blackrock Spire · General Drakkisath" },
            { 272018, "검은바위 첨탑 하층 · 대군주 웜타라크", "Lower Blackrock Spire · Overlord Wyrmthalak" },
            { 272019, "검은바위 나락 · 제왕 다그란 타우릿산", "Blackrock Depths · Emperor Dagran Thaurissan" },
        } },
        [96076] = { "급구: 고대 엘프 골동품", "In Demand: Ancient Elven Curiosities", {
            { 272020, "혈투의 전장 동쪽 · 칼날바람 알진", "Dire Maul East · Alzzin the Wildshaper" },
            { 272022, "혈투의 전장 서쪽 · 왕자 토르텔드린", "Dire Maul West · Prince Tortheldrin" },
            { 272021, "혈투의 전장 북쪽 · 왕 고르독", "Dire Maul North · King Gordok" },
        } },
        [96087] = { "급구: 역병 기록", "In Demand: Plague Records", {
            { 272023, "스칼로맨스 · 암흑스승 간들링", "Scholomance · Darkmaster Gandling" },
            { 272024, "스트라솔름 · 남작 리븐데어", "Stratholme · Baron Rivendare" },
            { 272025, "스트라솔름 · 성전사 다스로한", "Stratholme · Grand Crusader Dathrohan" },
        } },
        [96088] = { "급구: 티탄 유물", "In Demand: Titan Relics", {
            { 272026, "가라앉은 사원 · 에라니쿠스의 사령", "Temple of Atal'Hakkar · Shade of Eranikus" },
            { 272027, "검은아귀 요새 · 바록스 블릭후프", "Blackmaw Hold · Varrox Bleakhoof" },
            { 272028, "구체자의 정원 · 나나야", "The Shaper's Terrace · Nanaya" },
        } },
    },

    darkmoonItems = {
        { 5134, 5, 1 }, { 11407, 5, 2 }, { 4582, 5, 3 }, { 5117, 5, 4 },
        { 11404, 10, 5 }, { 19933, 10, 5 },
        { 3240, 10, 1 }, { 3486, 7, 2 }, { 3835, 3, 3 }, { 7945, 1, 4 }, { 12644, 8, 5 },
        { 4363, 5, 1 }, { 4375, 7, 2 }, { 9313, 36, 3 }, { 11590, 6, 4 }, { 15994, 6, 5 },
        { 2309, 3, 1 }, { 2314, 3, 2 }, { 5739, 3, 3 }, { 8185, 1, 4 }, { 15564, 8, 5 },
    },

    darkmoonTiers = { { 1, 500, 1 }, { 10, 1100, 4 }, { 20, 1700, 8 }, { 30, 2500, 12 }, { 40, 8999, 20 } },
    darkmoonVendors = {
        { 6, "예브 네블기어", "Yebb Neblegear" }, { 11, "케리 힉스", "Kerri Hicks" },
        { 16, "린링", "Rinling" }, { 21, "크로노스", "Chronos" },
    },
    favorFactions = {
        Alliance = { 2586, "마시 베이커 · 붉은마루 산맥 세갈래 길", "Marcy Baker · Three Corners, Redridge Mountains", 98247 },
        Horde = { 2587, "도키미 · 불모의 땅 십자로 서쪽", "Dokimi · west of the Crossroads, The Barrens", 98248 },
    },
    blackmawIntro = {
        { 86746, "레가쉬의 위협", "The Legashi Threat", "에칼 · 아즈샤라 42.0, 38.8", "Ekkal · Azshara 42.0, 38.8", { 1447, .420, .388 } },
        { 86752, "레이지로어에게 보고", "Report to Rageroar", "에칼 · 아즈샤라 42.0, 38.8", "Ekkal · Azshara 42.0, 38.8", { 1447, .420, .388 } },
        { 86791, "실종된 검은아귀 정찰대", "Missing Blackmaw Scouts", "문지기 레이지로어 · 아즈샤라 42.4, 20.2", "Gatekeeper Rageroar · Azshara 42.4, 20.2", { 1447, .424, .202 } },
    },
    blackmaw = {
        { 86777, "군주 피어드레드", "Master Feardred", "코르사 · 아즈샤라 62.8, 21.6", "Korsa · Azshara 62.8, 21.6", { 1447, .628, .216 } },
        { 86797, "다시 레이지로어에게로", "Return to Rageroar", "코르사 · 아즈샤라 62.8, 21.6", "Korsa · Azshara 62.8, 21.6", { 1447, .628, .216 } },
        { 86798, "나무구렁 지원군", "Timbermaw Reinforcements", "문지기 레이지로어 · 아즈샤라 42.4, 20.2", "Gatekeeper Rageroar · Azshara 42.4, 20.2", { 1447, .424, .202 } },
        { 87346, "대족장 블러드모우", "Chieftain Bloodmaw", "외눈 고른 · 악령의 숲 65.2, 2.6", "Gorn One Eye · Felwood 65.2, 2.6", { 1448, .652, .026 } },
        { 86814, "검은아귀의 역습", "Blackmaw Counter-Offensive", "외눈 고른 · 악령의 숲 65.2, 2.6", "Gorn One Eye · Felwood 65.2, 2.6", { 1448, .652, .026 } },
        { 92065, "검은아귀 탈환", "Blackmaw Reclamation", "문지기 레이지로어 · 아즈샤라 42.4, 20.2", "Gatekeeper Rageroar · Azshara 42.4, 20.2", { 1447, .424, .202 } },
    },
    undermine = {
        currencyID = 3469,
        itemID = 226404,
        cap = 165,
        vendorNPC = 227853,
        vendorMap = { 1434, .285, .758 },
        crateItemID = 272151,
        crateCost = 5,
        prices = {
            { "REAL_BOX", 5 }, { "REAL_CLASS", 50 }, { "REAL_RING", 75 }, { "REAL_BELT", 100 }, { "REAL_TRINKET", 125 },
        },
        crateDrops = {
            { ko = "전문기술 재료 (암흑 연꽃·신비의 수정·룬무늬 옷감·마법부여 파편 등)", en = "Profession reagents (Black Lotus, Arcane Crystal, Runecloth, Enchanting shards)", rate = "~45%" },
            { ko = "소비품·영약 재료·물약 묶음 (마나/치유 물약·비약·연금 약초)", en = "Consumables & alchemy herbs (Mana/Healing potions, Elixirs, herbs)", rate = "~30%" },
            { ko = "제작 도안·조제법·마법부여식 (희귀·던전 드랍 계열)", en = "Rare crafting patterns, recipes & enchanting formulas", rate = "~15%" },
            { ko = "보너스 골드 주머니 · 특수 수집품·보석", en = "Bonus gold satchel, rare gems & specialty collectibles", rate = "~10%" },
        },
        dailyBosses = {
            { key = "st_eranikus", min = 50, ko = "가라앉은 사원 · 에라니쿠스의 사령", en = "Sunken Temple · Shade of Eranikus", match = { "에라니쿠스", "eranikus" } },
            { key = "brd_emp", min = 52, ko = "검은바위 나락 · 제왕 다그란 타우릿산", en = "Blackrock Depths · Emperor Dagran Thaurissan", match = { "타우릿산", "thaurissan" } },
            { key = "lbrs_wyrm", min = 55, ko = "검은바위 첨탑 하층 · 대군주 웜타라크", en = "Lower Blackrock Spire · Overlord Wyrmthalak", match = { "웜타라크", "wyrmthalak" } },
            { key = "ubrs_drak", min = 58, ko = "검은바위 첨탑 상층 · 사령관 드라키사스", en = "Upper Blackrock Spire · General Drakkisath", match = { "드라키사스", "drakkisath" } },
            { key = "dme_alzzin", min = 55, ko = "혈투의 전장 동쪽 · 칼날바람 알진", en = "Dire Maul East · Alzzin the Wildshaper", match = { "알진", "alzzin" } },
            { key = "dmw_torthel", min = 56, ko = "혈투의 전장 서쪽 · 왕자 토르텔드린", en = "Dire Maul West · Prince Tortheldrin", match = { "토르텔드린", "tortheldrin" } },
            { key = "dmn_gordok", min = 57, ko = "혈투의 전장 북쪽 · 왕 고르독", en = "Dire Maul North · King Gordok", match = { "고르독", "gordok" } },
            { key = "strat_baron", min = 58, ko = "스트라솔름 · 남작 리븐데어", en = "Stratholme · Baron Rivendare", match = { "리븐데어", "rivendare" } },
            { key = "strat_dath", min = 58, ko = "스트라솔름 · 성전사 다스로한", en = "Stratholme · Grand Crusader Dathrohan", match = { "다스로한", "발나자르", "dathrohan", "balnazzar" } },
            { key = "scholo_gand", min = 58, ko = "스칼로맨스 · 암흑스승 간들링", en = "Scholomance · Darkmaster Gandling", match = { "간들링", "gandling" } },
            { key = "blackmaw_varrox", min = 56, ko = "검은아귀 요새 · 바록스 블릭후프", en = "Blackmaw Hold · Varrox Bleakhoof", match = { "바록스", "varrox" } },
            { key = "shaper_nanaya", min = 58, ko = "구체자의 정원 · 나나야", en = "The Shaper's Terrace · Nanaya", match = { "나나야", "nanaya" } },
        },
    },
    dungeonKeys = {
        seal = { minimum = 57, reward = 12344, place = "SEAL_NPC", usage = "SEAL_USE",
            steps = {
                { id = 4742, note = "SEAL_FIRST", items = {
                    {12219, 1, "SEAL_UNADORNED"}, {12336, 1, "SEAL_OMOKK"},
                    {12335, 1, "SEAL_VOONE"}, {12337, 1, "SEAL_WYRMTHALAK"},
                } },
                { id = 4743, note = "SEAL_SECOND", items = {{12324, 1}} },
            },
        },
        shadowforge = { minimum = 48, reward = 11000, place = "SHADOWFORGE_NPC", usage = "SHADOWFORGE_USE",
            steps = {
                { id = 3801, note = "SHADOWFORGE_FIRST" },
                { id = 3802, note = "SHADOWFORGE_SECOND", items = {{10999, 1}} },
            },
        },
    },
    argent = {
        faction = 529,
        trinkets = {12846, 13209, 19812},
        stones = {{12840, 20}, {12841, 10}, {12843, 1}},
        camps = {
            Alliance = { 5401, 1422, .430, .836, "ARGENT_ALLIANCE" },
            Horde = { 5405, 1420, .832, .685, "ARGENT_HORDE" },
            neutral = { 5503, 1423, .716, .501, "ARGENT_NEUTRAL" },
        },
    },
    raidOpening = 1796857200,
    openRaids = {
        { key = "onyxia", players = 40, ko = "오닉시아의 둥지", en = "Onyxia's Lair", match = { "오닉시아", "onyxia" } },
        { key = "hyjal", players = 20, ko = "하이잘 정상", en = "Hyjal Summit", match = { "하이잘", "hyjal" } },
        { key = "barrow", players = 10, ko = "지하 심굴", en = "Barrow Deeps", match = { "지하 심굴", "지하굴", "barrow" } },
    },
    barrow = {
        minimum = 60,
        map = { 1452, .498, .470 },
        camp = { 1452, .529, .404 },
        brooch = 277136,
        gemstone = 277154,
        statue = 97267,
        shards = { 277172, 277175, 277174, 277178, 277179 },
        materials = {
            { 277153, 1, "BARROW_MAT_FILIGREE" },
            { 12360, 2, "BARROW_MAT_ARCANITE" },
            { 16203, 1, "BARROW_MAT_ESSENCE" },
        },
        steps = {
            { id = 96265, ko = "지하굴의 비밀 · 타락한 보석", en = "Secret of the Barrow Deeps · Gemstone", note = "BARROW_STEP_1" },
            { id = 96266, ko = "지하굴의 비밀 · 재료 반납", en = "Secret of the Barrow Deeps · Materials", note = "BARROW_STEP_2" },
            { id = 97252, ko = "지하굴의 비밀 · 감시관의 브로치", en = "Secret of the Barrow Deeps · Brooch of the Wardens", note = "BARROW_STEP_3" },
        },
    },
    hyjal = {
        minimum = 60,
        map = { 2482, .898, .327 },
        steps = {
            { id = 93314, ko = "정상의 신들", en = "The Gods of the Summit", note = "HYJAL_STEP_1" },
            { id = 99600, ko = "아래의 어둠", en = "The Darkness Below", note = "HYJAL_STEP_2" },
            { id = 99602, ko = "야생왕을 처치하라", en = "The Wild King Must Die", note = "HYJAL_STEP_3" },
        },
    },
    pvp = {
        minimum = 10,
        rankMajorFaction = 2800,
        legacyPointsTotal = 12,
        hubs = {
            Alliance = { 1453, .798, .178, "PVP_HUB_ALLIANCE" },
            Horde = { 1454, .792, .304, "PVP_HUB_HORDE" },
        },
        weeklyCatchUp = {
            ko = "명예의 전장 주간 따라잡기 · 위지크 더스트피즈 (가젯잔 51.2, 29.5)",
            en = "Field of Honor weekly catch-up · Wizzik Dustfizz (Gadgetzan 51.2, 29.5)",
            map = { 1446, .512, .295 },
        },
        premier = {
            ko = "프리미어 장비 · 55레벨 희귀 명예+훈장 세트 → 60레벨 프리미어 강화 인장 + 계급 + 명예 점수로 업그레이드",
            en = "Premier Gear · Lv.55 rare Honor+Marks set -> upgrade at Lv.60 with Premier Emboldened Seal + Rank + Honor",
        },
        battlegrounds = {
            { min = 10, ko = "전쟁노래 협곡", en = "Warsong Gulch", players = "10v10", Alliance = 890, Horde = 889, holiday = { "전쟁노래", "warsong" } },
            { min = 20, ko = "아라시 분지", en = "Arathi Basin", players = "15v15", Alliance = 509, Horde = 510, holiday = { "아라시", "arathi" } },
            { min = 30, ko = "검은창 섬", en = "Darkspear Islands", players = "15v15", art = 8423398, holiday = { "검은창", "어둠창", "darkspear" } },
            { min = 51, ko = "알터랙 계곡", en = "Alterac Valley", players = "40v40", Alliance = 730, Horde = 729, holiday = { "알터랙", "alterac" } },
        },
    },
    winterveil = {
        hubs = {
            Alliance = { 1455, .334, .658, "WINTERVEIL_HUB_ALLIANCE" },
            Horde = { 1454, .526, .690, "WINTERVEIL_HUB_HORDE" },
        },
        treats = { { 17197, 5 }, { 1179, 1 } },
        gifts = { 79637, 99145 },
        quests = {
            Alliance = {
                { any = { 6962 }, min = 10, ko = "겨울 할아버지 대접하기", en = "Treats for Greatfather Winter" },
                { any = { 6963, 79482, 6983 }, done = { 6984 }, min = 30, ko = "고약한 녀석 (썩은내 그린치)", en = "You're a Mean One... (The Abominable Greench)" },
                { any = { 8762, 79492 }, min = 40, ko = "순록 멧젠 구출", en = "Metzen the Reindeer" },
                { any = { 6964, 7062 }, min = 10, ko = "축제의 유래", en = "The Reason for the Season" },
            },
            Horde = {
                { any = { 7025 }, min = 10, ko = "겨울 할아버지 대접하기", en = "Treats for Great-father Winter" },
                { any = { 7042, 79483, 7043 }, done = { 7045 }, min = 30, ko = "고약한 녀석 (썩은내 그린치)", en = "You're a Mean One... (The Abominable Greench)" },
                { any = { 8746, 79495 }, min = 40, ko = "순록 멧젠 구출", en = "Metzen the Reindeer" },
                { any = { 7061, 7063 }, min = 10, ko = "겨울맞이 축제", en = "The Feast of Winter Veil" },
            },
        },
    },

    onyxiaGuide = {
        [4182] = {
            {"불타는 평원 모건의 망루 · 헬렌디스 리버혼", "Helendis Riverhorn at Morgan’s Vigil, Burning Steppes"},
            {"망루 북쪽에서 검은 새끼용 15마리, 검은용혈족 10마리, 검은 고룡족 4마리, 검은 비룡 1마리를 처치하세요. 비슷하게 생긴 용혈족은 퀘스트 목표의 이름을 보고 구분하세요.", "North of Morgan’s Vigil, kill 15 Black Broodlings, 10 Black Dragonspawn, 4 Black Wyrmkin and 1 Black Drake. Check the exact names in the objectives before pulling similar-looking dragonkin."},
            {"모건의 망루 · 헬렌디스 리버혼", "Helendis Riverhorn at Morgan’s Vigil"},
        },
        [4183] = {
            {"불타는 평원 모건의 망루 · 헬렌디스 리버혼", "Helendis Riverhorn at Morgan’s Vigil, Burning Steppes"},
            {"헬렌디스가 준 편지를 붉은마루 산맥 호숫골로 가져가세요.", "Take Helendis’s letter to Lakeshire in Redridge Mountains."},
            {"호숫골 · 집정관 솔로몬", "Magistrate Solomon in Lakeshire"},
        },
        [4184] = {
            {"붉은마루 산맥 호숫골 · 집정관 솔로몬", "Magistrate Solomon in Lakeshire, Redridge Mountains"},
            {"솔로몬의 탄원서를 스톰윈드 왕궁까지 가져가세요.", "Carry Solomon’s plea to Stormwind Keep."},
            {"스톰윈드 왕궁 · 대영주 볼바르 폴드라곤", "Highlord Bolvar Fordragon in Stormwind Keep"},
        },
        [4185] = {
            {"스톰윈드 왕궁 · 대영주 볼바르 폴드라곤", "Highlord Bolvar Fordragon in Stormwind Keep"},
            {"왕궁 안에 있는 여군주 카트라나 프레스톨과 대화한 뒤 볼바르에게 다시 말을 거세요.", "Speak to Lady Katrana Prestor in the keep, then talk to Bolvar again."},
            {"스톰윈드 왕궁 · 대영주 볼바르 폴드라곤", "Highlord Bolvar Fordragon in Stormwind Keep"},
        },
        [4186] = {
            {"스톰윈드 왕궁 · 대영주 볼바르 폴드라곤", "Highlord Bolvar Fordragon in Stormwind Keep"},
            {"볼바르의 명령서를 받아 붉은마루 산맥 호숫골로 돌아가세요.", "Take Bolvar’s decree back to Lakeshire in Redridge Mountains."},
            {"호숫골 · 집정관 솔로몬", "Magistrate Solomon in Lakeshire"},
        },
        [4223] = {
            {"붉은마루 산맥 호숫골 · 집정관 솔로몬", "Magistrate Solomon in Lakeshire, Redridge Mountains"},
            {"불타는 평원 모건의 망루로 돌아가 맥스웰에게 보고하세요.", "Return to Morgan’s Vigil in Burning Steppes and report to Maxwell."},
            {"모건의 망루 · 치안대장 맥스웰", "Marshal Maxwell at Morgan’s Vigil"},
        },
        [4224] = {
            {"불타는 평원 모건의 망루 · 치안대장 맥스웰", "Marshal Maxwell at Morgan’s Vigil, Burning Steppes"},
            {"불타는 평원 북쪽 화염 마루에서 헐렁한 존과 대화해 윈저의 행방을 들으세요.", "Find Ragged John at Flame Crest in northern Burning Steppes and ask him about Windsor."},
            {"모건의 망루 · 치안대장 맥스웰", "Marshal Maxwell at Morgan’s Vigil"},
        },
        [4241] = {
            {"불타는 평원 모건의 망루 · 치안대장 맥스웰", "Marshal Maxwell at Morgan’s Vigil, Burning Steppes"},
            {"5인 파티로 검은바위 나락의 감옥으로 가세요. 대심문관 게르스탄에게서 감옥 열쇠를 얻고, 감방을 열어 윈저와 대화하세요.", "Enter Blackrock Depths with a dungeon party. Loot the Prison Cell Key from High Interrogator Gerstahn and open Windsor’s cell to speak with him."},
            {"검은바위 나락 감옥 · 치안대장 윈저", "Marshal Windsor in the Blackrock Depths prison"},
        },
        [4242] = {
            {"검은바위 나락 감옥 · 치안대장 윈저", "Marshal Windsor in the Blackrock Depths prison"},
            {"윈저의 소식을 맥스웰에게 전하세요. 반납해야 나락에서 다음 퀘스트를 시작하는 쪽지를 얻을 수 있습니다.", "Report Windsor’s news to Maxwell. Turn this in before looking for the note that starts the next quest in Blackrock Depths."},
            {"불타는 평원 모건의 망루 · 치안대장 맥스웰", "Marshal Maxwell at Morgan’s Vigil, Burning Steppes"},
        },
        [4264] = {
            {"검은바위 나락 적에게서 나오는 꼬깃꼬깃한 쪽지 사용", "Use the Crumpled Up Note dropped by enemies in Blackrock Depths"},
            {"‘실망’을 반납한 뒤 검은바위 나락으로 돌아가 적을 처치하세요. 쪽지를 주우면 가방에서 사용해 퀘스트를 시작하세요.", "After turning in Abandoned Hope, return to Blackrock Depths and kill enemies until you loot the note. Use it from your bags to start the quest."},
            {"검은바위 나락 감옥 · 치안대장 윈저", "Marshal Windsor in the Blackrock Depths prison"},
        },
        [4282] = {
            {"검은바위 나락 감옥 · 치안대장 윈저", "Marshal Windsor in the Blackrock Depths prison"},
            {"검은바위 나락의 사령관 앵거포지와 골렘 군주 아젤마크를 처치하고, 각 우두머리에게서 윈저의 단서를 하나씩 주우세요.", "Kill General Angerforge and Golem Lord Argelmach in Blackrock Depths. Loot one piece of Windsor’s lost information from each boss."},
            {"검은바위 나락 감옥 · 치안대장 윈저", "Marshal Windsor in the Blackrock Depths prison"},
        },
        [4322] = {
            {"검은바위 나락 감옥 · 치안대장 윈저", "Marshal Windsor in the Blackrock Depths prison"},
            {"감옥 통로의 적을 먼저 정리한 뒤 호위를 시작하세요. 윈저를 따라가며 감방과 통로에서 덤비는 적을 막고, 탈출 완료가 뜬 뒤에 공략을 마치세요.", "Clear the prison corridors before starting the escort. Stay with Windsor and defeat the attackers around the cells until the escape objective completes."},
            {"불타는 평원 모건의 망루 · 치안대장 맥스웰", "Marshal Maxwell at Morgan’s Vigil, Burning Steppes"},
        },
        [6402] = {
            {"불타는 평원 모건의 망루 · 치안대장 맥스웰", "Marshal Maxwell at Morgan’s Vigil, Burning Steppes"},
            {"스톰윈드 정문으로 가서 종자 로우에게 말을 걸어 윈저를 부르세요. 윈저가 도착하면 대화하세요.", "Speak to Squire Rowe at the gates of Stormwind to call Windsor. Talk to Windsor when he arrives."},
            {"스톰윈드 정문 · 치안대장 윈저", "Marshal Windsor at the gates of Stormwind"},
        },
        [6403] = {
            {"스톰윈드 정문 · 치안대장 윈저", "Marshal Windsor at the gates of Stormwind"},
            {"윈저와 함께 스톰윈드 왕궁까지 이동하세요. 왕궁에서 카트라나 프레스톨의 정체가 드러나는 이벤트가 끝나면 볼바르에게 말을 거세요.", "Follow Windsor into Stormwind Keep. Stay for the event that exposes Katrana Prestor, then speak with Bolvar."},
            {"스톰윈드 왕궁 · 대영주 볼바르 폴드라곤", "Highlord Bolvar Fordragon in Stormwind Keep"},
        },
        [99435] = {
            {"스톰윈드 정문 · 윈저가 이미 출발했다면 종자 로우", "Squire Rowe at the Stormwind gates if Windsor has already left"},
            {"정문에서 왕궁으로 가는 길을 따라 윈저 일행을 따라잡으세요. 왕궁에서 카트라나 프레스톨의 정체가 드러나는 이벤트를 마치세요.", "Follow the route from the gates to the keep to catch up with Windsor. Stay through the event that exposes Katrana Prestor in the keep."},
            {"스톰윈드 왕궁 · 대영주 볼바르 폴드라곤", "Highlord Bolvar Fordragon in Stormwind Keep"},
        },
        [6501] = {
            {"스톰윈드 왕궁 · 대영주 볼바르 폴드라곤", "Highlord Bolvar Fordragon in Stormwind Keep"},
            {"여명의 설원 마즈소릴의 푸른용 동굴 깊숙이 들어가 바닥 문양 위에 올라서세요. 위로 이동하면 할레를 찾으세요.", "Enter the blue-dragon cave in Mazthoril, Winterspring. Step on the rune at the back to reach Haleh above the cave."},
            {"여명의 설원 마즈소릴 · 할레", "Haleh above Mazthoril, Winterspring"},
        },
        [6502] = {
            {"여명의 설원 마즈소릴 · 할레", "Haleh in Mazthoril, Winterspring"},
            {"검은바위 첨탑 상층에서 마지막 우두머리 사령관 드라키사스를 처치하고 검은용 용사의 피를 주우세요. 상층 입구 문은 승천의 인장을 가진 파티원이 열 수 있습니다.", "Kill the last boss, General Drakkisath, in Upper Blackrock Spire and loot the Blood of the Black Dragon Champion. A party member with the Seal of Ascension can open the Upper Spire door."},
            {"여명의 설원 마즈소릴 · 할레에게 피를 반납하고 비룡불꽃 아뮬렛 받기", "Give the blood to Haleh in Mazthoril to receive the Drakefire Amulet"},
        },
        [98325] = {
            {"황야의 땅 카르가스 5.8, 47.6 · 장군 고어투스 (55레벨부터)", "Warlord Goretooth at Kargath, Badlands (5.8, 47.6; level 55+)"},
            {"고어투스와 대화해 카르가스 원정대에 복무하겠다고 하세요. 반납 후 고어투스의 명령서를 받으면 가방에서 사용해 ‘장군의 명령’을 시작하세요.", "Speak to Goretooth about serving the Kargath Expeditionary Force. After turning in, get his command and use it from your bags to start Warlord’s Command."},
            {"카르가스 · 장군 고어투스", "Warlord Goretooth at Kargath"},
        },
        [4903] = {
            {"카르가스에서 받은 장군 고어투스의 명령서를 가방에서 사용", "Use Warlord Goretooth’s Command from your bags after visiting Kargath"},
            {"검은바위 첨탑 하층에서 대군주 오모크, 대장군 부네, 대군주 웜타라크를 처치하세요. 세 우두머리 주변에서 중요한 검은바위 문서도 찾아 챙기세요.", "In Lower Blackrock Spire, kill Highlord Omokk, War Master Voone and Overlord Wyrmthalak. Also pick up the Important Blackrock Documents in one of their areas."},
            {"황야의 땅 카르가스 · 장군 고어투스", "Warlord Goretooth at Kargath, Badlands"},
        },
        [4941] = {
            {"황야의 땅 카르가스 · 장군 고어투스", "Warlord Goretooth at Kargath, Badlands"},
            {"오그리마 지혜의 골짜기에서 아이트리그에게 보고하세요. 대화를 마친 뒤 스랄을 찾아가세요.", "Report to Eitrigg in Orgrimmar’s Valley of Wisdom. Finish his dialogue and then speak to Thrall."},
            {"오그리마 지혜의 골짜기 · 스랄", "Thrall in Orgrimmar’s Valley of Wisdom"},
        },
        [4974] = {
            {"오그리마 지혜의 골짜기 · 스랄", "Thrall in Orgrimmar’s Valley of Wisdom"},
            {"검은바위 첨탑 상층 투기장의 발코니에서 빅터 네파리우스에게 말을 걸어 전투를 시작하세요. 적 무리를 처리한 뒤 나타나는 대족장 렌드 블랙핸드를 처치하고 머리를 주우세요.", "Talk to Victor Nefarius on the balcony above the Upper Blackrock Spire arena to start the waves. Kill Warchief Rend Blackhand when he arrives and loot his head."},
            {"오그리마 지혜의 골짜기 · 스랄", "Thrall in Orgrimmar’s Valley of Wisdom"},
        },
        [6566] = {
            {"오그리마 지혜의 골짜기 · 스랄", "Thrall in Orgrimmar’s Valley of Wisdom"},
            {"스랄에게 말을 걸어 이야기를 끝까지 들으세요. 완료 후 렉사르를 찾는 퀘스트를 받으세요.", "Talk to Thrall and listen to his story. Turn it in and accept the quest to find Rexxar."},
            {"오그리마 지혜의 골짜기 · 스랄", "Thrall in Orgrimmar’s Valley of Wisdom"},
        },
        [6567] = {
            {"오그리마 지혜의 골짜기 · 스랄", "Thrall in Orgrimmar’s Valley of Wisdom"},
            {"잊혀진 땅의 큰길을 따라 순찰하는 렉사르와 미샤를 찾으세요. 렉사르는 이동하므로 길을 따라가며 확인하세요.", "Find Rexxar and Misha patrolling the main road in Desolace. Follow the road since he moves between locations."},
            {"잊혀진 땅 큰길 · 렉사르", "Rexxar on the road in Desolace"},
        },
        [6568] = {
            {"잊혀진 땅 큰길 · 렉사르", "Rexxar on the road in Desolace"},
            {"렉사르의 편지를 서부 역병지대 슬픔의 언덕까지 가져가세요.", "Carry Rexxar’s testament to Sorrow Hill in Western Plaguelands."},
            {"서부 역병지대 슬픔의 언덕 · 마녀 미란다", "Myranda the Hag at Sorrow Hill, Western Plaguelands"},
        },
        [6569] = {
            {"서부 역병지대 슬픔의 언덕 · 마녀 미란다", "Myranda the Hag at Sorrow Hill, Western Plaguelands"},
            {"검은바위 첨탑 상층의 검은용혈족을 처치하고 눈 20개를 모으세요. 다음 단계에 쓸 변장 아뮬렛을 반납 보상으로 받습니다.", "Kill Black Dragonspawn in Upper Blackrock Spire and collect 20 eyes. The turn-in gives the disguise amulet for the next step."},
            {"서부 역병지대 슬픔의 언덕 · 마녀 미란다", "Myranda the Hag at Sorrow Hill, Western Plaguelands"},
        },
        [6570] = {
            {"서부 역병지대 슬픔의 언덕 · 마녀 미란다", "Myranda the Hag at Sorrow Hill, Western Plaguelands"},
            {"먼지진흙 습지대 남쪽 엠버스트라이프의 굴로 가세요. 굴 안에서 미란다가 준 아뮬렛을 사용해 변장한 뒤 엠버스트라이프와 대화하세요.", "Go to Emberstrife’s Den in southern Dustwallow Marsh. Use Myranda’s disguise amulet inside the cave before speaking to Emberstrife."},
            {"먼지진흙 습지대 · 엠버스트라이프", "Emberstrife in Dustwallow Marsh"},
        },
        [6582] = {
            {"먼지진흙 습지대 · 엠버스트라이프 (굴 안에서 변장)", "Emberstrife in Dustwallow Marsh (use the disguise inside the den)"},
            {"여명의 설원 마즈소릴의 스크라이어를 처치하고 해골을 주우세요. 이 단계의 세 해골 시험은 한 번에 받아 원하는 순서로 진행할 수 있습니다.", "Kill Scryer in Mazthoril, Winterspring, and loot the skull. Pick up all three trials in this stage and complete them in any order."},
            {"먼지진흙 습지대 · 변장 후 엠버스트라이프", "Disguise yourself and return to Emberstrife in Dustwallow Marsh"},
        },
        [6583] = {
            {"먼지진흙 습지대 · 엠버스트라이프 (굴 안에서 변장)", "Emberstrife in Dustwallow Marsh (use the disguise inside the den)"},
            {"슬픔의 늪 동쪽, 가라앉은 사원 근처를 돌아다니는 솜누스를 처치하고 해골을 주우세요.", "Find Somnus patrolling near the Sunken Temple in eastern Swamp of Sorrows. Kill the dragon and loot the skull."},
            {"먼지진흙 습지대 · 변장 후 엠버스트라이프", "Disguise yourself and return to Emberstrife in Dustwallow Marsh"},
        },
        [6584] = {
            {"먼지진흙 습지대 · 엠버스트라이프 (굴 안에서 변장)", "Emberstrife in Dustwallow Marsh (use the disguise inside the den)"},
            {"타나리스 시간의 동굴 입구에 있는 크로날리스를 처치하고 해골을 주우세요.", "Kill Chronalis outside the entrance to the Caverns of Time in Tanaris and loot the skull."},
            {"먼지진흙 습지대 · 변장 후 엠버스트라이프", "Disguise yourself and return to Emberstrife in Dustwallow Marsh"},
        },
        [6585] = {
            {"첫 세 해골 시험 반납 후 엠버스트라이프", "Emberstrife after turning in the first three skull trials"},
            {"저습지 동쪽 용아귀 관문 주변의 악트로즈를 처치하고 해골을 주우세요.", "Kill Axtroz around Dragonmaw Gates in the eastern Wetlands and loot the skull."},
            {"먼지진흙 습지대 · 변장 후 엠버스트라이프", "Disguise yourself and return to Emberstrife in Dustwallow Marsh"},
        },
        [6601] = {
            {"먼지진흙 습지대 · 엠버스트라이프", "Emberstrife in Dustwallow Marsh"},
            {"엠버스트라이프가 준 아뮬렛을 잊혀진 땅 큰길을 순찰하는 렉사르에게 가져가세요.", "Bring the amulet Emberstrife gives you to Rexxar, who patrols the road through Desolace."},
            {"잊혀진 땅 큰길 · 렉사르", "Rexxar on the road in Desolace"},
        },
        [6602] = {
            {"잊혀진 땅 큰길 · 렉사르", "Rexxar on the road in Desolace"},
            {"검은바위 첨탑 상층의 마지막 우두머리 사령관 드라키사스를 처치하고 검은용 용사의 피를 주우세요. 상층 입구 문은 승천의 인장을 가진 파티원이 열 수 있습니다.", "Kill the last boss, General Drakkisath, in Upper Blackrock Spire and loot the Blood of the Black Dragon Champion. A party member with the Seal of Ascension can open the Upper Spire door."},
            {"잊혀진 땅 큰길 · 렉사르에게 피를 반납하고 비룡불꽃 아뮬렛 받기", "Give the blood to Rexxar in Desolace to receive the Drakefire Amulet"},
        },
    },
    onyxia = {
        Alliance = { 4182, 4183, 4184, 4185, 4186, 4223, 4224, 4241, 4242, 4264, 4282, 4322, 6402, { any = { 99435, 6403 } }, 6501, 6502 },
        Horde = { 98325, 4903, 4941, 4974, 6566, 6567, 6568, 6569, 6570, { all = { 6582, 6583, 6584 } }, 6585, 6601, 6602 },
    },
    tier05 = {
        minimum = 60,
        ashItemID = 279415,
        hubs = {
            Alliance = { 1455, .440, .646, "델리아나 · 아이언포지 왕좌의 방", "Deliana · Ironforge Royal Quarter" },
            Horde = { 1454, .348, .382, "모크바르 · 오그리마 스랄의 요새", "Mokvar · Orgrimmar Grommash Hold" },
        },

        chains = {
            Alliance = {
                { id = 8905, ko = "진지한 제안 (손목 업그레이드)", en = "An Earnest Proposition (Bracers)" },
                { id = 8913, ko = "초자연적 장치 · 엑토플라즘 수집", en = "A Supernatural Device · Ectoplasm" },
                { id = 8921, ko = "지하의 공포 · 허리/장갑 업그레이드", en = "The Ectoplasmic Distiller · Belt & Gloves" },
                { id = 8961, ko = "스트라솔름 45분 타임어택 (바지/어깨/신발)", en = "Dead Man's Plea · 45m Stratholme Run" },
                { id = 8966, ko = "검은바위 나락 투기장 소환 (텔드렌)", en = "The Left Piece of Lord Valthalak's Amulet" },
                { id = 8997, ko = "군주 발탈라크 처치 (가슴/투구 최종 업그레이드)", en = "Back to the Beginning · Lord Valthalak" },
            },
            Horde = {
                { id = 8906, ko = "진지한 제안 (손목 업그레이드)", en = "An Earnest Proposition (Bracers)" },
                { id = 8914, ko = "초자연적 장치 · 엑토플라즘 수집", en = "A Supernatural Device · Ectoplasm" },
                { id = 8922, ko = "지하의 공포 · 허리/장갑 업그레이드", en = "The Ectoplasmic Distiller · Belt & Gloves" },
                { id = 8962, ko = "스트라솔름 45분 타임어택 (바지/어깨/신발)", en = "Dead Man's Plea · 45m Stratholme Run" },
                { id = 8967, ko = "검은바위 나락 투기장 소환 (텔드렌)", en = "The Left Piece of Lord Valthalak's Amulet" },
                { id = 8998, ko = "군주 발탈라크 처치 (가슴/투구 최종 업그레이드)", en = "Back to the Beginning · Lord Valthalak" },
            },
            Alliance_SHAMAN = {
                { id = 97447, ko = "얼라이언스 주술사 티어 0.5 · 1단계 (손목)", en = "Alliance Shaman Tier 0.5 · Stage 1 (Bracers)" },
                { id = 97448, ko = "얼라이언스 주술사 티어 0.5 · 2단계 (허리·장갑)", en = "Alliance Shaman Tier 0.5 · Stage 2 (Belt & Gloves)" },
                { id = 97449, ko = "얼라이언스 주술사 티어 0.5 · 3단계 (어깨·바지·신발)", en = "Alliance Shaman Tier 0.5 · Stage 3 (Shoulders, Legs, Boots)" },
                { id = 97450, ko = "얼라이언스 주술사 티어 0.5 · 최종 (가슴·투구)", en = "Alliance Shaman Tier 0.5 · Final (Chest & Helm)" },
            },
            Horde_PALADIN = {
                { id = 97411, ko = "호드 성기사 티어 0.5 · 1단계 (손목)", en = "Horde Paladin Tier 0.5 · Stage 1 (Bracers)" },
                { id = 97412, ko = "호드 성기사 티어 0.5 · 2단계 (허리·장갑)", en = "Horde Paladin Tier 0.5 · Stage 2 (Belt & Gloves)" },
                { id = 97413, ko = "호드 성기사 티어 0.5 · 3단계 (어깨·바지·신발)", en = "Horde Paladin Tier 0.5 · Stage 3 (Shoulders, Legs, Boots)" },
                { id = 97414, ko = "호드 성기사 티어 0.5 · 최종 (가슴·투구)", en = "Horde Paladin Tier 0.5 · Final (Chest & Helm)" },
            },
        },
        specialNote = {
            ko = "포에버 추가 재료 · 아샤렐의 재 (불타는 평원 집행자 아샤렐 드랍) · 역할군 보상 상자에서 특성에 맞는 세트 선택 가능",
            en = "Forever reagent · Ash of Asharell (Executor Asharell, Burning Steppes) · Choose your spec's multi-role reward box",
        },
    },
    tier1 = {
        minimum = 60,
        npc = { ko = "로렌 레이븐록 · 하이잘 산", en = "Loren Ravenlock · Mount Hyjal", map = { 2482, .622, .248 } },
        groups = {
            warden = {
                ko = "감시관 (Warden) 토큰 · 사냥꾼 / 마법사 / 드루이드",
                en = "Warden Token · Hunter / Mage / Druid",
                classes = { HUNTER = true, MAGE = true, DRUID = true },
            },
            sentinel = {
                ko = "파수대 (Sentinel) 토큰 · 성기사 / 도적 / 사제",
                en = "Sentinel Token · Paladin / Rogue / Priest",
                classes = { PALADIN = true, ROGUE = true, PRIEST = true },
            },
            harbinger = {
                ko = "선구자 (Harbinger) 토큰 · 전사 / 주술사 / 흑마법사",
                en = "Harbinger Token · Warrior / Shaman / Warlock",
                classes = { WARRIOR = true, SHAMAN = true, WARLOCK = true },
            },
        },
        tokenSources = {
            { ko = "오닉시아의 둥지 · 오닉시아 (투구 토큰)", en = "Onyxia's Lair · Onyxia (Helm token)" },
            { ko = "하이잘 정상 · 카트리스 / 추적자 스틸윈드 / 야생왕", en = "Hyjal Summit · Kathris / Tracker Stillwind / The Wild King" },
            { ko = "지하 심굴 · 라부스 & 달릿사 / 소냐 다크할로우", en = "Barrow Deeps · Ravus & Darlissa / Sonya Darkhallow" },
        },
        trophies = {
            { ko = "검은바위 첨탑 상층 · 사령관 드라키사스 전리품", en = "Upper Blackrock Spire · General Drakkisath trophy" },
            { ko = "스트라솔름 · 남작 리븐데어 / 성전사 다스로한 전리품", en = "Stratholme · Baron Rivendare / Grand Crusader trophy" },
            { ko = "구체자의 정원 · 다이어혼 어미 & 나나야 전리품", en = "The Shaper's Terrace · Direhorn Matriarch & Nanaya trophies" },
            { ko = "혈투의 전장 서쪽/북쪽 · 토르텔드린 / 왕 고르독 전리품", en = "Dire Maul West/North · Prince Tortheldrin / King Gordok trophies" },
            { ko = "스칼로맨스 · 암흑스승 간들링 전리품", en = "Scholomance · Darkmaster Gandling trophy" },
        },
    },
    specials = {
        {
            key = "sleeping_bag",
            ko = "아늑한 침낭 연계 · 휴식 경험치 3% 중첩 야영 보상",
            en = "Cozy Sleeping Bag Chain · Stacking 3% Rested XP Camp Reward",
            hintKo = "불모의 땅/서부 몰락지대 시작 → 돌발톱·로크 모단·토라딘의 성벽·가시덤불 골짜기 순회",
            hintEn = "Start Barrens/Westfall -> Stonetalon, Loch Modan, Thoradin's Wall, Stranglethorn",
            quests = { 79008, 79007, 79192, 79974, 79975, 79976 },
            item = 211527,
        },
        {
            key = "early_bags",
            ko = "초반 실속 가방 확보 (12칸·거미줄·물약 가방 추천 루트)",
            en = "Early Practical Bags (12-slot, Spider Silk & Potion Bag Guide)",
            hintKo = "15~30구간 가시덤불·저습지·불모의 땅 퀘스트 가방 + 거미줄/연금 물약 전용 가방 활용",
            hintEn = "Lv.15-30 quest 10/12-slot bags + Spider Silk / Alchemy potion specialty bags",
            quests = { 1097, 868, 578 },
        },
        {
            key = "library_books",
            ko = "도서관 책 수집 & 반납 · 보너스 경험치·평판·수집품",
            en = "Library Books Collection & Turn-in · Bonus XP & Reputation",
            hintKo = "필드·던전 책장을 조사해 수집한 서적을 대도시 도서관 사서에게 반납하세요",
            hintEn = "Loot world & dungeon books and return them to capital city librarians",
            quests = { 7498, 7499, 7500, 7501, 7502, 7503, 7504, 7505, 7506 },
        },
        {
            key = "artisans_writs",
            ko = "장인의 계약서 순회 · 전문기술 평판·보급품·제작 도안",
            en = "Artisan's Writs Circuit · Crafting Rep, Supplies & Patterns",
            hintKo = "붉은마루(얼라) / 불모의 땅(호드) · 보급 상자 납품과 주간 계약서 병행",
            hintEn = "Redridge (Alliance) / Barrens (Horde) · Combine supply crates with Artisan's Writs",
            quests = { 98247, 98248 },
        },
    },
    classQuests = {
        WARRIOR = {
            { min = 10, ko = "방어 태세 & 도발 (직업 필수)", en = "Defensive Stance & Taunt", quests = { 1638, 1678, 1683, 1505 } },
            { min = 30, ko = "광폭 태세 & 소용돌이 무기 (30레벨 핵심)", en = "Berserker Stance & Whirlwind Weapon", quests = { 1718, 1791, 1792 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트 (다이아몬드 물병/보상)", en = "Sunken Temple Class Quest (Diamond Flask)", quests = { 8417, 8423, 8424, 8425 } },
        },
        ROGUE = {
            { min = 20, ko = "독 조제 & 엉겅퀴 차 (필수 직업 퀘스트)", en = "Poisons & Thistle Tea (Core Class Quest)", quests = { 2359, 2478, 2360, 2480 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트 (속삭이는 어둠)", en = "Sunken Temple Class Quest (Whispering Darkness)", quests = { 8233, 8234, 8235, 8236 } },
        },
        PALADIN = {
            { min = 12, ko = "구원 (부활 스킬 습득)", en = "Redemption (Resurrection)", quests = { 1642, 1646, 1780, 1781 } },
            { min = 20, ko = "베리간의 주먹 (20레벨 희귀 양손 둔기)", en = "Verigan's Fist (Lv.20 Rare Two-Handed Mace)", quests = { 1649, 1650, 1651, 1652, 1653, 1654 } },
            { min = 40, ko = "군마 소환 & 60레벨 군마 연계", en = "Warhorse & Lv.60 Charger Chain", quests = { 1661, 7637, 7638, 7647 } },
        },
        HUNTER = {
            { min = 10, ko = "야수 길들이기 & 먹이 주기 습득", en = "Tame Beast & Feed Pet Training", quests = { 6062, 6063, 6064, 6081, 6084, 6087 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트 (악마의 뼈 장궁/창)", en = "Sunken Temple Class Quest (Devilcore / Spear)", quests = { 8151, 8153, 8231, 8232 } },
            { min = 60, ko = "고대의 잎사귀 · 로크델라 에픽 활 연계", en = "Ancient Petrified Leaf · Rhok'delar Epic Bow", quests = { 7632, 7633, 7634, 7635, 7636 } },
        },
        PRIEST = {
            { min = 10, ko = "종족 고유 사제 주문 퀘스트", en = "Racial Priest Spell Quest", quests = { 5634, 5635, 5636, 5637, 5638, 5639, 5644, 5646 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트", en = "Sunken Temple Class Quest", quests = { 8254, 8255, 8256, 8257 } },
            { min = 60, ko = "신성의 눈 · 축복 / 저주 지팡이 연계", en = "Eye of Divinity · Benediction / Anathema", quests = { 7622 } },
        },
        SHAMAN = {
            { min = 4, ko = "대지·불·물·바람 토템 4종 해금 (4/10/20/30)", en = "Earth, Fire, Water & Air Totem Chains (4/10/20/30)", quests = { 1516, 1522, 1528, 1531, 96, 1534 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트 (원소의 대가)", en = "Sunken Temple Class Quest (Elemental Mastery)", quests = { 8410, 8412, 8413 } },
        },
        MAGE = {
            { min = 15, ko = "마법사 직업 지팡이 & 마나 보석", en = "Mage Staff & Arcane Focus Quest", quests = { 1947, 1948, 1949, 1950, 1951 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트 (빙하의 외투/반지)", en = "Sunken Temple Class Quest", quests = { 8251, 8252, 8253 } },
            { min = 60, ko = "혈투의 전장 물 창조 7레벨 (아케인 브릴리언스)", en = "Dire Maul Conjure Water Rank 7", quests = { 7463 } },
        },
        WARLOCK = {
            { min = 10, ko = "보이드워커(10)·서큐버스(20)·지옥사냥개(30) 소환", en = "Voidwalker (10), Succubus (20) & Felhunter (30)", quests = { 1471, 1501, 1685, 1716, 1795, 1805 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트 (영혼 수확기)", en = "Sunken Temple Class Quest (Soul Harvester)", quests = { 8419, 8421, 8422 } },
            { min = 60, ko = "공포마 소환 연계 (혈투의 전장)", en = "Dreadsteed of Xoroth Chain (Dire Maul)", quests = { 7625, 7626, 7627, 7628, 7629, 7630, 7631 } },
        },
        DRUID = {
            { min = 10, ko = "곰 변신(10)·바다표범(16)·독 해제(14)", en = "Bear Form (10), Cure Poison (14) & Aquatic Form (16)", quests = { 5921, 5922, 6001, 6002, 272, 30 } },
            { min = 50, ko = "가라앉은 사원 직업 퀘스트 (세나리온의 시험)", en = "Sunken Temple Class Quest (Cenarion Trial)", quests = { 8414, 8415, 8416 } },
        },
    },
    levelDungeons = {
        { min = 13, ko = "성난불길 협곡", en = "Ragefire Chasm" },
        { min = 15, ko = "영주의 전당 (포에버)", en = "Hall of Thanes (Forever)" },
        { min = 17, ko = "죽음의 폐광 / 통곡의 동굴", en = "Deadmines / Wailing Caverns" },
        { min = 21, ko = "로데론 폐허 (포에버) / 그림자송곳니 성채", en = "Ruins of Lordaeron (Forever) / Shadowfang Keep" },
        { min = 24, ko = "검은심연 나락 / 스톰윈드 지하감옥", en = "Blackfathom Deeps / The Stockade" },
        { min = 26, ko = "저습지 발굴현장 (포에버) / 놈리건", en = "Excavation Site: Wetlands (Forever) / Gnomeregan" },
        { min = 29, ko = "가시덩굴 우리 / 붉은십자군 수도원", en = "Razorfen Kraul / Scarlet Monastery" },
        { min = 35, ko = "달라란 시가지 (포에버) / 울다만", en = "City of Dalaran (Forever) / Uldaman" },
        { min = 42, ko = "가라앉은 도시 (포에버) / 줄파락", en = "The Drowned City (Forever) / Zul'Farrak" },
        { min = 46, ko = "크롤도크 요새 (포에버) / 마라우돈", en = "Krol'dok Stronghold (Forever) / Maraudon" },
        { min = 50, ko = "가라앉은 사원", en = "Sunken Temple" },
        { min = 51, ko = "알카즈 감옥 (포에버) / 검은바위 나락", en = "Alcaz Prison (Forever) / Blackrock Depths" },
        { min = 55, ko = "검은아귀 요새 (포에버) / 혈투의 전장 / 첨탑 하층", en = "Blackmaw Hold (Forever) / Dire Maul / LBRS" },
        { min = 58, ko = "구체자의 정원 (포에버) / 스트라솔름 / 스칼로맨스 / 첨탑 상층", en = "The Shaper's Terrace (Forever) / Stratholme / Scholomance / UBRS" },
        { min = 60, ko = "오닉시아 · 지하 심굴 · 하이잘 정상 (공격대 개방)", en = "Onyxia · Barrow Deeps · Hyjal Summit (Raids)" },
    },
    levelZones = {
        Alliance = {
            { min = 10, max = 19, ko = "서부 몰락지대 · 어둠해안 · 로크 모단", en = "Westfall · Darkshore · Loch Modan" },
            { min = 20, max = 29, ko = "붉은마루 산맥 · 그늘숲 · 저습지 · 잿빛 골짜기", en = "Redridge · Duskwood · Wetlands · Ashenvale" },
            { min = 30, max = 39, ko = "가시덤불 골짜기 · 힐스브래드 · 잊혀진 땅 · 아라시 고원", en = "Stranglethorn · Hillsbrad · Desolace · Arathi" },
            { min = 40, max = 49, ko = "타나리스 · 페랄라스 · 동부 내륙지 · 황야의 땅", en = "Tanaris · Feralas · Hinterlands · Badlands" },
            { min = 50, max = 59, ko = "운고로 분화구 · 악령의 숲 · 여명의 설원 · 역병지대", en = "Un'Goro · Felwood · Winterspring · Plaguelands" },
            { min = 60, max = 60, ko = "하이잘 산 · 무법항 주간퀘 · 언더마인 동전 · 공격대", en = "Mount Hyjal · Booty Bay Weekly · Undermine Reals · Raids" },
        },
        Horde = {
            { min = 10, max = 19, ko = "불모의 땅 · 은빛소나무 숲", en = "The Barrens · Silverpine Forest" },
            { min = 20, max = 29, ko = "돌발톱 산맥 · 힐스브래드 · 잿빛 골짜기 · 버섯구름 봉우리", en = "Stonetalon · Hillsbrad · Ashenvale · Thousand Needles" },
            { min = 30, max = 39, ko = "가시덤불 골짜기 · 잊혀진 땅 · 아라시 고원 · 먼지진흙 습지대", en = "Stranglethorn · Desolace · Arathi · Dustwallow" },
            { min = 40, max = 49, ko = "타나리스 · 페랄라스 · 황야의 땅 · 슬픔의 늪", en = "Tanaris · Feralas · Badlands · Swamp of Sorrows" },
            { min = 50, max = 59, ko = "운고로 분화구 · 악령의 숲 · 여명의 설원 · 역병지대", en = "Un'Goro · Felwood · Winterspring · Plaguelands" },
            { min = 60, max = 60, ko = "하이잘 산 · 무법항 주간퀘 · 언더마인 동전 · 공격대", en = "Mount Hyjal · Booty Bay Weekly · Undermine Reals · Raids" },
        },
    },
}
