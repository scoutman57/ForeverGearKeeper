"""Pre-raid gear lists transcribed from published WoW Forever druid guides.

Read 2026-12-29. Each list holds one guide's non-raid items in its own order: the pick
from its pre-raid set first, then its slot table or alternatives. Numbers are item IDs
given by the guide; names are used where a guide shows no ID (Mobalytics, Icy Veins'
feral sets). Rings and trinkets start with the two items the guide wears together.
"""
GUIDES = {
    "wh": ("Wowhead", {
        "Bear": ("https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-tank", "2026-12-23"),
        "Cat": ("https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-dps", "2026-12-18"),
        "Resto": ("https://www.wowhead.com/forever/guide/classes/druid/restoration/bis-gear", "2026-12-28"),
        "Balance": ("https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear", "2026-12-28")}),
    "iv": ("Icy Veins", {
        "Bear": ("https://www.icy-veins.com/wow-forever/feral-druid-melee-dps-and-tank-pve-gear-best-in-slot", "2026-12-18"),
        "Cat": ("https://www.icy-veins.com/wow-forever/feral-druid-melee-dps-and-tank-pve-gear-best-in-slot", "2026-12-18"),
        "Resto": ("https://www.icy-veins.com/wow-forever/restoration-druid-healer-pve-gear-best-in-slot", "2026-11-09"),
        "Balance": ("https://www.icy-veins.com/wow-forever/balance-druid-ranged-dps-pve-gear-best-in-slot", "2026-11-09")}),
    "me": ("Method", {
        "Bear": ("https://www.method.gg/wow-forever/class-guides/feral-tank-druid/bis-gear-and-stats", "2026-12-11"),
        "Cat": ("https://www.method.gg/wow-forever/class-guides/feral-dps-druid/bis-gear-and-stats", "2026-12-02"),
        "Resto": ("https://www.method.gg/wow-forever/class-guides/restoration-druid/bis-gear-and-stats", "2026-12-13"),
        "Balance": ("https://www.method.gg/wow-forever/class-guides/balance-druid/bis-gear-and-stats", "2026-12-23")}),
    "cc": ("Conquest Capped", {
        "Bear": ("https://conquestcapped.com/guides/wow-forever/wow-forever-feral-tank-druid-bis/", "2026-12-29"),
        "Cat": ("https://conquestcapped.com/guides/wow-forever/wow-forever-feral-druid-bis/", "2026-12-29"),
        "Resto": ("https://conquestcapped.com/guides/wow-forever/wow-forever-restoration-druid-bis/", "2026-12-29"),
        "Balance": ("https://conquestcapped.com/guides/wow-forever/wow-forever-balance-druid-bis/", "2026-12-27")}),
    "mo": ("Mobalytics", {
        "Bear": ("https://mobalytics.gg/wow-forever/bis-lists/feral-druid-tank", "2026-12-04"),
        "Cat": ("https://mobalytics.gg/wow-forever/bis-lists/feral-druid-dps", "2026-12-04"),
        "Resto": ("https://mobalytics.gg/wow-forever/bis-lists/restoration-druid", "2026-12-07"),
        "Balance": ("https://mobalytics.gg/wow-forever/bis-lists/balance-druid", "2026-12-04")}),
}

# Horde reward -> its Alliance counterpart, as paired by the guides themselves.
ALLIANCE = {272105: 271955, 272099: 271948, 19510: 19514, 20194: 20059, 20190: 20045, 22740: 22749,
            22741: 22750, 20072: 20071, 19120: 270275, 270225: 270276, 12545: 12543, 20214: 20070,
            20220: 20069, 20163: 20047, 22747: 22752, 272104: 271954, 19526: 19530,
            17909: 17904}
ALLIANCE_NAMES = {"Mindfang": "Sageclaw", "Legionnaire's Band": "Protector's Band",
                  "Rune of the Guard Captain": "Cleansed Vilebranch Medallion",
                  "Jewel of the Guard Captain": "Cleansed Vilebranch Icon"}

# Ranked by a guide, but left out. The reason is printed in the source document.
EXCLUDED = {
    12544: "Thrall's Resolve is a Horde-only quest reward and no guide pairs it with an Alliance item",
    "Thrall's Resolve": "Thrall's Resolve is a Horde-only quest reward and no guide pairs it with an Alliance item",
    279253: "Outlaw's Collar is on Wowhead's cat list, but Mobalytics says it cannot be obtained before raiding",
}

def rows(text):
    out = {}
    for line in text.strip().splitlines():
        slot, items = line.split(":", 1)
        out[slot.strip()] = [int(x) if x.strip().isdigit() else x.strip() for x in items.split(";") if x.strip()]
    return out

LISTS = {
"Bear": {
"wh": rows("""
Head: 226801;252485;13404
Neck: 275736;19491;22150
Shoulders: 20059;226798;10783;12927
Back: 272415;18413
Chest: 226804;12757;13378
Wrists: 272754;226796
Hands: 226802;13258;252549
Waist: 287040;252475;13252;226797;226789
Legs: 22750;226799;15065
Feet: 226803;252470;22472
Ring: 15855;260216;12544;11669;13373
Trinket: 10418;272437;22321;19289;20071;13966;18370;14557;270275
Weapon (2H): 18531;11809
Idol: 23198;272428;279251"""),
"iv": rows("""
Head: 226801;13404;12587
Neck: 275736;15411;19491
Shoulders: 226798;19058
Back: Stoneshield Cloak;272414
Chest: 226804;13378;252484;15064
Wrists: 12966;18726
Hands: 226802;13258
Waist: 287040;13252;272396
Legs: 226799;11821;15065
Feet: 226803;14641;12553
Ring: 260216;15855;19325;272408;17713
Trinket: 272437;14557;18370;13965
Weapon (2H): 18531;280059
Idol: 23198"""),
"me": rows("""
Head: 226801;252485;287019
Neck: 275736
Shoulders: 226798;10783
Back: 18413;272415
Chest: 226804;13378;15064
Wrists: 226796;12966;252541
Hands: 226802;13258;252549
Waist: 226797;287040;252475;13252
Legs: 226799;11821;15065
Feet: 226803;14641;252470
Ring: 260216;15855
Trinket: 10418;272437;13966;14557;20071;18370;22321;19289
Weapon (2H): 18531;280059
Idol: 23198"""),
"cc": rows("""
Head: 226801;13404;14539;18698
Neck: 275736;13091;18381;13177
Shoulders: 226798;20059;271955
Back: 272415;18495;13397
Chest: 226804;13378;15064
Wrists: 226796;18700
Hands: 226802;271948
Waist: 226797;287040;272396
Legs: 226799;11821
Feet: 226803;18716
Ring: 260216;15855;272409;22331;18315;272408;19325
Trinket: 272437;22321;11810;19289;272440;14557;17774;17909;13966
Weapon (2H): 18531;943
Idol: 23198;279251;272428"""),
"mo": rows("""
Head: 226801;252485;Bone Ring Helm;Defias Enforcer's Mask;13404
Neck: 275736;19491;22150;Everstaring Abomination Eye;Artifact Seeker's Pendant
Shoulders: 226798;19058;Death's Clutch;Flamescarred Shoulders;Warden's Leather Shoulders
Back: 272415;13397;Phantasmal Cloak;18495;18413
Chest: 226804;13378;15064;Defias Enforcer's Chest;Mixologist's Tunic
Wrists: 226796;18726;252541;18700;Wristguards of Renown
Hands: 226802;271948;252549;18377;Plaguebat Fur Gloves
Waist: 287040;226797;252475;272396;19044
Legs: 226799;11821;15065;14638;Leggings of Freedom and Sorrow
Feet: 226803;22472;Ravasaur Hide Footpads;14641;18716
Ring: 15855;260216;Thrall's Resolve;13373;11669;272409;2246
Trinket: 272437;13966;10418;18370;14557;13965
Weapon (2H): 18531;19323;280059;19106;280018;11809
Idol: 23198;272428"""),
},
"Cat": {
"wh": rows("""
Head: 226792;279253;12587;11925;11735;13404
Neck: 19491;15411;22340;13089
Shoulders: 271955;20059;22241;14503;226790;19058;11874
Back: 13340;11626;272414;20073;22269;22337
Chest: 252484;252483;226795;287020;13944;22274
Wrists: 19587;270124;18375;13120;22204;226788
Hands: 271948;19049;260211
Waist: 272396;19044;13252;252474
Legs: 15065;22749;18736
Feet: 12553;18506;12470
Ring: 19325;272408;19514;22255;2246
Trinket: 13965;280065;280071;22321;18537;270275;11815;272437;280032;260205;249470
Weapon (2H): 19323;250619;19106;18420;279910
Idol: 220606;22397;272427"""),
"iv": rows("""
Head: 12587
Neck: 19491;15411
Shoulders: 12927
Back: 272414
Chest: 252484;13944
Wrists: 12966
Hands: 19049
Waist: 272396
Legs: 15065
Feet: 12553
Ring: 19325;272408;17713
Trinket: 13965;280065
Weapon (2H): 19323;280059
Idol: 220606;272427"""),
"me": rows("""
Head: 226792;12587
Neck: 19491;22340;22150
Shoulders: 226790;271955
Back: 13340;272414
Chest: 252484;22274
Wrists: 226788;270124
Hands: 19049;15063
Waist: 272396;13252
Legs: 15065;15062
Feet: 226794;12553
Ring: 19325;272408;19514
Trinket: 13965;280065;11815
Weapon (2H): 19323;19106
Idol: 220606;272427"""),
"cc": rows("""
Head: 226792;12587;13404;11925
Neck: 19491;22150;15411;22340
Shoulders: 226790;12927;271955;20059;13358;13116
Back: 272414;13340
Chest: 252483;226795;252484;16721
Wrists: 226788;270124;19587;18375
Hands: 19049;226793;271948;15063
Waist: 272396;226789;19044;20045
Legs: 15065;226791;22749;18736;15062;12963
Feet: 226794;12553;18506;16711
Ring: 19325;272408;22255;18500;13098
Trinket: 22321;13965;19289;280065;18537;11815;272437;13213
Weapon (2H): 19323;18420;280018;287046
Idol: 220606;272427;22397"""),
"mo": rows("""
Head: 226792;Scarlet Executioner's Guise;12587;252485;11925;11735
Neck: 15411;13089;Artifact Seeker's Pendant;22150;Scout's Medallion;18381
Shoulders: 271955;226790;Wyrmhide Spaulders;22241;19058;13116
Back: 13340;272414;18511;11626;Premier Sergeant's Cloak;22269
Chest: 252484;226795;287020;22274;15064;Blackheart's Vest
Wrists: 19587;18375;270124;22204;13120;252540
Hands: 271948;19049;260211;226793;252548;Shadowcraft Gloves
Waist: 272396;19044;13252;252474;226789;Belt of the Trickster
Legs: 15065;18736;15062;Defias Enforcer's Legguards;Traveler's Leggings;12963
Feet: 12553;18506;252469;252468;Apprentice's Protective Treads
Ring: 272408;19325;Legionnaire's Band;22255;Band of the Cultist;Queen Guard's Royal Seal;2246
Trinket: 13965;280065;280071;22321;18537;11815;Rune of the Guard Captain
Weapon (2H): 19323;250619;279910;19106;280018;18420
Idol: 220606;272427;22397"""),
},
"Resto": {
"wh": rows("""
Head: 252561;226786;260212;14140;254137
Neck: 18723;13960;1443;10829
Shoulders: 226785;14139;15061;22405;16718
Back: 18510;13386;276072;18350;272413;19530
Chest: 12462;13346;15066;14138;22272;226783
Wrists: 226782;13208;13958;276884;19595;18525
Hands: 226784;12554;16717;252551;16692;254095;18309
Waist: 14553;272398;279252;226780;19047;18327;18391
Legs: 16694;12756;279254;226787;11841;18386;18390
Feet: 226781;13282;15802;18507;22247;22245;13954
Ring: 22334;272407;275740;284079;16058;18395;13178
Trinket: 272439;19288;11832;18470;18371;249473;272438;11302;12930;11819;1713;18637
Main hand: 13360;18491;276404;22315;280077;17710;11923
Off hand: 19312;15805;11928;22319
Weapon (2H): 812;18717;22394;22406
Idol: 272429;279250;249396;22398"""),
"iv": rows("""
Head: 252561;226786;14140;260212
Neck: 18723;13960;19426;10829
Shoulders: 14139;226785;15061;22405;16718
Back: 18510;272413;13386
Chest: 13346;12462;22272;226783
Wrists: 226782;13208;13958;18525
Hands: 226784;12554;252551;254095
Waist: 14553;19047;272398;226780
Legs: 11841;16694;226787
Feet: 226781;18507;22247
Ring: 16058;272407;18395;284079;13178
Trinket: 272439;18470;249473;272438;11819;12930
Main hand: 13360;18491;276404
Off hand: 19312;15805;11928
Weapon (2H): 812;18717;22394
Idol: 272429;249396;249441;22398"""),
"me": rows("""
Head: 252561;226786
Neck: 18723;13960
Shoulders: 14139;226785
Back: 18510;272413
Chest: 13346;22272
Wrists: 19595;13208
Hands: 226784;12554
Waist: 14553;19047
Legs: 226787;16694
Feet: 226781;13282
Ring: 16058;272407;275740;13178;275738
Trinket: 272439;18470;272438;18371
Main hand: 13360;18491
Off hand: 19312;15805
Weapon (2H): 812
Idol: 279250;272429"""),
"cc": rows("""
Head: 252561;226786;14140;260212
Neck: 10829;18723;1443;13960
Shoulders: 226785;14139;15061;22405
Back: 18350;18510;276072;272413;12608
Chest: 12462;13346;15066;226783
Wrists: 226782;13958;13208
Hands: 226784;12554;16717;275607
Waist: 272398;226780;14553;279252;19047
Legs: 16694;13206;15060;226787
Feet: 226781;13954;13282;15802
Ring: 275740;284079;272407;22334;13392
Trinket: 272439;18371;19288;18470;11832;1713
Main hand: 13360;276404;280077;18491
Off hand: 15805
Weapon (2H): 22394
Idol: 279250;272429;249396"""),
"mo": rows("""
Head: 252561;226786;260212;16720;14140
Neck: 18723;13960;10829;Amulet of the Redeemed;Tempest Talisman
Shoulders: 14139;226785;16718;15061;15067
Back: 18510;272413;276072;18350;Featherskin Cape
Chest: 13346;12462;226783;15066;Living Breastplate
Wrists: 13958;226782;13208;276884;Devout Bracers
Hands: 12554;226784;16717;275607;16692
Waist: 14553;272398;18391;18327;226780
Legs: 18386;16694;226787;15060;Mooncloth Leggings
Feet: 13954;226781;15802;18507;13282
Ring: 16058;22334;272407;13178;275740;18395;275738
Trinket: 272439;18470;11819;18371;249473;19288;1713
Main hand: 13360;276404;18491
Off hand: 19312;15805;11928
Weapon (2H): 812;18717;22394
Idol: 249396;22398;272429;249441"""),
},
"Balance": {
"wh": rows("""
Head: 226773;22267;10250
Neck: 19426;22403
Shoulders: 226778;19050
Back: 272411;10249
Chest: 226776;10254
Wrists: 226775;10248;13409
Hands: 226777;13253;10251
Waist: 18405;20047;226772;10255
Legs: 252486;10252
Feet: 226774;15435;18322
Ring: 12543;22339;272406;22433;19325
Trinket: 272438;13968;12930;13213
Main hand: 20070;2243
Off hand: 19315;18316;11904;22253
Weapon (2H): 20069;13937;280023;873
Idol: 272430;23197"""),
"iv": rows("""
Head: 226773;22267;13404
Neck: 19426;22403;23125;12929
Shoulders: 226778;19050;15067
Back: 272411;13386;10249
Chest: 226776;280057;15066;18385
Wrists: 226775;13409;10248
Hands: 226777;13253;13258
Waist: 18405;11662;226772
Legs: 252486;13170;10252;10217
Feet: 226774;18322;15435
Ring: 12545;272406;22339;22433;13345
Trinket: 13968;272438;12930
Main hand: 20214;13964;2243;18048
Off hand: 19315;18316;22253
Weapon (2H): 20220;13937;280082;22335
Idol: 272430;23197;249441"""),
"me": rows("""
Head: 226773;22267;18727;10261;14332
Neck: 19426;22403;12929;12103;22149
Shoulders: 226778;19050;19059;10263;18681
Back: 272411;10249;11623;18350;15421
Chest: 226776;280057;13314;10264;18385
Wrists: 19595;226775;10147;18497;252542
Hands: 226777;17721;13258;13253;10251
Waist: 226772;18405;20163;11662;10144
Legs: 252486;10152;22747;13170;12756
Feet: 226774;15435;18322;11822;18102
Ring: 22339;12545;272406;862;19325
Trinket: 272438;13968;270276;12930;16022
Weapon (2H): 20220;13937;22335;280023;280082
Off hand: 19315;18316;11904;19308;22253
Idol: 272430;249396;249441;23197;22397"""),
"cc": rows("""
Head: 226773;22267;18727
Neck: 22403;19426;23125
Shoulders: 226778;19050;18681;271954
Back: 272411;18350;11623
Chest: 226776;280057;13314;18385
Wrists: 226775;19595
Hands: 226777;13253;17721;287018
Waist: 18405;11662;272401;20047;226772
Legs: 252486;13170;22752;226779
Feet: 226774;22231;18322;11822
Ring: 22339;13001;12543;272406;18314;22433
Trinket: 13968;272438;13213;22268;12930;276744;18470
Main hand: 13964;2243;20070;18048;287034
Off hand: 18316;19315;11904;22253;22329
Weapon (2H): 20069
Idol: 272430;23197"""),
"mo": rows("""
Head: 226773;22267;13404;18727;Moonshadow Hood;Soothsayer's Headdress
Neck: 22403;23125;275736;12929;12103;22149
Shoulders: 226778;19050;Shroud of the Nathrezim;18681;Thuzadin Mantle;Soulstealer Mantle
Back: 272411;18510;18350;11623;Deep Woodlands Cloak;15421
Chest: 226776;13314;280057;18385;15066;Tunic of the Crescent Moon
Wrists: 226775;18497;Runecloth Cuffs;Runic Leather Bracers;Cultist's Cuffs;252542
Hands: 226777;287018;13253;Dreamweave Gloves;Withering Grips;Mana Shaping Handwraps
Waist: 18405;11662;272401;226772;Girdle of Insight;Dustfeather Sash
Legs: 252486;226779;13170;Luminary Kilt;Tressermane Leggings;Brusslehide Leggings
Feet: 226774;18322;11822;Venomspew Footpads;Bileblister Boots;18102
Ring: 272406;12543;22339;22433;Band of the Damned;Don Rodrigo's Band;13001
Trinket: 12930;272438;13968;13213;22268;280032;Jewel of the Guard Captain
Main hand: Mindfang;2243;18048;287034;13964
Off hand: 19315;18316;22253;11904;22329
Idol: 272430;23197;249441"""),
},
}
